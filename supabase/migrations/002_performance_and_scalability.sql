-- White-Label Store Platform — Database Scalability & Performance Enhancement
-- Migration: 002_performance_and_scalability.sql

-- ============================================================================
-- 1. Performance Indexes (Foreign Keys & Composite Multi-Tenant Access Paths)
-- ============================================================================

-- Foreign key indexes (Prevents full-table scans during relational joins and cascade operations)
CREATE INDEX IF NOT EXISTS idx_stores_owner_id ON stores(owner_id);
CREATE INDEX IF NOT EXISTS idx_categories_store_id ON categories(store_id);
CREATE INDEX IF NOT EXISTS idx_products_store_id ON products(store_id);
CREATE INDEX IF NOT EXISTS idx_products_category_id ON products(category_id);
CREATE INDEX IF NOT EXISTS idx_orders_store_id ON orders(store_id);
CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON order_items(product_id);

-- Composite query paths for high-throughput tenant catalog browsing
CREATE INDEX IF NOT EXISTS idx_products_catalog ON products(store_id, is_available, category_id);
CREATE INDEX IF NOT EXISTS idx_orders_feed ON orders(store_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(store_id, status, created_at DESC);

-- ============================================================================
-- 2. Schema Enhancements (White-Label Dynamic Branding & Inventory Auditing)
-- ============================================================================

-- Dynamic banking information on stores
ALTER TABLE stores ADD COLUMN IF NOT EXISTS bank_name TEXT DEFAULT 'Vietcombank (CN Bến Thành)';
ALTER TABLE stores ADD COLUMN IF NOT EXISTS bank_account_number TEXT DEFAULT '0071 000 888 999';
ALTER TABLE stores ADD COLUMN IF NOT EXISTS bank_account_name TEXT DEFAULT 'SWEET STORE CO LTD';

-- Soft-delete auditing & inventory stock management on products
ALTER TABLE products ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE products ADD COLUMN IF NOT EXISTS stock_quantity INT DEFAULT 100 CHECK (stock_quantity >= 0);

-- Partial index for active products (excludes soft-deleted items)
CREATE INDEX IF NOT EXISTS idx_products_active ON products(store_id, is_available) WHERE deleted_at IS NULL;

-- Human-readable order reference code sequence (e.g. ORD-001001)
CREATE SEQUENCE IF NOT EXISTS order_code_seq START WITH 1001;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS order_code TEXT;
ALTER TABLE orders ALTER COLUMN order_code SET DEFAULT 'ORD-' || LPAD(nextval('order_code_seq')::text, 6, '0');

-- Ensure orders table has full replica identity for realtime payload completeness
ALTER TABLE orders REPLICA IDENTITY FULL;

-- ============================================================================
-- 3. Optimized Row-Level Security (RLS) with InitPlan Subquery Caching
-- ============================================================================

-- Replace bare auth.uid() calls with (SELECT auth.uid()) to enable InitPlan scalar caching
DROP POLICY IF EXISTS merchant_manage_stores ON stores;
DROP POLICY IF EXISTS merchant_manage_categories ON categories;
DROP POLICY IF EXISTS merchant_manage_products ON products;
DROP POLICY IF EXISTS merchant_read_update_orders ON orders;
DROP POLICY IF EXISTS merchant_update_orders ON orders;
DROP POLICY IF EXISTS merchant_read_orders ON orders;
DROP POLICY IF EXISTS merchant_read_order_items ON order_items;

CREATE POLICY merchant_manage_stores ON stores
    FOR ALL USING (owner_id = (SELECT auth.uid()))
    WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY merchant_manage_categories ON categories
    FOR ALL USING (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())))
    WITH CHECK (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())));

CREATE POLICY merchant_manage_products ON products
    FOR ALL USING (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())))
    WITH CHECK (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())));

CREATE POLICY merchant_read_orders ON orders
    FOR SELECT USING (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())));

CREATE POLICY merchant_update_orders ON orders
    FOR UPDATE USING (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())))
    WITH CHECK (store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid())));

CREATE POLICY merchant_read_order_items ON order_items
    FOR SELECT USING (
        order_id IN (
            SELECT id FROM orders
            WHERE store_id IN (SELECT id FROM stores WHERE owner_id = (SELECT auth.uid()))
        )
    );

-- ============================================================================
-- 4. Atomic Order Placement RPC Function (Eliminates Partial Order Race Condition)
-- ============================================================================

CREATE OR REPLACE FUNCTION create_order_with_items(
    p_store_id UUID,
    p_customer_name TEXT,
    p_customer_phone TEXT,
    p_customer_email TEXT,
    p_delivery_address TEXT,
    p_total_amount NUMERIC(12, 2),
    p_payment_method TEXT,
    p_items JSONB
)
RETURNS JSONB AS $$
DECLARE
    v_order_id UUID;
    v_order_code TEXT;
    v_item JSONB;
BEGIN
    -- 1. Insert order header atomically
    INSERT INTO orders (
        store_id, customer_name, customer_phone, customer_email,
        delivery_address, total_amount, payment_method, status
    ) VALUES (
        p_store_id, p_customer_name, p_customer_phone, p_customer_email,
        p_delivery_address, p_total_amount, p_payment_method, 'pending'
    ) RETURNING id, order_code INTO v_order_id, v_order_code;

    -- 2. Insert order items atomically
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        INSERT INTO order_items (
            order_id, product_name, product_price, quantity
        ) VALUES (
            v_order_id,
            v_item->>'product_name',
            (v_item->>'product_price')::numeric,
            (v_item->>'quantity')::int
        );
    END LOOP;

    RETURN jsonb_build_object(
        'order_id', v_order_id,
        'order_code', v_order_code,
        'status', 'success'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execution to public anon / authenticated roles
GRANT EXECUTE ON FUNCTION create_order_with_items TO anon, authenticated;

-- ============================================================================
-- 5. Seed Data & Admin Account Provisioning (Auto-Confirm & Preset Data)
-- ============================================================================

-- Auto-confirm merchant admin account if created via Auth API
UPDATE auth.users
SET email_confirmed_at = NOW()
WHERE email = 'admin@sweetstore.com' AND email_confirmed_at IS NULL;

-- Provision Sweet Store white-label tenant and products
DO $$
DECLARE
    v_user_id UUID;
    v_store_id UUID;
    v_cat_sweet UUID;
    v_cat_drink UUID;
    v_cat_gift UUID;
BEGIN
    SELECT id INTO v_user_id FROM auth.users WHERE email = 'admin@sweetstore.com' LIMIT 1;

    -- If admin user exists and has no store yet, initialize store & catalog
    IF v_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM stores WHERE owner_id = v_user_id) THEN
        INSERT INTO stores (
            owner_id, name, slogan, currency_symbol,
            primary_color_hex, secondary_color_hex, hotline, address,
            bank_name, bank_account_number, bank_account_name, store_type
        ) VALUES (
            v_user_id,
            'Sweet Store',
            'Hương vị ngọt ngào trong từng món bánh',
            '₫',
            'FFE11D48',
            'FFF59E0B',
            '1900 6868',
            '123 Phố Ẩm Thực, Quận 1, TP. HCM',
            'Vietcombank (CN Bến Thành)',
            '0071 000 888 999',
            'SWEET STORE CO LTD',
            'bakery'
        ) RETURNING id INTO v_store_id;

        -- Categories
        INSERT INTO categories (id, store_id, name, icon_name)
        VALUES
            (gen_random_uuid(), v_store_id, 'Bánh Ngọt & Kem', 'cake') RETURNING id INTO v_cat_sweet;
        INSERT INTO categories (id, store_id, name, icon_name)
        VALUES
            (gen_random_uuid(), v_store_id, 'Trà & Đồ Uống', 'coffee') RETURNING id INTO v_cat_drink;
        INSERT INTO categories (id, store_id, name, icon_name)
        VALUES
            (gen_random_uuid(), v_store_id, 'Hộp Quà Cao Cấp', 'card_giftcard') RETURNING id INTO v_cat_gift;

        -- Products
        INSERT INTO products (store_id, category_id, name, description, price, image_url, is_available, stock_quantity)
        VALUES
            (v_store_id, v_cat_sweet, 'Bánh Macaron Thượng Hạng', 'Hộp 6 vị Pháp tinh tế: dâu tây, socola, trà xanh, vani, việt quất, caramel', 145000, 'https://images.unsplash.com/photo-1569864358642-9d1684040f43?w=500', true, 50),
            (v_store_id, v_cat_sweet, 'Bánh Mousse Dâu Tây Rừng', 'Lớp mousse mịn màng từ dâu tây tươi Đà Lạt kèm sốt quả mọng', 65000, 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=500', true, 30),
            (v_store_id, v_cat_sweet, 'Bánh Tiramisu Ý Nguyên Bản', 'Hương vị cà phê espresso đậm đà cùng phô mai mascarpone hảo hạng', 75000, 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=500', true, 40),
            (v_store_id, v_cat_sweet, 'Bánh Cupcake Cầu Vồng', 'Cốt bánh vani xốp mềm phủ kem bơ tươi mát nhiều sắc màu', 45000, 'https://images.unsplash.com/photo-1587668178277-295251f900ce?w=500', true, 60),
            (v_store_id, v_cat_drink, 'Trà Đào Cam Sả Thảo Mộc', 'Hương vị thanh mát kết hợp đào miếng giòn ngọt và cam vàng tươi', 48000, 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=500', true, 100),
            (v_store_id, v_cat_drink, 'Trà Sữa Ô Long Nướng Trân Châu', 'Đậm vị trà ô long thượng hạng kèm trân châu hoàng kim dẻo dai', 52000, 'https://images.unsplash.com/photo-1558857563-b371033873b8?w=500', true, 100),
            (v_store_id, v_cat_gift, 'Hộp Quà Sweet Celebration Box', 'Set quà tặng sang trọng gồm 12 bánh macaron và 1 hũ trà thảo mộc hoa cúc', 380000, 'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=500', true, 20);
    END IF;
END $$;
