-- ATEM Production Studio 4K basic control for Q-SYS Core 24f.
-- Expected controls:
--   IPAddress, Connect, Connected, Status, ProgramSource, PreviewSource
--   Preview1..Preview8, Program1..Program8, Cut, Auto
--   Input1Label..Input8Label
-- Optional control:
--   LocalIPAddress (binds the Q-SYS UDP socket to a specific Core NIC/IP)

local ATEM_PORT = 9910
local DEFAULT_IP = ""
local DEFAULT_ME = 0
local INPUT_COUNT = 8

local FLAG_ACK_REQUEST = 1
local FLAG_NEW_SESSION_ID = 2
local FLAG_RETRANSMIT_REQUEST = 8
local FLAG_ACK_REPLY = 16
local MAX_PACKET_ID = 32768

local CONNECT_HELLO = string.char(
  0x10, 0x14, 0x53, 0xab, 0x00, 0x00, 0x00, 0x00, 0x00, 0x3a,
  0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
)

local socket = UdpSocket.New()
local timer = Timer.New()

local socket_open = false
local socket_open_ip = nil
local session_id = 0
local established = false
local next_send_packet_id = 1
local last_remote_packet_id = 0
local seconds_since_receive = 999
local in_flight = {}
local program_source = nil
local preview_source = nil
local input_labels = {}

local function ctl(name)
  if Controls and Controls[name] then
    return Controls[name]
  end
  return nil
end

local function set_prop(name, prop, value)
  local control = ctl(name)
  if control then
    pcall(function()
      control[prop] = value
    end)
  end
end

local function set_status(message)
  set_prop("Status", "String", message)
  print("ATEM: " .. message)
end

local function set_connected(value)
  set_prop("Connected", "Boolean", value)
  set_prop("Connected", "Value", value and 1 or 0)
end

local function set_number(name, value)
  if value == nil then
    return
  end
  set_prop(name, "Value", value)
  set_prop(name, "String", tostring(value))
end

local function update_feedback()
  set_number("ProgramSource", program_source)
  set_number("PreviewSource", preview_source)

  for index = 1, INPUT_COUNT do
    set_prop("Input" .. index .. "Label", "String", input_labels[index] or ("Input " .. index))
  end
end

local function u16be(value)
  value = value % 65536
  return string.char(math.floor(value / 256), value % 256)
end

local function read_u16be(data, pos)
  local high = string.byte(data, pos) or 0
  local low = string.byte(data, pos + 1) or 0
  return high * 256 + low
end

local function read_u8(data, pos)
  return string.byte(data, pos) or 0
end

local function read_ascii(data, pos, len)
  return string.sub(data, pos, pos + len - 1)
end

local function read_cstring(data, pos, len)
  local raw = string.sub(data, pos, pos + len - 1)
  local zero = string.find(raw, "\0", 1, true)
  if zero then
    return string.sub(raw, 1, zero - 1)
  end
  return raw
end

local function packet_id_after(value)
  value = value + 1
  if value >= MAX_PACKET_ID then
    return 0
  end
  return value
end

local function flag_set(flags, flag)
  return math.floor(flags / flag) % 2 == 1
end

local function is_packet_covered_by_ack(ack_id, packet_id)
  local tolerance = MAX_PACKET_ID / 2
  local shortly_before = packet_id < ack_id and packet_id + tolerance > ack_id
  local shortly_after = packet_id > ack_id and packet_id < ack_id + tolerance
  local before_wrap = packet_id > ack_id + tolerance
  return packet_id == ack_id or ((shortly_before or before_wrap) and not shortly_after)
end

local function atem_ip()
  local ip_control = ctl("IPAddress")
  if ip_control and ip_control.String and ip_control.String ~= "" then
    return ip_control.String
  end
  return DEFAULT_IP
end

local function local_ip()
  local ip_control = ctl("LocalIPAddress")
  if ip_control and ip_control.String and ip_control.String ~= "" then
    return ip_control.String
  end
  return nil
end

local function open_socket()
  local ip = local_ip()
  if socket_open and socket_open_ip == ip then
    return true
  end

  if socket_open then
    pcall(function()
      socket:Close()
    end)
    socket_open = false
  end

  local ok, err = pcall(function()
    socket:Open(ip, nil)
  end)

  if not ok then
    ok, err = pcall(function()
      socket:Open(ip, 0)
    end)
  end

  if not ok then
    set_status("UDP open failed: " .. tostring(err))
    return false
  end

  socket_open = true
  socket_open_ip = ip
  return true
end

local function send_raw(data)
  if not open_socket() then
    return
  end

  local ok, err = pcall(function()
    socket:Send(atem_ip(), ATEM_PORT, data)
  end)

  if ok then
    return
  end

  socket_open = false
  if open_socket() then
    ok, err = pcall(function()
      socket:Send(atem_ip(), ATEM_PORT, data)
    end)
  end

  if not ok then
    set_status("UDP send failed: " .. tostring(err))
  end
end

local function send_ack(packet_id)
  local opcode_and_length = FLAG_ACK_REPLY * 2048 + 12
  local packet =
    u16be(opcode_and_length) ..
    u16be(session_id) ..
    u16be(packet_id) ..
    u16be(0) ..
    u16be(0) ..
    u16be(0)

  send_raw(packet)
end

local function make_command(name, payload)
  return u16be(#payload + 8) .. u16be(0) .. name .. payload
end

local function send_command_payload(payload)
  if not established then
    set_status("Not connected")
    return
  end

  local packet_id = next_send_packet_id
  next_send_packet_id = packet_id_after(next_send_packet_id)

  local total_length = #payload + 12
  local opcode_and_length = FLAG_ACK_REQUEST * 2048 + total_length
  local packet =
    u16be(opcode_and_length) ..
    u16be(session_id) ..
    u16be(0) ..
    u16be(0) ..
    u16be(0) ..
    u16be(packet_id) ..
    payload

  table.insert(in_flight, {
    packet_id = packet_id,
    packet = packet,
    age = 0,
    retries = 0
  })

  send_raw(packet)
end

local function send_program(source)
  local payload = make_command("CPgI", string.char(DEFAULT_ME, 0) .. u16be(source))
  send_command_payload(payload)
end

local function send_preview(source)
  local payload = make_command("CPvI", string.char(DEFAULT_ME, 0) .. u16be(source))
  send_command_payload(payload)
end

local function send_cut()
  local payload = make_command("DCut", string.char(DEFAULT_ME, 0, 0, 0))
  send_command_payload(payload)
end

local function send_auto()
  local payload = make_command("DAut", string.char(DEFAULT_ME, 0, 0, 0))
  send_command_payload(payload)
end

local function handle_ack(ack_packet_id)
  local remaining = {}
  for _, packet in ipairs(in_flight) do
    if not is_packet_covered_by_ack(ack_packet_id, packet.packet_id) then
      table.insert(remaining, packet)
    end
  end
  in_flight = remaining
end

local function retransmit_from(from_packet_id)
  for _, packet in ipairs(in_flight) do
    if packet.packet_id == from_packet_id or not is_packet_covered_by_ack(from_packet_id, packet.packet_id) then
      packet.age = 0
      packet.retries = packet.retries + 1
      send_raw(packet.packet)
    end
  end
end

local function parse_commands(payload)
  local pos = 1

  while pos + 7 <= #payload do
    local command_length = read_u16be(payload, pos)
    if command_length < 8 or pos + command_length - 1 > #payload then
      return
    end

    local name = read_ascii(payload, pos + 4, 4)
    local raw = string.sub(payload, pos + 8, pos + command_length - 1)

    if name == "PrgI" then
      local me = read_u8(raw, 1)
      if me == DEFAULT_ME then
        program_source = read_u16be(raw, 3)
        update_feedback()
      end
    elseif name == "PrvI" then
      local me = read_u8(raw, 1)
      if me == DEFAULT_ME then
        preview_source = read_u16be(raw, 3)
        update_feedback()
      end
    elseif name == "InPr" then
      local input_id = read_u16be(raw, 1)
      if input_id >= 1 and input_id <= INPUT_COUNT then
        local long_name = read_cstring(raw, 3, 20)
        local short_name = read_cstring(raw, 23, 4)
        input_labels[input_id] = long_name ~= "" and long_name or short_name
        update_feedback()
      end
    end

    pos = pos + command_length
  end
end

local function reset_connection()
  session_id = 0
  established = false
  next_send_packet_id = 1
  last_remote_packet_id = 0
  seconds_since_receive = 0
  in_flight = {}
  set_connected(false)
end

local function connect()
  reset_connection()
  set_status("Connecting to " .. atem_ip() .. ":" .. ATEM_PORT)
  send_raw(CONNECT_HELLO)
  timer:Start(1)
end

local function disconnect()
  reset_connection()
  timer:Stop()
  set_status("Disconnected")
end

socket.EventHandler = function(_, packet)
  local data = packet.Data
  seconds_since_receive = 0

  if #data < 12 then
    return
  end

  local length = read_u16be(data, 1) % 2048
  if length ~= #data then
    return
  end

  local flags = math.floor(read_u8(data, 1) / 8)
  session_id = read_u16be(data, 3)
  local ack_packet_id = read_u16be(data, 5)
  local retransmit_from_id = read_u16be(data, 7)
  local remote_packet_id = read_u16be(data, 11)

  if flag_set(flags, FLAG_NEW_SESSION_ID) then
    established = true
    last_remote_packet_id = remote_packet_id
    send_ack(remote_packet_id)
    set_connected(true)
    set_status("Connected to ATEM")
    return
  end

  if not established then
    return
  end

  if flag_set(flags, FLAG_RETRANSMIT_REQUEST) then
    retransmit_from(retransmit_from_id % MAX_PACKET_ID)
  end

  if flag_set(flags, FLAG_ACK_REPLY) then
    handle_ack(ack_packet_id)
  end

  if flag_set(flags, FLAG_ACK_REQUEST) then
    last_remote_packet_id = remote_packet_id
    send_ack(remote_packet_id)

    if length > 12 then
      parse_commands(string.sub(data, 13, length))
    end
  end
end

timer.EventHandler = function()
  seconds_since_receive = seconds_since_receive + 1

  for _, packet in ipairs(in_flight) do
    packet.age = packet.age + 1
    if packet.age >= 1 then
      if packet.retries >= 10 then
        set_status("Command timeout; reconnecting")
        connect()
        return
      end
      packet.age = 0
      packet.retries = packet.retries + 1
      send_raw(packet.packet)
    end
  end

  if not established and seconds_since_receive >= 3 then
    connect()
    return
  end

  if established and seconds_since_receive >= 5 then
    set_status("Connection timeout; reconnecting")
    connect()
  end
end

local function is_pressed(control)
  if control.Boolean ~= nil then
    return control.Boolean
  end
  if control.Value ~= nil then
    return control.Value > 0
  end
  return true
end

local function bind_button(name, handler)
  local control = ctl(name)
  if control then
    control.EventHandler = function(c)
      if is_pressed(c) then
        handler()
      end
    end
  end
end

local ip_control = ctl("IPAddress")
if ip_control then
  if ip_control.String == "" then
    ip_control.String = DEFAULT_IP
  end
  ip_control.EventHandler = function()
    if established then
      connect()
    end
  end
end

local local_ip_control = ctl("LocalIPAddress")
if local_ip_control then
  local_ip_control.EventHandler = function()
    socket_open = false
    if established then
      connect()
    end
  end
end

bind_button("Connect", connect)
bind_button("Cut", send_cut)
bind_button("Auto", send_auto)

for index = 1, INPUT_COUNT do
  bind_button("Preview" .. index, function()
    send_preview(index)
  end)
  bind_button("Program" .. index, function()
    send_program(index)
  end)
end

update_feedback()
set_connected(false)
set_status("Ready")
