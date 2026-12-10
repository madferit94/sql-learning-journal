# Day 33 — 축구 3개 리그 · 팀 지표·리그 평균·시장가치 비교

[English](../en/day33.md) · [목차](../../README.ko.md) · [SQL](../../sql/day33.sql)

MySQL 8.4.11 · 2026/27시즌 11월 30일까지 EPL 120경기, 라리가 139경기, 세리에 A 130경기.

브라이튼·레알 베티스·코모가 소속 리그 평균과 시장가치가 비슷한 팀에 비해 어떤 기회를 만들고 허용했는지, 경기별 xG 차이가 승점과 어떻게 함께 나타났는지 살펴봅니다.

`papo_study.papo_matches_raw`는 `papo_2026-27_488_match_stats.csv`에서 적재합니다. 원본 한 행에는 한 경기의 홈·원정 팀과 각각의 득점·슈팅·기대득점(xG) 등이 들어 있습니다. 피지컬은 제외하고, 사용 지표의 홈·원정 값이 원본 488경기에서 모두 있고 숫자 형식이 맞는지 확인했습니다. 사용한 지표의 단위는 `papo_2026-27_metric_dictionary.csv`를 따릅니다.

4번을 실행할 때는 같은 MySQL 접속에서 아래 임시 테이블을 만든 뒤, 11월 30일 기준 Transfermarkt 스냅샷 `squad_values_2026-11-30_three_leagues.csv`의 네 컬럼을 같은 이름으로 넣습니다. 데이터 파일은 별도로 준비합니다.

```sql
CREATE TEMPORARY TABLE papo_values_input (
    league VARCHAR(16) NOT NULL,
    team_transfermarkt VARCHAR(128) NOT NULL,
    valuation_date DATE NOT NULL,
    squad_value_eur BIGINT NOT NULL,
    PRIMARY KEY (league, team_transfermarkt, valuation_date)
) DEFAULT CHARSET=utf8mb4;
```

## 문제 1 — 홈·원정 기록을 팀·경기 표로 펼치기

EPL·라리가·세리에 A의 389경기를 홈·원정별 두 행으로 펼깁니다. 각 행에 우리 팀과 상대 팀의 득실·슈팅·xG를 붙이고, 경기 결과에 따라 3·1·0점을 부여하세요.

### 입력 예시 (가상)

| fixture_id | home | away | home_shots | away_shots | home_goals | away_goals |
| --- | --- | --- | --- | --- | --- | --- |
| 101 | A | B | 10 | 8 | 2 | 1 |

### 예상 출력 (가상)

| fixture_id | team | venue | shots_for | shots_against | points |
| --- | --- | --- | --- | --- | --- |
| 101 | A | home | 10 | 8 | 3 |
| 101 | B | away | 8 | 10 | 0 |

### 최종 기록 SQL

```sql
WITH team_matches AS (
    SELECT league,
           fixture_id,
           `date` AS match_date,
           home AS team,
           away AS opponent,
           'home' AS venue,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(home_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(home_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(home_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(home_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(home_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
    UNION ALL
    SELECT league,
           fixture_id,
           `date` AS match_date,
           away AS team,
           home AS opponent,
           'away' AS venue,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(away_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(away_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(away_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(away_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(away_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
),
team_results AS (
    SELECT team_matches.*,
           CASE WHEN goals_for > goals_against THEN 3
                WHEN goals_for = goals_against THEN 1
                WHEN goals_for < goals_against THEN 0 END AS points
    FROM team_matches
)
SELECT * FROM team_results ORDER BY league, fixture_id, venue DESC;
```

### 실제 결과 (총 778행, 발췌)

| fixture_id | team | venue | shots_for | shots_against | xg_for | xg_against | points |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 19732742 | Deportivo Alavés | home | 18 | 6 | 1.930000 | 0.240000 | 3 |
| 19732742 | Getafe | away | 6 | 18 | 0.240000 | 1.930000 | 0 |

### 계산과 검증

19732742 경기에서 알라베스는 슈팅 18, 허용 슈팅 6, xG 1.93, xGA 0.24, 승점 3입니다. 헤타페는 반대 방향의 지표와 승점 0을 갖습니다. 389경기 모두 홈·원정 각각 1행이며, 슈팅·득실·xG의 양쪽 방향과 승점 합을 대조했습니다.

## 문제 2 — 60팀 공격·패스·수비 지표 요약

리그와 팀별로 경기 수·공격·수비·패스·득실·승점을 집계하고 경기당 수치와 슈팅당 xG를 구하세요.

### 입력 예시 (가상)

| team | fixture_id | shots_for | xg_for |
| --- | --- | --- | --- |
| A | 101 | 10 | 1.20 |
| A | 102 | 14 | 1.55 |

### 예상 출력 (가상)

| team | match_count | shots_per_match | xg_per_match | xg_per_shot |
| --- | --- | --- | --- | --- |
| A | 2 | 12.000 | 1.375 | 0.1146 |

### 최종 기록 SQL

```sql
WITH team_matches AS (
    SELECT league,
           fixture_id,
           `date` AS match_date,
           home AS team,
           away AS opponent,
           'home' AS venue,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(home_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(home_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(home_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(home_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(home_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
    UNION ALL
    SELECT league,
           fixture_id,
           `date` AS match_date,
           away AS team,
           home AS opponent,
           'away' AS venue,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(away_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(away_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(away_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(away_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(away_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
),
team_results AS (
    SELECT team_matches.*,
           CASE WHEN goals_for > goals_against THEN 3
                WHEN goals_for = goals_against THEN 1
                WHEN goals_for < goals_against THEN 0 END AS points
    FROM team_matches
),
team_totals AS (
    SELECT league, team, COUNT(*) AS match_count,
           SUM(goals_for) AS total_goals_for,
           SUM(goals_against) AS total_goals_against,
           SUM(shots_for) AS total_shots_for,
           SUM(shots_against) AS total_shots_against,
           SUM(xg_for) AS total_xg_for,
           SUM(xg_against) AS total_xg_against,
           SUM(passes) AS total_passes,
           SUM(accurate_passes) AS total_accurate_passes,
           SUM(final_third_entries) AS total_final_third_entries,
           SUM(touches_in_box) AS total_touches_in_box,
           SUM(points) AS total_points,
           AVG(possession_pct) AS avg_possession_pct
    FROM team_results
    GROUP BY league, team
),
team_profiles AS (
    SELECT team_totals.*,
           CAST(total_shots_for AS DECIMAL(22,10)) / match_count AS shots_per_match,
           total_xg_for / match_count AS xg_per_match,
           total_xg_for / NULLIF(total_shots_for, 0) AS xg_per_shot,
           CAST(total_shots_against AS DECIMAL(22,10)) / match_count AS shots_allowed_per_match,
           total_xg_against / match_count AS xga_per_match,
           CAST(total_goals_for AS DECIMAL(22,10)) / match_count AS goals_per_match,
           CAST(total_goals_against AS DECIMAL(22,10)) / match_count AS goals_allowed_per_match,
           CAST(total_points AS DECIMAL(22,10)) / match_count AS points_per_match,
           CAST(total_passes AS DECIMAL(22,10)) / match_count AS passes_per_match,
           CAST(total_accurate_passes AS DECIMAL(22,10)) * 100 / NULLIF(total_passes, 0) AS pass_accuracy_pct,
           avg_possession_pct AS possession_pct,
           CAST(total_final_third_entries AS DECIMAL(22,10)) / match_count AS final_third_entries_per_match,
           CAST(total_touches_in_box AS DECIMAL(22,10)) / match_count AS box_touches_per_match
    FROM team_totals
)
SELECT p.league, p.team, p.match_count, p.total_goals_for, p.total_goals_against, p.total_shots_for, p.total_shots_against, p.total_xg_for, p.total_xg_against, p.total_passes, p.total_accurate_passes, p.total_final_third_entries, p.total_touches_in_box, p.total_points,
       ROUND(p.shots_per_match, 3) AS shots_per_match,
       ROUND(p.xg_per_match, 3) AS xg_per_match,
       ROUND(p.xg_per_shot, 4) AS xg_per_shot,
       ROUND(p.shots_allowed_per_match, 3) AS shots_allowed_per_match,
       ROUND(p.xga_per_match, 3) AS xga_per_match,
       ROUND(p.goals_per_match, 3) AS goals_per_match,
       ROUND(p.goals_allowed_per_match, 3) AS goals_allowed_per_match,
       ROUND(p.points_per_match, 3) AS points_per_match,
       ROUND(p.passes_per_match, 3) AS passes_per_match,
       ROUND(p.pass_accuracy_pct, 3) AS pass_accuracy_pct,
       ROUND(p.possession_pct, 3) AS possession_pct,
       ROUND(p.final_third_entries_per_match, 3) AS final_third_entries_per_match,
       ROUND(p.box_touches_per_match, 3) AS box_touches_per_match
FROM team_profiles AS p ORDER BY p.league, p.team;
```

### 실제 결과 (총 60행, 발췌)

| team | match_count | shots_per_match | xg_per_match | xg_per_shot | shots_allowed_per_match | xga_per_match | points_per_match | passes_per_match | final_third_entries_per_match |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 12 | 17.500 | 1.941 | 0.1109 | 10.917 | 1.368 | 1.833 | 523.083 | 61.667 |
| Real Betis | 14 | 16.071 | 1.531 | 0.0952 | 15.143 | 1.719 | 1.929 | 511.643 | 54.143 |
| Como | 13 | 18.154 | 1.567 | 0.0863 | 11.846 | 1.209 | 2.231 | 638.000 | 63.615 |

### 계산과 검증

경기당 수치의 분모는 경기 수입니다. 슈팅당 xG는 팀 누적 xG ÷ 누적 슈팅, 패스 성공률은 누적 성공 패스 ÷ 누적 패스 × 100입니다. 60팀의 경기 수 합계는 778입니다.

## 문제 3 — 관심 팀을 소속 리그 평균과 비교

리그별로 20팀의 팀 단위 지표에 동일 가중치를 주어 평균을 구한 뒤 세 팀을 비교하세요. 대상 팀도 평균에 포함합니다.

### 입력 예시 (가상)

| team | xg_per_match |
| --- | --- |
| A | 1.80 |
| B | 1.20 |

### 예상 출력 (가상)

| team | xg_per_match | league_xg_per_match |
| --- | --- | --- |
| A | 1.80 | 1.50 |

### 최종 기록 SQL

```sql
WITH team_matches AS (
    SELECT league,
           fixture_id,
           `date` AS match_date,
           home AS team,
           away AS opponent,
           'home' AS venue,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(home_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(home_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(home_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(home_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(home_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
    UNION ALL
    SELECT league,
           fixture_id,
           `date` AS match_date,
           away AS team,
           home AS opponent,
           'away' AS venue,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(away_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(away_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(away_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(away_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(away_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
),
team_results AS (
    SELECT team_matches.*,
           CASE WHEN goals_for > goals_against THEN 3
                WHEN goals_for = goals_against THEN 1
                WHEN goals_for < goals_against THEN 0 END AS points
    FROM team_matches
),
team_totals AS (
    SELECT league, team, COUNT(*) AS match_count,
           SUM(goals_for) AS total_goals_for,
           SUM(goals_against) AS total_goals_against,
           SUM(shots_for) AS total_shots_for,
           SUM(shots_against) AS total_shots_against,
           SUM(xg_for) AS total_xg_for,
           SUM(xg_against) AS total_xg_against,
           SUM(passes) AS total_passes,
           SUM(accurate_passes) AS total_accurate_passes,
           SUM(final_third_entries) AS total_final_third_entries,
           SUM(touches_in_box) AS total_touches_in_box,
           SUM(points) AS total_points,
           AVG(possession_pct) AS avg_possession_pct
    FROM team_results
    GROUP BY league, team
),
team_profiles AS (
    SELECT team_totals.*,
           CAST(total_shots_for AS DECIMAL(22,10)) / match_count AS shots_per_match,
           total_xg_for / match_count AS xg_per_match,
           total_xg_for / NULLIF(total_shots_for, 0) AS xg_per_shot,
           CAST(total_shots_against AS DECIMAL(22,10)) / match_count AS shots_allowed_per_match,
           total_xg_against / match_count AS xga_per_match,
           CAST(total_goals_for AS DECIMAL(22,10)) / match_count AS goals_per_match,
           CAST(total_goals_against AS DECIMAL(22,10)) / match_count AS goals_allowed_per_match,
           CAST(total_points AS DECIMAL(22,10)) / match_count AS points_per_match,
           CAST(total_passes AS DECIMAL(22,10)) / match_count AS passes_per_match,
           CAST(total_accurate_passes AS DECIMAL(22,10)) * 100 / NULLIF(total_passes, 0) AS pass_accuracy_pct,
           avg_possession_pct AS possession_pct,
           CAST(total_final_third_entries AS DECIMAL(22,10)) / match_count AS final_third_entries_per_match,
           CAST(total_touches_in_box AS DECIMAL(22,10)) / match_count AS box_touches_per_match
    FROM team_totals
),
league_baseline AS (
    SELECT league, COUNT(*) AS league_team_count,
           AVG(shots_per_match) AS league_shots_per_match,
           AVG(xg_per_match) AS league_xg_per_match,
           AVG(xg_per_shot) AS league_xg_per_shot,
           AVG(shots_allowed_per_match) AS league_shots_allowed_per_match,
           AVG(xga_per_match) AS league_xga_per_match,
           AVG(goals_per_match) AS league_goals_per_match,
           AVG(goals_allowed_per_match) AS league_goals_allowed_per_match,
           AVG(points_per_match) AS league_points_per_match,
           AVG(passes_per_match) AS league_passes_per_match,
           AVG(pass_accuracy_pct) AS league_pass_accuracy_pct,
           AVG(possession_pct) AS league_possession_pct,
           AVG(final_third_entries_per_match) AS league_final_third_entries_per_match,
           AVG(box_touches_per_match) AS league_box_touches_per_match
    FROM team_profiles
    GROUP BY league
)
SELECT p.league, p.team, b.league_team_count,
       ROUND(p.shots_per_match,3) AS shots_per_match, ROUND(b.league_shots_per_match,3) AS league_shots_per_match,
       ROUND(p.xg_per_match,3) AS xg_per_match, ROUND(b.league_xg_per_match,3) AS league_xg_per_match,
       ROUND(p.xg_per_shot,4) AS xg_per_shot, ROUND(b.league_xg_per_shot,4) AS league_xg_per_shot,
       ROUND(p.shots_allowed_per_match,3) AS shots_allowed_per_match, ROUND(b.league_shots_allowed_per_match,3) AS league_shots_allowed_per_match,
       ROUND(p.xga_per_match,3) AS xga_per_match, ROUND(b.league_xga_per_match,3) AS league_xga_per_match,
       ROUND(p.goals_per_match,3) AS goals_per_match, ROUND(b.league_goals_per_match,3) AS league_goals_per_match,
       ROUND(p.goals_allowed_per_match,3) AS goals_allowed_per_match, ROUND(b.league_goals_allowed_per_match,3) AS league_goals_allowed_per_match,
       ROUND(p.points_per_match,3) AS points_per_match, ROUND(b.league_points_per_match,3) AS league_points_per_match,
       ROUND(p.passes_per_match,3) AS passes_per_match, ROUND(b.league_passes_per_match,3) AS league_passes_per_match,
       ROUND(p.pass_accuracy_pct,3) AS pass_accuracy_pct, ROUND(b.league_pass_accuracy_pct,3) AS league_pass_accuracy_pct,
       ROUND(p.possession_pct,3) AS possession_pct, ROUND(b.league_possession_pct,3) AS league_possession_pct,
       ROUND(p.final_third_entries_per_match,3) AS final_third_entries_per_match, ROUND(b.league_final_third_entries_per_match,3) AS league_final_third_entries_per_match,
       ROUND(p.box_touches_per_match,3) AS box_touches_per_match, ROUND(b.league_box_touches_per_match,3) AS league_box_touches_per_match
FROM (SELECT * FROM team_profiles WHERE (league = 'epl' AND team = 'Brighton & Hove Albion') OR (league = 'la-liga' AND team = 'Real Betis') OR (league = 'serie-a' AND team = 'Como')) AS p
JOIN league_baseline AS b ON b.league = p.league
ORDER BY p.league;
```

### 실제 결과 (총 3행, 발췌)

| team | league_team_count | xg_per_match | league_xg_per_match | xg_per_shot | league_xg_per_shot | xga_per_match | league_xga_per_match | points_per_match | league_points_per_match |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 20 | 1.941 | 1.485 | 0.1109 | 0.1087 | 1.368 | 1.485 | 1.833 | 1.363 |
| Real Betis | 20 | 1.531 | 1.462 | 0.0952 | 0.1046 | 1.719 | 1.461 | 1.929 | 1.374 |
| Como | 20 | 1.567 | 1.540 | 0.0863 | 0.1056 | 1.209 | 1.540 | 2.231 | 1.412 |

### 계산과 검증

팀별 지표를 표시용으로 반올림하기 전에 리그 평균을 계산합니다. 코모는 리그 평균보다 경기당 파이널 서드 진입이 많았고 슈팅당 xG는 낮았습니다.

## 문제 4 — 시장가치가 가까운 팀 두 곳씩 찾기

11월 30일 기준 선수단 추정 시장가치를 구단명과 리그로 연결합니다. 같은 리그에서 대상 팀을 제외하고 가치 금액의 절대 차이가 가장 작은 두 팀을 고르세요. 동률은 팀 이름순으로 정렬합니다.

### 입력 예시 (가상)

| team | squad_value_eur |
| --- | --- |
| A | 100000000 |
| B | 95000000 |
| C | 108000000 |
| D | 90000000 |

### 예상 출력 (가상)

| target_team | comparison_team | value_gap_eur |
| --- | --- | --- |
| A | B | 5000000 |
| A | C | 8000000 |

### 최종 기록 SQL

```sql
WITH team_matches AS (
    SELECT league,
           fixture_id,
           `date` AS match_date,
           home AS team,
           away AS opponent,
           'home' AS venue,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(home_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(home_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(home_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(home_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(home_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
    UNION ALL
    SELECT league,
           fixture_id,
           `date` AS match_date,
           away AS team,
           home AS opponent,
           'away' AS venue,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(away_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(away_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(away_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(away_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(away_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
),
team_results AS (
    SELECT team_matches.*,
           CASE WHEN goals_for > goals_against THEN 3
                WHEN goals_for = goals_against THEN 1
                WHEN goals_for < goals_against THEN 0 END AS points
    FROM team_matches
),
team_totals AS (
    SELECT league, team, COUNT(*) AS match_count,
           SUM(goals_for) AS total_goals_for,
           SUM(goals_against) AS total_goals_against,
           SUM(shots_for) AS total_shots_for,
           SUM(shots_against) AS total_shots_against,
           SUM(xg_for) AS total_xg_for,
           SUM(xg_against) AS total_xg_against,
           SUM(passes) AS total_passes,
           SUM(accurate_passes) AS total_accurate_passes,
           SUM(final_third_entries) AS total_final_third_entries,
           SUM(touches_in_box) AS total_touches_in_box,
           SUM(points) AS total_points,
           AVG(possession_pct) AS avg_possession_pct
    FROM team_results
    GROUP BY league, team
),
team_profiles AS (
    SELECT team_totals.*,
           CAST(total_shots_for AS DECIMAL(22,10)) / match_count AS shots_per_match,
           total_xg_for / match_count AS xg_per_match,
           total_xg_for / NULLIF(total_shots_for, 0) AS xg_per_shot,
           CAST(total_shots_against AS DECIMAL(22,10)) / match_count AS shots_allowed_per_match,
           total_xg_against / match_count AS xga_per_match,
           CAST(total_goals_for AS DECIMAL(22,10)) / match_count AS goals_per_match,
           CAST(total_goals_against AS DECIMAL(22,10)) / match_count AS goals_allowed_per_match,
           CAST(total_points AS DECIMAL(22,10)) / match_count AS points_per_match,
           CAST(total_passes AS DECIMAL(22,10)) / match_count AS passes_per_match,
           CAST(total_accurate_passes AS DECIMAL(22,10)) * 100 / NULLIF(total_passes, 0) AS pass_accuracy_pct,
           avg_possession_pct AS possession_pct,
           CAST(total_final_third_entries AS DECIMAL(22,10)) / match_count AS final_third_entries_per_match,
           CAST(total_touches_in_box AS DECIMAL(22,10)) / match_count AS box_touches_per_match
    FROM team_totals
),
club_aliases (league, team, team_transfermarkt) AS (
    SELECT 'epl', 'Arsenal', 'Arsenal FC'
    UNION ALL
    SELECT 'epl', 'Bournemouth', 'AFC Bournemouth'
    UNION ALL
    SELECT 'epl', 'Brentford', 'Brentford FC'
    UNION ALL
    SELECT 'epl', 'Chelsea', 'Chelsea FC'
    UNION ALL
    SELECT 'epl', 'Everton', 'Everton FC'
    UNION ALL
    SELECT 'epl', 'Fulham', 'Fulham FC'
    UNION ALL
    SELECT 'epl', 'Sunderland', 'Sunderland AFC'
    UNION ALL
    SELECT 'la-liga', 'Athletic Club', 'Athletic Bilbao'
    UNION ALL
    SELECT 'la-liga', 'Atlético Madrid', 'Atlético de Madrid'
    UNION ALL
    SELECT 'la-liga', 'Celta Vigo', 'Celta de Vigo'
    UNION ALL
    SELECT 'la-liga', 'Deportivo de A Coruña', 'Deportivo A Coruña'
    UNION ALL
    SELECT 'la-liga', 'Elche', 'Elche CF'
    UNION ALL
    SELECT 'la-liga', 'Espanyol', 'RCD Espanyol Barcelona'
    UNION ALL
    SELECT 'la-liga', 'Getafe', 'Getafe CF'
    UNION ALL
    SELECT 'la-liga', 'Osasuna', 'CA Osasuna'
    UNION ALL
    SELECT 'la-liga', 'Real Betis', 'Real Betis Balompié'
    UNION ALL
    SELECT 'la-liga', 'Real Racing Club', 'Racing Santander'
    UNION ALL
    SELECT 'la-liga', 'Sevilla', 'Sevilla FC'
    UNION ALL
    SELECT 'la-liga', 'Valencia', 'Valencia CF'
    UNION ALL
    SELECT 'la-liga', 'Villarreal', 'Villarreal CF'
    UNION ALL
    SELECT 'serie-a', 'Atalanta', 'Atalanta BC'
    UNION ALL
    SELECT 'serie-a', 'Bologna', 'Bologna FC 1909'
    UNION ALL
    SELECT 'serie-a', 'Cagliari', 'Cagliari Calcio'
    UNION ALL
    SELECT 'serie-a', 'Como', 'Como 1907'
    UNION ALL
    SELECT 'serie-a', 'Fiorentina', 'ACF Fiorentina'
    UNION ALL
    SELECT 'serie-a', 'Frosinone', 'Frosinone Calcio'
    UNION ALL
    SELECT 'serie-a', 'Genoa', 'Genoa CFC'
    UNION ALL
    SELECT 'serie-a', 'Inter', 'Inter Milan'
    UNION ALL
    SELECT 'serie-a', 'Juventus', 'Juventus FC'
    UNION ALL
    SELECT 'serie-a', 'Lazio', 'SS Lazio'
    UNION ALL
    SELECT 'serie-a', 'Lecce', 'US Lecce'
    UNION ALL
    SELECT 'serie-a', 'Monza', 'AC Monza'
    UNION ALL
    SELECT 'serie-a', 'Parma', 'Parma Calcio 1913'
    UNION ALL
    SELECT 'serie-a', 'Sassuolo', 'US Sassuolo'
    UNION ALL
    SELECT 'serie-a', 'Torino', 'Torino FC'
    UNION ALL
    SELECT 'serie-a', 'Udinese', 'Udinese Calcio'
    UNION ALL
    SELECT 'serie-a', 'Venezia', 'Venezia FC'
),
valued_profiles AS (
    SELECT DISTINCT p.*, v.squad_value_eur
    FROM team_profiles AS p
    LEFT JOIN club_aliases AS a ON a.league = p.league AND a.team = p.team
    JOIN papo_values_input AS v
      ON v.league = p.league
     AND v.team_transfermarkt = COALESCE(a.team_transfermarkt, p.team)
     AND v.valuation_date = '2026-11-30'
),
tagged_profiles AS (
    SELECT valued_profiles.*,
           CASE league
               WHEN 'epl' THEN 'Brighton & Hove Albion'
               WHEN 'la-liga' THEN 'Real Betis'
               WHEN 'serie-a' THEN 'Como'
           END AS target_team
    FROM valued_profiles
),
compared_profiles AS (
    SELECT tagged_profiles.*,
           MAX(CASE WHEN team = target_team THEN squad_value_eur END)
               OVER (PARTITION BY league) AS target_squad_value_eur
    FROM tagged_profiles
),
ranked_peers AS (
    SELECT compared_profiles.*,
           ABS(squad_value_eur - target_squad_value_eur) AS value_gap_eur,
           ROW_NUMBER() OVER (
               PARTITION BY league
               ORDER BY (team <> target_team),
                        ABS(squad_value_eur - target_squad_value_eur), team
           ) - 1 AS peer_rank
    FROM compared_profiles
)
SELECT p.league, p.target_team, p.target_squad_value_eur, p.peer_rank, p.team AS comparison_team,
       p.squad_value_eur, p.value_gap_eur,
       ROUND(p.shots_per_match, 3) AS shots_per_match,
       ROUND(p.xg_per_match, 3) AS xg_per_match,
       ROUND(p.xg_per_shot, 4) AS xg_per_shot,
       ROUND(p.shots_allowed_per_match, 3) AS shots_allowed_per_match,
       ROUND(p.xga_per_match, 3) AS xga_per_match,
       ROUND(p.goals_per_match, 3) AS goals_per_match,
       ROUND(p.goals_allowed_per_match, 3) AS goals_allowed_per_match,
       ROUND(p.points_per_match, 3) AS points_per_match,
       ROUND(p.passes_per_match, 3) AS passes_per_match,
       ROUND(p.pass_accuracy_pct, 3) AS pass_accuracy_pct,
       ROUND(p.possession_pct, 3) AS possession_pct,
       ROUND(p.final_third_entries_per_match, 3) AS final_third_entries_per_match,
       ROUND(p.box_touches_per_match, 3) AS box_touches_per_match
FROM ranked_peers AS p
WHERE p.peer_rank <= 2
ORDER BY p.league, p.peer_rank;
```

### 실제 결과 (총 9행, 발췌)

| target_team | peer_rank | comparison_team | squad_value_eur | value_gap_eur | xg_per_match | xga_per_match | points_per_match |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 0 | Brighton & Hove Albion | 700000000 | 0 | 1.941 | 1.368 | 1.833 |
| Brighton & Hove Albion | 1 | Newcastle United | 712100000 | 12100000 | 1.188 | 1.662 | 1.333 |
| Brighton & Hove Albion | 2 | Brentford | 633800000 | 66200000 | 1.636 | 1.450 | 1.667 |
| Real Betis | 0 | Real Betis | 259100000 | 0 | 1.531 | 1.719 | 1.929 |
| Real Betis | 1 | Athletic Club | 229800000 | 29300000 | 1.738 | 1.235 | 1.462 |
| Real Betis | 2 | Real Sociedad | 291800000 | 32700000 | 1.601 | 1.736 | 1.571 |
| Como | 0 | Como | 568150000 | 0 | 1.567 | 1.209 | 2.231 |
| Como | 1 | Juventus | 613600000 | 45450000 | 1.432 | 0.759 | 1.615 |
| Como | 2 | AC Milan | 503200000 | 64950000 | 1.708 | 1.222 | 2.308 |

### 계산과 검증

표기가 다른 37팀을 별칭으로 연결하고 60팀 일대일 연결과 미매칭 0팀을 확인했습니다. 결과의 peer_rank 0은 대상 팀이고, 1·2가 비교팀입니다.

## 문제 5 — 대상 팀의 경기별 xG 차이와 승점 보기

세 팀의 경기별 xG와 xGA, 두 값의 차이, 득점·실점·승점을 함께 출력하세요.

### 입력 예시 (가상)

| team | xg_for | xg_against | goals_for | goals_against |
| --- | --- | --- | --- | --- |
| A | 1.50 | 0.80 | 1 | 1 |

### 예상 출력 (가상)

| team | xg_diff | points |
| --- | --- | --- |
| A | 0.70 | 1 |

### 최종 기록 SQL

```sql
WITH team_matches AS (
    SELECT league,
           fixture_id,
           `date` AS match_date,
           home AS team,
           away AS opponent,
           'home' AS venue,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(home_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(home_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(home_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(home_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(home_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
    UNION ALL
    SELECT league,
           fixture_id,
           `date` AS match_date,
           away AS team,
           home AS opponent,
           'away' AS venue,
           CAST(NULLIF(TRIM(away_goals), '') AS SIGNED) AS goals_for,
           CAST(NULLIF(TRIM(home_goals), '') AS SIGNED) AS goals_against,
           CAST(NULLIF(TRIM(away_shots), '') AS SIGNED) AS shots_for,
           CAST(NULLIF(TRIM(home_shots), '') AS SIGNED) AS shots_against,
           CAST(NULLIF(TRIM(away_xg), '') AS DECIMAL(14,6)) AS xg_for,
           CAST(NULLIF(TRIM(home_xg), '') AS DECIMAL(14,6)) AS xg_against,
           CAST(NULLIF(TRIM(away_passes), '') AS SIGNED) AS passes,
           CAST(NULLIF(TRIM(away_accurate_passes), '') AS SIGNED) AS accurate_passes,
           CAST(NULLIF(TRIM(away_final_third_entries), '') AS SIGNED) AS final_third_entries,
           CAST(NULLIF(TRIM(away_touches_in_box), '') AS SIGNED) AS touches_in_box,
           CAST(NULLIF(TRIM(away_possession_pct), '') AS DECIMAL(14,6)) AS possession_pct
    FROM papo_study.papo_matches_raw
    WHERE league IN ('epl','la-liga','serie-a')
      AND season = '2026-27' AND `date` <= '2026-11-30'
),
team_results AS (
    SELECT team_matches.*,
           CASE WHEN goals_for > goals_against THEN 3
                WHEN goals_for = goals_against THEN 1
                WHEN goals_for < goals_against THEN 0 END AS points
    FROM team_matches
)
SELECT league, team, fixture_id, match_date, venue, opponent, goals_for, goals_against,
       xg_for, xg_against, xg_for - xg_against AS xg_diff, points
FROM team_results
WHERE (league = 'epl' AND team = 'Brighton & Hove Albion') OR (league = 'la-liga' AND team = 'Real Betis') OR (league = 'serie-a' AND team = 'Como')
ORDER BY league, match_date, fixture_id;
```

### 실제 결과 (총 39행, 발췌)

| team | match_date | opponent | goals_for | goals_against | xg_for | xg_against | xg_diff | points |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 2026-08-23 | Aston Villa | 4 | 0 | 3.770000 | 0.290000 | 3.480000 | 3 |
| Real Betis | 2026-10-25 | Celta Vigo | 0 | 0 | 1.150000 | 0.760000 | 0.390000 | 1 |
| Como | 2026-08-22 | Udinese | 1 | 1 | 1.500000 | 2.140000 | -0.640000 | 1 |

### 계산과 검증

베티스는 xG 차이가 양수였던 6경기에서 5승 1무, 음수였던 8경기에서 3승 2무 3패였습니다. 셀타 비고전에서 xG는 1.15 대 0.76, 실제 스코어는 0–0입니다. 당시 경기의 지표와 결과를 나란히 읽습니다.

## 검증 범위와 해석

MySQL 읽기 전용 쿼리의 결과를 Python과 Decimal로 재계산한 원본 집계와 대조했습니다. 검증한 키와 수치의 불일치는 0건이었습니다. 표에는 대표 행을 표시했습니다. 일정, 상대 강도와 경기 상황은 통제하지 않았으며, 선수단 가치는 비교군을 고르는 기준입니다.
