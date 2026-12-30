-- 01_load.sql — Load NYC TLC Yellow Taxi Q3 2025 into DuckDB
--
-- Sources (NYC Taxi & Limousine Commission, public trip-record data):
--   https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-07.parquet
--   https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-08.parquet
--   https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-09.parquet
--   https://d37ci6vzurychx.cloudfront.net/misc/taxi+_zone_lookup.csv
-- Raw Parquet files live in data/raw/ (git-ignored); the .duckdb file is
-- also git-ignored — re-run load.py to rebuild it.
--
-- Cleaning (see notes/cleaning_notes.md for the full audit):
--   * pickup inside Q3 2025 only (2025-07-01 <= pickup < 2025-10-01)
--   * dropoff strictly after pickup; duration 1–180 minutes
--   * trip_distance 0–100 miles; fare_amount 0–500; total_amount 0–1,000
--   * passenger_count: 2,992,184 rows (25.5%) have it NULL and payment_type 0
--     with RatecodeID NULL — a vendor feed that omits those fields. Their
--     medians (2.72 mi, $16.30 fare, 17 min) are plausible real trips, so
--     they are KEPT with passenger_count/ratecode/payment_type set to NULL
--     (unknown) instead of dropped. Only passenger_count > 6 is dropped.
--   * RatecodeID 99 (211,435 rows, TLC "unknown") is likewise kept as NULL.
--   * Negative fares (760,997 rows, voided/refunded trips) are dropped.
--   * PULocationID / DOLocationID 1–265

CREATE OR REPLACE TABLE raw_trips AS
SELECT * FROM read_parquet('data/raw/yellow_tripdata_2025-*.parquet');

CREATE OR REPLACE TABLE zones AS
SELECT
    CAST(LocationID AS INTEGER) AS location_id,
    Borough AS borough,
    Zone AS zone,
    service_zone
FROM read_csv('data/raw/taxi_zone_lookup.csv', header = true);

-- Q1: raw row counts by file month and overall date range
SELECT
    date_trunc('month', tpep_pickup_datetime) AS pickup_month,
    COUNT(*) AS trips,
    MIN(tpep_pickup_datetime) AS min_pickup,
    MAX(tpep_pickup_datetime) AS max_pickup
FROM raw_trips
GROUP BY 1
ORDER BY 1;

-- Q2: rows removed by each cleaning rule (counts overlap, so they are not additive)
SELECT
    COUNT(*) AS raw_rows,
    SUM(CASE WHEN tpep_pickup_datetime < TIMESTAMP '2025-07-01'
              OR tpep_pickup_datetime >= TIMESTAMP '2025-10-01' THEN 1 ELSE 0 END) AS outside_q3,
    SUM(CASE WHEN tpep_dropoff_datetime <= tpep_pickup_datetime THEN 1 ELSE 0 END) AS dropoff_not_after_pickup,
    SUM(CASE WHEN date_diff('minute', tpep_pickup_datetime, tpep_dropoff_datetime) < 1
              OR date_diff('minute', tpep_pickup_datetime, tpep_dropoff_datetime) > 180 THEN 1 ELSE 0 END) AS bad_duration,
    SUM(CASE WHEN trip_distance < 0 OR trip_distance > 100 THEN 1 ELSE 0 END) AS bad_distance,
    SUM(CASE WHEN fare_amount < 0 OR fare_amount > 500 THEN 1 ELSE 0 END) AS bad_fare,
    SUM(CASE WHEN total_amount < 0 OR total_amount > 1000 THEN 1 ELSE 0 END) AS bad_total,
    SUM(CASE WHEN passenger_count > 6 THEN 1 ELSE 0 END) AS bad_passengers,
    SUM(CASE WHEN RatecodeID NOT IN (1, 2, 3, 4, 5, 6, 99) AND RatecodeID IS NOT NULL THEN 1 ELSE 0 END) AS bad_ratecode,
    SUM(CASE WHEN PULocationID < 1 OR PULocationID > 265
              OR DOLocationID < 1 OR DOLocationID > 265 THEN 1 ELSE 0 END) AS bad_zone
FROM raw_trips;

CREATE OR REPLACE TABLE trips AS
SELECT
    VendorID AS vendor_id,
    tpep_pickup_datetime AS pickup_dt,
    tpep_dropoff_datetime AS dropoff_dt,
    date_diff('minute', tpep_pickup_datetime, tpep_dropoff_datetime) AS duration_min,
    EXTRACT(hour FROM tpep_pickup_datetime) AS pickup_hour,
    dayofweek(tpep_pickup_datetime) AS pickup_dow,          -- 0 = Sunday
    CAST(date_trunc('month', tpep_pickup_datetime) AS DATE) AS pickup_month,
    CASE WHEN dayofweek(tpep_pickup_datetime) IN (0, 6) THEN 1 ELSE 0 END AS is_weekend,
    CASE WHEN passenger_count BETWEEN 1 AND 6 THEN passenger_count ELSE NULL END AS passenger_count,
    trip_distance,
    CASE WHEN RatecodeID IN (1, 2, 3, 4, 5, 6) THEN RatecodeID ELSE NULL END AS ratecode_id,
    PULocationID AS pu_location_id,
    DOLocationID AS do_location_id,
    CASE WHEN payment_type IN (1, 2, 3, 4, 5, 6) THEN payment_type ELSE NULL END AS payment_type,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    improvement_surcharge,
    total_amount,
    congestion_surcharge,
    Airport_fee AS airport_fee,
    cbd_congestion_fee,
    -- derived
    CASE WHEN trip_distance > 0 AND date_diff('minute', tpep_pickup_datetime, tpep_dropoff_datetime) > 0
         THEN trip_distance / (date_diff('minute', tpep_pickup_datetime, tpep_dropoff_datetime) / 60.0)
         ELSE NULL END AS speed_mph,
    CASE WHEN fare_amount > 0 THEN tip_amount / fare_amount ELSE NULL END AS tip_pct,
    CASE WHEN trip_distance > 0 THEN fare_amount / trip_distance ELSE NULL END AS fare_per_mile,
    CASE WHEN PULocationID IN (1, 132, 138) THEN 1 ELSE 0 END AS pu_is_airport,   -- 1 EWR, 132 JFK, 138 LGA
    CASE WHEN DOLocationID IN (1, 132, 138) THEN 1 ELSE 0 END AS do_is_airport,
    CASE WHEN PULocationID = 132 THEN 'JFK' WHEN PULocationID = 138 THEN 'LGA'
         WHEN PULocationID = 1 THEN 'EWR' ELSE NULL END AS pu_airport,
    CASE WHEN cbd_congestion_fee > 0 THEN 1 ELSE 0 END AS cbd_trip
FROM raw_trips
WHERE tpep_pickup_datetime >= TIMESTAMP '2025-07-01'
  AND tpep_pickup_datetime <  TIMESTAMP '2025-10-01'
  AND tpep_dropoff_datetime > tpep_pickup_datetime
  AND date_diff('minute', tpep_pickup_datetime, tpep_dropoff_datetime) BETWEEN 1 AND 180
  AND trip_distance BETWEEN 0 AND 100
  AND fare_amount BETWEEN 0 AND 500
  AND total_amount BETWEEN 0 AND 1000
  AND (passenger_count IS NULL OR passenger_count <= 6)
  AND (RatecodeID IS NULL OR RatecodeID IN (1, 2, 3, 4, 5, 6, 99))
  AND PULocationID BETWEEN 1 AND 265
  AND DOLocationID BETWEEN 1 AND 265;

-- Q3: cleaned table QA
SELECT
    COUNT(*) AS trips,
    COUNT(DISTINCT DATE(pickup_dt)) AS days,
    MIN(pickup_dt) AS min_pickup,
    MAX(pickup_dt) AS max_pickup,
    SUM(total_amount) AS gross_revenue,
    SUM(fare_amount) AS fare_revenue,
    SUM(tip_amount) AS tips,
    AVG(trip_distance) AS avg_distance_mi,
    AVG(duration_min) AS avg_duration_min
FROM trips;
