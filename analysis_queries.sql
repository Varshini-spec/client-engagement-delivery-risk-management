
-- =========================================
-- 1. BASIC ENGAGEMENT ANALYSIS
-- =========================================

-- Total number of engagements
SELECT COUNT(*) AS total_engagements
FROM Engagements;

-- View all engagements
SELECT *
FROM Engagements;

-- Engagements by status
SELECT status, COUNT(*) AS total_engagements
FROM Engagements
GROUP BY status;

-- Average progress across all engagements
SELECT ROUND(AVG(progress_percentage), 2) AS average_progress
FROM Engagements;

-- Average progress by status
SELECT
    status,
    ROUND(AVG(progress_percentage), 2) AS average_progress
FROM Engagements
GROUP BY status
ORDER BY average_progress DESC;


-- =========================================
-- 2. FILTERING AND CASE STATEMENTS
-- =========================================

-- Find At Risk and Delayed engagements
SELECT
    engagement_id,
    client_account,
    status,
    progress_percentage,
    actual_spend
FROM Engagements
WHERE status IN ('At Risk', 'Delayed');

-- Categorise engagements by progress
SELECT
    engagement_id,
    client_account,
    progress_percentage,
    CASE
        WHEN progress_percentage < 40 THEN 'Low Progress'
        WHEN progress_percentage BETWEEN 40 AND 70 THEN 'Medium Progress'
        ELSE 'High Progress'
    END AS progress_category
FROM Engagements;


-- =========================================
-- 3. CLIENT-WISE ANALYSIS USING JOINS
-- =========================================

-- Display engagement details with client information
SELECT
    e.engagement_id,
    c.client_account,
    e.workstream,
    e.status
FROM Engagements e
JOIN Clients c
    ON e.client_id = c.client_id
ORDER BY e.engagement_id;

-- Total actual spending by each client
SELECT
    c.client_account,
    SUM(e.actual_spend) AS total_spend
FROM Engagements e
JOIN Clients c
    ON e.client_id = c.client_id
GROUP BY c.client_account
ORDER BY total_spend DESC;


-- =========================================
-- 4. SUBQUERIES
-- =========================================

-- Find engagements spending above the average
SELECT
    engagement_id,
    client_account,
    actual_spend
FROM Engagements
WHERE actual_spend > (
    SELECT AVG(actual_spend)
    FROM Engagements
);

-- Find clients whose total spending exceeds 200,000
SELECT client_account, total_spend
FROM (
    SELECT
        client_account,
        SUM(actual_spend) AS total_spend
    FROM Engagements
    GROUP BY client_account
) AS client_spending
WHERE total_spend > 200000
ORDER BY total_spend DESC;


-- =========================================
-- 5. COMMON TABLE EXPRESSIONS (CTEs)
-- =========================================

-- Find clients spending more than 200,000
WITH client_spending AS (
    SELECT
        client_account,
        SUM(actual_spend) AS total_spend
    FROM Engagements
    GROUP BY client_account
)
SELECT *
FROM client_spending
WHERE total_spend > 200000
ORDER BY total_spend DESC;

-- Find clients with average progress above 70%
WITH client_progress AS (
    SELECT
        client_account,
        ROUND(AVG(progress_percentage), 2) AS avg_progress
    FROM Engagements
    GROUP BY client_account
)
SELECT *
FROM client_progress
WHERE avg_progress > 70
ORDER BY avg_progress DESC;


-- =========================================
-- 6. WINDOW FUNCTIONS
-- =========================================

-- Rank engagements by actual spending
SELECT
    engagement_id,
    client_account,
    actual_spend,
    RANK() OVER (ORDER BY actual_spend DESC) AS spend_rank
FROM Engagements;

-- Calculate total spending for each client
SELECT
    engagement_id,
    client_account,
    actual_spend,
    SUM(actual_spend) OVER (
        PARTITION BY client_account
    ) AS client_total_spend
FROM Engagements
ORDER BY client_account;


-- =========================================
-- 7. ETL DATA QUALITY VALIDATION
-- =========================================

-- Check budget overruns in staging
SELECT *
FROM staging_engagements
WHERE CAST(actual_spend AS NUMERIC) >
      CAST(allocated_budget AS NUMERIC);

-- Check invalid progress percentages
SELECT *
FROM staging_engagements
WHERE CAST(progress_percentage AS NUMERIC) < 0
   OR CAST(progress_percentage AS NUMERIC) > 100;

-- Check incorrect engagement dates
SELECT *
FROM staging_engagements
WHERE TO_DATE(start_date, 'DD-MM-YYYY') >
      TO_DATE(due_date, 'DD-MM-YYYY');

-- Data quality summary
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE CAST(actual_spend AS NUMERIC) >
              CAST(allocated_budget AS NUMERIC)
    ) AS budget_errors,
    COUNT(*) FILTER (
        WHERE CAST(progress_percentage AS NUMERIC) < 0
           OR CAST(progress_percentage AS NUMERIC) > 100
    ) AS progress_errors,
    COUNT(*) FILTER (
        WHERE TO_DATE(start_date, 'DD-MM-YYYY') >
              TO_DATE(due_date, 'DD-MM-YYYY')
    ) AS date_errors
FROM staging_engagements;

-- View rejected records
SELECT *
FROM etl_rejected_records;
