import { describe, expect, it } from '@jest/globals'

import { parseEnv } from '#/infra/config/env'

const valid = {
  DATABASE_URL: 'postgresql://user:pass@db:5432/fourd',
  REDIS_URL: 'redis://default:pass@redis:6379',
  ENCRYPTION_KEY: Buffer.alloc(32, 7).toString('base64'),
  PANEL_URL: 'https://painel.example.pt'
}

describe('parseEnv', () => {
  it('applies the defaults', () => {
    const env = parseEnv(valid)

    expect(env).toMatchObject({
      NODE_ENV: 'development',
      APP_ROLE: 'api',
      PORT: 7000,
      APP_TIMEZONE: 'Europe/Lisbon',
      LOG_LEVEL: 'info'
    })
  })

  it('accepts the worker role', () => {
    expect(parseEnv({ ...valid, APP_ROLE: 'worker' }).APP_ROLE).toBe('worker')
  })

  it('rejects an unknown role', () => {
    expect(() => parseEnv({ ...valid, APP_ROLE: 'cron' }))
      .toThrow('APP_ROLE')
  })

  it('rejects an encryption key that is not 32 bytes', () => {
    const short = Buffer.alloc(16, 7).toString('base64')

    expect(() => parseEnv({ ...valid, ENCRYPTION_KEY: short }))
      .toThrow('ENCRYPTION_KEY must be 32 bytes')
  })

  it('rejects a database url that is not postgres', () => {
    expect(() => parseEnv({ ...valid, DATABASE_URL: 'mysql://db/fourd' }))
      .toThrow('DATABASE_URL')
  })

  it('rejects an invalid time zone', () => {
    expect(() => parseEnv({ ...valid, APP_TIMEZONE: 'Lisboa' }))
      .toThrow('APP_TIMEZONE')
  })

  it('never puts the invalid value in the error message', () => {
    // Valor de teste, não é segredo. Com baixa entropia de propósito, para
    // não ser confundido com uma credencial pelos scanners.
    const value = 'invalid-database-value'

    expect(() => parseEnv({ ...valid, DATABASE_URL: value }))
      .toThrow(expect.objectContaining({
        message: expect.not.stringContaining(value)
      }))
  })
})
