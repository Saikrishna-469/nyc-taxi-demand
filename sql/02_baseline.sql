-- 02_baseline.sql — Overall scale, monthly trend, weekday vs weekend
-- Q1: monthly volume and revenue
SELECT
    pickup_month,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT DATE(pickup_dt)), 0) AS trips_per_day,
    ROUND(SUM(total_amount), 0) AS gross_revenue,
    ROUND(SUM(fare_amount), 0) AS fare_revenue,
    ROUND(SUM(tip_amount), 0) AS tips,
    ROUND(AVG(total_amount), 2) AS avg_total_per_trip,
    ROUND(AVG(trip_distance), 2) AS avg_distance_mi,
    ROUND(AVG(duration_min), 1) AS avg_duration_min
FROM trips
GROUP BY 1
ORDER BY 1;

-- Q2: weekday vs weekend
SELECT
    CASE WHEN is_weekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_trips,
    ROUND(AVG(total_amount), 2) AS avg_total_per_trip,
    ROUND(AVG(trip_distance), 2) AS avg_distance_mi,
    ROUND(AVG(duration_min), 1) AS avg_duration_min,
    ROUND(AVG(tip_amount), 2) AS avg_tip,
    ROUND(SUM(total_amount), 0) AS gross_revenue
FROM trips
GROUP BY 1;

-- Q3: day-of-week profile
SELECT
    pickup_dow,
    CASE pickup_dow WHEN 0 THEN 'Sun' WHEN 1 THEN 'Mon' WHEN 2 THEN 'Tue'
         WHEN 3 THEN 'Wed' WHEN 4 THEN 'Thu' WHEN 5 THEN 'Fri' ELSE 'Sat' END AS dow_name,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT DATE(pickup_dt)), 0) AS trips_per_day,
    ROUND(AVG(total_amount), 2) AS avg_total_per_trip,
    ROUND(AVG(trip_distance), 2) AS avg_distance_mi,
    ROUND(AVG(duration_min), 1) AS avg_duration_min
FROM trips
GROUP BY 1, 2
ORDER BY 1;

-- Q4: busiest and quietest days
SELECT
    DATE(pickup_dt) AS day,
    COUNT(*) AS trips,
    ROUND(SUM(total_amount), 0) AS gross_revenue
FROM trips
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;
