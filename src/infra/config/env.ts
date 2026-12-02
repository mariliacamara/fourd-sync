import { z } from 'zod'

const encryptionKey = z
  .string()
  .refine((value) => Buffer.from(value, 'base64').length === 32, {
    message: 'ENCRYPTION_KEY must be 32 bytes encoded in base64'
  })

const timeZone = z.string().refine((value) => {
  try {
    new Intl.DateTimeFormat('pt-PT', { timeZone: value })
    return true
  } catch {
    return false
  }
}, { message: 'APP_TIMEZONE must be a valid IANA time zone' })

export const envSchema = z.object({
  NODE_ENV: z
    .enum(['development', 'test', 'production'])
    .default('development'),
  APP_ROLE: z.enum(['api', 'worker']).default('api'),
  PORT: z.coerce.number().int().positive().default(7000),
  DATABASE_URL: z.url({ protocol: /^postgres(ql)?$/ }),
  REDIS_URL: z.url({ protocol: /^rediss?$/ }),
  ENCRYPTION_KEY: encryptionKey,
  PANEL_URL: z.url({ protocol: /^https?$/ }),
  APP_TIMEZONE: timeZone.default('Europe/Lisbon'),
  LOG_LEVEL: z
    .enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent'])
    .default('info')
})

export type Env = z.infer<typeof envSchema>

export function parseEnv(source: Record<string, string | undefined>): Env {
  const result = envSchema.safeParse(source)

  if (!result.success) {
    // Só os nomes e as mensagens: nunca os valores, que podem ser segredos.
    const issues = result.error.issues
      .map((issue) => `${issue.path.join('.')}: ${issue.message}`)
      .join('; ')
    throw new Error(`Invalid environment: ${issues}`)
  }

  return result.data
}

export const env = parseEnv(process.env)
