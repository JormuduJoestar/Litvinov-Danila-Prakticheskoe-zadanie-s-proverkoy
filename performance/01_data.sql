-- Большой набор для замера. Запускать в отдельной базе после 01_schema.sql.
BEGIN;

INSERT INTO tea_shop.order_statuses (status_code, name)
VALUES ('new', 'Новый'), ('paid', 'Оплачен'),
       ('shipped', 'Отгружен'), ('cancelled', 'Отменён');

INSERT INTO tea_shop.categories (name)
SELECT 'Категория ' || i FROM generate_series(1, 12) AS s(i) ORDER BY i;

INSERT INTO tea_shop.brands (name)
SELECT 'Марка ' || i FROM generate_series(1, 20) AS s(i) ORDER BY i;

INSERT INTO tea_shop.customers (full_name, email, city)
SELECT 'Покупатель ' || i, 'customer' || i || '@example.test',
       (ARRAY['Москва', 'Пермь', 'Тула', 'Казань'])[(i % 4) + 1]
FROM generate_series(1, 5000) AS s(i)
ORDER BY i;

INSERT INTO tea_shop.products (sku, name, category_id, brand_id, current_price)
SELECT 'TEA-' || i, 'Чай ' || i, (i % 12) + 1, (i % 20) + 1, 250 + (i % 1750)
FROM generate_series(1, 1200) AS s(i)
ORDER BY i;

INSERT INTO tea_shop.orders (customer_id, status_code, ordered_at)
SELECT ((i * 193) % 5000) + 1,
       CASE
         WHEN (i % 20) < 8 THEN 'paid'
         WHEN (i % 20) < 15 THEN 'shipped'
         WHEN (i % 20) < 18 THEN 'new'
         ELSE 'cancelled'
       END,
       TIMESTAMPTZ '2023-01-01 00:00:00+00'
       + ((i - 1) % 1461) * INTERVAL '24 hours'
       + ((i * 127) % 86400) * INTERVAL '1 second'
FROM generate_series(1, 240000) AS s(i)
ORDER BY i;

INSERT INTO tea_shop.order_items (order_id, product_id, quantity, unit_price)
SELECT orders.order_id, product.product_id,
       ((orders.order_id + line.n) % 4 + 1)::integer,
       product.current_price - (orders.order_id % 40)
FROM tea_shop.orders AS orders
CROSS JOIN generate_series(1, 3) AS line(n)
INNER JOIN tea_shop.products AS product
    ON product.product_id = ((orders.order_id * 53 + line.n * 197) % 1200) + 1;

INSERT INTO tea_shop.payments (order_id, paid_at, amount, method)
SELECT orders.order_id, orders.ordered_at + INTERVAL '7 minutes',
       SUM(item.quantity * item.unit_price), 'card'
FROM tea_shop.orders AS orders
INNER JOIN tea_shop.order_items AS item ON item.order_id = orders.order_id
WHERE orders.status_code IN ('paid', 'shipped')
GROUP BY orders.order_id, orders.ordered_at;

COMMIT;

ANALYZE tea_shop.orders;
ANALYZE tea_shop.order_items;
ANALYZE tea_shop.products;

