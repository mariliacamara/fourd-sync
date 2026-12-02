import { afterEach, beforeEach, describe, expect, it, jest } from '@jest/globals'
import { Global, INestApplication, Module } from '@nestjs/common'
import { Test } from '@nestjs/testing'
import request from 'supertest'

import { HealthModule } from '#/health/health.module'
import { PrismaService } from '#/infra/database/prisma.service'
import { REDIS } from '#/infra/queue/redis.provider'

describe('Health', () => {
  let app: INestApplication
  const prisma = { $queryRaw: jest.fn<() => Promise<unknown>>() }
  const redis = { ping: jest.fn<() => Promise<string>>() }

  beforeEach(async () => {
    prisma.$queryRaw.mockResolvedValue([{ '?column?': 1 }])
    redis.ping.mockResolvedValue('PONG')

    // Substitui o PrismaModule e o RedisModule, que são globais.
    @Global()
    @Module({
      providers: [
        { provide: PrismaService, useValue: prisma },
        { provide: REDIS, useValue: redis }
      ],
      exports: [PrismaService, REDIS]
    })
    class FakeInfraModule {}

    const moduleRef = await Test.createTestingModule({
      imports: [FakeInfraModule, HealthModule]
    }).compile()

    app = moduleRef.createNestApplication({ logger: false })
    await app.init()
  })

  afterEach(async () => {
    await app.close()
  })

  it('GET /health/live does not touch the database or Redis', async () => {
    const response = await request(app.getHttpServer()).get('/health/live')

    expect(response.status).toBe(200)
    expect(prisma.$queryRaw).not.toHaveBeenCalled()
    expect(redis.ping).not.toHaveBeenCalled()
  })

  it('GET /health/ready is 200 when the database and Redis answer', async () => {
    const response = await request(app.getHttpServer()).get('/health/ready')

    expect(response.status).toBe(200)
    expect(response.body.details).toMatchObject({
      database: { status: 'up' },
      redis: { status: 'up' }
    })
  })

  it('GET /health/ready is 503 when Redis is down', async () => {
    redis.ping.mockRejectedValue(new Error('ECONNREFUSED'))

    const response = await request(app.getHttpServer()).get('/health/ready')

    expect(response.status).toBe(503)
    expect(response.body.details).toMatchObject({
      database: { status: 'up' },
      redis: { status: 'down' }
    })
  })

  it('GET /health/ready is 503 when the database is down', async () => {
    prisma.$queryRaw.mockRejectedValue(new Error('timeout'))

    const response = await request(app.getHttpServer()).get('/health/ready')

    expect(response.status).toBe(503)
    expect(response.body.details).toMatchObject({
      database: { status: 'down' }
    })
  })
})
