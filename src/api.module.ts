import { Module } from '@nestjs/common'
import { APP_GUARD } from '@nestjs/core'
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler'

import { CoreModule } from './core.module'
import { HealthModule } from './health/health.module'

// Processo HTTP (APP_ROLE=api): painel, MCP e webhooks. Não processa filas,
// só as alimenta.
@Module({
  imports: [
    CoreModule,
    ThrottlerModule.forRoot([
      { name: 'short', ttl: 1_000, limit: 10 },
      { name: 'long', ttl: 60_000, limit: 300 }
    ]),
    HealthModule
  ],
  providers: [{ provide: APP_GUARD, useClass: ThrottlerGuard }]
})
export class ApiModule {}
