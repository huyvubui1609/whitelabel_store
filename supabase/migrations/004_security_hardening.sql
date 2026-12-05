-- White-Label Store Platform — Database Security Hardening & Isolation
-- Migration: 004_security_hardening.sql

-- ============================================================================
-- 1. SEC-DB-01 & SEC-DB-03: Hardened Atomic Order Placement RPC
--    - Enforces fixed search_path = public, pg_temp to prevent privilege escalation
--    - Enforces strict multi-tenant boundary: products must belong to p_store_id
--    - Validates positive quantity and non-negative total amount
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
    v_product_id TEXT;
    v_quantity INT;
    v_current_stock INT;
    v_product_name TEXT;
    v_product_price NUMERIC(12, 2);
    v_store_match BOOLEAN;
BEGIN
    -- 1. Validate basic input boundaries
    IF p_total_amount < 0 THEN
        RAISE EXCEPTION 'Tổng giá trị đơn hàng không hợp lệ (không thể âm)';
    END IF;

    IF p_items IS NULL OR jsonb_array_length(p_items) = 0 THEN
        RAISE EXCEPTION 'Đơn hàng phải có ít nhất một sản phẩm';
    END IF;

    -- Verify store existence
    IF NOT EXISTS (SELECT 1 FROM stores WHERE id = p_store_id) THEN
        RAISE EXCEPTION 'Cửa hàng không tồn tại';
    END IF;

    -- 2. Validate stock availability, item quantities, and tenant ownership
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        v_product_id := v_item->>'product_id';
        v_quantity := (v_item->>'quantity')::int;
        v_product_name := v_item->>'product_name';
        v_product_price := (v_item->>'product_price')::numeric;

        IF v_quantity <= 0 THEN
            RAISE EXCEPTION 'Số lượng sản phẩm "%" phải lớn hơn 0', v_product_name;
        END IF;

        IF v_product_price < 0 THEN
            RAISE EXCEPTION 'Giá sản phẩm "%" không thể âm', v_product_name;
        END IF;

        IF v_product_id IS NOT NULL AND v_product_id != '' AND v_product_id ~ '^[0-9a-fA-F-]{36}$' THEN
            -- Row-level lock strictly scoped to the target store (Multi-tenant isolation)
            SELECT stock_quantity, (store_id = p_store_id)
            INTO v_current_stock, v_store_match
            FROM products
            WHERE id = v_product_id::uuid
            FOR UPDATE;

            IF FOUND THEN
                IF NOT v_store_match THEN
                    RAISE EXCEPTION 'Sản phẩm "%" không thuộc quyền quản lý của cửa hàng này', v_product_name;
                END IF;

                IF v_current_stock < v_quantity THEN
                    RAISE EXCEPTION 'Sản phẩm "%" chỉ còn % món trong kho, không đủ đáp ứng % món yêu cầu',
                        v_product_name, v_current_stock, v_quantity;
                END IF;

                -- Deduct inventory stock atomically
                UPDATE products
                SET stock_quantity = stock_quantity - v_quantity,
                    is_available = (stock_quantity - v_quantity > 0)
                WHERE id = v_product_id::uuid;
            END IF;
        END IF;
    END LOOP;

    -- 3. Insert order header atomically with status locked to 'pending'
    INSERT INTO orders (
        store_id, customer_name, customer_phone, customer_email,
        delivery_address, total_amount, payment_method, status
    ) VALUES (
        p_store_id, p_customer_name, p_customer_phone, p_customer_email,
        p_delivery_address, p_total_amount, p_payment_method, 'pending'
    ) RETURNING id, order_code INTO v_order_id, v_order_code;

    -- 4. Insert order items atomically
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        INSERT INTO order_items (
            order_id, product_id, product_name, product_price, quantity
        ) VALUES (
            v_order_id,
            CASE 
                WHEN (v_item->>'product_id') ~ '^[0-9a-fA-F-]{36}$' THEN (v_item->>'product_id')::uuid
                ELSE NULL
            END,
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
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp;

-- ============================================================================
-- 2. SEC-DB-02: Tighten Public Order Insertion Policies (Anti-Tampering)
--    - Prevent anonymous users from inserting orders with non-pending statuses
--    - Enforce non-negative amounts on public order creations
-- ============================================================================

DROP POLICY IF EXISTS public_insert_orders ON orders;
CREATE POLICY public_insert_orders ON orders
    FOR INSERT WITH CHECK (
        status = 'pending'
        AND total_amount >= 0
    );

DROP POLICY IF EXISTS public_insert_order_items ON order_items;
CREATE POLICY public_insert_order_items ON order_items
    FOR INSERT WITH CHECK (
        quantity > 0
        AND product_price >= 0
    );

-- ============================================================================
-- 3. SEC-DB-04: Storage Policy Hardening (Merchant Image Management)
--    - Allow merchants to delete product images belonging to their store folder
-- ============================================================================

DROP POLICY IF EXISTS merchant_delete_product_images ON storage.objects;
CREATE POLICY merchant_delete_product_images ON storage.objects
    FOR DELETE TO authenticated
    USING (
        bucket_id = 'product-images'
        AND (storage.foldername(name))[1] IN (
            SELECT id::text FROM stores WHERE owner_id = (SELECT auth.uid())
        )
    );

-- ============================================================================
-- 4. FORCE ROW LEVEL SECURITY (Defense-in-depth across all tenant tables)
-- ============================================================================

ALTER TABLE stores FORCE ROW LEVEL SECURITY;
ALTER TABLE categories FORCE ROW LEVEL SECURITY;
ALTER TABLE products FORCE ROW LEVEL SECURITY;
ALTER TABLE orders FORCE ROW LEVEL SECURITY;
ALTER TABLE order_items FORCE ROW LEVEL SECURITY;
