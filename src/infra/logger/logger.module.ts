import { randomUUID } from 'node:crypto'
import type { IncomingMessage } from 'node:http'

import { Module } from '@nestjs/common'
import { LoggerModule as PinoLoggerModule } from 'nestjs-pino'

import { env } from '#/infra/config/env'

// Cabeçalhos com credenciais e campos com dados pessoais (RGPD) nunca
// chegam aos logs. O pino só aceita um nível de curinga por caminho, por
// isso os campos pessoais aparecem em dois níveis.
const personalFields = [
  'email',
  'phone',
  'nif',
  'vat',
  'first_name',
  'last_name',
  'address_1',
  'address_2',
  'postcode',
  'billing',
  'shipping',
  'customer'
]

export const redactPaths = [
  'req.headers.authorization',
  'req.headers.cookie',
  'req.headers["x-api-key"]',
  'req.headers["x-wc-webhook-signature"]',
  'res.headers["set-cookie"]',
  ...personalFields.flatMap((field) => [`*.${field}`, `*.*.${field}`])
]

// Só o caminho: a query string pode trazer chaves (ex.: consumer_secret).
export function requestPath(url: string | undefined): string | undefined {
  return url?.split('?')[0]
}

@Module({
  imports: [
    PinoLoggerModule.forRoot({
      pinoHttp: {
        level: env.LOG_LEVEL,
        redact: { paths: redactPaths, censor: '[redacted]' },
        genReqId: (req: IncomingMessage) => {
          const header = req.headers['x-request-id']
          return typeof header === 'string' ? header : randomUUID()
        },
        serializers: {
          req: (req: { id: string, method: string, url?: string }) => ({
            id: req.id,
            method: req.method,
            url: requestPath(req.url)
          })
        },
        autoLogging: {
          ignore: (req: IncomingMessage) =>
            requestPath(req.url)?.startsWith('/health') ?? false
        },
        transport: env.NODE_ENV === 'development'
          ? { target: 'pino-pretty', options: { singleLine: true } }
          : undefined
      }
    })
  ]
})
export class LoggerModule {}
