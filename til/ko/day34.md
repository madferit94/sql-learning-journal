# Day 34 — 축구 팀별 수비 집계 · 경기당 허용 슈팅과 xGA

[English](../en/day34.md) · [목차](../../README.ko.md) · [SQL](../../sql/day34.sql)

MySQL 8.4.11 · `papo_study.papo_matches_raw` · Day 33과 같은 2026/27시즌 11월 30일까지 EPL·라리가·세리에 A 389경기입니다. 원본의 한 행은 경기 한 건이고, `all_matches`의 한 행은 한 팀의 한 경기입니다. `shots_against`는 상대에게 허용한 슈팅 수이고 `xg_against`는 상대 팀의 기대득점(xGA)입니다.

## 문제 1 — 팀별 경기 수와 총 허용 슈팅·총 xGA

세 리그의 모든 팀을 대상으로 경기 수, 총 허용 슈팅, 총 xGA를 구하세요. 리그·팀당 한 행을 만들고 리그와 팀 순으로 정렬하세요.

### 입력 예시 (가상)

| league | fixture_id | team | shots_against | xg_against |
| --- | --- | --- | --- | --- |
| epl | 101 | A | 8 | 0.90 |
| epl | 102 | A | 12 | 1.50 |
| epl | 101 | B | 10 | 1.20 |

### 예상 출력 (가상)

| league | team | match_count | total_shots_against | total_xga |
| --- | --- | --- | --- | --- |
| epl | A | 2 | 20 | 2.40 |
| epl | B | 1 | 10 | 1.20 |

### 최종 기록 SQL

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

### 실제 결과 (60행 중 발췌)

| league | team | match_count | total_shots_against | total_xga |
| --- | --- | --- | --- | --- |
| epl | Brighton & Hove Albion | 12 | 131 | 16.420000 |
| la-liga | Real Betis | 14 | 212 | 24.070000 |
| serie-a | Como | 13 | 154 | 15.720000 |

### 계산과 검증

`GROUP BY league, team`은 `COUNT(*)`와 `SUM()`이 있는 `xga_count` 안에서 적용합니다. 두 CTE는 `WITH` 하나로 시작해 쉼표로 연결합니다. 양쪽 리그 코드가 같아야 홈·원정이 모두 집계됩니다.

## 문제 2 — 경기당 허용 슈팅과 경기당 xGA

문제 1의 다섯 컬럼과 팀 수를 유지하고, 총 허용 슈팅과 총 xGA를 각각 경기 수로 나눠 소수 둘째 자리까지 표시하세요.

### 입력 예시 (가상)

| league | team | match_count | total_shots_against | total_xga |
| --- | --- | --- | --- | --- |
| epl | A | 2 | 20 | 2.40 |
| epl | B | 1 | 10 | 1.20 |

### 예상 출력 (가상)

| league | team | match_count | total_shots_against | total_xga | shots_allowed_per_match | xga_per_match |
| --- | --- | --- | --- | --- | --- | --- |
| epl | A | 2 | 20 | 2.40 | 10.00 | 1.20 |
| epl | B | 1 | 10 | 1.20 | 10.00 | 1.20 |

### 최종 기록 SQL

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

### 실제 결과 (60행 중 발췌)

| league | team | match_count | total_shots_against | total_xga | shots_allowed_per_match | xga_per_match |
| --- | --- | --- | --- | --- | --- | --- |
| epl | Brighton & Hove Albion | 12 | 131 | 16.420000 | 10.92 | 1.37 |
| la-liga | Real Betis | 14 | 212 | 24.070000 | 15.14 | 1.72 |
| serie-a | Como | 13 | 154 | 15.720000 | 11.85 | 1.21 |

### 계산과 검증

총계에서 다시 그룹화할 필요 없이 마지막 SELECT에서 나눕니다. `total_xga`는 집계 별칭이므로 한 번만 정의합니다. 브라이튼은 131 ÷ 12 = 10.92, 16.42 ÷ 12 = 1.37입니다.

## 재실행 검증

두 쿼리를 MySQL에서 별도로 재실행했습니다. 리그별 20팀씩 60행, 경기 수 합계 778이었습니다. 1번은 제출한 2번 결과의 공통 다섯 컬럼과 대조했고, 2번은 제출한 전체 결과와 대조해 일치했습니다.
