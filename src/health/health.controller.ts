import { Controller, Get } from '@nestjs/common'
import {
  HealthCheck,
  HealthCheckService,
  HealthIndicatorService
} from '@nestjs/terminus'
import { SkipThrottle } from '@nestjs/throttler'
import { Redis } from 'ioredis'

import { PrismaService } from '#/infra/database/prisma.service'
import { InjectRedis } from '#/infra/queue/redis.provider'

@SkipThrottle()
@Controller({ path: '/health' })
export class HealthController {
  constructor(
    private readonly health: HealthCheckService,
    private readonly indicator: HealthIndicatorService,
    private readonly prisma: PrismaService,
    @InjectRedis() private readonly redis: Redis
  ) {}

  // O processo está de pé. Não toca em dependências externas, para o
  // Railway não reiniciar o serviço por causa de uma falha do banco.
  @Get('/live')
  @HealthCheck()
  live() {
    return this.health.check([])
  }

  // Pronto para receber tráfego: banco e Redis respondem.
  @Get('/ready')
  @HealthCheck()
  ready() {
    return this.health.check([
      // Ping próprio: o PrismaHealthIndicator do Terminus tenta primeiro um
      // comando do MongoDB, que não existe no cliente PostgreSQL.
      () => this.indicator
        .check('database')
        .attempt(() => this.prisma.$queryRaw`SELECT 1`)
        .withTimeout('2s'),
      () => this.indicator
        .check('redis')
        .attempt(() => this.redis.ping())
        .withTimeout('2s')
    ])
  }
}
