export const DEFAULT_ATEM_PORT = 9910
export const DEFAULT_ME = 0
export const DEFAULT_CONNECT_TIMEOUT_MS = 8000

export interface AtemCliOptions {
  ip: string
  port: number
  me: number
  timeoutMs: number
}

export function parsePositiveInt(value: string, label: string): number {
  if (!/^\d+$/.test(value)) {
    throw new Error(`${label} must be a positive integer`)
  }

  const parsed = Number.parseInt(value, 10)
  if (!Number.isSafeInteger(parsed) || parsed < 0) {
    throw new Error(`${label} must be a safe positive integer`)
  }

  return parsed
}

export function parseIp(value: string): string {
  const parts = value.split('.')
  if (parts.length !== 4) {
    throw new Error(`Invalid IPv4 address: ${value}`)
  }

  for (const part of parts) {
    if (!/^\d{1,3}$/.test(part)) {
      throw new Error(`Invalid IPv4 address: ${value}`)
    }

    const octet = Number.parseInt(part, 10)
    if (octet < 0 || octet > 255) {
      throw new Error(`Invalid IPv4 address: ${value}`)
    }
  }

  return value
}

export function defaultOptions(): AtemCliOptions {
  return {
    ip: process.env.ATEM_IP ? parseIp(process.env.ATEM_IP) : '',
    port: process.env.ATEM_PORT ? parsePositiveInt(process.env.ATEM_PORT, 'ATEM_PORT') : DEFAULT_ATEM_PORT,
    me: process.env.ATEM_ME ? parsePositiveInt(process.env.ATEM_ME, 'ATEM_ME') : DEFAULT_ME,
    timeoutMs: process.env.ATEM_TIMEOUT_MS
      ? parsePositiveInt(process.env.ATEM_TIMEOUT_MS, 'ATEM_TIMEOUT_MS')
      : DEFAULT_CONNECT_TIMEOUT_MS,
  }
}
