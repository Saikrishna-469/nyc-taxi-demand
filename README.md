# NYC Taxi Demand — Where the Cabs Are Needed, and When

**One-line pitch:** 10.7 million yellow-taxi trips from Q3 2025, analysed to tell a fleet operator where to position cabs, which shifts to staff, and what the fare structure really costs riders.

> 🚧 **Work in progress this week.** This project is being built in public, one stage a day. Day 4 (today): zones and tipping analysis (`sql/05_zones.sql`, `sql/04_tipping.sql`) with the first charts in `images/` and findings below. See the roadmap at the bottom for what's landing next.

## The business problem

A taxi fleet operator (or the TLC) has to decide **where to position cabs, which shifts to staff, and whether the fare structure is fair**. Get positioning wrong and drivers cruise empty while riders wait at JFK at 11pm; get the fare structure wrong and short trips quietly subsidise long ones. Every empty mile is fuel and driver time with no fare, and every missed pickup in a peak hour is a fare that goes to a competitor.

This project answers those decisions with every yellow-taxi trip of Q3 2025 — **10,708,182 cleaned trips over 92 days, $312.2M in gross revenue** — from the NYC Taxi & Limousine Commission's public trip records.

The questions it works through:

1. **When is demand?** Peak hours, weekday vs weekend, monthly trend — which shifts deserve the most cabs?
2. **Where is demand?** Which zones and boroughs generate pickups, and where do cabs pile up or drain away?
3. **What does congestion cost?** How speed and fare-per-mile change by hour.
4. **How do riders tip, and how are fares structured?** Tipping by payment type and fare band; short vs long trip economics; airport flat fares and surcharges.
5. **Where is the supply gap?** Zone-hour pickups minus dropoffs — where riders need cabs that aren't arriving.

## Data source and size

- **Source:** NYC Taxi & Limousine Commission trip-record data — Yellow Taxi, Jul–Sep 2025 (monthly Parquet files) + taxi zone lookup (265 zones). https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page
- **Size:** 11,724,069 raw trips → **10,708,182 cleaned trips** (91.3% kept), 92 days, 1 Jul–30 Sep 2025. Raw files: 3 Parquet files, ~202 MB.
- **Raw data is not committed to this repo** (see `.gitignore`) — download it with the commands below and rebuild the database locally with `load.py`.
- **Cleaning (in `sql/01_load.sql`):** pickup inside Q3 2025 only; dropoff strictly after pickup; duration 1–180 minutes; trip distance 0–100 miles; fare $0–500; total $0–1,000; zones 1–265. Negative fares (760,997 rows — voided/refunded trips) are dropped. 2,992,184 rows (25.5%) are missing passenger count, rate code and payment type (a vendor feed omits those fields); they are **kept** with those fields set to NULL — their medians (2.72 mi, $16.30 fare, 17 min) are plausible real trips.

## First findings from the EDA (Day 2)

The exploratory notebook (`notebooks/01_eda.ipynb`, executed outputs embedded) works through demand, speed, tipping, zones, fares and the supply gap. Three patterns stand out already:

- **6pm is the city's rush hour.** It is the single busiest hour of the quarter — 747,180 trips (6.98% of all trips, 8,122 a day) — and weekday evenings 5–7pm alone account for 1,590,236 trips. September was the busiest month (3,907,715 trips, 130,257 a day, $115.8M).
- **Congestion halves the city's speed by mid-afternoon.** A cab averages 19.44 mph at 5am but only 9.38 mph at 3pm (median 8.27 mph), so the median fare per mile peaks at $7.81 at 3pm against $4.81 at 5am (+62%) — riders pay for the traffic, not just the distance.
- **JFK drains cabs in the evening.** JFK is the busiest pickup zone in the city (505,057 pickups, 4.72%, averaging $80.50 a trip), yet on weekday evenings 5–7pm it records 71,709 pickups against only 10,194 dropoffs — a net outflow of 61,515 trips over the quarter that has to be covered by cabs arriving empty.

Deeper cuts (peak hours and speed, zones and tipping, fares and airport flat fares, the zone-hour supply gap) land over the next four days; final recommendations close the week.

## Peak hours and speed (Day 3)

`sql/03_peak_hours.sql` cuts demand and speed by hour of day, weekday vs weekend. The staffing picture is not the classic two-rush-hour shape:

- **The evening rush dwarfs the morning one.** On weekdays, 5–8pm (pickup hours 17–19) records 1,590,236 trips against 958,671 for the 7–10am morning rush — 66% more demand — and those evening trips are shorter (2.87 mi vs 3.48 mi) yet pay more on average ($29.69 vs $27.45), because they move slower (9.69 mph vs 10.76 mph).
- **Midday is actually the biggest block of all.** Weekday 10am–5pm alone is 2,891,554 trips — 37.5% of all weekday trips — at the slowest average speed of any period, 9.15 mph. Demand does not dip between the rushes; it builds all afternoon to the 6pm peak (747,180 trips, 6.98% of the quarter, 8,122 a day), which is 9.3x the 4am trough (80,471 trips, 875 a day).
- **Congestion halves the city's speed.** Average speed falls from 19.44 mph at 5am (median 16.80 mph) to 9.38 mph at 3pm (median 8.27 mph) — a 52% drop — and every hour from 11am to 6pm averages under 10 mph. A cab dispatched at 3pm covers roughly half the ground per hour of one dispatched at 5am, so the same fleet effectively shrinks just as demand peaks.
- **Weekend nights flip the pattern.** At 1am, weekends average 5,266 trips a day (136,924 over 26 weekend days) against 1,330 a day on weekdays — about 4x — while the weekend 6pm hour (7,187 a day) runs below the weekday 6pm peak (8,490 a day). The late-night weekend shift is a real shift, not a skeleton crew.

Operational read so far: staff heaviest from late morning through the evening rather than splitting cover evenly across two rushes, and treat Friday/Saturday late night as its own peak.

## Zones and tipping (Day 4)

`sql/05_zones.sql` maps where pickups and dropoffs concentrate and how boroughs flow into each other; `sql/04_tipping.sql` cuts tipping by payment type, fare band, hour and distance. Cash tips are not recorded in the TLC data, so every tip figure below is credit-card only.

- **Demand is extremely concentrated.** The top 15 pickup zones alone account for 4,995,019 pickups — 46.64% of the quarter — and the top 5 for 2,123,758 (19.84%). JFK Airport is #1 (505,057 pickups, 4.72%, averaging $80.50 a trip over 15.29 miles), ahead of Midtown Center (456,256, 4.26%) and Upper East Side South (436,405, 4.08%). JFK plus LaGuardia (293,650) together are 798,707 pickups, 7.46% of all trips — roughly 1 in 13 yellow-taxi trips starts at an airport.
- **This is mostly a Manhattan-internal market.** Manhattan-to-Manhattan trips are 8,388,486 — 78.34% of the quarter — averaging only 2.04 miles and $22.18. The next-largest flow, Queens to Manhattan, is 543,265 trips (5.07%) but at $79.30 and 13.31 miles, driven by the airports. A fleet plan built on average trip length would misread both markets: short, dense Manhattan work versus long airport runs.
- **Some zones systematically drain cabs.** Penn Station/Madison Sq West records 363,432 pickups against 242,507 dropoffs — a net outflow of 120,925 trips over the quarter (33.3% of its pickups) that arriving cabs do not replace, so supply has to be fed in empty or pulled from neighbouring zones. Clinton West runs the other way (77,260 pickups vs 117,172 dropoffs), accumulating cabs that then need work nearby. The zone-hour version of this gap lands on Day 6.
- **Card riders tip generously, and short trips tip the highest rate.** Credit card is 65.54% of trips (7,017,762) and averages a $4.35 tip — 26.0% of fare, $30.54M over the quarter. The tip rate falls as the fare rises: under-$10 fares tip 36.43% on average (median 32.37%, only 5.36% leave nothing), while $52+ fares tip 18.31% — but that is still $13.13 a trip, so long trips pay drivers more tip dollars at a lower rate. The $35–52 band is the stingiest by behaviour: 19.86% of card riders there leave no tip at all, the highest zero-tip share of any band.
- **What this means for drivers:** short Manhattan trips are tip-rich per mile but small in dollars; airport and other long trips are where tip income concentrates per trip. For the operator, the positioning problem is the mirror image — cabs end trips where dropoffs cluster (Upper East Side South is the #1 dropoff zone, 391,664) and are needed where pickups cluster, and those two lists are not the same.

![Top pickup zones](images/top_pickup_zones.svg)

![Tip percentage by fare band](images/tip_by_fare_band.svg)

The Day 3 demand and speed patterns are charted as well:

![Demand by hour](images/demand_by_hour.svg)

![Speed by hour](images/speed_by_hour.svg)

## Project structure

```
nyc-taxi-demand/
├── README.md
├── load.py                  # builds data/taxi.duckdb from sql/01_load.sql
├── requirements.txt
├── sql/
│   ├── 01_load.sql          # raw Parquet + zone lookup → cleaned trips table
│   ├── 02_baseline.sql      # monthly volume/revenue, weekday vs weekend, day-of-week
│   ├── 03_peak_hours.sql    # demand + speed by hour, weekday vs weekend (Day 3)
│   ├── 04_tipping.sql       # tipping by payment type, fare band, hour, distance (Day 4)
│   └── 05_zones.sql         # top zones, borough flows, zone imbalance (Day 4)
├── images/                  # SVG charts: demand/speed by hour, top zones, tips (Day 4)
├── notebooks/
│   └── 01_eda.ipynb         # EDA notebook with executed outputs (Day 2)
├── dashboard/               # static HTML dashboard + CSV extracts (coming this week)
└── data/                    # git-ignored — raw downloads + taxi.duckdb live here
```

## Tools

DuckDB + SQL, Python 3.12 (pandas, matplotlib, nbformat), static HTML dashboard. No paid tools, no APIs beyond the public TLC file server.

## How to reproduce

```bash
# 1. Download the data (NYC TLC public file server, no account needed)
mkdir -p data/raw && cd data/raw
curl -O https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-07.parquet
curl -O https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-08.parquet
curl -O https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-09.parquet
curl -o taxi_zone_lookup.csv "https://d37ci6vzurychx.cloudfront.net/misc/taxi+_zone_lookup.csv"
cd ../..

# 2. Install dependencies and build the database
pip install -r requirements.txt
python3 load.py            # builds data/taxi.duckdb, prints a QA summary
```

## Work in progress this week

- [x] **Day 1 — Setup:** business problem, data download, load + cleaning (`sql/01_load.sql`), baseline scale/seasonality queries (`sql/02_baseline.sql`)
- [x] **Day 2 — EDA:** exploratory notebook with executed outputs (`notebooks/01_eda.ipynb`) and first findings above
- [x] **Day 3 — Peak hours & speed:** demand + speed by hour (`sql/03_peak_hours.sql`) and findings above
- [x] **Day 4 — Zones & tipping:** where pickups concentrate; how tipping varies by payment type and fare band (`sql/04_tipping.sql`, `sql/05_zones.sql`, charts in `images/`)
- [ ] **Day 5 — Fares, airports & CBD:** fare-per-mile structure, JFK flat fare, congestion-pricing surcharges
- [ ] **Day 6 — Supply gap & dashboard:** zone-hour pickups vs dropoffs, HTML dashboard
- [ ] **Day 7 — Findings & recommendations:** final README with key findings, dispatcher recommendations, and limitations
