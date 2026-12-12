import assert from 'node:assert/strict'
import test from 'node:test'
import {
  auxSourceCommand,
  commandBlock,
  dskAutoCommand,
  dskOnAirCommand,
  sourceCommand,
  transitionCommand,
  transitionRateCommand,
  transitionStyleCommand,
} from '../src/atemProtocol.js'
import { parseIp, parsePositiveInt } from '../src/config.js'

test('builds ATEM source command payloads used by Q-SYS', () => {
  assert.equal(sourceCommand('CPvI', 5).toString('hex'), '000c00004350764900000005')
  assert.equal(sourceCommand('CPgI', 8).toString('hex'), '000c00004350674900000008')
})

test('builds ATEM transition command payloads used by Q-SYS', () => {
  assert.equal(transitionCommand('DCut').toString('hex'), '000c00004443757400000000')
  assert.equal(transitionCommand('DAut').toString('hex'), '000c00004441757400000000')
})

test('builds expanded ATEM command payloads used by Q-SYS plugin', () => {
  assert.equal(transitionStyleCommand(2).toString('hex'), '000c00004354547003000201')
  assert.equal(transitionRateCommand('CTMx', 30).toString('hex'), '000c000043544d78001e0000')
  assert.equal(transitionRateCommand('FtbC', 30).toString('hex'), '000c00004674624301001e00')
  assert.equal(auxSourceCommand(10010).toString('hex'), '000c0000434175530100271a')
  assert.equal(dskOnAirCommand(1, true).toString('hex'), '000c00004344734c01010000')
  assert.equal(dskAutoCommand(0, true).toString('hex'), '000c00004444734101000100')
})

test('validates raw command names', () => {
  assert.throws(() => commandBlock('BAD', Buffer.alloc(0)), /four ASCII bytes/)
  assert.throws(() => commandBlock('TOOLONG', Buffer.alloc(0)), /four ASCII bytes/)
})

test('validates CLI numeric and IP arguments', () => {
  assert.equal(parsePositiveInt('9910', 'port'), 9910)
  assert.equal(parseIp('192.0.2.12'), '192.0.2.12')
  assert.throws(() => parsePositiveInt('-1', 'source'), /positive integer/)
  assert.throws(() => parseIp('192.0.2.999'), /Invalid IPv4/)
})
