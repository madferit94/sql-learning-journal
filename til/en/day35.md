# Day 35 — Retail sales and negative quantities, and Seoul clinic opening shares

[한국어](../ko/day35.md) · [Index](../../README.md) · [SQL](../../sql/day35.sql)

MySQL 8.4 practice using Online Retail invoices and the year-end 2025 healthcare register snapshot. One row in `retail_study.invoice_items` is one invoice line, with `country`, `quantity` and `unit_price`. Retail exercises use positive unit prices. One row in `health_study.facilities` is one facility report. `district` is the district, `facility_type` is the facility category and `opened_date` is the opening date.

Use `USE retail_study;` for Exercises 1–3 and `USE health_study;` for Exercise 4.

## Exercise 1 — Summarize sales and negative-quantity amounts by country

For each country, sum the sales amount from positive quantities and the magnitude from negative quantities. Show zero for an absent category.

### Example input (illustrative)

| country | quantity | unit_price |
| --- | --- | --- |
| A | 30 | 10 |
| A | -5 | 10 |
| B | 20 | 10 |
| B | -2 | 10 |
| C | 4 | 10 |

### Expected output (illustrative)

| country | sales_amount | negative_qty_amount |
| --- | --- | --- |
| A | 300.00 | 50.00 |
| B | 200.00 | 20.00 |
| C | 40.00 | 0.00 |

### Final query recorded in the journal

```sql
SELECT
    country,
    SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END) AS sales_amount,
    SUM(CASE WHEN quantity < 0 THEN -quantity * unit_price ELSE 0 END) AS negative_qty_amount
FROM invoice_items
WHERE unit_price > 0
GROUP BY country;
```

### Recorded output (excerpt from 38 rows)

| country | sales_amount | negative_qty_amount |
| --- | --- | --- |
| United Kingdom | 9025222.084000 | 815291.600000 |
| Singapore | 21279.290000 | 12158.900000 |
| Iceland | 4310.000000 | 0.000000 |

### Calculation and verification

The two conditional SUM expressions handle the quantity signs. Reverse the sign for negative quantities to display their magnitude. The reason for an adjustment requires separate evidence.

## Exercise 2 — Calculate the negative-quantity amount relative to local sales

Add the negative-quantity amount divided by sales in each country, times 100. Display two decimal places and return NULL where sales are zero.

### Example input (illustrative)

| country | sales_amount | negative_qty_amount |
| --- | --- | --- |
| A | 300.00 | 50.00 |
| C | 40.00 | 0.00 |

### Expected output (illustrative)

| country | sales_amount | negative_qty_amount | negative_to_sale_pct |
| --- | --- | --- | --- |
| A | 300.00 | 50.00 | 16.67 |
| C | 40.00 | 0.00 | 0.00 |

### Final query recorded in the journal

```sql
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
```

### Recorded output (excerpt from 38 rows)

| country | sales_amount | negative_qty_amount | negative_to_sale_pct |
| --- | --- | --- | --- |
| United Kingdom | 9025222.084000 | 815291.600000 | 9.03 |
| Singapore | 21279.290000 | 12158.900000 | 57.14 |
| Iceland | 4310.000000 | 0.000000 | 0.00 |

### Calculation and verification

Aggregate once per country, then divide in the outer SELECT. The United Kingdom’s 9.03% uses its own sales as the denominator.

## Exercise 3 — Calculate each country’s share of the overall negative amount

Display each country’s negative amount, the total across all countries and its share. Return NULL if the overall amount is zero.

### Example input (illustrative)

| country | negative_qty_amount |
| --- | --- |
| A | 50.00 |
| B | 20.00 |
| C | 0.00 |

### Expected output (illustrative)

| country | negative_qty_amount | all_negative_qty_amount | share_pct |
| --- | --- | --- | --- |
| A | 50.00 | 70.00 | 71.43 |
| B | 20.00 | 70.00 | 28.57 |
| C | 0.00 | 70.00 | 0.00 |

### Final query recorded in the journal

```sql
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
```

### Recorded output (excerpt from 38 rows)

| country | negative_qty_amount | all_negative_qty_amount | share_pct |
| --- | --- | --- | --- |
| United Kingdom | 815291.600000 | 896812.490000 | 90.91 |
| EIRE | 20177.140000 | 896812.490000 | 2.25 |
| Iceland | 0.000000 | 896812.490000 | 0.00 |

### Calculation and verification

SUM() OVER () keeps the country rows and attaches the same total to each one. The outer SELECT uses the total alias as the denominator. The United Kingdom’s 90.91% uses the overall negative amount.

## Exercise 4 — Calculate the share of clinics opened in 2025 by district

For clinics, return total records, records with an opening date, the 2025 opening count and its share. Order by district ascending.

### Example input (illustrative)

| district | facility_type | opened_date |
| --- | --- | --- |
| A | 의원 | 2025-03-10 |
| A | 의원 | 2021-06-15 |
| A | 의원 | NULL |
| A | 약국 | 2025-04-01 |
| B | 의원 | 2022-09-05 |

### Expected output (illustrative)

| district | clinic_count | known_open_date_count | opened_in_2025_count | opened_in_2025_pct |
| --- | --- | --- | --- | --- |
| A | 3 | 2 | 1 | 50.00 |
| B | 1 | 1 | 0 | 0.00 |

### Final query recorded in the journal

```sql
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
```

### Recorded output (excerpt from 25 rows)

| district | clinic_count | known_open_date_count | opened_in_2025_count | opened_in_2025_pct |
| --- | --- | --- | --- | --- |
| 강남구 | 2109 | 2109 | 163 | 7.73 |
| 강동구 | 477 | 477 | 48 | 10.06 |
| 관악구 | 361 | 361 | 3 | 0.83 |

### Calculation and verification

Divide the 2025 count by the records with known opening dates. Gangnam has 163 ÷ 2,109 = 7.73%. All clinic records had opening dates in this snapshot. DBeaver displayed 25 rows using its MySQL connection.

MySQL reruns returned 38 rows for each retail query and 25 for the clinic query. The overall negative amount was 896,812.49. All proportions were checked against their numerators and denominators.
