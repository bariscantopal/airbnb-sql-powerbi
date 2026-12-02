# Insights: from numbers to recommendations

Eight findings from the Istanbul snapshot (Inside Airbnb, scraped 2026-09-28), grouped by stakeholder. Each finding follows the same four parts, plus a limitation:

- **Observation**: what the data shows
- **Evidence**: which query and how many listings
- **So what**: why it matters
- **Recommendation**: what to do
- **Limitation**: what the data cannot tell us

All findings describe relationships in one snapshot. None of them proves cause and effect.

---

## Investors

### 1. Professional hosts hold most of the supply

- **Observation:** Hosts with 5 or more listings are 13.3% of hosts (1,327) but hold 55.2% of listings (15,026). The top 10% of hosts (997) hold 49% of listings; the largest host alone runs 347 listings (1.3%).
- **Evidence:** Q4, `sql/04_analysis/q04_host_concentration.sql`; 9,967 hosts, 27,232 listings.
- **So what:** Most listings are run by professionals. A new investor competes with established businesses that already have their pricing, photos and review management in place.
- **Recommendation:** Do not compete on price. Stand out on guest experience, especially communication and cleanliness (see finding 5).
- **Limitation:** Listing count is not profit or occupancy. The data does not show that professional hosts earn more, only that they hold more listings.

### 2. An unavailable day is not a booked day

- **Observation:** Listings without a price are 9.8% of listings (2,679) but hold 26.5% of all unavailable calendar days. 87.9% of them had no review in the last 12 months, versus 51.1% of listings with a price. Many unavailable days are most likely blocked by the host, not booked.
- **Evidence:** Q2c, `sql/04_analysis/q02_unavailable_rate.sql` (`gold.fact_calendar` + `gold.dim_listing`, 9.9M calendar days). For this reason Q2a and Q2b use priced days only.
- **So what:** The unavailable-day rate does not show for certain that a listing is booked. A host who simply did not open the calendar also creates unavailable days, so the raw rate overstates demand.
- **Recommendation:** Remove listings without a price and inactive listings before reading unavailable-day rates. In this project, using priced days only lowers the overall rate from 21.4% to 17.5%.
- **Limitation:** The data does not record why a day is unavailable (booking or host block). "Most likely blocked" is an inference, not a measured fact.

---

## Hosts

### 3. The Superhost price premium is mixed

- **Observation:** Among short-term listings (minimum stay under 100 nights, 17,325 listings), 33% belong to Superhosts, and Superhost listings have about 2.3 times as many reviews. Their median price is 38.2% higher, but part of this is room-type mix: 85% of Superhost listings are entire homes, versus 65% for other hosts. With room type held constant, the premium exists only for entire homes (median 5,761 vs 4,383 TRY, +31.5%); Superhost private rooms are slightly cheaper (3,088 vs 3,177 TRY, -2.8%).
- **Evidence:** Q6, `sql/04_analysis/q06_superhost.sql` (Q6b: share and reviews of short-term listings; Q6d and Q6e: median prices of listings with a price, outliers excluded).
- **So what:** Being a Superhost does not by itself make a listing more expensive. Hosts who have been on Airbnb for a long time and have high ratings are the ones who can become Superhosts, and they may already charge more.
- **Recommendation:** New hosts should not chase the badge first. They should keep their own standard and serve guests as well as possible.
- **Limitation:** Correlation, not causation. The data cannot separate the effect of the badge from the effect of larger or better homes. Price is the listed price, not earnings; occupancy is unknown.

### 4. The first two years are the hardest

- **Observation:** When short-term hosts are split into four equal groups by tenure, only the newest group (0-21 months) falls behind: average rating 4.43 versus about 4.60, and 7.2 reviews per listing versus about 12.5. After 21 months, ratings and reviews stay flat; more experience does not keep improving them.
- **Evidence:** Q7, `sql/04_analysis/q07_host_tenure.sql` (NTILE(4) tenure quartiles, `dim_listing` + `dim_host`, short-term listings).
- **So what:** New hosts are new to the market and are more likely to make beginner mistakes.
- **Recommendation:** In their first two years, new hosts should learn from experienced hosts and pay extra attention to cleanliness.
- **Limitation:** New hosts naturally have fewer reviews because their listings have been online for a shorter time. With few reviews, ratings also vary more.

### 5. Cleanliness and value separate good and poor listings

- **Observation:** Of the six rating sub-scores, the weakest are value (4.56) and cleanliness (4.57); the strongest is communication (4.76). When listings with a high overall rating (4.80+) are compared with low-rated ones (below 4.50), the largest gaps are in the same two areas: cleanliness 1.02 and value 1.01 points. The smallest gap is location (0.66).
- **Evidence:** Q8, `sql/04_analysis/q08_sub_scores.sql` (Q8a: 13,504 rated listings; Q8b: sub-score gaps by overall rating band).
- **So what:** Communication and location rarely cost a listing points. Value and cleanliness decide whether a listing ends up with a high or a low rating.
- **Recommendation:** Hosts should put more weight on cleanliness and on value for money.
- **Limitation:** Sub-scores move together; a happy guest tends to rate everything high. The data shows which area separates good and poor listings, not that cleanliness raises the overall rating. Most scores are above 4.5, so the differences sit in a narrow range.

---

## Guests

### 6. Larger homes are cheaper per person

- **Observation:** For entire homes, the nightly price per person falls by 22% from a capacity of 2 guests to 4 guests. Above 6 guests, the price per person stays roughly flat.
- **Evidence:** Q11, `sql/04_analysis/q11_capacity_price.sql` (entire homes, short-term, outliers excluded, 11,916 listings; price per person = nightly price / capacity).
- **So what:** As a home's capacity grows, the price per person usually falls, and at worst stays the same.
- **Recommendation:** A group should stay together in one home where possible to get a lower price per person.
- **Limitation:** Capacity is the maximum number of guests in the listing. If the home is not filled, the saving is smaller. Prices are listed prices; cleaning fees and extra-guest fees are not in the data.

### 7. Demand peaks in September-October, not in winter

- **Observation:** In 2023-2025, February has the smallest share of reviews (5.7%) and January-March is the quietest period overall (5.7-6.5%). The peak is September-October (9.8% and 10.4%). Summer months are also busy but not the peak (8.6-9.5%).
- **Evidence:** `gold.fact_reviews` + `gold.dim_date`, reviews from three full years (2023-2025), share of reviews by month. Shown on the Guests page of the dashboard.
- **So what:** Demand is lowest in winter, especially February, and highest in September-October; summer is also busy.
- **Recommendation:** There is no need to rush bookings for winter. Book early for September-October and for summer.
- **Limitation:** A review is a trace left after a stay, not the stay itself. Not every guest writes one and reviews arrive a few days after check-out, so this is a rough indicator of demand.

### 8. The forward calendar shows booking lead time, not seasons

- **Observation:** For listings with a price whose calendar is open until September 2027 (17,794 listings), the unavailable-day rate is 24.0% in October 2026, the first full month, and falls every month to 0.7% in August 2027, the last full month (September 2026 and September 2027 are partial and not used). There is no summer rise. Across all listings with a price, the rate instead jumps at the 6- and 9-month marks (March to April 2027: 10.5% to 14.0%; June to July 2027: 16.3% to 27.0%), because many hosts open their calendar only 3, 6 or 9 months ahead and later days show as unavailable.
- **Evidence:** Q12, `sql/04_analysis/q12_monthly_availability.sql` (Q12a all priced listings, Q12b listings with a 12-month calendar); `gold.fact_calendar_monthly`.
- **So what:** The closer the dates, the higher the unavailable-day rate, because most bookings are made as the dates approach. Far-away months look empty even if they will be busy.
- **Recommendation:** To judge how busy a month will be, use the seasonality measured from reviews (finding 7), not the forward calendar.
- **Limitation:** One snapshot (2026-09-28). Booking lead time cannot be measured exactly without repeating the snapshot on other dates.
