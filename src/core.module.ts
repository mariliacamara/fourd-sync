import { Module } from '@nestjs/common'

import { PrismaModule } from './infra/database/prisma.module'
import { LoggerModule } from './infra/logger/logger.module'
import { QueueModule } from './infra/queue/queue.module'

// O que a API e o worker partilham: logs, banco e filas.
@Module({
  imports: [LoggerModule, PrismaModule, QueueModule]
})
export class CoreModule {}
