#!/usr/bin/env node

import { connectAtem, disconnectQuietly, formatProgramPreview, formatSummary, stateToSummary } from './atemClient.js'
import { defaultOptions, parseIp, parsePositiveInt, type AtemCliOptions } from './config.js'

interface ParsedArgs {
  command: string
  args: string[]
  options: AtemCliOptions
}

const COMMANDS = new Set(['status', 'watch', 'preview', 'program', 'cut', 'auto', 'help'])

function usage(): string {
  return [
    'Usage:',
    '  npm run atem -- status [--ip 192.0.2.12] [--me 0]',
    '  npm run atem -- watch [--ip 192.0.2.12] [--me 0]',
    '  npm run atem -- preview <source> [--ip 192.0.2.12] [--me 0]',
    '  npm run atem -- program <source> [--ip 192.0.2.12] [--me 0]',
    '  npm run atem -- cut [--ip 192.0.2.12] [--me 0]',
    '  npm run atem -- auto [--ip 192.0.2.12] [--me 0]',
    '',
    'Environment defaults:',
    '  ATEM_IP=192.0.2.12 ATEM_PORT=9910 ATEM_ME=0 ATEM_TIMEOUT_MS=8000',
  ].join('\n')
}

function parseArgs(argv: string[]): ParsedArgs {
  const options = defaultOptions()
  const positionals: string[] = []

  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index]
    const readValue = (name: string): string => {
      const value = argv[index + 1]
      if (!value || value.startsWith('--')) {
        throw new Error(`Missing value for ${name}`)
      }
      index += 1
      return value
    }

    if (arg === '--ip') {
      options.ip = parseIp(readValue('--ip'))
    } else if (arg === '--port') {
      options.port = parsePositiveInt(readValue('--port'), '--port')
    } else if (arg === '--me') {
      options.me = parsePositiveInt(readValue('--me'), '--me')
    } else if (arg === '--timeout-ms') {
      options.timeoutMs = parsePositiveInt(readValue('--timeout-ms'), '--timeout-ms')
    } else if (arg === '--help' || arg === '-h') {
      positionals.push('help')
    } else if (arg.startsWith('--')) {
      throw new Error(`Unknown option: ${arg}`)
    } else {
      positionals.push(arg)
    }
  }

  const command = positionals[0] ?? 'help'
  if (!COMMANDS.has(command)) {
    throw new Error(`Unknown command: ${command}`)
  }

  return {
    command,
    args: positionals.slice(1),
    options,
  }
}

async function run(): Promise<void> {
  const parsed = parseArgs(process.argv.slice(2))
  const { command, args, options } = parsed

  if (command === 'help') {
    console.log(usage())
    return
  }

  if (!options.ip) {
    throw new Error('Specify the target switcher with --ip or ATEM_IP')
  }

  const sourceArg = args[0]
  const source =
    command === 'preview' || command === 'program' ? parsePositiveInt(sourceArg ?? '', '<source>') : undefined

  const atem = await connectAtem(options)
  let shouldDisconnect = true

  try {
    if (command === 'status') {
      console.log(formatSummary(stateToSummary(atem.state, options.me)))
      return
    }

    if (command === 'watch') {
      shouldDisconnect = false
      console.log(`Watching ATEM ${options.ip}:${options.port} M/E ${options.me}`)
      console.log(formatProgramPreview(atem.state, options.me))

      atem.on('stateChanged', (state, paths) => {
        if (
          paths.some(
            (path) =>
              path === `video.mixEffects.${options.me}.programInput` ||
              path === `video.mixEffects.${options.me}.previewInput` ||
              path.startsWith('inputs.'),
          )
        ) {
          console.log(`${new Date().toISOString()} ${formatProgramPreview(state, options.me)}`)
        }
      })

      await new Promise<void>((resolve) => {
        const stop = async () => {
          process.off('SIGINT', stop)
          process.off('SIGTERM', stop)
          await disconnectQuietly(atem)
          resolve()
        }
        process.once('SIGINT', stop)
        process.once('SIGTERM', stop)
      })
      return
    }

    if (command === 'preview') {
      await atem.changePreviewInput(source!, options.me)
      console.log(`Preview set to ${source} on M/E ${options.me}`)
      return
    }

    if (command === 'program') {
      await atem.changeProgramInput(source!, options.me)
      console.log(`Program set to ${source} on M/E ${options.me}`)
      return
    }

    if (command === 'cut') {
      await atem.cut(options.me)
      console.log(`Cut executed on M/E ${options.me}`)
      return
    }

    if (command === 'auto') {
      await atem.autoTransition(options.me)
      console.log(`Auto transition executed on M/E ${options.me}`)
    }
  } finally {
    if (shouldDisconnect) {
      await disconnectQuietly(atem)
    }
  }
}

run().catch((error: unknown) => {
  console.error(error instanceof Error ? error.message : String(error))
  console.error('')
  console.error(usage())
  process.exitCode = 1
})
