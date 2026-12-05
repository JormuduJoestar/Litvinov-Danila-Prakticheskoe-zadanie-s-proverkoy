-- Витрина для отчётов по товарам, покупателям и датам заказа.
BEGIN;

CREATE SCHEMA tea_dw;

CREATE TABLE tea_dw.dim_date (
    calendar_date date PRIMARY KEY,
    year_no integer NOT NULL,
    quarter_no smallint NOT NULL CHECK (quarter_no BETWEEN 1 AND 4),
    month_no smallint NOT NULL CHECK (month_no BETWEEN 1 AND 12),
    day_of_month smallint NOT NULL CHECK (day_of_month BETWEEN 1 AND 31),
    iso_day_of_week smallint NOT NULL CHECK (iso_day_of_week BETWEEN 1 AND 7)
);

CREATE TABLE tea_dw.dim_customer (
    customer_id bigint PRIMARY KEY,
    full_name text NOT NULL,
    city text NOT NULL
);

CREATE TABLE tea_dw.dim_product (
    product_id bigint PRIMARY KEY,
    sku text NOT NULL UNIQUE,
    product_name text NOT NULL,
    category_name text NOT NULL,
    brand_name text NOT NULL
);

CREATE TABLE tea_dw.fact_sales (
    order_id bigint NOT NULL,
    product_id bigint NOT NULL REFERENCES tea_dw.dim_product (product_id),
    customer_id bigint NOT NULL REFERENCES tea_dw.dim_customer (customer_id),
    order_date date NOT NULL REFERENCES tea_dw.dim_date (calendar_date),
    quantity integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(12, 2) NOT NULL CHECK (unit_price BETWEEN 0.01 AND 9999999999.99),
    line_revenue numeric GENERATED ALWAYS AS (quantity * unit_price) STORED NOT NULL,
    PRIMARY KEY (order_id, product_id)
);

COMMIT;
