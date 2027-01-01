-- 04_tipping.sql — Who tips, when, and how much (card payments only: cash tips are invisible)
-- Q1: payment mix and tipping by payment type
SELECT
    CASE payment_type
        WHEN 1 THEN 'Credit card' WHEN 2 THEN 'Cash' WHEN 3 THEN 'No charge'
        WHEN 4 THEN 'Dispute' WHEN 5 THEN 'Unknown' WHEN 6 THEN 'Voided trip'
        ELSE 'Not reported' END AS payment_type_name,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_trips,
    ROUND(AVG(fare_amount), 2) AS avg_fare,
    ROUND(AVG(tip_amount), 2) AS avg_tip,
    ROUND(AVG(tip_pct) * 100, 2) AS avg_tip_pct_of_fare,
    ROUND(SUM(tip_amount), 0) AS total_tips
FROM trips
GROUP BY 1
ORDER BY 2 DESC;

-- Q2: tip % on credit-card trips by fare band
SELECT
    CASE
        WHEN fare_amount < 10 THEN 'Under $10'
        WHEN fare_amount < 20 THEN '$10-20'
        WHEN fare_amount < 35 THEN '$20-35'
        WHEN fare_amount < 52 THEN '$35-52'
        ELSE '$52+ (incl. JFK flat)'
    END AS fare_band,
    COUNT(*) AS card_trips,
    ROUND(AVG(tip_pct) * 100, 2) AS avg_tip_pct,
    ROUND(median(tip_pct) * 100, 2) AS median_tip_pct,
    ROUND(AVG(tip_amount), 2) AS avg_tip_usd,
    ROUND(100.0 * SUM(CASE WHEN tip_amount = 0 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_zero_tip
FROM trips
WHERE payment_type = 1 AND fare_amount > 0
GROUP BY 1
ORDER BY MIN(fare_amount);

-- Q3: tip % by hour of day (credit card only)
SELECT
    pickup_hour,
    COUNT(*) AS card_trips,
    ROUND(AVG(tip_pct) * 100, 2) AS avg_tip_pct,
    ROUND(100.0 * SUM(CASE WHEN tip_amount = 0 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_zero_tip,
    ROUND(AVG(tip_amount), 2) AS avg_tip_usd
FROM trips
WHERE payment_type = 1 AND fare_amount > 0
GROUP BY 1
ORDER BY 1;

-- Q4: tip % by distance band and airport vs non-airport (credit card only)
SELECT
    CASE WHEN pu_is_airport = 1 OR do_is_airport = 1 THEN 'Airport trip' ELSE 'Non-airport' END AS trip_kind,
    CASE
        WHEN trip_distance < 1 THEN 'Under 1 mi'
        WHEN trip_distance < 3 THEN '1-3 mi'
        WHEN trip_distance < 6 THEN '3-6 mi'
        WHEN trip_distance < 10 THEN '6-10 mi'
        ELSE '10+ mi'
    END AS distance_band,
    COUNT(*) AS card_trips,
    ROUND(AVG(tip_pct) * 100, 2) AS avg_tip_pct,
    ROUND(AVG(tip_amount), 2) AS avg_tip_usd,
    ROUND(AVG(fare_amount), 2) AS avg_fare
FROM trips
WHERE payment_type = 1 AND fare_amount > 0
GROUP BY 1, 2
ORDER BY 1, MIN(trip_distance);
