-- =============================================
-- PHASE 2, STEP 4: ETL PROCESS
-- =============================================

-- 1. Load Dim_Products
INSERT INTO dim_products (original_id, product_name, brand_name, price_usd, primary_category, secondary_category, tertiary_category)
SELECT product_id, product_name, brand_name, price_usd, primary_category, secondary_category, tertiary_category
FROM products;

-- 2. Load Dim_Users
INSERT INTO dim_users (original_id, skin_type, skin_tone, eye_color)
SELECT author_id, skin_type, skin_tone, eye_color
FROM users;

-- 3. Load Dim_Time (Generating dates from the reviews)
INSERT INTO dim_time (full_date, day_of_week, month_name, quarter, year)
SELECT DISTINCT 
    submission_time,
    TO_CHAR(submission_time, 'Day'),
    TO_CHAR(submission_time, 'Month'),
    EXTRACT(QUARTER FROM submission_time),
    EXTRACT(YEAR FROM submission_time)
FROM reviews
WHERE submission_time IS NOT NULL
ON CONFLICT (full_date) DO NOTHING;

-- 4. Load Fact_Reviews
-- This links the review to the correct keys in the dimensions
INSERT INTO fact_reviews (product_key, user_key, time_key, rating, helpfulness, is_recommended)
SELECT 
    p.product_key,
    u.user_key,
    t.time_key,
    r.rating,
    r.helpfulness,
    r.is_recommended
FROM reviews r
JOIN dim_products p ON r.product_id = p.original_id
JOIN dim_users u ON r.author_id = u.original_id
JOIN dim_time t ON r.submission_time = t.full_date;