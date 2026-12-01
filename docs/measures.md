# Measures

DAX measures and calculated columns of the Power BI model `powerbi/airbnb_dashboard.SemanticModel`. Formulas are copied from `_Measures.tmdl`; values are checked against SQL in [validation.md](validation.md).

## Conventions

- All measures are in the `_Measures` table.
- **Measure rule:** prices are medians (skewed distribution); ratings, review counts and rates are averages or ratios.
- **Short-term scope:** minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- **Price scope:** short-term listings with a price, price outliers (above p99, 38,317.80 TRY) excluded.
- Ratios use `DIVIDE`, which returns blank instead of an error when the denominator is zero or blank.
- Istanbul comparison measures use `REMOVEFILTERS(dim_neighbourhood)`, so they ignore the neighbourhood filter but keep every other filter.

## Contents

- [Listings and market size](#listings-and-market-size) (6)
- [Prices](#prices) (9)
- [Availability (forward calendar, 2026-09-28 to 2027-09-28)](#availability-forward-calendar-2026-09-28-to-2027-09-28) (4)
- [Reviews and seasonality](#reviews-and-seasonality) (9)
- [Hosts and regulation](#hosts-and-regulation) (8)
- [Quality and demand](#quality-and-demand) (6)
- [Neighbourhood page (drill-through)](#neighbourhood-page-drill-through) (10)
- [Calculated columns and tables](#calculated-columns-and-tables)

## Listings and market size

### Total Listings

Number of listings in the current filter context.

- Scope: All listings (27,232).
- Format: `#,0`

```dax
COUNTROWS(dim_listing)
```

### Active Listings

Listings with at least one review in the 12 months before 2026-09-28.

- Scope: All listings.
- Format: `#,0`

```dax
CALCULATE([Total Listings] , (dim_listing[is_active]) = TRUE())
```

### Active Listings Share

Active Listings / Total Listings.

- Scope: All listings.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE ( [Active Listings],[Total Listings])
```

### Listing Share

Share of the selected group (room type, minimum-stay band) in the listings shown. ALLSELECTED keeps slicer and page filters, so on the neighbourhood page it gives the share within that neighbourhood.

- Scope: All listings.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE([Total Listings],CALCULATE([Total Listings],ALLSELECTED(dim_listing)))
```

### Short-term Listing Share

Share of the neighbourhood (or neighbourhood group) in Istanbul's priced short-term listings; REMOVEFILTERS(dim_neighbourhood) in the denominator. Used on the Overview top-5 chart (Beyoglu 34.7%).

- Scope: Short-term, with a price, price outliers (above p99) excluded.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE (
    [Priced Short-Term Listings],
    CALCULATE ( [Priced Short-Term Listings], REMOVEFILTERS ( dim_neighbourhood ) )
)
```

### Priced Short-Term Listings

Number of listings in the price scope; used as the 50+ listings threshold for neighbourhood charts and as the histogram count.

- Scope: Short-term, with a price, price outliers (above p99) excluded.
- Format: `#,0`

```dax
CALCULATE([Total Listings],
    dim_listing[is_long_min_stay] = FALSE(),
    dim_listing[is_price_outlier] = FALSE(),
    NOT ISBLANK(dim_listing[price]))
```

## Prices

### Median Price

Median nightly price.

- Scope: Short-term, with a price, price outliers (above p99) excluded.
- Format: `#,0`

```dax
CALCULATE(MEDIAN(dim_listing[price]), dim_listing[is_price_outlier] = FALSE (), dim_listing[is_long_min_stay] = FALSE())
```

### Median Price Entire Home

Median Price for entire homes only.

- Scope: Short-term, with a price, price outliers (above p99) excluded.
- Format: `#,0" TRY"` (the KPI card shows 5,000 TRY)

```dax
CALCULATE([Median Price],dim_listing[room_type] = "Entire home/apt" )
```

### Superhost Premium Entire Home

(superhost median - other median) / other median, entire homes.

- Scope: Short-term, with a price, price outliers (above p99) excluded.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR superhost = CALCULATE ( [Median Price Entire Home], dim_listing[is_superhost] = TRUE())
VAR other = CALCULATE( [Median Price Entire Home],dim_listing[is_superhost] = FALSE())
RETURN
    DIVIDE ( superhost- other,other )
```

### Median Price per Person

Median of price / accommodates, entire homes. MEDIANX evaluates the ratio per listing first, then takes the median.

- Scope: Entire homes, short-term, with a price, price outliers (above p99) excluded.
- Format: `#,0`

```dax
CALCULATE(
        MEDIANX( dim_listing, DIVIDE(dim_listing[price],dim_listing[accommodates])),
        dim_listing[room_type] = "Entire home/apt" ,
        dim_listing[is_long_min_stay] = FALSE(),
        dim_listing[is_price_outlier] = FALSE(),
        NOT ISBLANK( dim_listing[price])
)
```

### Price per Person 2 Guests

Median Price per Person locked to 2-guest homes (CALCULATE replaces any outside capacity filter).

- Scope: Entire homes, price scope.
- Format: `#,0`

```dax
CALCULATE (
    [Median Price per Person],
    dim_listing[accommodates] = 2
)
```

### Price per Person 4 Guests

Same, 4-guest homes.

- Scope: Entire homes, price scope.
- Format: `#,0`

```dax
CALCULATE (
    [Median Price per Person],
    dim_listing[accommodates] = 4
)
```

### Price per Person Change 2 to 4 Guests

(4 guests - 2 guests) / 2 guests.

- Scope: Entire homes, price scope.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR TwoGuests = [Price per Person 2 Guests]
VAR FourGuests = [Price per Person 4 Guests]
RETURN
    DIVIDE ( FourGuests - TwoGuests, TwoGuests )
```

### Pool Premium per Person

Price per person premium of homes with a pool over homes without.

- Scope: Entire homes, price scope.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR withPool = CALCULATE([Median Price per Person], dim_listing[has_pool] = TRUE())
VAR withoutPool = CALCULATE([Median Price per Person], dim_listing[has_pool] = FALSE())
RETURN
    DIVIDE (withPool-withoutPool, withoutPool)
```

### Balcony Premium per Person

Same for balcony.

- Scope: Entire homes, price scope.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR withBalcony = CALCULATE ( [Median Price per Person], dim_listing[has_balcony] = TRUE () )
VAR withoutBalcony = CALCULATE ( [Median Price per Person], dim_listing[has_balcony] = FALSE () )
RETURN
    DIVIDE ( withBalcony - withoutBalcony, withoutBalcony )
```

## Availability (forward calendar, 2026-09-28 to 2027-09-28)

### Unavailable-day Rate

Unavailable calendar days / all calendar days. Ratio of sums, so every day has the same weight. Not occupancy: a day can be booked or blocked by the host.

- Scope: Listings with a price, price outliers excluded.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR unavailable =
    CALCULATE (
        SUM ( fact_calendar_monthly[unavailable_days]),
        dim_listing[is_price_outlier] = FALSE(),
        NOT ISBLANK(dim_listing[price])
    )
VAR days =
    CALCULATE (
        SUM ( fact_calendar_monthly[days_in_data]), dim_listing[is_price_outlier] = FALSE(),
        NOT ISBLANK(dim_listing[price])
    )
RETURN DIVIDE (unavailable,days)
```

### Unavailable-day Rate 50+ Listings

Unavailable-day Rate, blank for neighbourhoods with fewer than 50 listings. The Top 10 filter of the neighbourhood chart (Demand and price page) ranks by this measure, so small neighbourhoods cannot enter the list.

- Scope: Calendar days of listings with a price; neighbourhoods with 50+ listings (all listings).
- Format: `0.0%;-0.0%;0.0%`

```dax
IF ( [Total Listings] >= 50, [Unavailable-day Rate] )
```

### Available-day Rate

Available calendar days / all calendar days; same filters as Unavailable-day Rate, so the two add up to 100%.

- Scope: Listings with a price, price outliers excluded.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR available =
    CALCULATE (
        SUM ( fact_calendar_monthly[available_days] ),
        dim_listing[is_price_outlier] = FALSE (),
        NOT ISBLANK ( dim_listing[price] )
    )
VAR days =
    CALCULATE (
        SUM ( fact_calendar_monthly[days_in_data] ),
        dim_listing[is_price_outlier] = FALSE (),
        NOT ISBLANK ( dim_listing[price] )
    )
RETURN
    DIVIDE ( available, days )
```

### Available Days Next Month

Available-day Rate for October 2026 (the first full month after the snapshot).

- Scope: Same, October 2026.
- Format: `0.00%;-0.00%;0.00%`

```dax
CALCULATE (
    [Available-day Rate],
    dim_date[year_month] = "2026-10"
)
```

## Reviews and seasonality

### Reviews

Number of reviews.

- Scope: All reviews (624,804).
- Format: `#,0`

```dax
COUNTROWS( fact_reviews )
```

### Reviews 2025

Reviews in calendar year 2025.

- Scope: Reviews in 2025.
- Format: `#,0`

```dax
CALCULATE([Reviews], dim_date[year_num] = 2025)
```

### Reviews Same Period 2025

Reviews from 1 January to 28 September 2025.

- Scope: Same period as the 2026 data.
- Format: `#,0`

```dax
CALCULATE( [Reviews], DATESBETWEEN(dim_date[full_date],DATE (2025,1,1), DATE(2025,9,28)))
```

### Reviews Same Period 2026

Reviews from 1 January to 28 September 2026 (the snapshot date).

- Scope: 2026 up to the snapshot.
- Format: `#,0`

```dax
CALCULATE( [Reviews], DATESBETWEEN(dim_date[full_date],DATE (2026,1,1), DATE(2026,9,28)))
```

### Reviews Same Period

Reviews from 1 January to 28 September of the year on the chart axis (Demand and price page: 2025 vs 2026 bars).

- Scope: Reviews; needs one year in the filter context (`dim_date[year_num]`).
- Format: `#,0`

```dax
VAR y = SELECTEDVALUE ( dim_date[year_num] )
RETURN
    CALCULATE ( [Reviews], DATESBETWEEN ( dim_date[full_date], DATE ( y, 1, 1 ), DATE ( y, 9, 28 ) ) )
```

### Review Growth Same Period

(2026 - 2025) / 2025 for the same period, so a 9-month year is not compared with a 12-month year.

- Scope: Same period.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE([Reviews Same Period 2026]-[Reviews Same Period 2025],[Reviews Same Period 2025])
```

### Review Share by Month

Reviews in the month / all reviews in 2023-2025. The month filter is removed from the denominator on both month_name and month_num, because month_name is sorted by month_num.

- Scope: Reviews in 2023-2025 (full years).
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR monthReviews =
    CALCULATE (
        [Reviews],
        dim_date[year_num] >= 2023 && dim_date[year_num] <= 2025
    )
VAR allReviews =
    CALCULATE (
        [Reviews],
        dim_date[year_num] >= 2023 && dim_date[year_num] <= 2025,
        REMOVEFILTERS ( dim_date[month_name], dim_date[month_num] )
    )
RETURN
    DIVIDE ( monthReviews, allReviews )
```

### Busiest Month Share

Highest Review Share by Month over the 12 months (MAXX over all months, so the value does not depend on the month filter).

- Scope: Reviews in 2023-2025.
- Format: `0.0%;-0.0%;0.0%`

```dax
MAXX (
    ALL ( dim_date[month_name], dim_date[month_num] ),
    [Review Share by Month]
)
```

### Busiest Month

Name of the month with the highest share (TOPN 1, then the month name).

- Scope: Reviews in 2023-2025.
- Format: general

```dax
VAR topMonth =
    TOPN (
        1,
        ALL ( dim_date[month_name], dim_date[month_num] ),
        [Review Share by Month]
    )
RETURN
    MAXX ( topMonth, dim_date[month_name] )
```

## Hosts and regulation

### Total Hosts

Distinct hosts with listings in the current filter context.

- Scope: All listings.
- Format: `#,0`

```dax
DISTINCTCOUNT( dim_listing[host_id])
```

### Professional Host Share

Share of listings owned by hosts with 5+ listings.

- Scope: All listings.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE ( CALCULATE( [Total Listings], dim_listing[host_segment] = "Professional (5+ listings)"), [Total Listings])
```

### Professional Hosts Share Of Hosts

Share of hosts that have 5+ listings.

- Scope: All hosts.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE(CALCULATE([Total Hosts],dim_listing[host_segment] = "Professional (5+ listings)"), [Total Hosts])
```

### Largest Host Listings

Listings of the largest host.

- Scope: All hosts.
- Format: `0`

```dax
MAX ( dim_host[listings_in_data])
```

### TOP 10% Hosts Share

Share of listings held by the top 10% of hosts (by listings; rank from the host_rank column).

- Scope: All hosts.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR cutoff = ROUND (COUNTROWS( dim_host) * 0.1,0)
VAR topListings = CALCULATE(SUM ( dim_host[listings_in_data] ),dim_host[host_rank]<=cutoff)
VAR allListings = SUM(dim_host[listings_in_data])
RETURN
    DIVIDE (topListings,allListings)
```

### Missing License Share 100+ Nights

Share of 100+ night listings with no licence information.

- Scope: Listings with a minimum stay of 100+ nights.
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR longStayMissing =
    CALCULATE([Total Listings], dim_listing[is_long_min_stay] = TRUE(), dim_listing[license_status] = "Missing" )
VAR longStayListings =
    CALCULATE( [Total Listings], dim_listing[is_long_min_stay] = TRUE() )
RETURN DIVIDE ( longStayMissing, longStayListings)
```

### Licence Info Share Under 100 Nights

Share of short-term listings that show licence information (status is not Missing: Has number, Non-real estate or Exempt). KEEPFILTERS keeps a licence-status selection (e.g. a click on a chart), so the share stays between 0% and 100%; `+ 0` shows 0% instead of blank when no listing has licence information.

- Scope: Listings with a minimum stay under 100 nights (17,325).
- Format: `0.0%;-0.0%;0.0%`

```dax
VAR shortTerm = CALCULATE ( [Total Listings], dim_listing[is_long_min_stay] = FALSE () )
VAR withInfo =
    CALCULATE (
        [Total Listings],
        dim_listing[is_long_min_stay] = FALSE (),
        KEEPFILTERS ( dim_listing[license_status] <> "Missing" )
    )
RETURN
    DIVIDE ( withInfo + 0, shortTerm )
```

### Cumulative Listing Share

Cumulative share of listings at a host's rank (line chart on the Competition and regulation page, x axis = `dim_host[host_rank_pct]`).

- Scope: All hosts.
- Format: `0.0%;-0.0%;0.0%`

```dax
MAX ( dim_host[cumulative_listing_share] )
```

## Quality and demand

### Average Rating

Average overall rating (listings without reviews have no rating and are ignored).

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.00`

```dax
CALCULATE ( AVERAGE ( dim_listing[review_scores_rating] ), dim_listing[is_long_min_stay] = FALSE () )
```

### Reviews per Listing

Average number of reviews in the last 12 months per listing.

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.0`

```dax
CALCULATE(AVERAGE(dim_listing[number_of_reviews_ltm]),dim_listing[is_long_min_stay]=FALSE())
```

### Superhost Review Ratio

Reviews per Listing of superhosts / other hosts.

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.0"x"`

```dax
DIVIDE(
     CALCULATE( [Reviews per Listing],dim_listing[is_superhost]=TRUE()),
     CALCULATE( [Reviews per Listing],dim_listing[is_superhost]=FALSE()))
```

### New Host Rating

Average Rating of hosts in the first tenure band (0-21 months).

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.00`

```dax
CALCULATE( [Average Rating], dim_host[tenure_band_order]=1)
```

### Sub-score Average

Average of the sub-score selected from the SubScores table (SELECTEDVALUE + SWITCH), so one measure serves all six sub-scores in one chart.

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.00`

```dax
VAR selectedScore = SELECTEDVALUE ( SubScores[sub_score] )
RETURN
    CALCULATE (
        SWITCH (
            selectedScore,
            "Value", AVERAGE ( dim_listing[review_scores_value] ),
            "Cleanliness", AVERAGE ( dim_listing[review_scores_cleanliness] ),
            "Accuracy", AVERAGE ( dim_listing[review_scores_accuracy] ),
            "Location", AVERAGE ( dim_listing[review_scores_location] ),
            "Check-in", AVERAGE ( dim_listing[review_scores_checkin] ),
            "Communication", AVERAGE ( dim_listing[review_scores_communication] )
        ),
        dim_listing[is_long_min_stay] = FALSE ()
    )
```

### Sub-score Gap

Sub-score Average of listings rated 4.80+ minus listings rated below 4.50.

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.00`

```dax
VAR topRated = CALCULATE ( [Sub-score Average], dim_listing[review_scores_rating] >= 4.8 )
VAR lowRated = CALCULATE ( [Sub-score Average], dim_listing[review_scores_rating] < 4.5 )
RETURN
    topRated - lowRated
```

## Neighbourhood page (drill-through)

### Selected Neighbourhood Title

Dynamic page title. Shows the neighbourhood name when exactly one is selected; otherwise 'All neighbourhoods'.

- Scope: Neighbourhood filter.
- Format: general

```dax
"Selected neighbourhood: "
    & SELECTEDVALUE ( dim_neighbourhood[neighbourhood], "All neighbourhoods" )
```

### Selected Neighbourhood

Neighbourhood name for the tooltip page; "Istanbul" when no single neighbourhood is in context.

- Scope: Neighbourhood filter.
- Format: general

```dax
SELECTEDVALUE ( dim_neighbourhood[neighbourhood], "Istanbul" )
```

### Listings and Share

Text for the Listings KPI card on the drill-through page, e.g. "1,948 (7.2%)".

- Scope: All listings.
- Format: text

```dax
FORMAT ( [Total Listings], "#,0" ) & " (" & FORMAT ( [Neighbourhood Listing Share], "0.0%" ) & ")"
```

### Neighbourhood Listing Share

Listings of the neighbourhood / all Istanbul listings. REMOVEFILTERS(dim_neighbourhood) in the denominator; ALLSELECTED would keep the drill-through filter and give 100%.

- Scope: All listings.
- Format: `0.0%;-0.0%;0.0%`

```dax
DIVIDE ( [Total Listings], CALCULATE([Total Listings],REMOVEFILTERS(dim_neighbourhood)))
```

### Total Listings Istanbul

Total Listings with the neighbourhood filter removed.

- Scope: All listings.
- Format: `#,0`

```dax
CALCULATE([Total Listings],REMOVEFILTERS(dim_neighbourhood))
```

### Median Price Istanbul

Median Price with the neighbourhood filter removed.

- Scope: Short-term, with a price, price outliers (above p99) excluded.
- Format: `#,0`

```dax
CALCULATE( [Median Price], REMOVEFILTERS(dim_neighbourhood))
```

### Unavailable-day Rate Istanbul

Unavailable-day Rate with the neighbourhood filter removed.

- Scope: Listings with a price, price outliers excluded.
- Format: `0.0%;-0.0%;0.0%`

```dax
CALCULATE([Unavailable-day Rate], REMOVEFILTERS(dim_neighbourhood))
```

### Average Rating Istanbul

Average Rating with the neighbourhood filter removed.

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.00`

```dax
CALCULATE([Average Rating], REMOVEFILTERS(dim_neighbourhood))
```

### Reviews per Listing Istanbul

Reviews per Listing with the neighbourhood filter removed.

- Scope: Short-term: minimum stay under 100 nights (`is_long_min_stay = FALSE`).
- Format: `0.0`

```dax
CALCULATE( [Reviews per Listing], REMOVEFILTERS(dim_neighbourhood))
```

### Review Share by Month Istanbul

Review Share by Month with the neighbourhood filter removed; second line on the seasonality chart.

- Scope: Reviews in 2023-2025.
- Format: `0.0%;-0.0%;0.0%`

```dax
CALCULATE( [Review Share by Month], REMOVEFILTERS(dim_neighbourhood))
```

## Calculated columns and tables

### dim_host[host_rank]

Rank of each host by number of listings (1 = largest). Ties are broken by the smaller host_id, so every host has a unique rank. Used by TOP 10% Hosts Share.

```dax
VAR myListings = dim_host[listings_in_data]
VAR myId = dim_host[host_id]
RETURN
    COUNTROWS (
        FILTER (
            dim_host,
            dim_host[listings_in_data] > myListings
                || ( dim_host[listings_in_data] = myListings && dim_host[host_id] < myId )
        )
    ) + 1
```

### dim_host[cumulative_listing_share]

Share of all listings held by hosts ranked at or above this host (concentration curve).

```dax
VAR myRank = dim_host[host_rank]
VAR runningTotal =
    SUMX (
        FILTER ( dim_host, dim_host[host_rank] <= myRank ),
        dim_host[listings_in_data]
    )
VAR total = SUM ( dim_host[listings_in_data] )
RETURN
    DIVIDE ( runningTotal, total )
```

### dim_host[host_rank_pct]

Rank as a share of all hosts (x axis of the concentration curve).

```dax
DIVIDE ( dim_host[host_rank], COUNTROWS ( dim_host ) )
```

### dim_host[tenure_band_order] (hidden) and dim_host[tenure_band]

Host tenure quartiles, with the same cut-offs as SQL Q7 (21, 46, 82 months). `tenure_band` is sorted by `tenure_band_order`.

```dax
tenure_band_order =
SWITCH (
    TRUE (),
    dim_host[host_tenure_months] <= 21, 1,
    dim_host[host_tenure_months] <= 46, 2,
    dim_host[host_tenure_months] <= 82, 3,
    4
)

tenure_band =
SWITCH (
    dim_host[tenure_band_order],
    1, "0-21 months",
    2, "22-46 months",
    3, "47-82 months",
    4, "83+ months"
)
```

### dim_listing[price_bin]

Lower bound of a fixed 1,000 TRY price bin, for the price histogram on the neighbourhood page. Fixed bins keep neighbourhoods comparable. Listings without a price get no bin.

```dax
IF (
    ISBLANK ( dim_listing[price] ),
    BLANK (),
    FLOOR ( dim_listing[price], 1000 )
)
```

### SubScores (calculated table)

Six rating sub-scores as rows, so Sub-score Average and Sub-score Gap can be shown in one chart. Not related to other tables; `sub_score` is sorted by `sort_order`.

```dax
DATATABLE (
    "sub_score", STRING,
    "sort_order", INTEGER,
    {
        { "Value", 1 },
        { "Cleanliness", 2 },
        { "Accuracy", 3 },
        { "Location", 4 },
        { "Check-in", 5 },
        { "Communication", 6 }
    }
)
```

### dim_neighbourhood[neighbourhood_rank] (hidden), [neighbourhood_group_order] (hidden) and [neighbourhood_group]

Neighbourhoods ranked by Priced Short-Term Listings; the top 5 keep their name, the rest become "Other" (Overview chart: top 5 + rest). `neighbourhood_group` is sorted by `neighbourhood_group_order`, so the bars follow the rank and "Other" comes last.

```dax
neighbourhood_rank =
RANKX ( ALL ( dim_neighbourhood ), [Priced Short-Term Listings], , DESC, DENSE )

neighbourhood_group_order =
IF ( dim_neighbourhood[neighbourhood_rank] <= 5, dim_neighbourhood[neighbourhood_rank], 6 )

neighbourhood_group =
IF ( dim_neighbourhood[neighbourhood_rank] <= 5, dim_neighbourhood[neighbourhood], "Other" )
```

### dim_neighbourhood[neighbourhood_lat] and [neighbourhood_long]

Centre of each neighbourhood: the average latitude and longitude of its listings. The Overview map uses these coordinates instead of geocoding the name (geocoding placed "Fatih" on a village of the same name outside the city). FILTER over ALL(dim_listing) avoids context transition, so there is no circular dependency with `neighbourhood_rank`.

```dax
neighbourhood_lat =
VAR k = dim_neighbourhood[neighbourhood_key]
RETURN
    AVERAGEX ( FILTER ( ALL ( dim_listing ), dim_listing[neighbourhood_key] = k ), dim_listing[latitude] )

neighbourhood_long =
VAR k = dim_neighbourhood[neighbourhood_key]
RETURN
    AVERAGEX ( FILTER ( ALL ( dim_listing ), dim_listing[neighbourhood_key] = k ), dim_listing[longitude] )
```

### dim_listing[room_type_group] and [room_type_group_order] (hidden)

Hotel rooms and shared rooms (1.6% of listings together) are grouped as "Other" for the Overview room type bar.

```dax
room_type_group =
IF ( dim_listing[room_type] IN { "Hotel room", "Shared room" }, "Other", dim_listing[room_type] )

room_type_group_order =
SWITCH ( dim_listing[room_type], "Entire home/apt", 1, "Private room", 2, 3 )
```

### dim_listing[superhost_label]

"Superhost" or "Other host", used as the legend of the superhost price chart (Hosts page) instead of TRUE/FALSE.

```dax
superhost_label =
IF ( dim_listing[is_superhost], "Superhost", "Other host" )
```
