-- Примеры заказов для базы, созданной через 01_schema.sql.
BEGIN;

INSERT INTO tea_shop.customers (customer_id, full_name, email, city)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Анна Волкова',     'anna.volkova@example.test',     'Москва'),
    (2, 'Максим Лебедев',   'maxim.lebedev@example.test',    'Казань'),
    (3, 'Ирина Белова',     'irina.belova@example.test',     'Санкт-Петербург'),
    (4, 'Денис Крылов',     'denis.krylov@example.test',     'Екатеринбург'),
    (5, 'Мария Кузнецова',  'maria.kuznetsova@example.test', 'Москва');

INSERT INTO tea_shop.categories (category_id, name)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Чёрный чай'),
    (2, 'Зелёный чай'),
    (3, 'Улун'),
    (4, 'Травяной сбор');

INSERT INTO tea_shop.brands (brand_id, name)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Чайный склон'),
    (2, 'Лист и ветка'),
    (3, 'Тихий сад');

INSERT INTO tea_shop.products (product_id, sku, name, category_id, brand_id, current_price)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'BLK-ASS-100', 'Ассам, 100 г',             1, 1,  590.00),
    (2, 'BLK-CEY-100', 'Цейлон, 100 г',            1, 2,  490.00),
    (3, 'GRN-SEN-100', 'Сенча, 100 г',             2, 1,  640.00),
    (4, 'GRN-LON-075', 'Лунцзин, 75 г',            2, 3,  720.00),
    (5, 'OOL-TGY-075', 'Те Гуань Инь, 75 г',       3, 1,  810.00),
    (6, 'OOL-DAH-075', 'Да Хун Пао, 75 г',         3, 2, 1090.00),
    (7, 'HRB-MNT-050', 'Мята и мелисса, 50 г',     4, 3,  310.00),
    (8, 'HRB-IVN-075', 'Иван-чай, 75 г',           4, 3,  480.00);

INSERT INTO tea_shop.order_statuses (status_code, name) VALUES
    ('new',       'Новый'),
    ('paid',      'Оплачен'),
    ('shipped',   'Отправлен'),
    ('cancelled', 'Отменён');

-- Заказы 101, 102, 108 и 109 помогают проверить границы ноября по UTC.
-- У заказов 106 и 107 один покупатель и одно время оформления.
INSERT INTO tea_shop.orders (order_id, customer_id, status_code, ordered_at)
OVERRIDING SYSTEM VALUE VALUES
    (101, 1, 'shipped',   '2026-10-31 23:59:59+00'),
    (102, 2, 'shipped',   '2026-11-01 00:00:00+00'),
    (103, 1, 'paid',      '2026-11-05 10:15:00+00'),
    (104, 3, 'new',       '2026-11-10 14:30:00+00'),
    (105, 4, 'cancelled', '2026-11-12 08:45:00+00'),
    (106, 1, 'shipped',   '2026-11-20 17:00:00+00'),
    (107, 1, 'paid',      '2026-11-20 17:00:00+00'),
    (108, 2, 'paid',      '2026-11-30 23:59:59+00'),
    (109, 3, 'paid',      '2026-12-01 00:00:00+00'),
    (110, 4, 'paid',      '2026-11-26 12:00:00+00');

INSERT INTO tea_shop.order_items (order_id, product_id, quantity, unit_price) VALUES
    (101, 1, 1,  540.00), (101, 7, 2,  300.00),
    (102, 3, 2,  620.00), (102, 6, 1, 1030.00),
    (103, 1, 2,  540.00), (103, 4, 1,  720.00),
    (104, 2, 2,  490.00), (104, 7, 1,  310.00),
    (105, 6, 1, 1040.00), (105, 8, 2,  480.00),
    (106, 5, 2,  790.00), (106, 7, 2,  310.00),
    (107, 3, 1,  620.00), (107, 2, 1,  490.00),
    (108, 4, 2,  720.00), (108, 8, 1,  480.00),
    (109, 1, 1,  590.00), (109, 6, 1, 1090.00),
    (110, 1, 1,  560.00), (110, 2, 1,  490.00),
    (110, 5, 1,  810.00);

INSERT INTO tea_shop.payments (order_id, paid_at, amount, method) VALUES
    (101, '2026-11-01 00:04:00+00', 1140.00, 'card'),
    (102, '2026-11-01 00:08:00+00', 2270.00, 'sbp'),
    (103, '2026-11-05 10:18:00+00', 1800.00, 'card'),
    (106, '2026-11-20 17:02:00+00', 2200.00, 'bank_transfer'),
    (107, '2026-11-20 17:03:00+00', 1110.00, 'sbp'),
    (108, '2026-12-01 00:03:00+00', 1920.00, 'card'),
    (109, '2026-12-01 00:05:00+00', 1680.00, 'card'),
    (110, '2026-11-26 12:09:00+00', 1860.00, 'sbp');

-- Ключи в примерах заданы вручную. Сдвигаем счётчики для следующих записей.
ALTER TABLE tea_shop.customers  ALTER COLUMN customer_id RESTART WITH 6;
ALTER TABLE tea_shop.categories ALTER COLUMN category_id RESTART WITH 5;
ALTER TABLE tea_shop.brands     ALTER COLUMN brand_id    RESTART WITH 4;
ALTER TABLE tea_shop.products   ALTER COLUMN product_id  RESTART WITH 9;
ALTER TABLE tea_shop.orders     ALTER COLUMN order_id    RESTART WITH 111;

COMMIT;
