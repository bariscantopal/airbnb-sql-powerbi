# Validation: Power BI vs SQL

Every number on the dashboard was checked against the SQL analysis queries in `sql/04_analysis` before it was used on a report page.

- Data snapshot: 2026-09-28
- Power BI model: `powerbi/airbnb_dashboard.SemanticModel` (measures in `_Measures.tmdl`)
- SQL source: result blocks at the end of each `sql/04_analysis/qNN_*.sql` file, run on `AirbnbDWH` (gold layer)

## Method

1. Each measure was written in Power BI and placed on a temporary test card (single values) or test table (values by group: room type, neighbourhood, month, capacity, band).
2. The value was compared with the matching SQL result.
3. **Match rule:** the two values are equal at the precision shown on the dashboard (whole TRY for prices, 0.1% for rates, 0.01 for ratings).
4. Measures that must ignore a filter (for example the Istanbul comparisons on the neighbourhood page) were also tested with a neighbourhood filter applied, to check that the value does not change.

## Results

### Market size and listings

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Total Listings | 27,232 | 27,232 | q04 Q4a (total) | ✓ |
| Active Listings | 12,257 | 12,257 | ad-hoc query (see note 4) | ✓ |
| Active Listings Share | 45.0% | 45.0% | 12,257 / 27,232 | ✓ |
| Listing Share (room type) | 67.4 / 31.0 / 1.0 / 0.6% | 67.4 / 31.0 / 1.0 / 0.6% | q01 Q1a | ✓ |
| Listing Share (minimum-stay band) | 58.4 / 4.4 / 0.8 / 36.4% | 15,906 / 1,208 / 211 / 9,907 of 27,232 | q05 Q5b | ✓ |
| Priced Short-Term Listings | 16,570 | 16,570 | q10 Q10a | ✓ |
| Short-term Listing Share (top 5 + Other) | Beyoglu 34.7%, Fatih 18.5%, Sisli 12.8%, Kadikoy 6.4%, Besiktas 5.0%, Other 22.5% | 34.73, 18.50, 12.81, 6.40, 5.03; rest 22.53 | q10 Q10b | ✓ |

### Prices

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Median Price | 4,411 | 4,411.34 | q01 Q1b | ✓ |
| Median Price Entire Home | 5,000 | 5,000 | q01 Q1c | ✓ |
| Median Price by neighbourhood | Adalar 6,688; Beyoglu 4,512; Fatih 3,602 | 6,688; 4,511.585; 3,602.435 | q10 Q10a | ✓ |
| Superhost Premium Entire Home | 31.5% | 5,761.23 vs 4,382.5 = +31.5% | q06 Q6d | ✓ |
| Median Price per Person (by capacity) | 2 guests 1,638; 4 guests 1,275 | 1,637.56; 1,274.88 | q11 | ✓ |
| Price per Person 2 Guests | 1,638 | 1,637.56 | q11 | ✓ |
| Price per Person 4 Guests | 1,275 | 1,274.88 | q11 | ✓ |
| Price per Person Change 2 to 4 Guests | -22.1% | -22.1% | q11 (computed) | ✓ |
| Pool Premium per Person | 12.3% | 1,475.31 vs 1,313.77 = +12.3% | q09 Q9c | ✓ |
| Balcony Premium per Person | 11.0% | 1,436.78 vs 1,294.28 = +11.0% | q09 Q9c | ✓ |

### Availability (forward calendar)

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Unavailable-day Rate | 17.5% | 17.5% | q02 | ✓ |
| Unavailable-day Rate (Beyoglu) | 19.0% | 19.0% | q02 Q2b | ✓ |
| Available-day Rate | 82.5% | 82.5% (100 - 17.5; Q12a pooled) | q02, q12 Q12a | ✓ |
| Available Days Next Month (October 2026) | 75.25% | 75.25% | q12 Q12a | ✓ |
| Unavailable-day Rate 50+ Listings (top 10 chart) | Kadikoy 25.2, Sile 24.4, Adalar 21.6, Umraniye 20.1, Beyoglu 19.0, Besiktas 18.6, Maltepe 18.5, Uskudar 17.8, Sisli 17.2, Beykoz 16.6% | same (Gungoren, 44 listings, left out) | q02 Q2b | ✓ |

### Reviews and seasonality

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Reviews | 624,804 | 624,804 | q03 Q3a (total) | ✓ |
| Reviews 2025 | 152,983 | 152,983 | q03 Q3a | ✓ |
| Reviews Same Period 2025 | 107,613 | 107,613 | q03 Q3b | ✓ |
| Reviews Same Period 2026 | 145,134 | 145,134 | q03 Q3b | ✓ |
| Reviews Same Period (by year, chart) | 2025: 107,613; 2026: 145,134 | 107,613; 145,134 | q03 Q3b | ✓ |
| Review Growth Same Period | 34.9% | 34.87% | q03 Q3b | ✓ |
| Review Share by Month (12 months) | Jan 6.5% ... Feb 5.7% ... Oct 10.4% | 6.52 ... 5.68 ... 10.36 | q12 Q12c | ✓ |
| Busiest Month | October | October | q12 Q12c | ✓ |
| Busiest Month Share | 10.4% | 10.36% | q12 Q12c | ✓ |

### Hosts and regulation

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Total Hosts | 9,967 | 9,967 | q04 Q4b | ✓ |
| Professional Host Share | 55.2% | 55.18% | q04 Q4c | ✓ |
| Professional Hosts Share Of Hosts | 13.3% | 1,327 / 9,967 = 13.3% | q04 Q4c | ✓ |
| Largest Host Listings | 347 | 347 | q04 Q4a | ✓ |
| Top 10% Hosts Share | 49.0% | 49.03% | q04 Q4b | ✓ |
| Missing Licence Share 100+ Nights | 95.2% | 95.24% | q05 Q5b | ✓ |
| Licence Info Share Under 100 Nights | 99.5% | 99.46% | q05 Q5c | ✓ |

### Quality and demand

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Average Rating | 4.60 | 4.60 | q10 Q10e-1 | ✓ |
| Reviews per Listing | 11.0 | 11.00 | q10 Q10e-1 | ✓ |
| Superhost Review Ratio | 2.3x | 17.63 / 7.73 = 2.3 | q06 Q6b | ✓ |
| New Host Rating | 4.43 | 4.43 | q07 (quartile 1) | ✓ |
| Sub-score Average (6 sub-scores) | value 4.56 ... communication 4.76 | same | q08 Q8a | ✓ |
| Sub-score Gap (6 sub-scores) | cleanliness 1.02, value 1.01, accuracy 0.96 ... | 1.02, 1.01, 0.95 ... | q08 Q8b | ✓ (see note 1) |

### Neighbourhood page: Istanbul comparisons

Tested in a neighbourhood table: the Istanbul value must be the same in every row, and must not change when one neighbourhood is selected.

| Measure | Power BI | SQL | Source | Match |
|---|---|---|---|---|
| Total Listings Istanbul | 27,232 | 27,232 | q04 Q4a | ✓ |
| Neighbourhood Listing Share (Beyoglu) | 7,447 / 27.3% | 7,447 / 27,232 = 27.3% | q02 Q2b | ✓ |
| Median Price Istanbul | 4,411 | 4,411.34 | q01 Q1b | ✓ |
| Unavailable-day Rate Istanbul | 17.5% | 17.5% | q02 | ✓ |
| Average Rating Istanbul | 4.60 | 4.60 | q10 Q10e-1 | ✓ |
| Average Rating (Beyoglu) | 4.65 | 4.65 | q10 Q10e-2 | ✓ |
| Reviews per Listing Istanbul | 11.0 | 11.00 | q10 Q10e-1 | ✓ |
| Reviews per Listing (Beyoglu) | 14.6 | 14.58 | q10 Q10e-2 | ✓ |
| Review Share by Month Istanbul | same as Q12c with Fatih selected | 6.52 ... 10.36 | q12 Q12c | ✓ |

### Functional checks (no SQL number)

| Item | Check | Result |
|---|---|---|
| Selected Neighbourhood Title | One neighbourhood selected: "Selected neighbourhood: Fatih". None or several: "All neighbourhoods" | ✓ |
| Neighbourhood chart filter (50+ listings) | Visual filter on Priced Short-Term Listings >= 50 leaves 27 neighbourhoods; Adalar highest (6,688) | ✓ |
| `price_bin` column | 1,000 TRY bins; Fatih: the median (3,602) falls in the 3,000 bin; total 16,570 | ✓ |
| Cumulative Listing Share | Line on the Competition and regulation page crosses the 49% line (Top 10% Hosts Share) at 10% of hosts | ✓ |
| Listings and Share | Drill-through to Kadikoy: "1,948 (7.2%)" (1,948 / 27,232 = 7.15%, q02 Q2b) | ✓ |
| Selected Neighbourhood | Tooltip page title: neighbourhood name; "Istanbul" when none is selected | ✓ |
| Drill-through filter | Right-click Kadikoy on the Demand and price page -> Neighbourhood detail: median 3,796 (q10 Q10a), unavailable 25.2%, rating 4.61, 20.8 reviews per listing (q10 Q10e-2: 20.76) | ✓ |
| `superhost_label` column | Hosts page chart: entire homes 5,761 vs 4,383, private rooms 3,088 vs 3,177 (q06 Q6d, Q6e) | ✓ |

## Notes

1. **Sub-score Gap, accuracy:** Power BI 0.96, SQL 0.95. The SQL gap is computed from averages already rounded to two decimals (4.90 - 3.95); Power BI subtracts the unrounded averages. The difference is rounding only.
2. **Available Days Next Month:** the Power BI measure excludes price outliers (same filters as Unavailable-day Rate, so the two rates add up to 100%); Q12a does not. Both give 75.25% for October 2026.
3. **Median Price:** SQL uses `PERCENTILE_CONT(0.5)`, Power BI uses `MEDIAN` / `MEDIANX`. Both interpolate between the two middle values, so results are identical.
4. **Active Listings:** no `sql/04_analysis` file has a result block for this number; it was checked with the query below (active = at least one review in the 12 months before 2026-09-28).

   ```sql
   SELECT COUNT(*) AS active_listings,
          CAST(100.0 * COUNT(*) / (SELECT COUNT(*) FROM gold.dim_listing) AS DECIMAL(5,2)) AS active_pct
   FROM gold.dim_listing
   WHERE is_active = 1;
   -- Result: 12257, 45.01
   ```

## Summary

**48 of 48 numeric measures match SQL** at dashboard precision (one rounding note), plus 8 functional checks passed.
