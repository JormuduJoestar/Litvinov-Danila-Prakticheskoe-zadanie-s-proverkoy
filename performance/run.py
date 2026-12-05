"""Сравниваем время sql/03_cte.sql до и после индекса. Нужны Python 3 и psql."""
import argparse
import csv
import json
from pathlib import Path
import re
from statistics import median
import subprocess


ROOT = Path(__file__).resolve().parent
CREATE_INDEX = """
CREATE INDEX orders_sale_date_idx
ON tea_shop.orders (ordered_at) INCLUDE (order_id)
WHERE status_code IN ('paid', 'shipped');
"""
DROP_INDEX = "DROP INDEX tea_shop.orders_sale_date_idx;"
EXPLAIN = "EXPLAIN (ANALYZE, BUFFERS, TIMING OFF, SUMMARY ON)\n"
RUNS = 7


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", required=True, help="имя тестовой БД или строка подключения")
    parser.add_argument("--psql", default="psql", help="путь к psql")
    parser.add_argument("--out", type=Path, required=True, help="новый каталог для результатов")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)

    def query(statement):
        result = subprocess.run(
            [args.psql, "-X", "-qAt", "-v", "ON_ERROR_STOP=1", "-d", args.db],
            input="SET client_encoding TO 'UTF8';\n" + statement,
            stdout=subprocess.PIPE,
            encoding="utf-8",
            check=True,
        )
        return result.stdout

    sql = (ROOT.parent / "sql" / "03_cte.sql").read_text(encoding="utf-8-sig")
    existing = query("SELECT to_regclass('tea_shop.orders_sale_date_idx') IS NOT NULL;")
    if existing.strip() != "f":
        parser.error("В тестовой базе уже есть индекс orders_sale_date_idx")

    settings = query("""
        SELECT version();
        SELECT name || '=' || setting FROM pg_settings
        WHERE name IN ('block_size', 'shared_buffers', 'work_mem', 'random_page_cost',
                       'seq_page_cost', 'max_parallel_workers_per_gather', 'jit')
        ORDER BY name;
        SELECT 'orders=' || COUNT(*) FROM tea_shop.orders;
        SELECT 'order_items=' || COUNT(*) FROM tea_shop.order_items;
        SELECT 'products=' || COUNT(*) FROM tea_shop.products;
        SELECT 'payments=' || COUNT(*) FROM tea_shop.payments;
        SELECT 'november_sales_orders=' || COUNT(*) FROM tea_shop.orders
        WHERE status_code IN ('paid','shipped')
        AND ordered_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
        AND ordered_at < TIMESTAMPTZ '2026-12-01 00:00:00+00';
    """)
    (args.out / "environment.txt").write_text(settings, encoding="utf-8")

    before = query(sql)
    samples = []

    def measure(phase):
        # Первый запуск прогревает кеш и не входит в замеры.
        query(EXPLAIN + sql)
        phase_samples = []
        for run in range(1, RUNS + 1):
            plan = query(EXPLAIN + sql)
            elapsed = float(re.search(r"^Execution Time: ([0-9.]+) ms$", plan, re.M)[1])
            phase_samples.append((elapsed, plan))
            samples.append((phase, run, elapsed))
        representative = sorted(phase_samples, key=lambda sample: sample[0])[RUNS // 2]
        (args.out / f"{phase}.txt").write_text(representative[1], encoding="utf-8")
        return median(elapsed for elapsed, _ in phase_samples)

    baseline_ms = measure("before")
    query(CREATE_INDEX)
    try:
        index_bytes = int(query("SELECT pg_relation_size('tea_shop.orders_sale_date_idx');"))
        optimized_ms = measure("after")
        after = query(sql)
        if before != after:
            raise RuntimeError("Результаты исходного запроса и запроса с индексом разошлись")
    finally:
        query(DROP_INDEX)

    (args.out / "top5.txt").write_text(before, encoding="utf-8")
    with (args.out / "timings.csv").open("w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)
        writer.writerow(["phase", "run", "execution_ms"])
        writer.writerows(samples)
    summary = {
        "runs_per_phase": RUNS,
        "baseline_median_ms": baseline_ms,
        "indexed_median_ms": optimized_ms,
        "index_size_bytes": index_bytes,
        "results_equal": True,
    }
    (args.out / "summary.json").write_text(
        json.dumps(summary, indent=2) + "\n", encoding="utf-8"
    )


if __name__ == "__main__":
    main()

