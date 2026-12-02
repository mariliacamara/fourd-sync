import { afterAll, beforeEach, describe, expect, it } from '@jest/globals'

import { PrismaService } from '#/infra/database/prisma.service'

const prisma = new PrismaService()

const SHA_A = 'a'.repeat(64)

async function seedStore(name = 'Farmácia Nova Porto') {
  return prisma.store.create({
    data: { name, wooBaseUrl: 'https://loja.example.pt' }
  })
}

async function seedSource(storeId: string, name = 'Fornecedor A') {
  return prisma.source.create({
    data: {
      storeId,
      name,
      kind: 'supplier',
      priority: 1,
      parserKey: 'supplier_a_pdf',
      maxAgeHours: 48
    }
  })
}

async function seedImport(storeId: string, sourceId: string, sha256 = SHA_A) {
  return prisma.import.create({
    data: {
      storeId,
      sourceId,
      channel: 'upload',
      fileName: 'tabela.pdf',
      sha256
    }
  })
}

describe('database schema', () => {
  beforeEach(async () => {
    const tables = await prisma.$queryRaw<{ tablename: string }[]>`
      SELECT tablename FROM pg_tables
      WHERE schemaname = 'public' AND tablename <> '_prisma_migrations'`
    const list = tables.map(({ tablename }) => `"${tablename}"`).join(', ')
    await prisma.$executeRawUnsafe(`TRUNCATE ${list} RESTART IDENTITY CASCADE`)
  })

  afterAll(async () => {
    await prisma.$disconnect()
  })

  describe('products', () => {
    it('allows the same SKU in two stores but not twice in one', async () => {
      const a = await seedStore('Loja A')
      const b = await seedStore('Loja B')

      await prisma.product.create({ data: { storeId: a.id, sku: '6047720' } })
      await prisma.product.create({ data: { storeId: b.id, sku: '6047720' } })

      await expect(
        prisma.product.create({ data: { storeId: a.id, sku: '6047720' } })
      ).rejects.toMatchObject({ code: 'P2002' })
    })

    it('rejects a SKU that is not 7 digits', async () => {
      const store = await seedStore()

      await expect(
        prisma.product.create({ data: { storeId: store.id, sku: '60477' } })
      ).rejects.toThrow('products_sku_format_check')
    })

    it('only lets a variable parent product go without a SKU', async () => {
      const store = await seedStore()

      await expect(
        prisma.product.create({ data: { storeId: store.id } })
      ).rejects.toThrow('products_sku_required_check')

      await expect(
        prisma.product.create({ data: { storeId: store.id, type: 'variable' } })
      ).resolves.toMatchObject({ sku: null })
    })

    it('requires a parent for a variation', async () => {
      const store = await seedStore()

      await expect(prisma.product.create({
        data: { storeId: store.id, sku: '1234567', type: 'variation' }
      })).rejects.toThrow('products_parent_check')

      const parent = await prisma.product.create({
        data: { storeId: store.id, type: 'variable' }
      })
      const variation = await prisma.product.create({
        data: {
          storeId: store.id,
          sku: '1234567',
          type: 'variation',
          parentId: parent.id
        }
      })

      expect(variation.parentId).toBe(parent.id)
    })
  })

  describe('sources and offers', () => {
    it('keeps one offer per product and source', async () => {
      const store = await seedStore()
      const source = await seedSource(store.id)
      const product = await prisma.product.create({
        data: { storeId: store.id, sku: '6047720' }
      })
      const imp = await seedImport(store.id, source.id)
      const offer = {
        storeId: store.id,
        sourceId: source.id,
        productId: product.id,
        importId: imp.id,
        price: '12.99',
        stock: 4
      }

      await prisma.sourceOffer.create({ data: offer })

      await expect(prisma.sourceOffer.create({ data: offer }))
        .rejects.toMatchObject({ code: 'P2002' })
    })

    it('allows only one own inventory (4DCare) per store', async () => {
      const store = await seedStore()
      const own = {
        storeId: store.id,
        kind: 'own_inventory' as const,
        priority: 0,
        parserKey: 'fourdcare_inventory_pdf',
        maxAgeHours: 24
      }

      await prisma.source.create({ data: { ...own, name: '4DCare' } })

      await expect(
        prisma.source.create({ data: { ...own, name: '4DCare (2)' } })
      ).rejects.toThrow('sources_one_own_inventory_per_store')
    })

    it('requires the value when the stock is fixed', async () => {
      const store = await seedStore()
      const data = {
        storeId: store.id,
        name: 'Fornecedor B',
        kind: 'supplier' as const,
        priority: 2,
        parserKey: 'supplier_b_pdf',
        maxAgeHours: 48,
        stockMode: 'fixed' as const
      }

      await expect(prisma.source.create({ data }))
        .rejects.toThrow('sources_fixed_stock_check')

      await expect(prisma.source.create({ data: { ...data, fixedStock: 50 } }))
        .resolves.toMatchObject({ fixedStock: 50 })
    })
  })

  describe('imports', () => {
    it('ignores the same file twice for the same source', async () => {
      const store = await seedStore()
      const source = await seedSource(store.id)

      await seedImport(store.id, source.id)

      await expect(seedImport(store.id, source.id))
        .rejects.toMatchObject({ code: 'P2002' })
    })

    it('rejects a status outside the list', async () => {
      const store = await seedStore()
      const source = await seedSource(store.id)
      const imp = await seedImport(store.id, source.id)

      await expect(prisma.$executeRaw`
        UPDATE imports SET status = 'done' WHERE id = ${imp.id}::uuid`)
        .rejects.toThrow('import_status')
    })

    it('requires the date when an import is undone', async () => {
      const store = await seedStore()
      const source = await seedSource(store.id)
      const imp = await seedImport(store.id, source.id)

      await expect(prisma.import.update({
        where: { id: imp.id },
        data: { status: 'undone' }
      })).rejects.toThrow('imports_undone_check')
    })

    it('deletes the rows together with the import', async () => {
      const store = await seedStore()
      const source = await seedSource(store.id)
      const imp = await seedImport(store.id, source.id)

      await prisma.importRow.create({
        data: {
          storeId: store.id,
          importId: imp.id,
          lineNumber: 12,
          outcome: 'error',
          rawLine: 'linha ilegível'
        }
      })
      await prisma.import.delete({ where: { id: imp.id } })

      expect(await prisma.importRow.count()).toBe(0)
    })
  })

  describe('users', () => {
    it('stores e-mails only in lowercase', async () => {
      const store = await seedStore()

      await expect(prisma.user.create({
        data: {
          storeId: store.id,
          email: 'Balcao@Example.pt',
          name: 'Balcão',
          role: 'counter'
        }
      })).rejects.toThrow('users_email_lowercase_check')
    })

    it('lets only the support (admin) exist without a store', async () => {
      await expect(prisma.user.create({
        data: { email: 'gestor@example.pt', name: 'Gestor', role: 'manager' }
      })).rejects.toThrow('users_store_check')

      await expect(prisma.user.create({
        data: { email: 'suporte@example.pt', name: 'Suporte', role: 'admin' }
      })).resolves.toMatchObject({ storeId: null })
    })
  })

  describe('store settings', () => {
    it('starts in simulation mode with the default limits', async () => {
      const store = await seedStore()
      const settings = await prisma.storeSettings.create({
        data: { storeId: store.id }
      })

      expect(settings.simulationMode).toBe(true)
      expect(settings.reserveUnits).toBe(1)
      expect(settings.maxPriceChangedRatio.toString()).toBe('0.2')
      expect(settings.maxPriceVariation.toString()).toBe('0.3')
      expect(settings.maxUnreadRatio.toString()).toBe('0.02')
    })
  })
})
