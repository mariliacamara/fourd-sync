import {
  Inject,
  Injectable,
  OnApplicationShutdown,
  Provider
} from '@nestjs/common'
import { Redis } from 'ioredis'

import { env } from '#/infra/config/env'

export const REDIS = Symbol('REDIS')

export const InjectRedis = () => Inject(REDIS)

export function createRedis(url: string): Redis {
  return new Redis(url, {
    // Exigido pelo BullMQ para as conexões bloqueantes dos workers.
    maxRetriesPerRequest: null,
    // A rede privada do Railway usa IPv6; 0 aceita IPv4 e IPv6.
    family: 0
  })
}

export const redisProvider: Provider = {
  provide: REDIS,
  useFactory: () => createRedis(env.REDIS_URL)
}

@Injectable()
export class RedisShutdown implements OnApplicationShutdown {
  constructor(@InjectRedis() private readonly redis: Redis) {}

  async onApplicationShutdown(): Promise<void> {
    if (this.redis.status !== 'end') {
      await this.redis.quit()
    }
  }
}
