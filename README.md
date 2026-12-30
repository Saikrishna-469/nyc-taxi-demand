# NYC Taxi Demand — Where the Cabs Are Needed, and When

**One-line pitch:** 10.7 million yellow-taxi trips from Q3 2025, analysed to tell a fleet operator where to position cabs, which shifts to staff, and what the fare structure really costs riders.

> 🚧 **Work in progress this week.** This project is being built in public, one stage a day. Day 1 (today): project setup, business problem, data load and baseline queries. See the roadmap at the bottom for what's landing next.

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

## Project structure

```
nyc-taxi-demand/
├── README.md
├── load.py                  # builds data/taxi.duckdb from sql/01_load.sql
├── requirements.txt
├── sql/
│   ├── 01_load.sql          # raw Parquet + zone lookup → cleaned trips table
│   └── 02_baseline.sql      # monthly volume/revenue, weekday vs weekend, day-of-week
├── notebooks/               # EDA notebook (coming this week)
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
- [ ] **Day 2 — EDA:** exploratory notebook with executed outputs
- [ ] **Day 3 — Peak hours & speed:** when demand hits and what congestion does to trip speed
- [ ] **Day 4 — Zones & tipping:** where pickups concentrate; how tipping varies by payment type and fare band
- [ ] **Day 5 — Fares, airports & CBD:** fare-per-mile structure, JFK flat fare, congestion-pricing surcharges
- [ ] **Day 6 — Supply gap & dashboard:** zone-hour pickups vs dropoffs, HTML dashboard
- [ ] **Day 7 — Findings & recommendations:** final README with key findings, dispatcher recommendations, and limitations
