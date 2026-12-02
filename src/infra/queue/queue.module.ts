import { BullModule } from '@nestjs/bullmq'
import { Global, Module } from '@nestjs/common'
import { Redis } from 'ioredis'

import { QUEUE_NAMES } from './queues'
import { REDIS } from './redis.provider'
import { RedisModule } from './redis.module'

@Global()
@Module({
  imports: [
    RedisModule,
    BullModule.forRootAsync({
      imports: [RedisModule],
      inject: [REDIS],
      useFactory: (connection: Redis) => ({
        connection,
        defaultJobOptions: {
          attempts: 5,
          backoff: { type: 'exponential', delay: 5_000 },
          // Guarda os concluídos por 7 dias e os falhados por 30.
          removeOnComplete: { age: 7 * 24 * 3600 },
          removeOnFail: { age: 30 * 24 * 3600 }
        }
      })
    }),
    BullModule.registerQueue(...QUEUE_NAMES.map((name) => ({ name })))
  ],
  exports: [BullModule, RedisModule]
})
export class QueueModule {}
