-- Покупки каждого клиента по порядку и сумма, потраченная к этому моменту.
-- Если время совпало, первым идёт заказ с меньшим номером.
WITH order_totals AS (
    SELECT
        orders.order_id,
        orders.customer_id,
        orders.ordered_at,
        SUM(item.quantity * item.unit_price) AS order_revenue
    FROM tea_shop.orders AS orders
    INNER JOIN tea_shop.order_items AS item ON item.order_id = orders.order_id
    WHERE orders.status_code IN ('paid', 'shipped')
    GROUP BY orders.order_id, orders.customer_id, orders.ordered_at
)
SELECT
    purchases.customer_id,
    customer.full_name AS customer_name,
    purchases.order_id,
    purchases.ordered_at AT TIME ZONE 'UTC' AS ordered_at_utc,
    purchases.order_revenue,
    ROW_NUMBER() OVER customer_history AS purchase_number,
    SUM(purchases.order_revenue) OVER (
        customer_history ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_revenue
FROM order_totals AS purchases
INNER JOIN tea_shop.customers AS customer ON customer.customer_id = purchases.customer_id
WINDOW customer_history AS (
    PARTITION BY purchases.customer_id
    ORDER BY purchases.ordered_at, purchases.order_id
)
ORDER BY purchases.customer_id, purchases.ordered_at, purchases.order_id;
