-- White-Label Store Platform — MVP 4 Advanced Merchant Operations & Smart Payments
-- Migration: 003_advanced_merchant_and_payments.sql

-- ============================================================================
-- 1. Dynamic VietQR Banking Columns on Stores Table
-- ============================================================================

ALTER TABLE stores ADD COLUMN IF NOT EXISTS bank_code TEXT DEFAULT 'VCB';
ALTER TABLE stores ADD COLUMN IF NOT EXISTS bank_account_holder TEXT DEFAULT 'SWEET STORE CO LTD';

-- ============================================================================
-- 2. Enhanced Atomic Order Placement RPC with Inventory Deduction & Locking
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
BEGIN
    -- 1. Validate stock availability and lock rows for concurrent safety
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        v_product_id := v_item->>'product_id';
        v_quantity := (v_item->>'quantity')::int;
        v_product_name := v_item->>'product_name';

        IF v_product_id IS NOT NULL AND v_product_id != '' AND v_product_id ~ '^[0-9a-fA-F-]{36}$' THEN
            SELECT stock_quantity INTO v_current_stock
            FROM products
            WHERE id = v_product_id::uuid
            FOR UPDATE; -- Row-level lock to prevent concurrent inventory overselling

            IF FOUND THEN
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

    -- 2. Insert order header atomically
    INSERT INTO orders (
        store_id, customer_name, customer_phone, customer_email,
        delivery_address, total_amount, payment_method, status
    ) VALUES (
        p_store_id, p_customer_name, p_customer_phone, p_customer_email,
        p_delivery_address, p_total_amount, p_payment_method, 'pending'
    ) RETURNING id, order_code INTO v_order_id, v_order_code;

    -- 3. Insert order items atomically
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
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION create_order_with_items TO anon, authenticated;
