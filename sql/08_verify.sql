-- Запускайте эту проверку после загрузки витрины на учебных данных.
-- В конце пробуем записать неверные данные. Эти попытки не меняют набор.
DO $verification$
DECLARE
    november_orders bigint[];
    unpaid_orders bigint[];
BEGIN
    SELECT array_agg(order_id ORDER BY order_id)
    INTO november_orders
    FROM tea_shop.orders
    WHERE status_code IN ('paid', 'shipped')
      AND ordered_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
      AND ordered_at <  TIMESTAMPTZ '2026-12-01 00:00:00+00';

    IF november_orders IS DISTINCT FROM ARRAY[102, 103, 106, 107, 108, 110]::bigint[] THEN
        RAISE EXCEPTION 'Не прошла проверка состава ноябрьских продаж';
    END IF;

    SELECT array_agg(orders.order_id ORDER BY orders.order_id)
    INTO unpaid_orders
    FROM tea_shop.orders AS orders
    LEFT JOIN tea_shop.payments AS payment ON payment.order_id = orders.order_id
    WHERE payment.order_id IS NULL;

    IF unpaid_orders IS DISTINCT FROM ARRAY[104, 105]::bigint[] THEN
        RAISE EXCEPTION 'Не прошла проверка заказов без оплаты';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM tea_shop.orders AS orders
        LEFT JOIN tea_shop.order_items AS item ON item.order_id = orders.order_id
        LEFT JOIN tea_shop.payments AS payment ON payment.order_id = orders.order_id
        GROUP BY orders.order_id, payment.order_id, payment.amount, payment.paid_at
        HAVING COUNT(item.product_id) = 0
            OR (orders.status_code IN ('paid', 'shipped')) <> (payment.order_id IS NOT NULL)
            OR (payment.order_id IS NOT NULL AND (
                payment.amount <> SUM(item.quantity * item.unit_price)
                OR payment.paid_at < orders.ordered_at
            ))
    ) THEN
        RAISE EXCEPTION 'Заказы, позиции и оплаты учебного набора расходятся';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM tea_shop.order_items AS item
        INNER JOIN tea_shop.products AS product ON product.product_id = item.product_id
        WHERE item.order_id = 103 AND product.sku = 'BLK-ASS-100'
          AND item.unit_price = 540.00 AND product.current_price = 590.00
    ) THEN
        RAISE EXCEPTION 'В наборе отсутствует пример сохранённой цены покупки';
    END IF;

    IF (SELECT ROW(COUNT(*), SUM(quantity), SUM(line_revenue)) FROM tea_dw.fact_sales)
        IS DISTINCT FROM ROW(17::bigint, 23::bigint, 13980.00::numeric)
        OR (SELECT ROW(COUNT(*), SUM(quantity), SUM(line_revenue)) FROM tea_dw.fact_sales
            WHERE order_date >= DATE '2026-11-01' AND order_date < DATE '2026-12-01')
        IS DISTINCT FROM ROW(13::bigint, 18::bigint, 11160.00::numeric)
    THEN
        RAISE EXCEPTION 'Не совпали контрольные итоги витрины';
    END IF;

    BEGIN
        UPDATE tea_shop.order_items SET quantity = 0 WHERE order_id = 103 AND product_id = 1;
        RAISE EXCEPTION 'CHECK пропустил нулевое количество';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        UPDATE tea_shop.customers SET city = NULL WHERE customer_id = 1;
        RAISE EXCEPTION 'NOT NULL пропустил пустой город';
    EXCEPTION WHEN not_null_violation THEN
        NULL;
    END;

    BEGIN
        UPDATE tea_shop.customers SET email = 'anna.volkova@example.test' WHERE customer_id = 2;
        RAISE EXCEPTION 'UNIQUE пропустил повторный email';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        UPDATE tea_shop.products SET category_id = 0 WHERE product_id = 1;
        RAISE EXCEPTION 'FK пропустил отсутствующую категорию';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO tea_shop.order_items (order_id, product_id, quantity, unit_price)
        VALUES (103, 1, 1, 540.00);
        RAISE EXCEPTION 'Составной PK пропустил повтор товара в заказе';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO tea_shop.payments (order_id, paid_at, amount, method)
        VALUES (103, TIMESTAMPTZ '2026-11-05 10:18:00+00', 1800.00, 'card');
        RAISE EXCEPTION 'PK оплат пропустил второй платёж на один заказ';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;
END;
$verification$;

SELECT 'Проверки учебных данных, витрины и ограничений пройдены' AS result;
