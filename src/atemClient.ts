import { Atem } from 'atem-connection'
import type { AtemState } from 'atem-connection/dist/state/index.js'
import { RegisterExitHandlers, ThreadedClassManager } from 'threadedclass'
import type { AtemCliOptions } from './config.js'

ThreadedClassManager.handleExit = RegisterExitHandlers.NO

export interface InputSummary {
  id: number
  longName: string
  shortName: string
}

export interface AtemSummary {
  connected: boolean
  productIdentifier: string
  model: string
  apiVersion: number
  mixEffect: number
  programInput: number | null
  previewInput: number | null
  inputs: InputSummary[]
}

export type AtemCommandName = 'status' | 'watch' | 'preview' | 'program' | 'cut' | 'auto'

export function stateToSummary(state: Readonly<AtemState> | undefined, me: number): AtemSummary {
  const mixEffect = state?.video.mixEffects[me]
  const inputs = Object.entries(state?.inputs ?? {})
    .map(([id, input]) => ({
      id: Number.parseInt(id, 10),
      longName: input?.longName ?? '',
      shortName: input?.shortName ?? '',
    }))
    .filter((input) => Number.isFinite(input.id))
    .sort((a, b) => a.id - b.id)

  return {
    connected: Boolean(state),
    productIdentifier: state?.info.productIdentifier ?? 'Unknown ATEM',
    model: state?.info.model === undefined ? 'unknown' : String(state.info.model),
    apiVersion: state?.info.apiVersion ?? 0,
    mixEffect: me,
    programInput: mixEffect?.programInput ?? null,
    previewInput: mixEffect?.previewInput ?? null,
    inputs,
  }
}

export function formatSummary(summary: AtemSummary): string {
  const lines = [
    `Connected: ${summary.connected ? 'yes' : 'no'}`,
    `Product: ${summary.productIdentifier}`,
    `Model enum: ${summary.model}`,
    `API version: ${summary.apiVersion}`,
    `M/E: ${summary.mixEffect}`,
    `Program: ${summary.programInput ?? 'unknown'}`,
    `Preview: ${summary.previewInput ?? 'unknown'}`,
    'Inputs:',
  ]

  if (summary.inputs.length === 0) {
    lines.push('  (none reported yet)')
  } else {
    for (const input of summary.inputs) {
      const label = input.longName || input.shortName || '(unnamed)'
      const short = input.shortName && input.shortName !== label ? ` [${input.shortName}]` : ''
      lines.push(`  ${input.id}: ${label}${short}`)
    }
  }

  return lines.join('\n')
}

export async function connectAtem(options: AtemCliOptions): Promise<Atem> {
  const atem = new Atem()
  atem.on('error', (message) => console.error(`[atem:error] ${message}`))

  await new Promise<void>((resolve, reject) => {
    let settled = false
    const timeout = setTimeout(() => {
      fail(new Error(`Timed out connecting to ATEM at ${options.ip}:${options.port}`))
    }, options.timeoutMs)

    const cleanup = () => {
      clearTimeout(timeout)
      atem.off('connected', onConnected)
      atem.off('disconnected', onDisconnected)
      atem.off('error', onError)
    }

    const fail = (error: Error) => {
      if (settled) {
        return
      }
      settled = true
      cleanup()
      void atem.destroy().catch(() => undefined)
      reject(error)
    }

    const onConnected = () => {
      if (settled) {
        return
      }
      settled = true
      cleanup()
      resolve()
    }

    const onDisconnected = () => {
      fail(new Error(`Disconnected while connecting to ATEM at ${options.ip}:${options.port}`))
    }

    const onError = (message: string) => {
      fail(new Error(message))
    }

    atem.once('connected', onConnected)
    atem.once('disconnected', onDisconnected)
    atem.once('error', onError)
    void atem.connect(options.ip, options.port).catch((error: unknown) => {
      fail(error instanceof Error ? error : new Error(String(error)))
    })
  })

  return atem
}

export async function disconnectQuietly(atem: Atem): Promise<void> {
  try {
    await atem.disconnect()
  } catch {
    // Fall through to destroy below.
  }
  await atem.destroy().catch(() => undefined)
}

export function formatProgramPreview(state: Readonly<AtemState> | undefined, me: number): string {
  const summary = stateToSummary(state, me)
  return `Program=${summary.programInput ?? 'unknown'} Preview=${summary.previewInput ?? 'unknown'}`
}
