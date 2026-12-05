-- White-Label Store Platform — Idempotency & Mobile Retry Storm Hardening
-- Migration: 006_idempotency_retry_handling.sql

-- ============================================================================
-- 1. Add Idempotency Key to Orders Table
--    - Prevents duplicate orders when mobile clients retry after network dropouts
--    - Unique per store: duplicate retries return original order without double deducting stock
-- ============================================================================

ALTER TABLE orders 
ADD COLUMN IF NOT EXISTS idempotency_key TEXT;

-- Enforce unique idempotency_key per store (only for non-null keys)
DROP INDEX IF EXISTS idx_orders_idempotency;
CREATE UNIQUE INDEX idx_orders_idempotency 
ON orders (store_id, idempotency_key) 
WHERE idempotency_key IS NOT NULL;

-- ============================================================================
-- 2. Idempotent & Deadlock-Free Atomic Order Placement RPC
--    - Step 0: Fast Deduplication Check (Returns existing order on retry)
--    - Step 1: Input Validation
--    - Step 2: Fail-Fast Stock Check
--    - Step 3: Global Sorted Locking (ORDER BY p.id ASC)
--    - Step 4: Atomic Deduction
--    - Step 5: Order & Items Insert with idempotency_key and conflict recovery
-- ============================================================================

CREATE OR REPLACE FUNCTION create_order_with_items(
    p_store_id UUID,
    p_customer_name TEXT,
    p_customer_phone TEXT,
    p_customer_email TEXT,
    p_delivery_address TEXT,
    p_total_amount NUMERIC(12, 2),
    p_payment_method TEXT,
    p_items JSONB,
    p_idempotency_key TEXT DEFAULT NULL
)
RETURNS JSONB AS $$
DECLARE
    v_clean_key TEXT;
    v_existing_order_id UUID;
    v_existing_order_code TEXT;
    v_order_id UUID;
    v_order_code TEXT;
    v_item JSONB;
    v_prod RECORD;
    v_distinct_req_count INT;
    v_locked_count INT := 0;
BEGIN
    v_clean_key := NULLIF(TRIM(p_idempotency_key), '');

    -- ------------------------------------------------------------------------
    -- 0. IDEMPOTENCY CHECK: If already processed, return existing order immediately
    --    Protects against mobile packet loss, timeout retries, and double taps.
    -- ------------------------------------------------------------------------
    IF v_clean_key IS NOT NULL THEN
        -- Serialize concurrent retries sharing the exact same key to avoid double stock deduction
        PERFORM pg_advisory_xact_lock(hashtext(p_store_id::text || ':' || v_clean_key));

        SELECT id, order_code INTO v_existing_order_id, v_existing_order_code
        FROM orders
        WHERE store_id = p_store_id AND idempotency_key = v_clean_key;

        IF FOUND THEN
            RETURN jsonb_build_object(
                'order_id', v_existing_order_id,
                'order_code', v_existing_order_code,
                'status', 'success',
                'is_retry', true
            );
        END IF;
    END IF;

    -- ------------------------------------------------------------------------
    -- 1. Input Validation
    -- ------------------------------------------------------------------------
    IF p_total_amount < 0 THEN
        RAISE EXCEPTION 'Tổng giá trị đơn hàng không hợp lệ (không thể âm)';
    END IF;

    IF p_items IS NULL OR jsonb_array_length(p_items) = 0 THEN
        RAISE EXCEPTION 'Đơn hàng phải có ít nhất một sản phẩm';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM stores WHERE id = p_store_id) THEN
        RAISE EXCEPTION 'Cửa hàng không tồn tại';
    END IF;

    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        IF ((v_item->>'quantity')::int) <= 0 THEN
            RAISE EXCEPTION 'Số lượng sản phẩm "%" phải lớn hơn 0', COALESCE(v_item->>'product_name', 'Không xác định');
        END IF;

        IF ((v_item->>'product_price')::numeric) < 0 THEN
            RAISE EXCEPTION 'Giá sản phẩm "%" không thể âm', COALESCE(v_item->>'product_name', 'Không xác định');
        END IF;
    END LOOP;

    -- ------------------------------------------------------------------------
    -- 2. Fail-Fast Check for High-Concurrency Flash Sales
    -- ------------------------------------------------------------------------
    IF EXISTS (
        SELECT 1 
        FROM (
            SELECT 
                (item->>'product_id')::uuid AS prod_id,
                SUM((item->>'quantity')::int) AS req_qty
            FROM jsonb_array_elements(p_items) AS item
            WHERE (item->>'product_id') ~ '^[0-9a-fA-F-]{36}$'
            GROUP BY (item->>'product_id')::uuid
        ) req
        JOIN products p ON p.id = req.prod_id
        WHERE p.stock_quantity < req.req_qty
    ) THEN
        RAISE EXCEPTION 'Một hoặc nhiều sản phẩm đã hết hàng hoặc không đủ số lượng tồn kho';
    END IF;

    SELECT COUNT(DISTINCT (item->>'product_id')::uuid)
    INTO v_distinct_req_count
    FROM jsonb_array_elements(p_items) AS item
    WHERE (item->>'product_id') ~ '^[0-9a-fA-F-]{36}$';

    -- ------------------------------------------------------------------------
    -- 3. Deterministic Global Row Lock Ordering & Stock Deduction
    --    Acquire locks strictly in p.id ASC order -> 0% deadlock.
    -- ------------------------------------------------------------------------
    IF v_distinct_req_count > 0 THEN
        FOR v_prod IN 
            SELECT 
                p.id, 
                p.stock_quantity, 
                p.store_id, 
                p.name, 
                req.req_qty
            FROM (
                SELECT 
                    (item->>'product_id')::uuid AS prod_id,
                    SUM((item->>'quantity')::int) AS req_qty
                FROM jsonb_array_elements(p_items) AS item
                WHERE (item->>'product_id') ~ '^[0-9a-fA-F-]{36}$'
                GROUP BY (item->>'product_id')::uuid
            ) req
            JOIN products p ON p.id = req.prod_id
            ORDER BY p.id ASC
            FOR UPDATE OF p
        LOOP
            v_locked_count := v_locked_count + 1;

            IF v_prod.store_id != p_store_id THEN
                RAISE EXCEPTION 'Sản phẩm "%" không thuộc quyền quản lý của cửa hàng này', v_prod.name;
            END IF;

            IF v_prod.stock_quantity < v_prod.req_qty THEN
                RAISE EXCEPTION 'Sản phẩm "%" chỉ còn % món trong kho, không đủ đáp ứng % món yêu cầu',
                    v_prod.name, v_prod.stock_quantity, v_prod.req_qty;
            END IF;

            UPDATE products
            SET stock_quantity = stock_quantity - v_prod.req_qty,
                is_available = (stock_quantity - v_prod.req_qty > 0)
            WHERE id = v_prod.id;
        END LOOP;

        IF v_locked_count < v_distinct_req_count THEN
            RAISE EXCEPTION 'Một hoặc nhiều sản phẩm không tồn tại hoặc đã bị xóa';
        END IF;
    END IF;

    -- ------------------------------------------------------------------------
    -- 4. Atomic Order Insertion with Concurrent Retry Conflict Recovery
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO orders (
            store_id, customer_name, customer_phone, customer_email,
            delivery_address, total_amount, payment_method, status, idempotency_key
        ) VALUES (
            p_store_id, p_customer_name, p_customer_phone, p_customer_email,
            p_delivery_address, p_total_amount, p_payment_method, 'pending', v_clean_key
        ) RETURNING id, order_code INTO v_order_id, v_order_code;
    EXCEPTION 
        WHEN unique_violation THEN
            -- In case two identical retry requests arrived at the exact same microsecond,
            -- recover gracefully by retrieving the newly committed order.
            IF v_clean_key IS NOT NULL THEN
                SELECT id, order_code INTO v_existing_order_id, v_existing_order_code
                FROM orders
                WHERE store_id = p_store_id AND idempotency_key = v_clean_key;

                IF FOUND THEN
                    RETURN jsonb_build_object(
                        'order_id', v_existing_order_id,
                        'order_code', v_existing_order_code,
                        'status', 'success',
                        'is_retry', true
                    );
                END IF;
            END IF;
            RAISE;
    END;

    -- ------------------------------------------------------------------------
    -- 5. Insert Order Items Atomically
    -- ------------------------------------------------------------------------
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
        'status', 'success',
        'is_retry', false
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp;
