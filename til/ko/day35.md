# Day 35 — 이커머스 판매·차감 금액과 서울 의원 개설 비중

[English](../en/day35.md) · [목차](../../README.ko.md) · [SQL](../../sql/day35.sql)

2025년 말 의료기관 신고 스냅샷과 Online Retail 송장 자료를 MySQL 8.4에서 집계했습니다. `retail_study.invoice_items`의 한 행은 송장 상품 한 줄입니다. `country`는 국가, `quantity`는 수량, `unit_price`는 단가입니다. 이커머스 문제는 단가가 양수인 행에 한합니다. `health_study.facilities`의 한 행은 의료기관 신고 기록입니다. `district`는 자치구, `facility_type`은 기관 종류, `opened_date`는 개설일입니다.

접속 후 1~3번은 `USE retail_study;`, 4번은 `USE health_study;`를 실행합니다.

## 문제 1 — 국가별 판매액과 차감 기록 금액

국가마다 양수 수량 행의 판매액과 음수 수량 행의 금액 크기를 합산하세요. 한쪽 기록이 없다면 그 금액은 0입니다.

### 입력 예시 (가상)

| country | quantity | unit_price |
| --- | --- | --- |
| A | 30 | 10 |
| A | -5 | 10 |
| B | 20 | 10 |
| B | -2 | 10 |
| C | 4 | 10 |

### 예상 출력 (가상)

| country | sales_amount | negative_qty_amount |
| --- | --- | --- |
| A | 300.00 | 50.00 |
| B | 200.00 | 20.00 |
| C | 40.00 | 0.00 |

### 최종 기록 SQL

```sql
SELECT
    country,
    SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END) AS sales_amount,
    SUM(CASE WHEN quantity < 0 THEN -quantity * unit_price ELSE 0 END) AS negative_qty_amount
FROM invoice_items
WHERE unit_price > 0
GROUP BY country;
```

### 실제 결과 (38행 중 발췌)

| country | sales_amount | negative_qty_amount |
| --- | --- | --- |
| United Kingdom | 9025222.084000 | 815291.600000 |
| Singapore | 21279.290000 | 12158.900000 |
| Iceland | 4310.000000 | 0.000000 |

### 계산과 검증

양수·음수 수량은 두 조건부 SUM에서 각각 집계합니다. 음수 수량은 부호를 바꾸어 차감 금액의 크기를 표시합니다. 차감 사유의 구분에는 별도 기록이 필요합니다.

## 문제 2 — 국가별 판매액 대비 차감 기록 비율

문제 1의 결과에 차감 기록 금액 ÷ 해당 국가 판매액 × 100을 붙이세요. 표시 자릿수는 두 자리이며 판매액이 0이면 NULL입니다.

### 입력 예시 (가상)

| country | sales_amount | negative_qty_amount |
| --- | --- | --- |
| A | 300.00 | 50.00 |
| C | 40.00 | 0.00 |

### 예상 출력 (가상)

| country | sales_amount | negative_qty_amount | negative_to_sale_pct |
| --- | --- | --- | --- |
| A | 300.00 | 50.00 | 16.67 |
| C | 40.00 | 0.00 | 0.00 |

### 최종 기록 SQL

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

### 실제 결과 (38행 중 발췌)

| country | sales_amount | negative_qty_amount | negative_to_sale_pct |
| --- | --- | --- | --- |
| United Kingdom | 9025222.084000 | 815291.600000 | 9.03 |
| Singapore | 21279.290000 | 12158.900000 | 57.14 |
| Iceland | 4310.000000 | 0.000000 | 0.00 |

### 계산과 검증

먼저 한 행당 한 국가의 합계를 만들고 그다음 SELECT에서 나눕니다. 영국의 9.03%는 영국 판매액을 분모로 사용했습니다.

## 문제 3 — 전 국가 차감 기록 금액 중 국가별 비중

국가별 차감 금액과 모든 국가의 차감 금액 합계, 각 국가의 비중을 함께 표시하세요. 전체가 0이면 비중은 NULL입니다.

### 입력 예시 (가상)

| country | negative_qty_amount |
| --- | --- |
| A | 50.00 |
| B | 20.00 |
| C | 0.00 |

### 예상 출력 (가상)

| country | negative_qty_amount | all_negative_qty_amount | share_pct |
| --- | --- | --- | --- |
| A | 50.00 | 70.00 | 71.43 |
| B | 20.00 | 70.00 | 28.57 |
| C | 0.00 | 70.00 | 0.00 |

### 최종 기록 SQL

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

### 실제 결과 (38행 중 발췌)

| country | negative_qty_amount | all_negative_qty_amount | share_pct |
| --- | --- | --- | --- |
| United Kingdom | 815291.600000 | 896812.490000 | 90.91 |
| EIRE | 20177.140000 | 896812.490000 | 2.25 |
| Iceland | 0.000000 | 896812.490000 | 0.00 |

### 계산과 검증

SUM() OVER ()는 국가별 행을 유지하면서 전체 합계를 각 행에 붙입니다. 바깥 SELECT에서 합계 별칭을 분모로 씁니다. 영국의 90.91%는 전 국가 차감액을 분모로 사용했습니다.

## 문제 4 — 2025년 개설 의원의 구별 비중

의원만 대상으로 전체 건수, 개설일이 있는 건수, 2025년 개설 건수, 2025년 개설 비중을 구하세요. 구 이름 오름차순으로 정렬합니다.

### 입력 예시 (가상)

| district | facility_type | opened_date |
| --- | --- | --- |
| A | 의원 | 2025-03-10 |
| A | 의원 | 2021-06-15 |
| A | 의원 | NULL |
| A | 약국 | 2025-04-01 |
| B | 의원 | 2022-09-05 |

### 예상 출력 (가상)

| district | clinic_count | known_open_date_count | opened_in_2025_count | opened_in_2025_pct |
| --- | --- | --- | --- | --- |
| A | 3 | 2 | 1 | 50.00 |
| B | 1 | 1 | 0 | 0.00 |

### 최종 기록 SQL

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

### 실제 결과 (25행 중 발췌)

| district | clinic_count | known_open_date_count | opened_in_2025_count | opened_in_2025_pct |
| --- | --- | --- | --- | --- |
| 강남구 | 2109 | 2109 | 163 | 7.73 |
| 강동구 | 477 | 477 | 48 | 10.06 |
| 관악구 | 361 | 361 | 3 | 0.83 |

### 계산과 검증

분자는 2025년 개설 건수, 분모는 개설일이 있는 건수입니다. 강남구는 163 ÷ 2,109 = 7.73%입니다. 의원 기록의 개설일 누락은 0건이었습니다. DBeaver의 MySQL 연결에서도 25행을 확인했습니다.

MySQL 재실행에서 이커머스 각 38행, 의료 25행을 확인했습니다. 전 국가 차감액은 896,812.49였고, 각 비율은 해당 분자와 분모에서 다시 계산해 대조했습니다.
