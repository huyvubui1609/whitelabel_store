-- White-Label Store Platform — MVP 3 Supabase Schema & RLS Policies

-- 1. Stores (Multi-tenant root)
CREATE TABLE IF NOT EXISTS stores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    slogan TEXT DEFAULT '',
    currency_symbol TEXT DEFAULT '₫',
    primary_color_hex TEXT DEFAULT 'FFD81B60',
    secondary_color_hex TEXT DEFAULT 'FFFF8F00',
    hotline TEXT DEFAULT '1900 6868',
    address TEXT DEFAULT '',
    store_type TEXT DEFAULT 'bakery',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Categories (tenant-scoped)
CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    icon_name TEXT DEFAULT 'category'
);

-- 3. Products (tenant-scoped)
CREATE TABLE IF NOT EXISTS products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id) ON DELETE CASCADE NOT NULL,
    category_id UUID REFERENCES categories(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    description TEXT DEFAULT '',
    price NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
    image_url TEXT DEFAULT '',
    is_available BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Orders (tenant-scoped, guest checkout allowed)
CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id) ON DELETE CASCADE NOT NULL,
    customer_name TEXT NOT NULL,
    customer_phone TEXT NOT NULL,
    customer_email TEXT,
    delivery_address TEXT NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL CHECK (total_amount >= 0),
    payment_method TEXT DEFAULT 'cod',
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Order Items
CREATE TABLE IF NOT EXISTS order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID REFERENCES orders(id) ON DELETE CASCADE NOT NULL,
    product_id UUID REFERENCES products(id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    product_price NUMERIC(12, 2) NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0)
);

-- Enable Row Level Security
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;

-- Public read policies (Customer Storefront without auth)
CREATE POLICY public_read_stores ON stores
    FOR SELECT USING (true);

CREATE POLICY public_read_categories ON categories
    FOR SELECT USING (true);

CREATE POLICY public_read_products ON products
    FOR SELECT USING (true);

-- Guest checkout insert policies
CREATE POLICY public_insert_orders ON orders
    FOR INSERT WITH CHECK (true);

CREATE POLICY public_insert_order_items ON order_items
    FOR INSERT WITH CHECK (true);

-- Merchant owner policies (CRUD scoped to stores owned by auth.uid())
CREATE POLICY merchant_manage_stores ON stores
    FOR ALL USING (owner_id = auth.uid())
    WITH CHECK (owner_id = auth.uid());

CREATE POLICY merchant_manage_categories ON categories
    FOR ALL USING (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()))
    WITH CHECK (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()));

CREATE POLICY merchant_manage_products ON products
    FOR ALL USING (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()))
    WITH CHECK (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()));

CREATE POLICY merchant_read_update_orders ON orders
    FOR SELECT USING (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()));

CREATE POLICY merchant_update_orders ON orders
    FOR UPDATE USING (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()))
    WITH CHECK (store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid()));

CREATE POLICY merchant_read_order_items ON order_items
    FOR SELECT USING (
        order_id IN (
            SELECT id FROM orders
            WHERE store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid())
        )
    );

-- Enable Realtime on orders table
ALTER PUBLICATION supabase_realtime ADD TABLE orders;

-- Storage bucket for product images (public read, authenticated merchant upload)
INSERT INTO storage.buckets (id, name, public)
VALUES ('product-images', 'product-images', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY public_read_product_images ON storage.objects
    FOR SELECT USING (bucket_id = 'product-images');

CREATE POLICY merchant_upload_product_images ON storage.objects
    FOR INSERT TO authenticated
    WITH CHECK (
        bucket_id = 'product-images'
        AND (storage.foldername(name))[1] IN (
            SELECT id::text FROM stores WHERE owner_id = auth.uid()
        )
    );

CREATE POLICY merchant_update_product_images ON storage.objects
    FOR UPDATE TO authenticated
    USING (
        bucket_id = 'product-images'
        AND (storage.foldername(name))[1] IN (
            SELECT id::text FROM stores WHERE owner_id = auth.uid()
        )
    );
