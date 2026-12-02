import { StandardSchemaValidationPipe } from '@nestjs/common'
import { NestFactory } from '@nestjs/core'
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger'
import { apiReference } from '@scalar/nestjs-api-reference'
import { Logger } from 'nestjs-pino'

import { ApiModule } from './api.module'
import { env } from './infra/config/env'
import { WorkerModule } from './worker.module'

async function startApi(): Promise<void> {
  const app = await NestFactory.create(ApiModule, {
    bufferLogs: true,
    cors: {
      origin: env.PANEL_URL,
      methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE'],
      credentials: true
    }
  })

  app.useLogger(app.get(Logger))
  app.enableShutdownHooks()
  app.useGlobalPipes(new StandardSchemaValidationPipe())

  if (env.NODE_ENV !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('fourd-sync')
      .setDescription('Integração 4DCare, fornecedores e WooCommerce')
      .setVersion('0.0.1')
      .setOpenAPIVersion('3.1.1')
      .build()

    const document = SwaggerModule.createDocument(app, config)
    app.use('/docs', apiReference({ content: document }))
  }

  await app.listen(env.PORT, '0.0.0.0')
}

async function startWorker(): Promise<void> {
  const app = await NestFactory.createApplicationContext(WorkerModule, {
    bufferLogs: true
  })

  app.useLogger(app.get(Logger))
  app.enableShutdownHooks()
  await app.init()
}

if (env.APP_ROLE === 'worker') {
  await startWorker()
} else {
  await startApi()
}
