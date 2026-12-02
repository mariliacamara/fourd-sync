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

  it('never puts secret values in the error message', () => {
    const secret = 'postgresql-but-not-a-url-s3cr3t'

    expect(() => parseEnv({ ...valid, DATABASE_URL: secret }))
      .toThrow(expect.objectContaining({
        message: expect.not.stringContaining(secret)
      }))
  })
})
