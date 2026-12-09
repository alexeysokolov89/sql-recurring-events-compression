# Beyond Gaps and Islands: Compressing Recurring Events in SQL

A two-level approach to compressing recurring events in Microsoft SQL Server using T-SQL and window functions.

The algorithm groups consecutive dates into continuous islands and then combines recurring islands into periodic ranges.

## Compression Results

| Stage | Rows |
|---|---:|
| Original dataset | 532 |
| Date islands | 186 |
| Periodic ranges | 6 |

- **Row count reduction:** 98.87%
- **Compression ratio by row count:** 88.7:1

## Getting Started

- `data/tv_schedule.xlsx` — original dataset.
- `sql/01_setup.sql` — create and populate the source table.
- `sql/02_compression.sql` — execute the compression algorithm.

Run the SQL scripts sequentially in a test database.

## LinkedIn Article

- Part 1 — Compression of recurring events.
- Part 2 — Reconstruction of the original dataset (coming soon).
