-- 1. Setup

USE ROLE ACCOUNTADMIN;

CREATE OR REPLACE DATABASE SENTIMENT_DB;
CREATE OR REPLACE SCHEMA SENTIMENT_DB.FEEDBACK;
CREATE OR REPLACE WAREHOUSE SENTIMENT_WH WITH WAREHOUSE_SIZE='SMALL';

USE DATABASE SENTIMENT_DB;
USE SCHEMA FEEDBACK;
USE WAREHOUSE SENTIMENT_WH;
CREATE OR REPLACE STAGE SENTIMENT_DB.FEEDBACK.SENTIMENT_STAGE;


GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO ROLE ACCOUNTADMIN

-- 2. Create table and load sample customer feedback data
CREATE OR REPLACE TABLE customer_feedback (
    feedback_id INT,
    customer_name STRING,
    product STRING,
    feedback_text STRING,
    feedback_date DATE
);

INSERT INTO customer_feedback VALUES
(1, 'Alice', 'Laptop', 'Absolutely love this laptop! Fast, lightweight and battery lasts all day.', '2026-01-05'),
(2, 'Bob', 'Laptop', 'Terrible experience. It overheats within minutes and the keyboard stopped working.', '2026-01-07'),
(3, 'Carol', 'Headphones', 'Great sound quality but the ear cushions are uncomfortable after an hour.', '2026-01-10'),
(4, 'David', 'Headphones', 'Best headphones I have ever owned. Noise cancellation is outstanding!', '2026-01-12'),
(5, 'Eva', 'Phone', 'Delivery took 3 weeks and the box was damaged. Very disappointed.', '2026-01-15'),
(6, 'Frank', 'Phone', 'Amazing camera quality and super fast. Worth every penny!', '2026-01-18'),
(7, 'Grace', 'Tablet', 'Customer support was rude and unhelpful when I had an issue.', '2026-01-20'),
(8, 'Henry', 'Tablet', 'Good value for money. Does everything I need it to do.', '2026-01-22'),
(9, 'Isla', 'Laptop', 'Stopped working after 2 weeks. Worst purchase ever.', '2026-01-25'),
(10, 'Jack', 'Phone', 'Incredible phone. Sleek design and performance is top notch!', '2026-01-28');

-- 3. Run Sentiment Analysis using Cortex AI
SELECT 
    feedback_id,
    customer_name,
    product,
    feedback_text,
    SNOWFLAKE.CORTEX.SENTIMENT(feedback_text) AS sentiment_score,
    CASE 
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(feedback_text) > 0.3 THEN 'Positive'
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(feedback_text) < -0.3 THEN 'Negative'
        ELSE 'Neutral'
    END AS sentiment_label
FROM customer_feedback
ORDER BY sentiment_score DESC;

CREATE OR REPLACE TABLE feedback_sentiment AS 
SELECT
    feedback_id,
    customer_name,
    product,
    feedback_text,
    feedback_date,
    SNOWFLAKE.CORTEX.SENTIMENT(feedback_text) AS sentiment_score,
    CASE 
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(feedback_text) > 0.3 THEN 'Positive'
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(feedback_text) < -0.3 THEN 'Negative'
        ELSE 'Neutral'
    END AS sentiment_label
FROM customer_feedback;

-- 4: Classify feedback by category
CREATE OR REPLACE TABLE feedback_classified AS
SELECT 
    feedback_id,
    customer_name,
    product,
    feedback_text,
    feedback_date,
    sentiment_score,
    sentiment_label,
    SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        feedback_text, 
        ['Product Quality', 'Delivery', 'Customer Service', 'Price', 'User Experience']
    ):label::STRING AS feedback_category
FROM feedback_sentiment;

-- Preview results
SELECT 
    customer_name,
    product,
    sentiment_label,
    feedback_category,
    feedback_text
FROM feedback_classified
ORDER BY sentiment_label, feedback_category;

-- 5. Automate with snowflake task
CREATE OR REPLACE TASK refresh_sentiment_task
    WAREHOUSE = SENTIMENT_WH
    SCHEDULE = 'USING CRON 0 9 * * * UTC'
AS
INSERT INTO feedback_classified
SELECT 
    f.feedback_id,
    f.customer_name,
    f.product,
    f.feedback_text,
    f.feedback_date,
    SNOWFLAKE.CORTEX.SENTIMENT(f.feedback_text) AS sentiment_score,
    CASE 
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(f.feedback_text) > 0.3 THEN 'Positive'
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(f.feedback_text) < -0.3 THEN 'Negative'
        ELSE 'Neutral'
    END AS sentiment_label,
    SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        f.feedback_text,
        ['Product Quality', 'Delivery', 'Customer Service', 'Price', 'User Experience']
    ):label::STRING AS feedback_category
FROM customer_feedback f
WHERE f.feedback_id NOT IN (SELECT feedback_id FROM feedback_classified);

ALTER TASK refresh_sentiment_task RESUME;


-- 6. Load real Amazon reviews into the pipeline
CREATE OR REPLACE TABLE customer_feedback_real AS
SELECT
    C2 AS product_name,
    C5 AS product_category,
    C8 AS review_date,
    C15 AS review_rating,
    C17 AS review_text,
    C18 AS review_title
FROM raw_reviews
WHERE C17 IS NOT NULL  
LIMIT 1000;

-- 7. Run sentiment analysis on real data
CREATE OR REPLACE TABLE real_feedback_classified AS
SELECT
    product_name,
    product_category,
    review_date,
    review_rating,
    review_text,
    review_title,
    SNOWFLAKE.CORTEX.SENTIMENT(review_text) AS sentiment_score,
    CASE 
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(review_text) > 0.3 THEN 'Positive'
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(review_text) < -0.3 THEN 'Negative'
        ELSE 'Neutral'
    END AS sentiment_label,
    SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        review_text,
        ['Product Quality', 'Delivery', 'Customer Service', 'Price', 'User Experience']
    ):label::STRING AS feedback_category
FROM customer_feedback_real;

SELECT 
    product_name,
    review_rating,
    sentiment_score,
    sentiment_label,
    feedback_category,
    review_text
FROM real_feedback_classified
ORDER BY sentiment_score DESC
LIMIT 20;

