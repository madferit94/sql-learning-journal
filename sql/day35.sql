-- Day 35: retail adjustments and district clinic openings.
USE retail_study;

-- Question 1
SELECT
    country,
    SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END) AS sales_amount,
    SUM(CASE WHEN quantity < 0 THEN -quantity * unit_price ELSE 0 END) AS negative_qty_amount
FROM invoice_items
WHERE unit_price > 0
GROUP BY country;

-- Question 2
WITH negative_amount AS (
    SELECT
        country,
        SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END) AS sales_amount,
        SUM(CASE WHEN quantity < 0 THEN -quantity * unit_price ELSE 0 END) AS negative_qty_amount
    FROM invoice_items
    WHERE unit_price > 0
    GROUP BY country
)
SELECT
    country,
    sales_amount,
    negative_qty_amount,
    ROUND(negative_qty_amount / NULLIF(sales_amount, 0) * 100, 2) AS negative_to_sale_pct
FROM negative_amount;

-- Question 3
WITH negative_amount AS (
    SELECT
        country,
        SUM(CASE WHEN quantity < 0 THEN -quantity * unit_price ELSE 0 END) AS negative_qty_amount
    FROM invoice_items
    WHERE unit_price > 0
    GROUP BY country
),
amount_total AS (
    SELECT country, negative_qty_amount,
           SUM(negative_qty_amount) OVER () AS all_negative_qty_amount
    FROM negative_amount
)
SELECT
    country,
    negative_qty_amount,
    all_negative_qty_amount,
    ROUND(negative_qty_amount / NULLIF(all_negative_qty_amount, 0) * 100, 2) AS share_pct
FROM amount_total
ORDER BY negative_qty_amount DESC, country ASC;

USE health_study;

-- Question 4
SELECT
    district,
    COUNT(*) AS clinic_count,
    COUNT(opened_date) AS known_open_date_count,
    COUNT(CASE WHEN YEAR(opened_date) = 2025 THEN 1 END) AS opened_in_2025_count,
    ROUND(
        COUNT(CASE WHEN YEAR(opened_date) = 2025 THEN 1 END)
        / NULLIF(COUNT(opened_date), 0) * 100,
        2
    ) AS opened_in_2025_pct
FROM facilities
WHERE facility_type = '의원'
GROUP BY district
ORDER BY district ASC;
