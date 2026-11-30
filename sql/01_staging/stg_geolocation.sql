CREATE OR REPLACE TABLE olist_staging.stg_geolocation AS
SELECT
  LPAD(CAST(geolocation_zip_code_prefix AS STRING), 5, '0') AS zip_code_prefix,
  AVG(geolocation_lat) AS lat,
  AVG(geolocation_lng) AS lng
FROM olist_raw.geolocation
WHERE geolocation_lat BETWEEN -34 AND 6      -- filter kasar: koordinat di dalam Brasil
  AND geolocation_lng BETWEEN -74 AND -34
GROUP BY 1;
