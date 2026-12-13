-- Developed by Aron Scolaro
-- SPDX-License-Identifier: GPL-3.0-only
-- Run from the project root with Lua 5.3. No physical switcher is contacted.
for _,file in ipairs({"ATEM_Production_Studio_4K", "ATEM_Production_Studio_4K_Control_Suite"}) do
  local env = setmetatable({}, {__index = _G})
  env._G = env
  local plugin = assert(loadfile("qsys/" .. file .. ".qplug", "t", env))
  plugin()
  local props = {page_index={Value=1}}
  for _, p in ipairs(env.GetProperties()) do props[p.Name] = p end
  local sends, timer, socket = {}, {}, {}
  timer.Start = function() timer.running = true end
  timer.Stop = function() timer.running = false end
  env.Timer = { New = function() return timer end }
  env.UdpSocket = { New = function() socket = {
    Open = function() end, Close = function() end,
    Send = function(_, ip, port, data)
      sends[#sends+1] = {ip=ip, port=port, data=data}
    end,
  }; return socket end }
  env.Controls, env.Properties = {}, props
  for _, ctl in ipairs(env.GetControls(props)) do
    env.Controls[ctl.Name] = { String="", Boolean=false, Value=0 }
  end
  local pages = env.GetPages and env.GetPages(props) or {{}}
  for i=1,#pages do
    props.page_index.Value = i
    local layout, graphics = env.GetControlLayout(props)
    local credit = false
    for _, g in ipairs(graphics) do
      if (g.Text or ""):find("Developed by Aron Scolaro", 1, true) then credit = true end
    end
    assert(credit)
    if i < 3 and #pages == 3 then
      local preview = layout.PreviewSource
      assert(preview.Size[1] >= 34 and preview.Position[1] + preview.Size[1] <= 1100)
    end
  end
  plugin()
  local c = env.Controls
  assert(c.Status.String == "ATEM IP required" and #sends == 0)
  c.Connect.Boolean, c.Connect.Value = true, 1
  c.Connect.EventHandler(c.Connect)
  assert(c.Status.String == "ATEM IP required" and #sends == 0)
  c.IPAddress.String = "192.0.2.10"
  c.IPAddress.EventHandler()
  assert(c.Status.String == "Ready to connect" and #sends == 0)
  c.Connect.EventHandler(c.Connect)
  assert(#sends == 1 and sends[1].ip == "192.0.2.10" and sends[1].port == 9910)
  assert(#sends[1].data > 0 and timer.running)
  local reply = {Data=string.char(16,12,0,1,0,0,0,0,0,0,0,1)}
  socket.EventHandler(socket, reply)
  assert(c.Connected.Boolean and #sends == 2)
  c.IPAddress.String = ""
  c.IPAddress.EventHandler()
  assert(not timer.running and not c.Connected.Boolean and c.Status.String == "ATEM IP required")
  socket.EventHandler(socket, reply)
  assert(not c.Connected.Boolean and #sends == 2)
  c.IPAddress.String = "192.0.2.11"
  c.IPAddress.EventHandler()
  c.Connect.EventHandler(c.Connect)
  assert(timer.running and #sends == 3)
  c.IPAddress.String = ""
  c.IPAddress.EventHandler()
  assert(not timer.running and c.Status.String == "ATEM IP required")
  print(file .. ": credits, connection prompts and mock handshake OK")
end
