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