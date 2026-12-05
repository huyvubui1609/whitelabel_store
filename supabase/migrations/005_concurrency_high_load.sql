-- White-Label Store Platform — High Concurrency & Flash Sale Locking Hardening
-- Migration: 005_concurrency_high_load.sql

-- ============================================================================
-- 1. Optimized Deadlock-Free & High-Concurrency Atomic Checkout RPC
--    - Fast-fail check: avoids waiting on row locks if items are already out of stock
--    - Deterministic global row lock ordering (ORDER BY p.id ASC): mathematically eliminates deadlocks
--    - Aggregate requested quantities per product to handle duplicate items cleanly
--    - Strict multi-tenant store boundary validation & existence verification
--    - Atomic stock deduction protected by exclusive row locks & CHECK (stock_quantity >= 0)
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
    v_prod RECORD;
    v_distinct_req_count INT;
    v_locked_count INT := 0;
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

    -- 2. Validate individual item quantities and prices
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        IF ((v_item->>'quantity')::int) <= 0 THEN
            RAISE EXCEPTION 'Số lượng sản phẩm "%" phải lớn hơn 0', COALESCE(v_item->>'product_name', 'Không xác định');
        END IF;

        IF ((v_item->>'product_price')::numeric) < 0 THEN
            RAISE EXCEPTION 'Giá sản phẩm "%" không thể âm', COALESCE(v_item->>'product_name', 'Không xác định');
        END IF;
    END LOOP;

    -- 3. Fail-Fast Check for High-Concurrency Flash Sales
    -- If any item is visibly out of stock in current snapshot, fail immediately
    -- without acquiring locks to protect connection pool and reduce contention.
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

    -- Count distinct valid UUID products requested
    SELECT COUNT(DISTINCT (item->>'product_id')::uuid)
    INTO v_distinct_req_count
    FROM jsonb_array_elements(p_items) AS item
    WHERE (item->>'product_id') ~ '^[0-9a-fA-F-]{36}$';

    -- 4. Deterministic Global Row Lock Ordering (Deadlock Elimination & Atomic Stock Deduction)
    -- Group items by product_id and lock rows strictly sorted by p.id ASC.
    -- All concurrent transactions acquire locks in identical global order -> 0% deadlock.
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

            -- Multi-tenant boundary check
            IF v_prod.store_id != p_store_id THEN
                RAISE EXCEPTION 'Sản phẩm "%" không thuộc quyền quản lý của cửa hàng này', v_prod.name;
            END IF;

            -- Concurrency double-check under exclusive lock
            IF v_prod.stock_quantity < v_prod.req_qty THEN
                RAISE EXCEPTION 'Sản phẩm "%" chỉ còn % món trong kho, không đủ đáp ứng % món yêu cầu',
                    v_prod.name, v_prod.stock_quantity, v_prod.req_qty;
            END IF;

            -- Deduct stock atomically
            UPDATE products
            SET stock_quantity = stock_quantity - v_prod.req_qty,
                is_available = (stock_quantity - v_prod.req_qty > 0)
            WHERE id = v_prod.id;
        END LOOP;

        -- Verify all requested product IDs exist
        IF v_locked_count < v_distinct_req_count THEN
            RAISE EXCEPTION 'Một hoặc nhiều sản phẩm không tồn tại hoặc đã bị xóa';
        END IF;
    END IF;

    -- 5. Insert order header atomically (status locked to 'pending')
    INSERT INTO orders (
        store_id, customer_name, customer_phone, customer_email,
        delivery_address, total_amount, payment_method, status
    ) VALUES (
        p_store_id, p_customer_name, p_customer_phone, p_customer_email,
        p_delivery_address, p_total_amount, p_payment_method, 'pending'
    ) RETURNING id, order_code INTO v_order_id, v_order_code;

    -- 6. Insert order items atomically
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
