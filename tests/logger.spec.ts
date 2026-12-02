import { Writable } from 'node:stream'

import { describe, expect, it } from '@jest/globals'
import { pino } from 'pino'

import { redactPaths, requestPath } from '#/infra/logger/logger.module'

function capture() {
  const lines: string[] = []
  const stream = new Writable({
    write(chunk, _encoding, callback) {
      lines.push(chunk.toString())
      callback()
    }
  })
  const logger = pino(
    { redact: { paths: redactPaths, censor: '[redacted]' } },
    stream
  )
  return { logger, lines }
}

describe('logger redaction', () => {
  it('hides personal data at one and two levels deep', () => {
    const { logger, lines } = capture()

    logger.info({
      order: { id: 10491, email: 'cliente@example.pt', nif: '123456789' },
      payload: { order: { billing: { phone: '912345678' } } }
    }, 'order received')

    const output = lines.join('')
    expect(output).toContain('10491')
    expect(output).not.toContain('cliente@example.pt')
    expect(output).not.toContain('123456789')
    expect(output).not.toContain('912345678')
  })

  it('hides credentials in request headers', () => {
    const { logger, lines } = capture()

    logger.info({
      req: {
        headers: {
          'authorization': 'Bearer abc',
          'x-wc-webhook-signature': 'sig123'
        }
      }
    })

    const output = lines.join('')
    expect(output).not.toContain('Bearer abc')
    expect(output).not.toContain('sig123')
  })

  it('drops the query string from request urls', () => {
    expect(requestPath('/wc?consumer_secret=cs_123')).toBe('/wc')
    expect(requestPath(undefined)).toBeUndefined()
  })
})
