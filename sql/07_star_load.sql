-- Пересобираем витрину по одному снимку таблиц магазина.
BEGIN ISOLATION LEVEL REPEATABLE READ;

TRUNCATE TABLE
    tea_dw.fact_sales,
    tea_dw.dim_date,
    tea_dw.dim_customer,
    tea_dw.dim_product;

WITH date_bounds AS (
    SELECT
        MIN((ordered_at AT TIME ZONE 'UTC')::date) AS first_day,
        MAX((ordered_at AT TIME ZONE 'UTC')::date) AS last_day
    FROM tea_shop.orders
)
INSERT INTO tea_dw.dim_date (
    calendar_date, year_no, quarter_no, month_no, day_of_month, iso_day_of_week
)
SELECT
    dates.day_start::date,
    EXTRACT(YEAR FROM dates.day_start)::integer,
    EXTRACT(QUARTER FROM dates.day_start)::smallint,
    EXTRACT(MONTH FROM dates.day_start)::smallint,
    EXTRACT(DAY FROM dates.day_start)::smallint,
    EXTRACT(ISODOW FROM dates.day_start)::smallint
FROM date_bounds AS bounds
CROSS JOIN LATERAL generate_series(
    bounds.first_day::timestamp, bounds.last_day::timestamp, INTERVAL '1 day'
) AS dates(day_start);

INSERT INTO tea_dw.dim_customer (customer_id, full_name, city)
SELECT customer_id, full_name, city
FROM tea_shop.customers;

INSERT INTO tea_dw.dim_product (product_id, sku, product_name, category_name, brand_name)
SELECT product.product_id, product.sku, product.name, category.name, brand.name
FROM tea_shop.products AS product
INNER JOIN tea_shop.categories AS category ON category.category_id = product.category_id
INNER JOIN tea_shop.brands AS brand ON brand.brand_id = product.brand_id;

INSERT INTO tea_dw.fact_sales (order_id, product_id, customer_id, order_date, quantity, unit_price)
SELECT
    item.order_id,
    item.product_id,
    orders.customer_id,
    (orders.ordered_at AT TIME ZONE 'UTC')::date,
    item.quantity,
    item.unit_price
FROM tea_shop.order_items AS item
INNER JOIN tea_shop.orders AS orders ON orders.order_id = item.order_id
WHERE orders.status_code IN ('paid', 'shipped');

-- Проверяем число позиций, количество упаковок и сумму перед COMMIT.
DO $$
BEGIN
    IF EXISTS (
        (SELECT COUNT(*), SUM(item.quantity), SUM(item.quantity * item.unit_price)
         FROM tea_shop.order_items AS item
         INNER JOIN tea_shop.orders AS orders ON orders.order_id = item.order_id
         WHERE orders.status_code IN ('paid', 'shipped'))
        EXCEPT
        (SELECT COUNT(*), SUM(quantity), SUM(line_revenue)
         FROM tea_dw.fact_sales)
    ) THEN
        RAISE EXCEPTION 'Итоги операционных продаж и аналитической витрины различаются';
    END IF;
END;
$$;

COMMIT;

-- Пример отчёта по продажам за месяц в разрезе категорий.
SELECT
    calendar.year_no,
    calendar.month_no,
    product.category_name,
    SUM(sale.quantity) AS units_sold,
    SUM(sale.line_revenue) AS revenue
FROM tea_dw.fact_sales AS sale
INNER JOIN tea_dw.dim_date AS calendar ON calendar.calendar_date = sale.order_date
INNER JOIN tea_dw.dim_product AS product ON product.product_id = sale.product_id
GROUP BY calendar.year_no, calendar.month_no, product.category_name
ORDER BY calendar.year_no, calendar.month_no, product.category_name;
