-- 05_zones.sql — Where demand lives, and which zones drain or accumulate cabs
-- Q1: top 15 pickup zones
SELECT
    z.borough,
    z.zone,
    COUNT(*) AS pickups,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_all,
    ROUND(AVG(t.total_amount), 2) AS avg_total,
    ROUND(AVG(t.trip_distance), 2) AS avg_distance_mi
FROM trips t
JOIN zones z ON z.location_id = t.pu_location_id
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 15;

-- Q2: top 15 dropoff zones
SELECT
    z.borough,
    z.zone,
    COUNT(*) AS dropoffs,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_all,
    ROUND(AVG(t.total_amount), 2) AS avg_total
FROM trips t
JOIN zones z ON z.location_id = t.do_location_id
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 15;

-- Q3: borough-to-borough flows (top 15 pairs)
SELECT
    zp.borough AS pu_borough,
    zd.borough AS do_borough,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_all,
    ROUND(AVG(t.total_amount), 2) AS avg_total,
    ROUND(AVG(t.trip_distance), 2) AS avg_distance_mi
FROM trips t
JOIN zones zp ON zp.location_id = t.pu_location_id
JOIN zones zd ON zd.location_id = t.do_location_id
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 15;

-- Q4: zone imbalance — pickups minus dropoffs (positive = zone drains cabs, needs inbound supply)
SELECT
    z.borough,
    z.zone,
    SUM(CASE WHEN t.pu_location_id = z.location_id THEN 1 ELSE 0 END) AS pickups,
    SUM(CASE WHEN t.do_location_id = z.location_id THEN 1 ELSE 0 END) AS dropoffs,
    SUM(CASE WHEN t.pu_location_id = z.location_id THEN 1 ELSE 0 END)
      - SUM(CASE WHEN t.do_location_id = z.location_id THEN 1 ELSE 0 END) AS net_outflow,
    ROUND(100.0 * (SUM(CASE WHEN t.pu_location_id = z.location_id THEN 1 ELSE 0 END)
      - SUM(CASE WHEN t.do_location_id = z.location_id THEN 1 ELSE 0 END))
      / NULLIF(SUM(CASE WHEN t.pu_location_id = z.location_id THEN 1 ELSE 0 END), 0), 1) AS net_pct_of_pickups
FROM zones z
LEFT JOIN trips t
  ON t.pu_location_id = z.location_id OR t.do_location_id = z.location_id
GROUP BY 1, 2
HAVING SUM(CASE WHEN t.pu_location_id = z.location_id THEN 1 ELSE 0 END)
     + SUM(CASE WHEN t.do_location_id = z.location_id THEN 1 ELSE 0 END) > 5000
ORDER BY ABS(5) DESC
LIMIT 20;
