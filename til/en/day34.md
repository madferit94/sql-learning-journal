# Day 34 — Football defence by team: shots allowed and xGA per match

[한국어](../ko/day34.md) · [Index](../../README.md) · [SQL](../../sql/day34.sql)

MySQL 8.4.11 · `papo_study.papo_matches_raw` · Same 389 EPL, La Liga and Serie A fixtures as Day 33, through November 30 of the 2026/27 season. Each raw row is one fixture. Each `all_matches` row is one team in one fixture. `shots_against` is shots allowed, and `xg_against` is the opponent’s expected goals (xGA).

## Exercise 1 — Count matches and total shots allowed and xGA by team

For every team in the three leagues, count matches and sum shots allowed and xGA. Return one row per league and team, ordered by league and team.

### Example input (illustrative)

| league | fixture_id | team | shots_against | xg_against |
| --- | --- | --- | --- | --- |
| epl | 101 | A | 8 | 0.90 |
| epl | 102 | A | 12 | 1.50 |
| epl | 101 | B | 10 | 1.20 |

### Expected output (illustrative)

| league | team | match_count | total_shots_against | total_xga |
| --- | --- | --- | --- | --- |
| epl | A | 2 | 20 | 2.40 |
| epl | B | 1 | 10 | 1.20 |

### Final query recorded in the journal

```sql
WITH all_matches AS (SELECT league, fixture_id, home AS team, away AS opponent, 'home' AS venue, CAST(TRIM(home_shots) AS UNSIGNED) AS shots_for, CAST(TRIM(away_shots) AS UNSIGNED) AS shots_against, CAST(home_xg AS DECIMAL(12, 6)) AS xg_for, CAST(away_xg AS DECIMAL(12, 6)) AS xg_against
FROM papo_matches_raw
WHERE league IN ('epl', 'la-liga', 'serie-a')

UNION ALL

SELECT league, fixture_id, away AS team, home AS opponent, 'away' AS venue,
CAST(TRIM(away_shots) AS UNSIGNED) AS shots_for,
CAST(TRIM(home_shots) AS UNSIGNED) AS shots_against,
CAST(away_xg AS DECIMAL(12, 6)) AS xg_for,
CAST(home_xg AS DECIMAL(12, 6)) AS xg_against
FROM papo_matches_raw
WHERE league IN ('epl', 'la-liga', 'serie-a')
),
xga_count AS (
    SELECT
        league,
        team,
        COUNT(*) AS match_count,
        SUM(shots_against) AS total_shots_against,
        SUM(xg_against) AS total_xga
    FROM all_matches
    GROUP BY league, team
)

SELECT
    league,
    team,
    match_count,
    total_shots_against,
    total_xga
FROM xga_count
ORDER BY league, team;
```

### Recorded output (excerpt from 60 rows)

| league | team | match_count | total_shots_against | total_xga |
| --- | --- | --- | --- | --- |
| epl | Brighton & Hove Albion | 12 | 131 | 16.420000 |
| la-liga | Real Betis | 14 | 212 | 24.070000 |
| serie-a | Como | 13 | 154 | 15.720000 |

### Calculation and verification

Place `GROUP BY league, team` in `xga_count` with `COUNT(*)` and `SUM()`. Connect the CTEs with a comma under one `WITH`. Both branches use the same league codes so both venues are included.

## Exercise 2 — Calculate shots allowed and xGA per match

Keep Exercise 1’s five columns and every team. Divide the two totals by match count and display two decimal places.

### Example input (illustrative)

| league | team | match_count | total_shots_against | total_xga |
| --- | --- | --- | --- | --- |
| epl | A | 2 | 20 | 2.40 |
| epl | B | 1 | 10 | 1.20 |

### Expected output (illustrative)

| league | team | match_count | total_shots_against | total_xga | shots_allowed_per_match | xga_per_match |
| --- | --- | --- | --- | --- | --- | --- |
| epl | A | 2 | 20 | 2.40 | 10.00 | 1.20 |
| epl | B | 1 | 10 | 1.20 | 10.00 | 1.20 |

### Final query recorded in the journal

```sql
WITH all_matches AS (SELECT league, fixture_id, home AS team, away AS opponent, 'home' AS venue, CAST(TRIM(home_shots) AS UNSIGNED) AS shots_for, CAST(TRIM(away_shots) AS UNSIGNED) AS shots_against, CAST(home_xg AS DECIMAL(12, 6)) AS xg_for, CAST(away_xg AS DECIMAL(12, 6)) AS xg_against
FROM papo_matches_raw
WHERE league IN ('epl', 'la-liga', 'serie-a')

UNION ALL

SELECT league, fixture_id, away AS team, home AS opponent, 'away' AS venue,
CAST(TRIM(away_shots) AS UNSIGNED) AS shots_for,
CAST(TRIM(home_shots) AS UNSIGNED) AS shots_against,
CAST(away_xg AS DECIMAL(12, 6)) AS xg_for,
CAST(home_xg AS DECIMAL(12, 6)) AS xg_against
FROM papo_matches_raw
WHERE league IN ('epl', 'la-liga', 'serie-a')
),
xga_count AS (
    SELECT
        league,
        team,
        COUNT(*) AS match_count,
        SUM(shots_against) AS total_shots_against,
        SUM(xg_against) AS total_xga
    FROM all_matches
    GROUP BY league, team
)

SELECT
    league,
    team,
    match_count,
    total_shots_against,
    total_xga,
    ROUND(total_shots_against / match_count, 2) AS shots_allowed_per_match,
    ROUND(total_xga / match_count, 2) AS xga_per_match
FROM xga_count
ORDER BY league, team;
```

### Recorded output (excerpt from 60 rows)

| league | team | match_count | total_shots_against | total_xga | shots_allowed_per_match | xga_per_match |
| --- | --- | --- | --- | --- | --- | --- |
| epl | Brighton & Hove Albion | 12 | 131 | 16.420000 | 10.92 | 1.37 |
| la-liga | Real Betis | 14 | 212 | 24.070000 | 15.14 | 1.72 |
| serie-a | Como | 13 | 154 | 15.720000 | 11.85 | 1.21 |

### Calculation and verification

Calculate the rates in the final SELECT at team granularity. Define the `total_xga` alias once. For Brighton, 131 ÷ 12 = 10.92 and 16.42 ÷ 12 = 1.37.

## Execution verification

Both queries were rerun in MySQL. They returned 60 teams, 20 per league, with match counts summing to 778. Exercise 1 matched the five shared columns in the submitted Exercise 2 result. Exercise 2 matched the entire submitted result.
