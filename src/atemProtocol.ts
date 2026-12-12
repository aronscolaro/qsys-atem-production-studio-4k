export function u16be(value: number): Buffer {
  const buffer = Buffer.alloc(2)
  buffer.writeUInt16BE(value & 0xffff, 0)
  return buffer
}

export function commandBlock(rawName: string, payload: Buffer): Buffer {
  if (!/^[\x20-\x7e]{4}$/.test(rawName)) {
    throw new Error(`ATEM raw command name must be four ASCII bytes: ${rawName}`)
  }

  return Buffer.concat([u16be(payload.length + 8), Buffer.alloc(2), Buffer.from(rawName, 'ascii'), payload])
}

export function sourceCommand(rawName: 'CPgI' | 'CPvI', source: number, me = 0): Buffer {
  const payload = Buffer.alloc(4)
  payload.writeUInt8(me, 0)
  payload.writeUInt16BE(source, 2)
  return commandBlock(rawName, payload)
}

export function transitionCommand(rawName: 'DCut' | 'DAut', me = 0): Buffer {
  const payload = Buffer.alloc(4)
  payload.writeUInt8(me, 0)
  return commandBlock(rawName, payload)
}

export function transitionStyleCommand(style: number, me = 0): Buffer {
  const payload = Buffer.from([0x03, me & 0xff, style & 0xff, 0x01])
  return commandBlock('CTTp', payload)
}

export function transitionRateCommand(rawName: 'CTMx' | 'FtbC', rate: number, me = 0): Buffer {
  const payload = Buffer.alloc(4)
  if (rawName === 'CTMx') {
    payload.writeUInt8(me, 0)
    payload.writeUInt8(rate, 1)
  } else {
    payload.writeUInt8(1, 0)
    payload.writeUInt8(me, 1)
    payload.writeUInt8(rate, 2)
  }
  return commandBlock(rawName, payload)
}

export function auxSourceCommand(source: number, aux = 0): Buffer {
  const payload = Buffer.alloc(4)
  payload.writeUInt8(1, 0)
  payload.writeUInt8(aux, 1)
  payload.writeUInt16BE(source, 2)
  return commandBlock('CAuS', payload)
}

export function dskOnAirCommand(index: number, onAir: boolean): Buffer {
  const payload = Buffer.from([index & 0xff, onAir ? 1 : 0, 0, 0])
  return commandBlock('CDsL', payload)
}

export function dskAutoCommand(index: number, isTowardsOnAir: boolean): Buffer {
  const payload = Buffer.from([0x01, index & 0xff, isTowardsOnAir ? 1 : 0, 0])
  return commandBlock('DDsA', payload)
}
