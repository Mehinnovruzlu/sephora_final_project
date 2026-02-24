CREATE SCHEMA IF NOT EXISTS dw;

DROP TABLE IF EXISTS dw.fact_reviews;
DROP TABLE IF EXISTS dw.dim_date;
DROP TABLE IF EXISTS dw.dim_customer;
DROP TABLE IF EXISTS dw.dim_category;
DROP TABLE IF EXISTS dw.dim_product;

CREATE TABLE dw.dim_date (
  date_key INT PRIMARY KEY,         
  full_date DATE UNIQUE NOT NULL,
  day INT, month INT, year INT
);

CREATE TABLE dw.dim_product (
  product_key BIGSERIAL PRIMARY KEY,
  product_id TEXT UNIQUE NOT NULL,
  product_name TEXT,
  brand_name TEXT,
  price_usd NUMERIC,
  size TEXT,
  online_only BOOLEAN,
  limited_edition BOOLEAN,
  sephora_exclusive BOOLEAN
);

CREATE TABLE dw.dim_category (
  category_key BIGSERIAL PRIMARY KEY,
  primary_category TEXT,
  secondary_category TEXT,
  tertiary_category TEXT,
  UNIQUE (primary_category, secondary_category, tertiary_category)
);

CREATE TABLE dw.dim_customer (
  customer_key BIGSERIAL PRIMARY KEY,
  author_id TEXT UNIQUE NOT NULL,
  skin_tone TEXT,
  skin_type TEXT,
  hair_color TEXT,
  eye_color TEXT
);


CREATE TABLE dw.fact_reviews (
  review_key BIGSERIAL PRIMARY KEY,
  product_key BIGINT REFERENCES dw.dim_product(product_key),
  category_key BIGINT REFERENCES dw.dim_category(category_key),
  customer_key BIGINT REFERENCES dw.dim_customer(customer_key),
  date_key INT REFERENCES dw.dim_date(date_key),

  rating NUMERIC,
  is_recommended BOOLEAN,
  helpfulness NUMERIC,
  total_feedback_count INT,
  total_pos_feedback_count INT,
  total_neg_feedback_count INT
);

SELECT
    tc.table_name, 
    kcu.column_name, 
    ccu.table_name AS foreign_table_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
  ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
  ON ccu.constraint_name = tc.constraint_name
WHERE constraint_type = 'FOREIGN KEY'
AND tc.table_schema = 'dw';

SELECT *
FROM dw.fact_reviews
WHERE product_key IS NULL
   OR category_key IS NULL
   OR customer_key IS NULL
   OR date_key IS NULL;

   SELECT product_id, COUNT(*)
FROM dw.dim_product
GROUP BY product_id
HAVING COUNT(*) > 1;

SELECT *
FROM dw.fact_reviews

WHERE rating < 1 OR rating > 5;

DROP TABLE IF EXISTS dw.dim_customer;

CREATE TABLE dw.dim_customer (
    customer_key BIGSERIAL PRIMARY KEY,
    author_id TEXT UNIQUE NOT NULL
);

DROP TABLE IF EXISTS dw.fact_reviews;
DROP TABLE IF EXISTS dw.dim_customer;

DROP TABLE dw.dim_customer CASCADE;

INSERT INTO dw.dim_product (
    product_id,
    product_name,
    brand_name,
    price_usd,
    size,
    online_only,
    limited_edition,
    sephora_exclusive
)
SELECT DISTINCT
    product_id,
    product_name,
    brand_name,
    price_usd,
    size,
    online_only,
    limited_edition,
    sephora_exclusive
FROM reconciled.products;

INSERT INTO dw.dim_category (
    primary_category,
    secondary_category,
    tertiary_category
)
SELECT DISTINCT
    primary_category,
    secondary_category,
    tertiary_category
FROM reconciled.products;
INSERT INTO dw.dim_customer (
    author_id,
    skin_tone,
    skin_type,
    hair_color,
    eye_color
)
SELECT DISTINCT
    author_id,
    skin_tone,
    skin_type,
    hair_color,
    eye_color
FROM reconciled.reviews
WHERE author_id IS NOT NULL;

INSERT INTO dw.dim_date (
    date_key,
    full_date,
    day,
    month,
    year
)
SELECT DISTINCT
    TO_CHAR(submission_time, 'YYYYMMDD')::INT,
    submission_time::DATE,
    EXTRACT(DAY FROM submission_time),
    EXTRACT(MONTH FROM submission_time),
    EXTRACT(YEAR FROM submission_time)
FROM reconciled.reviews
WHERE submission_time IS NOT NULL;

SELECT COUNT(*) FROM dw.dim_date;

SELECT column_name
FROM information_schema.columns
WHERE table_schema = 'dw'
AND table_name = 'fact_reviews';

DROP TABLE IF EXISTS dw.fact_reviews;

CREATE TABLE dw.fact_reviews (
    fact_review_key BIGSERIAL PRIMARY KEY,

    customer_key BIGINT REFERENCES dw.dim_customer(customer_key),
    product_key BIGINT REFERENCES dw.dim_product(product_key),
    category_key BIGINT REFERENCES dw.dim_category(category_key),
    date_key INT REFERENCES dw.dim_date(date_key),

    rating INT,
    is_recommended BOOLEAN,
    helpfulness INT
);

SELECT p.product_name, AVG(f.rating) AS avg_rating
FROM dw.fact_reviews f
JOIN dw.dim_product p ON f.product_key = p.product_key
GROUP BY p.product_name
ORDER BY avg_rating DESC
LIMIT 10;

TRUNCATE TABLE dw.fact_reviews;

SELECT COUNT(*) AS fact_rows FROM dw.fact_reviews;
SELECT COUNT(*) AS prod_rows FROM dw.dim_product;

SELECT column_name
FROM information_schema.columns
WHERE table_schema = 'dw'
AND table_name = 'fact_reviews';

INSERT INTO dw.fact_reviews (
    customer_key,
    product_key,
    category_key,
    date_key,
    rating,
    is_recommended,
    helpfulness
)

SELECT
    dc.customer_key,
    dp.product_key,
    dcat.category_key,
    TO_CHAR(r.submission_time, 'YYYYMMDD')::INT,
    r.rating,
    r.is_recommended,
    r.helpfulness

FROM reconciled.reviews r

JOIN dw.dim_customer dc
    ON r.author_id = dc.author_id

JOIN dw.dim_product dp
    ON r.product_id = dp.product_id


WHERE r.submission_time IS NOT NULL;

SELECT column_name
FROM information_schema.columns
WHERE table_schema = 'reconciled'
AND table_name = 'products';

INSERT INTO dw.fact_reviews (
    customer_key,
    product_key,
    category_key,
    date_key,
    rating,
    is_recommended,
    helpfulness
)

SELECT
    dc.customer_key,
    dp.product_key,
    dcat.category_key,
    TO_CHAR(r.submission_time, 'YYYYMMDD')::INT,
    r.rating,
    r.is_recommended,
    r.helpfulness

FROM reconciled.reviews r

JOIN dw.dim_customer dc
    ON r.author_id = dc.author_id

JOIN dw.dim_product dp
    ON r.product_id = dp.product_id

JOIN reconciled.products rp
    ON r.product_id = rp.product_id

JOIN dw.dim_category dcat
    ON rp.primary_category = dcat.primary_category
   AND rp.secondary_category = dcat.secondary_category
   AND rp.tertiary_category = dcat.tertiary_category

WHERE r.submission_time IS NOT NULL;

SELECT COUNT(*) FROM dw.dim_customer;
SELECT COUNT(*) FROM dw.fact_reviews;


SELECT COUNT(*)
FROM reconciled.reviews r
JOIN dw.dim_customer dc
ON r.author_id = dc.author_id;

TRUNCATE dw.dim_customer RESTART IDENTITY CASCADE;

INSERT INTO dw.dim_customer (author_id)
SELECT DISTINCT author_id
FROM reconciled.reviews
WHERE author_id IS NOT NULL;
