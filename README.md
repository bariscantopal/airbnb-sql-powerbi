# Istanbul Airbnb Market Analytics | SQL Server + Power BI

![Dashboard overview](powerbi/screenshots/page0_overview.png)

End-to-end analytics project on the Istanbul short-term rental market: raw CSV files are loaded into a SQL Server data warehouse (bronze, silver, gold), analysed with T-SQL and presented in a seven-page Power BI report.

**Tools:** SQL Server 2022 Express, T-SQL, Power BI Desktop (DAX, PBIP format), Git.

## 1. Business problem

Istanbul has more than 27,000 Airbnb listings. This project answers 12 questions for three audiences: **investors** (where and what to rent out), **hosts** (how to improve price and rating) and **guests** (where and when to stay at a fair price). The questions and KPI definitions are in [docs/01_business_questions.md](docs/01_business_questions.md).

## 2. Data

- **Source:** [Inside Airbnb](https://insideairbnb.com/get-the-data/), Istanbul, collected 2026-09-28 and 2026-09-29 (shown as 2026-09-25 on the site), downloaded 2026-10-30. Details: [data/README.md](data/README.md).
- **Files used:** listings, calendar, reviews, neighbourhoods.

| File | Rows | Columns |
|---|---:|---:|
| listings | 27,232 | 90 |
| calendar | 9,939,684 | 5 (no price columns in this snapshot) |
| reviews | 624,804 | 6 |
| neighbourhoods | 39 | 2 |

- **Prices** are in Turkish lira (TRY). The files show a `$` sign, but Inside Airbnb's data dictionary defines price as the local currency.
- **License and attribution:** data by Inside Airbnb. Following their data policy, the raw data is not republished here; only the download source is given. Profile: [docs/02_data_profile.md](docs/02_data_profile.md).
- **Privacy:** host names, reviewer names, profile pictures and review texts are not carried into the gold layer or Power BI. All findings are reported at an aggregate level.

## 3. Architecture

```mermaid
flowchart LR
    A[CSV files<br/>Inside Airbnb] -->|BULK INSERT<br/>bronze.load_bronze| B[Bronze<br/>raw text, 4 tables]
    B -->|clean, type, flag<br/>silver.load_silver| C[Silver<br/>6 typed tables]
    C -->|silver.run_dq_checks| Q[(etl.dq_results)]
    C -->|views| D[Gold<br/>star schema]
    D --> E[Power BI<br/>7 pages]
    B -.-> L[(etl.load_log)]
    C -.-> L
```

- **Bronze** (`sql/01_bronze/`): the CSV files loaded as-is, every column as text.
- **Silver** (`sql/02_silver/`): typed and cleaned tables with flags; one procedure reloads all six tables and logs rows and duration.
- **Gold** (`sql/03_gold/`): views and a date table in a star schema, read by Power BI.
- **etl** schema: `load_log` (every load step) and `dq_results` (quality check history).

Load results of the last full run (`EXEC etl.run_all`, 2026-12-01):

| Layer | Table | Rows | Duration (s) |
|---|---|---:|---:|
| Bronze | airbnb_neighbourhoods | 39 | 0 |
| Bronze | airbnb_listings | 27,232 | 1 |
| Bronze | airbnb_calendar | 9,939,684 | 9 |
| Bronze | airbnb_reviews | 624,804 | 3 |
| Silver | listings | 27,232 | 2 |
| Silver | listing_amenities | 796,290 | 5 |
| Silver | listing_features | 27,188 | 6 |
| Silver | calendar | 9,939,684 | 23 |
| Silver | reviews | 624,804 | 16 |
| Silver | neighbourhoods | 39 | 0 |

## 4. Data cleaning highlights

Full rules and check results: [docs/data_quality.md](docs/data_quality.md).

- **Price text to number:** `"$4,736.32"` → `DECIMAL(12,2)` by removing `$`, `,` and spaces, then `TRY_CAST`; all 24,553 non-empty prices convert.
- **Empty-string trap:** `TRY_CAST('' AS INT)` returns 0, not NULL. Every conversion wraps the value in `NULLIF(TRIM(x), '')` first, so empty text stays NULL.
- **t/f to BIT:** `host_is_superhost`, `host_identity_verified`, `has_availability`; unknown values stay NULL.
- **Amenities JSON to rows:** `OPENJSON` turns the amenities array into `silver.listing_amenities` (796,290 listing-amenity pairs), then seven flags (wifi, pool, balcony, ...) in `silver.listing_features`.
- **Collation traps:** the database collation (Turkish_CI_AS) turns `LOWER('I')` into a dotless `ı` and ignores emojis in comparisons; text rules use explicit collations.
- **Flags, not deletes:** price outliers (≤ 0 or above the 99th percentile, 38,317.80 TRY: 246 listings) are flagged with `is_price_outlier` and kept. `is_active` (12,257 listings) and `is_long_min_stay` (100+ nights, 9,907 listings) are also flags.
- **Duplicates:** `ROW_NUMBER()` keeps one row per listing and review id (no duplicates found in this snapshot).
- **Quality checks:** 11 checks after every load; last run 10 PASS, 1 WARN (2,679 listings without a price, 9.8%).
- **Excluded columns:** `host_since`, `host_response_time`, `host_response_rate`, `host_acceptance_rate`, `instant_bookable` and `neighbourhood_group` are empty in this snapshot.

## 5. Data model

![Star schema](docs/star_schema.png)

| Table | Grain | Rows |
|---|---|---:|
| `dim_listing` | one row per listing | 27,232 |
| `dim_host` | one row per host | 9,967 |
| `dim_neighbourhood` | one row per district | 39 |
| `dim_date` | one row per day (2009-2028) | 7,305 |
| `fact_calendar` | listing x day | 9,939,684 |
| `fact_calendar_monthly` | listing x month | 354,016 |
| `fact_reviews` | one row per review | 624,804 |

Design decisions:
- Listing attributes and snapshot metrics (price, scores, availability) stay in `dim_listing`; a separate fact table would be 1:1 with it.
- `listing_id` and `host_id` are Inside Airbnb's stable ids and are used as natural keys; only `dim_neighbourhood` gets a surrogate key.
- The daily calendar is large, so a monthly summary fact is also provided; both give the same revenue total (checked in `sql/03_gold/validate_gold.sql`).
- `price_quartile` is computed only for listings with a non-outlier price; otherwise 2,679 listings without a price would fall into the cheapest quartile.

Column definitions: [docs/data_dictionary.md](docs/data_dictionary.md). SQL answers to the 12 questions: `sql/04_analysis/q01` to `q12`.

## 6. Key insights

Eight findings, each with observation, evidence, so what, recommendation and limitation: [docs/insights.md](docs/insights.md). All are relationships in one snapshot, not proof of cause and effect.

**Investors**
1. **Professional hosts hold most of the supply:** hosts with 5+ listings are 13.3% of hosts but hold 55.2% of listings. → Compete on guest experience (communication, cleanliness), not on price.
2. **An unavailable day is not a booked day:** listings without a price are 9.8% of listings but hold 26.5% of unavailable days, and 87.9% of them had no review in the last year. → Remove listings without a price and inactive listings before reading unavailable-day rates.

**Hosts**
3. **The Superhost price premium is mixed:** the median price is 31.5% higher for Superhost entire homes, but Superhost private rooms are 2.8% cheaper. → Do not chase the badge first; keep a consistent standard.
4. **The first two years are the hardest:** listings of hosts with 0-21 months on Airbnb average a 4.43 rating versus 4.60-4.66 for more experienced hosts, then ratings stay flat. → Learn from experienced hosts and focus on cleanliness.
5. **Cleanliness and value separate good and poor listings:** they are the weakest sub-scores (4.57, 4.56) and show the largest gaps between high- and low-rated listings (about 1 point). → Put more weight on cleanliness and value for money.

**Guests**
6. **Larger homes are cheaper per person:** the price per person falls 22% from 2 to 4 guests, then stays flat after 6. → Groups should stay together in one home.
7. **Demand peaks in September-October:** February has the lowest share of reviews (5.7%), October the highest (10.4%). → Book early for September-October and summer.
8. **The forward calendar shows booking lead time, not seasons:** for listings with an open calendar, unavailability falls from 24.0% in October 2026 to 0.7% in August 2027, with no summer rise. → Judge busy months from review seasonality, not from the calendar.

## 7. Dashboard

Power BI report (`powerbi/airbnb_dashboard.pbip`, PBIP format: model in TMDL, report in PBIR JSON). Seven pages, one finding per page; every number is checked against the SQL analysis in [docs/validation.md](docs/validation.md) (48 of 48 numeric measures match).

![Dashboard tour](powerbi/screenshots/dashboard_tour.gif)

| Page | Audience | Finding |
|---|---|---|
| Overview | everyone | Professional hosts (13% of hosts) hold 55% of Istanbul's Airbnb listings |
| Demand and price | investor | Reviews up 35% in 2026 vs the same period of 2025 |
| Competition and regulation | investor | The top 10% of hosts hold 49% of listings; 95% of 100+ night listings lack licence info |
| Hosts | host | Superhost entire homes are 32% pricier (median) and rated 4.83 vs 4.51 |
| Guests | guest | Adalar is the priciest district (6,688 TRY); Fatih, the 2nd-largest market, costs 3,602 |
| Neighbourhood detail | everyone | Drill-through: any neighbourhood compared with Istanbul |
| Method and data | recruiter, technical reader | 10.6 million rows cleaned in SQL Server and checked against Power BI |

Interaction: page menu on the left, a Reset button per page (bookmark), right-click a neighbourhood -> Drill through -> Neighbourhood detail, and a neighbourhood tooltip page on the neighbourhood charts and maps.

![Interaction demo: drill-through, page menu and Reset](powerbi/screenshots/interaction_demo.gif)

<details>
<summary>All page screenshots</summary>

![Overview](powerbi/screenshots/page0_overview.png)
![Demand and price](powerbi/screenshots/page1_demand.png)
![Competition and regulation](powerbi/screenshots/page2_competition.png)
![Hosts](powerbi/screenshots/page3_hosts.png)
![Guests](powerbi/screenshots/page4_guests.png)
![Neighbourhood detail (drill-through, Kadikoy)](powerbi/screenshots/page5_neighbourhood_detail.png)
![Method and data](powerbi/screenshots/page6_method.png)

</details>

Measures and their formulas: [docs/measures.md](docs/measures.md). Design rules: [docs/design_system.md](docs/design_system.md). Storyboard: [docs/dashboard_storyboard.md](docs/dashboard_storyboard.md).

## 8. Performance notes

Full experiments with execution plans: [docs/performance.md](docs/performance.md).

Calendar table (9.9M rows), monthly aggregation query:

| Structure | Reads (pages) | Elapsed (ms) |
|---|---:|---:|
| Heap | 35,627 | 4,937 |
| Clustered rowstore index | 35,718 | 4,867 |
| **Clustered columnstore index (kept)** | 973 (lob) | 1,451 |

- Columnstore cut reads about 37x and time about 3.4x. The slowest analysis query (Q12a) took about 40 s on the heap (conditions of that run were not recorded) and 0.92 s with columnstore.
- On `silver.reviews`, a narrow index `(listing_id) INCLUDE (review_date)` cut a single-listing lookup from 40,911 to 3 page reads. Two other suggested indexes were tested and not added because the gain was too small.
- Loading the calendar straight into the columnstore (~24 s) is faster than loading a heap and building the index afterwards (~37 s).
- Power BI Performance Analyzer: DAX queries take milliseconds; page load time is mostly visuals waiting for each other.

## 9. How to reproduce

1. Download `listings.csv.gz`, `calendar.csv.gz`, `reviews.csv.gz` and `neighbourhoods.csv` for Istanbul from Inside Airbnb into `C:\data\airbnb\raw\` and unzip the `.gz` files.
2. One-time setup in SQL Server (SSMS):
   - `sql/00_setup/init_database.sql`, `sql/00_setup/create_etl_tables.sql`
   - `sql/01_bronze/ddl_*.sql`, `sql/02_silver/ddl_silver.sql`
   - the procedures: `sql/01_bronze/load_bronze.sql`, `sql/02_silver/load_silver.sql`, `sql/02_silver/dq_checks_silver.sql`, `sql/00_setup/run_all.sql`
3. Load everything with one command, then create the gold layer (build order in [docs/data_dictionary.md](docs/data_dictionary.md)):
   ```sql
   EXEC etl.run_all;   -- bronze.load_bronze -> silver.load_silver -> silver.run_dq_checks
   SELECT * FROM etl.load_log ORDER BY log_id DESC;
   SELECT * FROM etl.dq_results ORDER BY check_id DESC;
   ```
   Gold is made of views (plus `dim_date`), so later reloads need only `EXEC etl.run_all`.
4. Open `powerbi/airbnb_dashboard.pbip` in Power BI Desktop, point the source to your server (`.\SQLEXPRESS`, database `AirbnbDWH`) and refresh.

A full reload takes about 65 seconds on a laptop.

## 10. Limitations

- **Snapshot data:** one moment (28-29 September 2026); no past prices and no real bookings.
- **Unavailable is not booked:** an unavailable day may be booked or blocked by the host, so it is not occupancy. Revenue figures are estimates (unavailable days x listed price).
- **Price:** listed nightly price in TRY; the calendar has no price, so prices cannot change by month; cleaning and extra-guest fees are not included.
- **Reviews as demand:** not every guest writes a review, so review counts are a demand signal, not total demand.
- **Sample:** Inside Airbnb collects public listing pages; it is not Airbnb's official data.
- **Licence status:** comes from the listing's own text and does not mean a listing is legal or illegal.

## 11. Credits

Data: [Inside Airbnb](https://insideairbnb.com/), Istanbul, used under its data policy with attribution. The raw data is not included in this repository.
