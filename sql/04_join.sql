-- Список заказов с покупателем, статусом и оплатой.
-- Заказ без платежа остаётся в списке. Поля оплаты будут NULL.
SELECT
    orders.order_id,
    orders.ordered_at AT TIME ZONE 'UTC' AS ordered_at_utc,
    customer.full_name AS customer_name,
    customer.city,
    status.name AS order_status,
    CASE
        WHEN payment.order_id IS NULL THEN 'Оплата не зарегистрирована'
        ELSE 'Оплата зарегистрирована'
    END AS payment_status,
    payment.paid_at AT TIME ZONE 'UTC' AS paid_at_utc,
    payment.amount AS paid_amount,
    payment.method AS payment_method
FROM tea_shop.orders AS orders
INNER JOIN tea_shop.customers AS customer ON customer.customer_id = orders.customer_id
INNER JOIN tea_shop.order_statuses AS status ON status.status_code = orders.status_code
LEFT JOIN tea_shop.payments AS payment ON payment.order_id = orders.order_id
ORDER BY orders.ordered_at DESC, orders.order_id DESC;
