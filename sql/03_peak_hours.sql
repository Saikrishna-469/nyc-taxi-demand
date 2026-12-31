-- 03_peak_hours.sql — When demand peaks, and how congestion slows the city
-- Q1: trips by hour of day, weekday vs weekend
SELECT
    pickup_hour,
    SUM(CASE WHEN is_weekend = 0 THEN 1 ELSE 0 END) AS weekday_trips,
    SUM(CASE WHEN is_weekend = 1 THEN 1 ELSE 0 END) AS weekend_trips,
    COUNT(*) AS all_trips,
    ROUND(AVG(CASE WHEN is_weekend = 0 THEN total_amount END), 2) AS weekday_avg_total,
    ROUND(AVG(CASE WHEN is_weekend = 1 THEN total_amount END), 2) AS weekend_avg_total
FROM trips
GROUP BY 1
ORDER BY 1;

-- Q2: peak vs trough — trips per hour, share of daily volume
SELECT
    pickup_hour,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_all_trips,
    ROUND(COUNT(*) * 1.0 / 92, 0) AS trips_per_day_at_this_hour,
    ROUND(AVG(speed_mph), 1) AS avg_speed_mph,
    ROUND(AVG(duration_min), 1) AS avg_duration_min,
    ROUND(AVG(trip_distance), 2) AS avg_distance_mi
FROM trips
GROUP BY 1
ORDER BY 1;

-- Q3: speed by hour (congestion proxy) — slowest and fastest hours
SELECT
    pickup_hour,
    ROUND(AVG(speed_mph), 2) AS avg_speed_mph,
    ROUND(median(speed_mph), 2) AS median_speed_mph,
    ROUND(AVG(duration_min), 1) AS avg_duration_min,
    COUNT(*) AS trips
FROM trips
WHERE trip_distance > 0 AND duration_min > 0
GROUP BY 1
ORDER BY 2;

-- Q4: morning vs evening rush on weekdays — demand and speed
SELECT
    CASE
        WHEN pickup_hour BETWEEN 7 AND 9 THEN 'Morning rush 07-09'
        WHEN pickup_hour BETWEEN 17 AND 19 THEN 'Evening rush 17-19'
        WHEN pickup_hour BETWEEN 0 AND 4 THEN 'Overnight 00-04'
        WHEN pickup_hour BETWEEN 10 AND 16 THEN 'Midday 10-16'
        ELSE 'Other'
    END AS period,
    COUNT(*) AS trips,
    ROUND(AVG(speed_mph), 2) AS avg_speed_mph,
    ROUND(AVG(total_amount), 2) AS avg_total,
    ROUND(AVG(trip_distance), 2) AS avg_distance_mi
FROM trips
WHERE is_weekend = 0
GROUP BY 1
ORDER BY 2 DESC;
