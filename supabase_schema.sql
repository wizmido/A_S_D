-- ============================================================
-- نظام إدارة المخازن (WMS) - Supabase SQL Schema
-- Warehouse Management System - Full Database Setup
-- ============================================================

-- Enable UUID extension (required by Supabase Auth)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- 1. WAREHOUSES TABLE (جدول المستودعات)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.warehouses (
    id          SERIAL PRIMARY KEY,
    name        TEXT        NOT NULL,
    location    TEXT        NOT NULL DEFAULT '',
    capacity    INTEGER     NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.warehouses ENABLE ROW LEVEL SECURITY;

-- Policy: Authenticated users can read all warehouses
CREATE POLICY "Allow authenticated read warehouses"
    ON public.warehouses FOR SELECT
    TO authenticated
    USING (true);

-- Policy: Authenticated users can insert warehouses
CREATE POLICY "Allow authenticated insert warehouses"
    ON public.warehouses FOR INSERT
    TO authenticated
    WITH CHECK (true);

-- Policy: Authenticated users can delete warehouses
CREATE POLICY "Allow authenticated delete warehouses"
    ON public.warehouses FOR DELETE
    TO authenticated
    USING (true);

-- Policy: Authenticated users can update warehouses
CREATE POLICY "Allow authenticated update warehouses"
    ON public.warehouses FOR UPDATE
    TO authenticated
    USING (true);


-- ============================================================
-- 2. PRODUCTS TABLE (جدول المنتجات)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.products (
    id                  SERIAL PRIMARY KEY,
    name                TEXT            NOT NULL,
    brand               TEXT            NOT NULL DEFAULT '',
    current_quantity    INTEGER         NOT NULL DEFAULT 0,
    deducted_quantity   INTEGER         NOT NULL DEFAULT 0,
    price               DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    warehouse_id        INTEGER         REFERENCES public.warehouses(id) ON DELETE SET NULL,
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Allow authenticated read products"
    ON public.products FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow authenticated insert products"
    ON public.products FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated update products"
    ON public.products FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Allow authenticated delete products"
    ON public.products FOR DELETE TO authenticated USING (true);


-- ============================================================
-- 3. DEDUCTIONS TABLE (جدول سجلات الخصم)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.deductions (
    id              SERIAL PRIMARY KEY,
    product_name    TEXT        NOT NULL,
    quantity        INTEGER     NOT NULL DEFAULT 0,
    date            TEXT        NOT NULL DEFAULT '',
    reason          TEXT        NOT NULL DEFAULT '',
    warehouse_name  TEXT        NOT NULL DEFAULT '',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.deductions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow authenticated read deductions"
    ON public.deductions FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow authenticated insert deductions"
    ON public.deductions FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated delete deductions"
    ON public.deductions FOR DELETE TO authenticated USING (true);


-- ============================================================
-- 4. DEPOSITS TABLE (جدول سجلات الإيداع)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.deposits (
    id              SERIAL PRIMARY KEY,
    product_name    TEXT        NOT NULL,
    quantity        INTEGER     NOT NULL DEFAULT 0,
    date            TEXT        NOT NULL DEFAULT '',
    source          TEXT        NOT NULL DEFAULT '',
    warehouse_name  TEXT        NOT NULL DEFAULT '',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.deposits ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow authenticated read deposits"
    ON public.deposits FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow authenticated insert deposits"
    ON public.deposits FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated delete deposits"
    ON public.deposits FOR DELETE TO authenticated USING (true);


-- ============================================================
-- 5. PRODUCT TRANSACTIONS TABLE (جدول تاريخ عمليات المنتج)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.product_transactions (
    id              SERIAL PRIMARY KEY,
    product_id      INTEGER     NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    type            TEXT        NOT NULL CHECK (type IN ('DEPOSIT', 'DEDUCTION')),
    quantity        INTEGER     NOT NULL DEFAULT 0,
    date            TEXT        NOT NULL DEFAULT '',
    warehouse_name  TEXT        NOT NULL DEFAULT '',
    note            TEXT        NOT NULL DEFAULT '',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.product_transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow authenticated read transactions"
    ON public.product_transactions FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow authenticated insert transactions"
    ON public.product_transactions FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated delete transactions"
    ON public.product_transactions FOR DELETE TO authenticated USING (true);


-- ============================================================
-- 6. USERS ACCOUNTS TABLE (جدول حسابات المستخدمين)
-- يخزن بيانات الموظفين الإضافيين الذين أنشأهم المسؤول
-- ============================================================
CREATE TABLE IF NOT EXISTS public.users_accounts (
    id              SERIAL PRIMARY KEY,
    name            TEXT        NOT NULL,
    email           TEXT        NOT NULL UNIQUE,
    phone           TEXT        NOT NULL DEFAULT '',
    password        TEXT        NOT NULL DEFAULT '',
    status          TEXT        NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended')),
    suspended_until TEXT,
    date_added      TEXT        NOT NULL DEFAULT '',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.users_accounts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow authenticated read users_accounts"
    ON public.users_accounts FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow authenticated insert users_accounts"
    ON public.users_accounts FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated update users_accounts"
    ON public.users_accounts FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Allow authenticated delete users_accounts"
    ON public.users_accounts FOR DELETE TO authenticated USING (true);


-- ============================================================
-- 7. HELPFUL FUNCTION: check_email_exists (للتحقق من وجود البريد)
-- ============================================================
CREATE OR REPLACE FUNCTION public.check_email_exists(email_to_check TEXT)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM auth.users WHERE email = email_to_check
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ============================================================
-- 8. OPTIONAL INDEXES (فهارس لتسريع الاستعلامات)
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_products_warehouse_id
    ON public.products(warehouse_id);

CREATE INDEX IF NOT EXISTS idx_product_transactions_product_id
    ON public.product_transactions(product_id);

CREATE INDEX IF NOT EXISTS idx_deductions_date
    ON public.deductions(date);

CREATE INDEX IF NOT EXISTS idx_deposits_date
    ON public.deposits(date);


-- ============================================================
-- 9. GRANT USAGE ON SEQUENCES (for service role)
-- ============================================================
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;

-- ============================================================
-- END OF SCHEMA
-- تم إنشاء قاعدة البيانات بنجاح
-- الجداول: warehouses, products, deductions, deposits,
--          product_transactions, users_accounts
-- ============================================================
