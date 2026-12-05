-- Пять товаров с наибольшей выручкой за ноябрь 2026 года.
-- Период считаем по дате оформления заказа в UTC.
WITH november_orders AS (
    SELECT order_id
    FROM tea_shop.orders
    WHERE status_code IN ('paid', 'shipped')
      AND ordered_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
      AND ordered_at <  TIMESTAMPTZ '2026-12-01 00:00:00+00'
), product_sales AS (
    SELECT
        item.product_id,
        COUNT(*) AS order_count,
        SUM(item.quantity) AS units_sold,
        SUM(item.quantity * item.unit_price) AS revenue
    FROM november_orders AS orders
    INNER JOIN tea_shop.order_items AS item ON item.order_id = orders.order_id
    GROUP BY item.product_id
)
SELECT
    product.sku,
    product.name AS product_name,
    sales.order_count,
    sales.units_sold,
    sales.revenue
FROM product_sales AS sales
INNER JOIN tea_shop.products AS product ON product.product_id = sales.product_id
ORDER BY sales.revenue DESC, sales.product_id
LIMIT 5;
