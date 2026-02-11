CREATE SCHEMA IF NOT EXISTS reconciled;

DROP TABLE IF EXISTS reconciled.reviews;

CREATE TABLE reconciled.reviews AS
SELECT *
FROM sephora.reviews;

DELETE FROM reconciled.reviews
WHERE rating < 1 OR rating > 5;

DELETE FROM reconciled.reviews
WHERE product_id IS NULL;

CREATE SCHEMA IF NOT EXISTS reconciled;

DROP TABLE IF EXISTS reconciled.products;

CREATE TABLE reconciled.products AS
SELECT
  product_id,
  NULLIF(TRIM(product_name),'') AS product_name,
  NULLIF(TRIM(brand_name),'')   AS brand_name,

  NULLIF(TRIM(primary_category),'')   AS primary_category,
  NULLIF(TRIM(secondary_category),'') AS secondary_category,
  NULLIF(TRIM(tertiary_category),'')  AS tertiary_category,

  NULLIF(TRIM(size),'') AS size,

  NULLIF(price_usd,'')::NUMERIC AS price_usd,

  (TRIM(online_only)='1')       AS online_only,
  (TRIM(limited_edition)='1')   AS limited_edition,
  (TRIM(sephora_exclusive)='1') AS sephora_exclusive
FROM public.stg_products
WHERE product_id IS NOT NULL;

DELETE FROM reconciled.products a
USING reconciled.products b
WHERE a.ctid < b.ctid
  AND a.product_id = b.product_id;

UPDATE reconciled.products
SET price_usd = NULL
WHERE price_usd < 0;


DELETE FROM reconciled.reviews r1
USING reconciled.reviews r2
WHERE r1.ctid < r2.ctid
AND r1.review_id = r2.review_id;
UPDATE reconciled.reviews
SET rating = NULL
WHERE rating < 1 OR rating > 5;

DELETE FROM reconciled.reviews
WHERE product_id IS NULL;

UPDATE reconciled.reviews
SET is_recommended = 
CASE 
  WHEN is_recommended IN ('Yes','Y','TRUE','true') THEN TRUE
  WHEN is_recommended IN ('No','N','FALSE','false') THEN FALSE
  ELSE NULL
END;

DELETE FROM reconciled.reviews
WHERE total_feedback_count < 0
   OR total_pos_feedback_count < 0
   OR total_neg_feedback_count < 0;

SELECT rating, COUNT(*)
FROM reconciled.reviews
GROUP BY rating
ORDER BY rating;

SELECT COUNT(*) 
FROM reconciled.reviews
WHERE rating IS NULL;

   UPDATE reconciled.products
SET product_name = TRIM(product_name);