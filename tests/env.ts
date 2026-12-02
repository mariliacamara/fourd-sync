// Valores fixos para os testes: nada aqui é segredo real.
// DATABASE_URL e REDIS_URL podem vir do ambiente (testes de banco e CI).
process.env.NODE_ENV = 'test'
process.env.LOG_LEVEL = 'silent'
process.env.DATABASE_URL ??= 'postgresql://localhost:5432/fourd_sync_test'
process.env.REDIS_URL ??= 'redis://localhost:6379'
process.env.ENCRYPTION_KEY ??= Buffer.alloc(32, 1).toString('base64')
process.env.PANEL_URL ??= 'http://localhost:5173'
