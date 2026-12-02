-- CreateEnum
CREATE TYPE "source_kind" AS ENUM ('own_inventory', 'supplier');

-- CreateEnum
CREATE TYPE "stock_mode" AS ENUM ('file', 'fixed');

-- CreateEnum
CREATE TYPE "import_channel" AS ENUM ('upload', 'email');

-- CreateEnum
CREATE TYPE "import_status" AS ENUM ('received', 'parsing', 'parsed', 'needs_review', 'applied', 'rejected', 'failed', 'undone');

-- CreateEnum
CREATE TYPE "import_row_outcome" AS ENUM ('created', 'price_changed', 'stock_changed', 'skipped', 'error');

-- CreateEnum
CREATE TYPE "woo_status" AS ENUM ('publish', 'draft', 'pending', 'private', 'trash');

-- CreateEnum
CREATE TYPE "product_type" AS ENUM ('simple', 'variable', 'variation');

-- CreateEnum
CREATE TYPE "product_field" AS ENUM ('price', 'stock', 'tax_rate', 'availability');

-- CreateEnum
CREATE TYPE "change_scope" AS ENUM ('site', 'source');

-- CreateEnum
CREATE TYPE "actor_origin" AS ENUM ('system', 'panel', 'mcp', 'webhook');

-- CreateEnum
CREATE TYPE "order_launch_status" AS ENUM ('launched', 'unmarked', 'voided');

-- CreateEnum
CREATE TYPE "user_role" AS ENUM ('admin', 'manager', 'counter', 'catalog', 'read_only');

-- CreateEnum
CREATE TYPE "notification_mode" AS ENUM ('immediate', 'daily_digest');

-- CreateTable
CREATE TABLE "stores" (
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "woo_base_url" TEXT NOT NULL,
    "woo_consumer_key_enc" TEXT,
    "woo_consumer_secret_enc" TEXT,
    "woo_webhook_secret_enc" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "stores_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "store_settings" (
    "store_id" UUID NOT NULL,
    "simulation_mode" BOOLEAN NOT NULL DEFAULT true,
    "reserve_units" INTEGER NOT NULL DEFAULT 1,
    "max_price_changed_ratio" DECIMAL(5,4) NOT NULL DEFAULT 0.2,
    "max_price_variation" DECIMAL(5,4) NOT NULL DEFAULT 0.3,
    "max_unread_ratio" DECIMAL(5,4) NOT NULL DEFAULT 0.02,
    "launch_alert_hours" INTEGER NOT NULL DEFAULT 24,
    "notification_mode" "notification_mode" NOT NULL DEFAULT 'immediate',
    "notification_emails" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "store_settings_pkey" PRIMARY KEY ("store_id")
);

-- CreateTable
CREATE TABLE "sources" (
    "id" UUID NOT NULL,
    "store_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "kind" "source_kind" NOT NULL,
    "priority" INTEGER NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "parser_key" TEXT NOT NULL,
    "allowed_senders" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "stock_mode" "stock_mode" NOT NULL DEFAULT 'file',
    "fixed_stock" INTEGER,
    "max_age_hours" INTEGER NOT NULL,
    "markup" DECIMAL(5,4),
    "lead_time_days" INTEGER,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "sources_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "products" (
    "id" UUID NOT NULL,
    "store_id" UUID NOT NULL,
    "sku" TEXT,
    "name" TEXT,
    "type" "product_type" NOT NULL DEFAULT 'simple',
    "parent_id" UUID,
    "woo_product_id" BIGINT,
    "woo_status" "woo_status",
    "woo_date_modified" TIMESTAMPTZ,
    "sell_online" BOOLEAN NOT NULL DEFAULT true,
    "manual_price" DECIMAL(10,2),
    "locked_fields" "product_field"[] DEFAULT ARRAY[]::"product_field"[],
    "preferred_source_id" UUID,
    "selected_source_id" UUID,
    "price" DECIMAL(10,2),
    "stock" INTEGER,
    "tax_rate" DECIMAL(5,2),
    "synced_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "products_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "source_offers" (
    "id" UUID NOT NULL,
    "store_id" UUID NOT NULL,
    "source_id" UUID NOT NULL,
    "product_id" UUID NOT NULL,
    "price" DECIMAL(10,2) NOT NULL,
    "stock" INTEGER NOT NULL,
    "stock_is_fixed" BOOLEAN NOT NULL DEFAULT false,
    "tax_rate" DECIMAL(5,2),
    "import_id" UUID NOT NULL,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "source_offers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "imports" (
    "id" UUID NOT NULL,
    "store_id" UUID NOT NULL,
    "source_id" UUID NOT NULL,
    "channel" "import_channel" NOT NULL,
    "file_name" TEXT NOT NULL,
    "sha256" CHAR(64) NOT NULL,
    "file_date" TIMESTAMPTZ,
    "uploaded_by_id" UUID,
    "sender_email" TEXT,
    "status" "import_status" NOT NULL DEFAULT 'received',
    "review_reason" TEXT,
    "error_message" TEXT,
    "total_rows" INTEGER NOT NULL DEFAULT 0,
    "processed_rows" INTEGER NOT NULL DEFAULT 0,
    "created_count" INTEGER NOT NULL DEFAULT 0,
    "price_changed_count" INTEGER NOT NULL DEFAULT 0,
    "stock_changed_count" INTEGER NOT NULL DEFAULT 0,
    "skipped_count" INTEGER NOT NULL DEFAULT 0,
    "error_count" INTEGER NOT NULL DEFAULT 0,
    "unchanged_count" INTEGER NOT NULL DEFAULT 0,
    "started_at" TIMESTAMPTZ,
    "finished_at" TIMESTAMPTZ,
    "applied_at" TIMESTAMPTZ,
    "reviewed_by_id" UUID,
    "undone_at" TIMESTAMPTZ,
    "undone_by_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "imports_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "import_rows" (
    "id" BIGSERIAL NOT NULL,
    "store_id" UUID NOT NULL,
    "import_id" UUID NOT NULL,
    "line_number" INTEGER NOT NULL,
    "sku" TEXT,
    "read_price" DECIMAL(10,2),
    "read_stock" INTEGER,
    "read_tax" DECIMAL(5,2),
    "outcome" "import_row_outcome" NOT NULL,
    "before" JSONB,
    "after" JSONB,
    "message" TEXT,
    "raw_line" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "import_rows_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "product_changes" (
    "id" BIGSERIAL NOT NULL,
    "store_id" UUID NOT NULL,
    "product_id" UUID NOT NULL,
    "scope" "change_scope" NOT NULL,
    "field" "product_field" NOT NULL,
    "source_id" UUID,
    "import_id" UUID,
    "old_value" DECIMAL(12,2),
    "new_value" DECIMAL(12,2),
    "source_value" DECIMAL(12,2),
    "applied_value" DECIMAL(12,2),
    "stock_is_fixed" BOOLEAN NOT NULL DEFAULT false,
    "origin" "actor_origin" NOT NULL DEFAULT 'system',
    "changed_by_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "product_changes_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "order_launches" (
    "id" UUID NOT NULL,
    "store_id" UUID NOT NULL,
    "woo_order_id" BIGINT NOT NULL,
    "woo_order_number" TEXT NOT NULL,
    "paid_at" TIMESTAMPTZ NOT NULL,
    "launched_by_id" UUID,
    "launched_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "document_ref" TEXT,
    "status" "order_launch_status" NOT NULL DEFAULT 'launched',
    "status_reason" TEXT,
    "status_changed_at" TIMESTAMPTZ,
    "currency" CHAR(3) NOT NULL DEFAULT 'EUR',
    "items_source_total" DECIMAL(10,2) NOT NULL,
    "promotions_total" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "coupons_total" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "coupon_codes" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "cart_discounts_total" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "shipping_total" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "total_paid" DECIMAL(10,2) NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "order_launches_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "order_launch_lines" (
    "id" UUID NOT NULL,
    "store_id" UUID NOT NULL,
    "order_launch_id" UUID NOT NULL,
    "product_id" UUID,
    "sku" TEXT,
    "quantity" INTEGER NOT NULL,
    "source_id" UUID,
    "source_price" DECIMAL(10,2),
    "site_price" DECIMAL(10,2) NOT NULL,
    "promotion_discount" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "coupon_discount" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "other_discount" DECIMAL(10,2) NOT NULL DEFAULT 0,
    "amount_paid" DECIMAL(10,2) NOT NULL,
    "allocated" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "order_launch_lines_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "users" (
    "id" UUID NOT NULL,
    "store_id" UUID,
    "email" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "role" "user_role" NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "last_login_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "audit_log" (
    "id" BIGSERIAL NOT NULL,
    "store_id" UUID,
    "user_id" UUID,
    "origin" "actor_origin" NOT NULL,
    "action" TEXT NOT NULL,
    "entity_type" TEXT NOT NULL,
    "entity_id" TEXT,
    "before" JSONB,
    "after" JSONB,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "audit_log_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "sources_store_id_priority_idx" ON "sources"("store_id", "priority");

-- CreateIndex
CREATE UNIQUE INDEX "sources_store_id_name_key" ON "sources"("store_id", "name");

-- CreateIndex
CREATE INDEX "products_parent_id_idx" ON "products"("parent_id");

-- CreateIndex
CREATE INDEX "products_preferred_source_id_idx" ON "products"("preferred_source_id");

-- CreateIndex
CREATE INDEX "products_selected_source_id_idx" ON "products"("selected_source_id");

-- CreateIndex
CREATE UNIQUE INDEX "products_store_id_sku_key" ON "products"("store_id", "sku");

-- CreateIndex
CREATE UNIQUE INDEX "products_store_id_woo_product_id_key" ON "products"("store_id", "woo_product_id");

-- CreateIndex
CREATE INDEX "source_offers_store_id_idx" ON "source_offers"("store_id");

-- CreateIndex
CREATE INDEX "source_offers_product_id_idx" ON "source_offers"("product_id");

-- CreateIndex
CREATE INDEX "source_offers_import_id_idx" ON "source_offers"("import_id");

-- CreateIndex
CREATE UNIQUE INDEX "source_offers_source_id_product_id_key" ON "source_offers"("source_id", "product_id");

-- CreateIndex
CREATE INDEX "imports_store_id_status_idx" ON "imports"("store_id", "status");

-- CreateIndex
CREATE INDEX "imports_store_id_created_at_idx" ON "imports"("store_id", "created_at");

-- CreateIndex
CREATE INDEX "imports_uploaded_by_id_idx" ON "imports"("uploaded_by_id");

-- CreateIndex
CREATE INDEX "imports_reviewed_by_id_idx" ON "imports"("reviewed_by_id");

-- CreateIndex
CREATE INDEX "imports_undone_by_id_idx" ON "imports"("undone_by_id");

-- CreateIndex
CREATE UNIQUE INDEX "imports_source_id_sha256_key" ON "imports"("source_id", "sha256");

-- CreateIndex
CREATE INDEX "import_rows_store_id_created_at_idx" ON "import_rows"("store_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "import_rows_import_id_line_number_key" ON "import_rows"("import_id", "line_number");

-- CreateIndex
CREATE INDEX "product_changes_product_id_field_created_at_idx" ON "product_changes"("product_id", "field", "created_at");

-- CreateIndex
CREATE INDEX "product_changes_store_id_field_created_at_idx" ON "product_changes"("store_id", "field", "created_at");

-- CreateIndex
CREATE INDEX "product_changes_source_id_idx" ON "product_changes"("source_id");

-- CreateIndex
CREATE INDEX "product_changes_import_id_idx" ON "product_changes"("import_id");

-- CreateIndex
CREATE INDEX "product_changes_changed_by_id_idx" ON "product_changes"("changed_by_id");

-- CreateIndex
CREATE INDEX "order_launches_store_id_launched_at_idx" ON "order_launches"("store_id", "launched_at");

-- CreateIndex
CREATE INDEX "order_launches_launched_by_id_idx" ON "order_launches"("launched_by_id");

-- CreateIndex
CREATE UNIQUE INDEX "order_launches_store_id_woo_order_id_key" ON "order_launches"("store_id", "woo_order_id");

-- CreateIndex
CREATE INDEX "order_launch_lines_order_launch_id_idx" ON "order_launch_lines"("order_launch_id");

-- CreateIndex
CREATE INDEX "order_launch_lines_store_id_idx" ON "order_launch_lines"("store_id");

-- CreateIndex
CREATE INDEX "order_launch_lines_product_id_idx" ON "order_launch_lines"("product_id");

-- CreateIndex
CREATE INDEX "order_launch_lines_source_id_idx" ON "order_launch_lines"("source_id");

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_store_id_idx" ON "users"("store_id");

-- CreateIndex
CREATE INDEX "audit_log_store_id_created_at_idx" ON "audit_log"("store_id", "created_at");

-- CreateIndex
CREATE INDEX "audit_log_entity_type_entity_id_idx" ON "audit_log"("entity_type", "entity_id");

-- CreateIndex
CREATE INDEX "audit_log_user_id_idx" ON "audit_log"("user_id");

-- AddForeignKey
ALTER TABLE "store_settings" ADD CONSTRAINT "store_settings_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "sources" ADD CONSTRAINT "sources_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "products" ADD CONSTRAINT "products_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "products" ADD CONSTRAINT "products_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "products"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "products" ADD CONSTRAINT "products_preferred_source_id_fkey" FOREIGN KEY ("preferred_source_id") REFERENCES "sources"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "products" ADD CONSTRAINT "products_selected_source_id_fkey" FOREIGN KEY ("selected_source_id") REFERENCES "sources"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_offers" ADD CONSTRAINT "source_offers_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_offers" ADD CONSTRAINT "source_offers_source_id_fkey" FOREIGN KEY ("source_id") REFERENCES "sources"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_offers" ADD CONSTRAINT "source_offers_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "products"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_offers" ADD CONSTRAINT "source_offers_import_id_fkey" FOREIGN KEY ("import_id") REFERENCES "imports"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "imports" ADD CONSTRAINT "imports_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "imports" ADD CONSTRAINT "imports_source_id_fkey" FOREIGN KEY ("source_id") REFERENCES "sources"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "imports" ADD CONSTRAINT "imports_uploaded_by_id_fkey" FOREIGN KEY ("uploaded_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "imports" ADD CONSTRAINT "imports_reviewed_by_id_fkey" FOREIGN KEY ("reviewed_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "imports" ADD CONSTRAINT "imports_undone_by_id_fkey" FOREIGN KEY ("undone_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "import_rows" ADD CONSTRAINT "import_rows_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "import_rows" ADD CONSTRAINT "import_rows_import_id_fkey" FOREIGN KEY ("import_id") REFERENCES "imports"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product_changes" ADD CONSTRAINT "product_changes_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product_changes" ADD CONSTRAINT "product_changes_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "products"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product_changes" ADD CONSTRAINT "product_changes_source_id_fkey" FOREIGN KEY ("source_id") REFERENCES "sources"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product_changes" ADD CONSTRAINT "product_changes_import_id_fkey" FOREIGN KEY ("import_id") REFERENCES "imports"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product_changes" ADD CONSTRAINT "product_changes_changed_by_id_fkey" FOREIGN KEY ("changed_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_launches" ADD CONSTRAINT "order_launches_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_launches" ADD CONSTRAINT "order_launches_launched_by_id_fkey" FOREIGN KEY ("launched_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_launch_lines" ADD CONSTRAINT "order_launch_lines_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_launch_lines" ADD CONSTRAINT "order_launch_lines_order_launch_id_fkey" FOREIGN KEY ("order_launch_id") REFERENCES "order_launches"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_launch_lines" ADD CONSTRAINT "order_launch_lines_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "products"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_launch_lines" ADD CONSTRAINT "order_launch_lines_source_id_fkey" FOREIGN KEY ("source_id") REFERENCES "sources"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "users" ADD CONSTRAINT "users_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "audit_log" ADD CONSTRAINT "audit_log_store_id_fkey" FOREIGN KEY ("store_id") REFERENCES "stores"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "audit_log" ADD CONSTRAINT "audit_log_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- ─── Restrições que o schema do Prisma não declara ─────────────────────────

-- Um só 4DCare (own_inventory) por loja.
CREATE UNIQUE INDEX "sources_one_own_inventory_per_store"
  ON "sources" ("store_id") WHERE "kind" = 'own_inventory';

-- Stock fixo exige o valor; stock do arquivo não o usa.
ALTER TABLE "sources" ADD CONSTRAINT "sources_fixed_stock_check" CHECK (
  ("stock_mode" = 'fixed' AND "fixed_stock" IS NOT NULL AND "fixed_stock" >= 0)
  OR ("stock_mode" = 'file' AND "fixed_stock" IS NULL)
);
ALTER TABLE "sources" ADD CONSTRAINT "sources_priority_check" CHECK ("priority" >= 0);
ALTER TABLE "sources" ADD CONSTRAINT "sources_max_age_hours_check" CHECK ("max_age_hours" > 0);

-- SKU: 7 dígitos, como no 4DCare e nos fornecedores.
ALTER TABLE "products" ADD CONSTRAINT "products_sku_format_check"
  CHECK ("sku" IS NULL OR "sku" ~ '^[0-9]{7}$');
-- Só o produto pai de um produto com variações pode não ter SKU.
ALTER TABLE "products" ADD CONSTRAINT "products_sku_required_check"
  CHECK ("sku" IS NOT NULL OR "type" = 'variable');
-- Variação tem pai; os outros tipos não.
ALTER TABLE "products" ADD CONSTRAINT "products_parent_check" CHECK (
  ("type" = 'variation' AND "parent_id" IS NOT NULL)
  OR ("type" <> 'variation' AND "parent_id" IS NULL)
);
ALTER TABLE "products" ADD CONSTRAINT "products_price_check"
  CHECK ("price" IS NULL OR "price" >= 0);
ALTER TABLE "products" ADD CONSTRAINT "products_manual_price_check"
  CHECK ("manual_price" IS NULL OR "manual_price" >= 0);

ALTER TABLE "source_offers" ADD CONSTRAINT "source_offers_price_check" CHECK ("price" >= 0);

ALTER TABLE "imports" ADD CONSTRAINT "imports_sha256_check" CHECK ("sha256" ~ '^[0-9a-f]{64}$');
ALTER TABLE "imports" ADD CONSTRAINT "imports_rows_check"
  CHECK ("processed_rows" >= 0 AND "processed_rows" <= "total_rows");
-- Desfeito exige quem e quando.
ALTER TABLE "imports" ADD CONSTRAINT "imports_undone_check"
  CHECK ("status" <> 'undone' OR "undone_at" IS NOT NULL);

ALTER TABLE "store_settings" ADD CONSTRAINT "store_settings_ratios_check" CHECK (
  "max_price_changed_ratio" BETWEEN 0 AND 1
  AND "max_price_variation" >= 0
  AND "max_unread_ratio" BETWEEN 0 AND 1
);
ALTER TABLE "store_settings" ADD CONSTRAINT "store_settings_reserve_check" CHECK ("reserve_units" >= 0);

ALTER TABLE "order_launch_lines" ADD CONSTRAINT "order_launch_lines_quantity_check" CHECK ("quantity" > 0);

-- E-mails sempre em minúsculas, para o UNIQUE não deixar passar duplicados.
ALTER TABLE "users" ADD CONSTRAINT "users_email_lowercase_check" CHECK ("email" = lower("email"));
-- Só o suporte (admin) pode não ter loja.
ALTER TABLE "users" ADD CONSTRAINT "users_store_check"
  CHECK ("store_id" IS NOT NULL OR "role" = 'admin');
