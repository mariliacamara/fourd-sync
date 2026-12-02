import { Global, Module } from '@nestjs/common'

import { REDIS, RedisShutdown, redisProvider } from './redis.provider'

// Uma única conexão de comandos, partilhada pelas filas e pelo health check.
// O BullMQ cria por conta própria as conexões bloqueantes dos workers.
@Global()
@Module({
  providers: [redisProvider, RedisShutdown],
  exports: [REDIS]
})
export class RedisModule {}
