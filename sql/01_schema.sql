BEGIN;

CREATE SCHEMA tea_shop;

CREATE TABLE tea_shop.customers (
    customer_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   text NOT NULL CONSTRAINT customers_name_not_empty CHECK (full_name ~ '[^[:space:]]'),
    email       text NOT NULL UNIQUE,
    city        text NOT NULL CONSTRAINT customers_city_not_empty CHECK (city ~ '[^[:space:]]'),
    CONSTRAINT customers_email_format CHECK (
        email = lower(email) AND email ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'
    )
);

CREATE TABLE tea_shop.categories (
    category_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        text NOT NULL UNIQUE,
    CONSTRAINT categories_name_format CHECK (name ~ '[^[:space:]]' AND name = btrim(name))
);

CREATE TABLE tea_shop.brands (
    brand_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name     text NOT NULL UNIQUE,
    CONSTRAINT brands_name_format CHECK (name ~ '[^[:space:]]' AND name = btrim(name))
);

CREATE TABLE tea_shop.products (
    product_id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sku           text NOT NULL UNIQUE,
    name          text NOT NULL CONSTRAINT products_name_not_empty CHECK (name ~ '[^[:space:]]'),
    category_id   bigint NOT NULL REFERENCES tea_shop.categories (category_id),
    brand_id      bigint NOT NULL REFERENCES tea_shop.brands (brand_id),
    current_price numeric(12,2) NOT NULL,
    CONSTRAINT products_sku_format CHECK (sku ~ '^[A-Z0-9]+(-[A-Z0-9]+)*$'),
    CONSTRAINT products_price_positive CHECK (current_price BETWEEN 0.01 AND 9999999999.99)
);

CREATE TABLE tea_shop.order_statuses (
    status_code text PRIMARY KEY,
    name        text NOT NULL UNIQUE,
    CONSTRAINT order_statuses_code_format CHECK (status_code ~ '^[a-z][a-z_]*$'),
    CONSTRAINT order_statuses_name_format CHECK (name ~ '[^[:space:]]' AND name = btrim(name))
);

CREATE TABLE tea_shop.orders (
    order_id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id bigint NOT NULL REFERENCES tea_shop.customers (customer_id),
    status_code text NOT NULL REFERENCES tea_shop.order_statuses (status_code),
    ordered_at  timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT orders_ordered_at_finite CHECK (isfinite(ordered_at))
);

CREATE TABLE tea_shop.order_items (
    order_id   bigint NOT NULL REFERENCES tea_shop.orders (order_id),
    product_id bigint NOT NULL REFERENCES tea_shop.products (product_id),
    quantity   integer NOT NULL CONSTRAINT order_items_quantity_positive CHECK (quantity > 0),
    unit_price numeric(12,2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT order_items_price_positive CHECK (unit_price BETWEEN 0.01 AND 9999999999.99)
);

CREATE TABLE tea_shop.payments (
    order_id bigint PRIMARY KEY REFERENCES tea_shop.orders (order_id),
    paid_at  timestamptz NOT NULL,
    amount   numeric(14,2) NOT NULL,
    method   text NOT NULL,
    CONSTRAINT payments_paid_at_finite CHECK (isfinite(paid_at)),
    CONSTRAINT payments_amount_positive CHECK (amount BETWEEN 0.01 AND 999999999999.99),
    CONSTRAINT payments_method_allowed CHECK (method IN ('card', 'sbp', 'bank_transfer'))
);

COMMIT;
