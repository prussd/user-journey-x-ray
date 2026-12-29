# SQL

Запросы написаны для PostgreSQL. Чтобы повторить расчёты, скачайте четыре исходных файла с Kaggle (см. главный README) в `data/raw/`.

Создайте новую пустую базу `user_journey_xray`. Запускайте подготовку из корня проекта через psql, поскольку в файле используются команды \copy с относительными путями. Укажите пользователя PostgreSQL, установленного у вас, если он отличается от postgres.

```powershell
psql -U postgres -d user_journey_xray -v ON_ERROR_STOP=1 -f sql/00_prepare_data.sql
```

Подготовка загружает CSV, удаляет точные дубли событий, восстанавливает историю категорий и наличия, сопоставляет свойства по времени события и создаёт индексы. Ожидаемое число событий — 2 755 641. Для расчётов используется UTC, кроме сегментов возврата после первого дня (UTC+3).

После подготовки запросы 01–11 можно открыть в pgAdmin или выполнить через psql. Сохраняйте выгрузки под соответствующими именами в `data/processed/`. Например:

```powershell
psql -U postgres -d user_journey_xray --csv -v ON_ERROR_STOP=1 -f sql/01_weekly_funnel.sql -o data/processed/weekly_funnel.csv
```

| Запрос | Выгрузка |
|---|---|
| 01_weekly_funnel.sql | weekly_funnel.csv |
| 02_weekly_funnel_by_category.sql | weekly_funnel_by_category.csv |
| 03_weekly_assortment.sql | weekly_assortment.csv |
| 04_june_visitor_overlap.sql | june_visitor_overlap.csv |
| 05_availability_first_view.sql | availability_counts.csv |
| 06_weekly_cohort_retention.sql | weekly_cohort_retention.csv |
| 07_weekday_weekend.sql | weekday_weekend.csv |
| 08_weekly_funnel_by_user_segment.sql | weekly_funnel_by_user_segment.csv |
| 09_retention_by_segment.sql | retention_by_segment.csv |
| 10_category_availability_funnel.sql | category_availability_funnel.csv |
| 11_availability_windows.sql | availability_windows.csv |

`weekly_category_assortment_funnel.csv` строится в EDA-ноутбуке из недельной воронки по категориям и снимков ассортимента.
