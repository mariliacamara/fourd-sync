# fourd-sync

Serviço de integração de stock, preços e encomendas entre o 4DCare (4DPharma), fornecedores e o WooCommerce da Farmácia Nova Porto.

## Stack

- NestJS 12 com SWC (ESM, alias `#/*` → `src/*`), a partir do [boilerplate-nestjs-swc](https://github.com/luas10c/boilerplate-nestjs-swc)
- PostgreSQL com Prisma 7 (adapter `pg`)
- Filas com BullMQ + Redis
- Logs estruturados com pino (`nestjs-pino`)
- Hospedagem no Railway

## Um código, dois serviços

A variável `APP_ROLE` decide o que o processo faz:

| `APP_ROLE` | O que faz | Migrations |
| --- | --- | --- |
| `api` | HTTP: painel, MCP, webhooks e health checks. Só coloca trabalho nas filas. | Aplica `prisma migrate deploy` antes de subir |
| `worker` | Processa as filas. Sem HTTP. | Nunca aplica |

Separar os dois evita que uma importação pesada deixe a API lenta, e cada um pode ser reiniciado ou escalado sozinho. Só a API aplica migrations, para nunca haver dois processos a migrar ao mesmo tempo.

Filas registradas: `imports`, `woo-sync`, `webhooks` e `maintenance` (em `src/infra/queue/queues.ts`).

## Variáveis de ambiente

Validadas com zod ao arrancar (`src/infra/config/env.ts`). Se faltar alguma, o processo não sobe e o erro mostra só os nomes, nunca os valores.

| Variável | Obrigatória | Padrão |
| --- | --- | --- |
| `APP_ROLE` | | `api` |
| `NODE_ENV` | | `development` |
| `PORT` | | `7000` |
| `DATABASE_URL` | sim | |
| `REDIS_URL` | sim | |
| `ENCRYPTION_KEY` | sim: 32 bytes em base64 (`openssl rand -base64 32`) | |
| `PANEL_URL` | sim: origem do painel, usada no CORS | |
| `APP_TIMEZONE` | | `Europe/Lisbon` |
| `LOG_LEVEL` | | `info` |

`APP_TIMEZONE` é o fuso dos agendamentos e das datas mostradas no painel. O banco guarda as datas em UTC.

## Desenvolvimento

```bash
cp .env.example .env   # preencher DATABASE_URL, REDIS_URL e ENCRYPTION_KEY
npm install
npm run prisma:generate
npm run dev            # API
npm run dev:worker     # worker
```

A documentação da API fica em `/docs` fora de produção.

Verificações (as mesmas da CI):

```bash
npm run lint
npm run typecheck
npm test
npm run build
```

Os testes de banco precisam de um PostgreSQL com as migrations aplicadas. Eles apagam os dados das tabelas, por isso use um banco só para testes:

```bash
DATABASE_URL=postgresql://localhost:5432/fourd_sync_test npx prisma migrate deploy
DATABASE_URL=postgresql://localhost:5432/fourd_sync_test npm run test:db
```

## Modelo de dados

O schema fica em `prisma/schema.prisma`. Nomes de tabelas e colunas são sempre em inglês, e toda tabela de negócio tem `store_id`. As restrições que o Prisma não declara (um só 4DCare por loja, formato do SKU, stock fixo, e-mails em minúsculas…) estão no fim do SQL da migration inicial.

Para mudar o schema:

```bash
npx prisma migrate dev --name descricao_curta
```

## Health checks

- `GET /health/live`: o processo está de pé. Não consulta o banco nem o Redis.
- `GET /health/ready`: o banco e o Redis respondem. Use este no healthcheck do Railway.

## Railway

Dois serviços no mesmo projeto, ligados a este repositório e ao mesmo Dockerfile:

- **fourd-sync-api:** `APP_ROLE=api`, healthcheck em `/health/ready`
- **fourd-sync-worker:** `APP_ROLE=worker`, sem healthcheck HTTP

Os dois usam as mesmas `DATABASE_URL`, `REDIS_URL` e `ENCRYPTION_KEY`.

## Logs e dados pessoais

Os logs nunca mostram:

- cabeçalhos com credenciais (`authorization`, `cookie`, assinatura dos webhooks do Woo);
- a query string das URLs;
- campos com dados pessoais (`email`, `phone`, `nif`, `billing`, `shipping`…).

A lista fica em `src/infra/logger/logger.module.ts`.
