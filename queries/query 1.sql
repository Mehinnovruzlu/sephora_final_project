CREATE SCHEMA IF NOT EXISTS sephora;
SET search_path TO sephora;

DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS reviewers;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS brands;



CREATE TABLE brands (
    brand_id    BIGINT PRIMARY KEY,
    brand_name  TEXT NOT NULL UNIQUE
);

CREATE TABLE categories (
    category_id        BIGINT PRIMARY KEY,
    primary_category   TEXT,
    secondary_category TEXT,
    tertiary_category  TEXT
);

CREATE TABLE products (
    product_id      BIGINT PRIMARY KEY,
    product_name    TEXT,
    brand_id        BIGINT NOT NULL,
    category_id     BIGINT,
    price_usd       NUMERIC(10,2),
    size            TEXT,
    ingredients     TEXT,
    online_only     BOOLEAN,
    limited_edition BOOLEAN,
    CONSTRAINT fk_products_brand
        FOREIGN KEY (brand_id) REFERENCES brands(brand_id),
    CONSTRAINT fk_products_category
        FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE reviewers (
    author_id  TEXT PRIMARY KEY,
    skin_tone  TEXT,
    eye_color  TEXT,
    skin_type  TEXT,
    hair_color TEXT
);


CREATE TABLE reviews (
    review_id                BIGSERIAL PRIMARY KEY,
    author_id                TEXT NOT NULL,
    product_id               BIGINT NOT NULL,
    rating                   NUMERIC(3,2),
    is_recommended           BOOLEAN,
    helpfulness              NUMERIC(6,4),
    total_feedback_count     INTEGER,
    total_neg_feedback_count INTEGER,
    total_pos_feedback_count INTEGER,
    submission_time          TIMESTAMP,
    review_text              TEXT,
    CONSTRAINT fk_reviews_author
        FOREIGN KEY (author_id) REFERENCES reviewers(author_id),
    CONSTRAINT fk_reviews_product
        FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT chk_rating_range CHECK (rating IS NULL OR (rating >= 0 AND rating <= 5)),
    CONSTRAINT chk_feedback_nonneg CHECK (
        (total_feedback_count IS NULL OR total_feedback_count >= 0) AND
        (total_neg_feedback_count IS NULL OR total_neg_feedback_count >= 0) AND
        (total_pos_feedback_count IS NULL OR total_pos_feedback_count >= 0)
    )
);

CREATE INDEX idx_products_brand_id   ON products(brand_id);
CREATE INDEX idx_products_category_id ON products(category_id);

CREATE INDEX idx_reviews_product_id  ON reviews(product_id);
CREATE INDEX idx_reviews_author_id   ON reviews(author_id);
CREATE INDEX idx_reviews_submission_time ON reviews(submission_time);

DROP TABLE IF EXISTS stg_products;
DROP TABLE IF EXISTS stg_reviews;

CREATE TABLE stg_products (
    brand_id          TEXT,
    brand_name        TEXT,
  loves_count       TEXT,
  rating            TEXT,
  reviews           TEXT,
  variation_type    TEXT,
  variation_value   TEXT, 
  variation_desc    TEXT,
  value_price_usd   TEXT,
  sale_price_usd    TEXT,
  new               TEXT,
  out_of_stock      TEXT,
  sephora_exclusive TEXT,
  highlights        TEXT,
  child_count       TEXT,
  child_max_price   TEXT,
  child_min_price   TEXT,
    category_id       TEXT,
    primary_category  TEXT,
    secondary_category TEXT,
    tertiary_category TEXT,
    product_id        TEXT,
    product_name      TEXT,
    price_usd         TEXT,
    size              TEXT,
    ingredients       TEXT,
    online_only       TEXT,
    limited_edition   TEXT
);

CREATE TABLE stg_reviews (
    dump_col                TEXT,
  author_id               TEXT,
    rating                  TEXT,
    is_recommended          TEXT,
    helpfulness             TEXT,
    total_feedback_count    TEXT,
    total_neg_feedback_count TEXT,
    total_pos_feedback_count TEXT,
    submission_time         TEXT,
    review_text             TEXT,
  review_title            TEXT,
    skin_tone               TEXT,
    eye_color               TEXT,
    skin_type               TEXT,
    hair_color              TEXT,
    product_id              TEXT,
    product_name            TEXT,
    brand_name              TEXT,
    price_usd               TEXT
);

copy stg_reviews
FROM 'C:\Users\Public\Documents\raw_csv_files\reviews_0-250.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', QUOTE '"', ESCAPE '"');

copy stg_reviews
FROM 'C:\Users\Public\Documents\raw_csv_files\reviews_250-500.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', QUOTE '"', ESCAPE '"');

copy stg_reviews
FROM 'C:\Users\Public\Documents\raw_csv_files\reviews_500-750.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', QUOTE '"', ESCAPE '"');

copy stg_reviews
FROM 'C:\Users\Public\Documents\raw_csv_files\reviews_750-1250.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', QUOTE '"', ESCAPE '"');

copy stg_reviews
FROM 'C:\Users\Public\Documents\raw_csv_files\reviews_1250-end.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', QUOTE '"', ESCAPE '"');

copy stg_products
FROM 'C:\Users\Public\Documents\raw_csv_files\product_info.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', QUOTE '"', ESCAPE '"');

SELECT COUNT(*) FROM stg_reviews;
SELECT COUNT(*) FROM stg_products;


INSERT INTO sephora.brands (brand_id, brand_name)
SELECT DISTINCT
    brand_id::BIGINT,
    brand_name::TEXT
FROM stg_products
WHERE brand_id IS NOT NULL
ON CONFLICT (brand_id) DO NOTHING;


INSERT INTO sephora.categories (
    category_id,
    primary_category,
    secondary_category,
    tertiary_category
)
SELECT DISTINCT
    ROW_NUMBER() OVER (), 
    primary_category,
    secondary_category,
    tertiary_category
FROM stg_products;

INSERT INTO sephora.products (
    product_id,
    product_name,
    brand_id,
    price_usd,
    size,
    ingredients,
    online_only,
    limited_edition
)
SELECT DISTINCT
    product_id::BIGINT,
    product_name,
    brand_id::BIGINT,
    price_usd::NUMERIC,
    size,
    ingredients,
    online_only::BOOLEAN,
    limited_edition::BOOLEAN
FROM stg_products
WHERE product_id IS NOT NULL;

INSERT INTO sephora.reviewers (
    author_id,
    skin_tone,
    eye_color,
    skin_type,
    hair_color
)
SELECT DISTINCT
    author_id,
    skin_tone,
    eye_color,
    skin_type,
    hair_color
FROM stg_reviews
WHERE author_id IS NOT NULL
ON CONFLICT (author_id) DO NOTHING;

DROP TABLE sephora.reviews;
DROP TABLE sephora.products;

CREATE TABLE sephora.products (
    product_id TEXT PRIMARY KEY,
    product_name TEXT,
    brand_id BIGINT,
    category_id BIGINT,
    price_usd NUMERIC,
    size TEXT,
    ingredients TEXT,
    online_only TEXT,
    limited_edition TEXT,
    FOREIGN KEY (brand_id) REFERENCES sephora.brands(brand_id)
);

CREATE TABLE sephora.reviews (
    review_id BIGSERIAL PRIMARY KEY,
    author_id TEXT REFERENCES sephora.reviewers(author_id),
    product_id TEXT REFERENCES sephora.products(product_id),
    rating NUMERIC,
    is_recommended BOOLEAN,
    helpfulness NUMERIC,
    total_feedback_count INTEGER,
    total_neg_feedback_count INTEGER,
    total_pos_feedback_count INTEGER,
    submission_time TIMESTAMP,
    review_text TEXT
);

INSERT INTO sephora.products (
  product_id, product_name, brand_id, category_id, price_usd,
  size, ingredients, online_only, limited_edition
)
SELECT DISTINCT
  r.product_id,
  r.product_name,
  b.brand_id,
  NULL::BIGINT AS category_id,
  NULLIF(r.price_usd,'')::NUMERIC,
  NULL, NULL,
  FALSE, FALSE
FROM sephora.stg_reviews r
LEFT JOIN sephora.products p ON p.product_id = r.product_id
LEFT JOIN sephora.brands b ON b.brand_name = r.brand_name
WHERE p.product_id IS NULL
  AND r.product_id IS NOT NULL;
  
INSERT INTO sephora.reviews (
  author_id, product_id, rating, is_recommended, helpfulness,
  total_feedback_count, total_neg_feedback_count, total_pos_feedback_count,
  submission_time, review_text
)
SELECT
  author_id,
  product_id,
  NULLIF(rating,'')::NUMERIC,
  CASE WHEN is_recommended='1' THEN TRUE WHEN is_recommended='0' THEN FALSE ELSE NULL END,
  NULLIF(helpfulness,'')::NUMERIC,
  NULLIF(total_feedback_count,'')::INT,
  NULLIF(total_neg_feedback_count,'')::INT,
  NULLIF(total_pos_feedback_count,'')::INT,
  NULLIF(submission_time,'')::TIMESTAMP,
  review_text
FROM sephora.stg_reviews;

SELECT COUNT(*) FROM sephora.reviews;
SELECT COUNT(*) FROM sephora.products;
SELECT COUNT(*) FROM sephora.brands;
SELECT COUNT(*) FROM sephora.categories;

SELECT DISTINCT brand_id, brand_name
FROM sephora.stg_products
LIMIT 10;

SELECT (*) FROM sephora.products LIMIT 5;
SELECT COUNT(*) FROM stg_products;
SELECT COUNT(*) FROM stg_reviews;

ALTER TABLE stg_products
ADD PRIMARY KEY (product_id);

SELECT * FROM stg_products LIMIT 50;
SELECT * FROM stg_reviews LIMIT 50;

