# Практическое задание с проверкой. Литвинов Данила

**Интернет-магазин чая**

Литвинов Данила Дмитриевич

Базы данных, 2026/2027 учебный год, модули 1 и 2

В проекте можно посмотреть, какие товары принесли больше всего выручки за ноябрь, у каких заказов есть оплата и сколько каждый покупатель потратил за всё время. Для отчётов беру заказы в статусах `paid` и `shipped` и смотрю на дату оформления по UTC. Цены для расчёта берутся из позиций заказа. Имена покупателей и другие примеры вымышлены.

## Файлы проекта

- [Отчёт](docs/report.docx) с разбором нормализации, результатами запросов и объяснением плана PostgreSQL.
- [ER-диаграмма](diagrams/er.png), её [исходник DBML](diagrams/er.dbml), [DDL магазина](sql/01_schema.sql) и [демоданные](sql/02_demo_data.sql).
- Три запроса. [Выручка по товарам](sql/03_cte.sql), [заказы и оплаты](sql/04_join.sql), [история покупок](sql/05_windows.sql).
- [Схема «звезда»](diagrams/star.png), её [исходник DBML](diagrams/star.dbml), [DDL витрины](sql/06_star.sql), [загрузка](sql/07_star_load.sql) и [проверки](sql/08_verify.sql).

## Как запустить

Нужны PostgreSQL 12 или новее и клиент `psql`. Запустите команды из папки проекта. Для подключения можно использовать `PGHOST`, `PGPORT` и `PGUSER`. SQL-файлы сохранены в UTF-8. Если клиент использует другую кодировку, задайте `PGCLIENTENCODING=UTF8`.

```sh
createdb --encoding=UTF8 --template=template0 tea_demo
psql -X -v ON_ERROR_STOP=1 -d tea_demo -f sql/01_schema.sql -f sql/02_demo_data.sql
psql -X -v ON_ERROR_STOP=1 -d tea_demo -f sql/03_cte.sql -f sql/04_join.sql -f sql/05_windows.sql
psql -X -v ON_ERROR_STOP=1 -d tea_demo -f sql/06_star.sql -f sql/07_star_load.sql -f sql/08_verify.sql
```

Если уже есть пустая база, используйте её имя вместо `tea_demo`. В pgAdmin можно открыть те же файлы в Query Tool и выполнить по порядку. Чтобы повторно загрузить витрину и проверить итог, достаточно выполнить `07_star_load.sql` и `08_verify.sql`.

После запуска в списке должно быть 10 заказов, в том числе два без оплаты. Ноябрьская выручка составляет 11 160 ₽ по 13 позициям и 18 упаковкам. За все даты в витрине должно быть 17 позиций, 23 упаковки и 13 980 ₽ выручки.

## Как повторить замер

Для эксперимента нужна отдельная пустая база и Python 3. Скрипт выполняет тот же запрос на 240 000 заказов до и после добавления индекса, сохраняет планы и сверяет топ-5. Укажите новую папку для результатов.

```sh
createdb --encoding=UTF8 --template=template0 tea_perf
psql -X -v ON_ERROR_STOP=1 -d tea_perf -f sql/01_schema.sql -f performance/01_data.sql
python performance/run.py --db tea_perf --out results-local
```

В сохранённом прогоне на PostgreSQL 17.7 медиана снизилась с 189,454 до 153,930 мс. По таблице заказов план перешёл с последовательного сканирования на поиск по индексу. Выдача совпала. [План до индекса](performance/results/before.txt), [план с индексом](performance/results/after.txt), [все замеры](performance/results/timings.csv).
