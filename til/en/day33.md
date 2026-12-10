# Day 33 — Football across three leagues: team profiles, league averages, and squad value

[한국어](../ko/day33.md) · [Index](../../README.md) · [SQL](../../sql/day33.sql)

MySQL 8.4.11 · 2026/27 season through November 30 · 120 EPL, 139 La Liga and 130 Serie A fixtures.

Compare the chances Brighton, Real Betis and Como created and conceded with their league averages and clubs of similar squad value. Compare match-level xG differences with points earned.

Load `papo_study.papo_matches_raw` from `papo_2026-27_488_match_stats.csv`. Each raw row contains one fixture with home and away names, goals, shots and expected goals (xG), among other fields. Physical metrics are excluded. Both sides of all 488 source fixtures were checked for missing or nonnumeric values in the selected metrics. Metric units follow `papo_2026-27_metric_dictionary.csv`.

For Exercise 4, create the temporary table below in the same MySQL session and populate the four matching columns from the November 30 Transfermarkt extract `squad_values_2026-11-30_three_leagues.csv`. Supply the input files separately.

```sql
CREATE TEMPORARY TABLE papo_values_input (
    league VARCHAR(16) NOT NULL,
    team_transfermarkt VARCHAR(128) NOT NULL,
    valuation_date DATE NOT NULL,
    squad_value_eur BIGINT NOT NULL,
    PRIMARY KEY (league, team_transfermarkt, valuation_date)
) DEFAULT CHARSET=utf8mb4;
```

## Exercise 1 — Split each fixture into its home and away perspectives

Expand the 389 fixtures across the three leagues to one row per team and fixture. Record goals, shots and xG for and against, and compute points as 3, 1 or 0.

### Example input (illustrative)

| fixture_id | home | away | home_shots | away_shots | home_goals | away_goals |
| --- | --- | --- | --- | --- | --- | --- |
| 101 | A | B | 10 | 8 | 2 | 1 |

### Expected output (illustrative)

| fixture_id | team | venue | shots_for | shots_against | points |
| --- | --- | --- | --- | --- | --- |
| 101 | A | home | 10 | 8 | 3 |
| 101 | B | away | 8 | 10 | 0 |

### Final query recorded in the journal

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

### Recorded output (778 rows, excerpt)

| fixture_id | team | venue | shots_for | shots_against | xg_for | xg_against | points |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 19732742 | Deportivo Alavés | home | 18 | 6 | 1.930000 | 0.240000 | 3 |
| 19732742 | Getafe | away | 6 | 18 | 0.240000 | 1.930000 | 0 |

### Calculation and verification

In fixture 19732742, Alavés recorded 18 shots, 6 shots allowed, 1.93 xG, 0.24 xGA and 3 points. Getafe has the reversed directions and 0 points. Each fixture has one home and one away row. Goal, shot and xG symmetry and match point totals were checked.

## Exercise 2 — Summarize attack, passing and defence across 60 teams

Group by league and team to calculate match count, attack and defence totals, passing, goals and points. Derive per-match metrics and xG per shot.

### Example input (illustrative)

| team | fixture_id | shots_for | xg_for |
| --- | --- | --- | --- |
| A | 101 | 10 | 1.20 |
| A | 102 | 14 | 1.55 |

### Expected output (illustrative)

| team | match_count | shots_per_match | xg_per_match | xg_per_shot |
| --- | --- | --- | --- | --- |
| A | 2 | 12.000 | 1.375 | 0.1146 |

### Final query recorded in the journal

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

### Recorded output (60 rows, excerpt)

| team | match_count | shots_per_match | xg_per_match | xg_per_shot | shots_allowed_per_match | xga_per_match | points_per_match | passes_per_match | final_third_entries_per_match |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 12 | 17.500 | 1.941 | 0.1109 | 10.917 | 1.368 | 1.833 | 523.083 | 61.667 |
| Real Betis | 14 | 16.071 | 1.531 | 0.0952 | 15.143 | 1.719 | 1.929 | 511.643 | 54.143 |
| Como | 13 | 18.154 | 1.567 | 0.0863 | 11.846 | 1.209 | 2.231 | 638.000 | 63.615 |

### Calculation and verification

Per-match metrics use match count. xG per shot uses cumulative xG divided by cumulative shots. Pass accuracy uses completed passes divided by total passes, times 100. The 60 match counts sum to 778.

## Exercise 3 — Compare the three clubs with their league averages

Give each of the 20 club profiles in a league equal weight, then compare each target club with its league. Include the target club in the average.

### Example input (illustrative)

| team | xg_per_match |
| --- | --- |
| A | 1.80 |
| B | 1.20 |

### Expected output (illustrative)

| team | xg_per_match | league_xg_per_match |
| --- | --- | --- |
| A | 1.80 | 1.50 |

### Final query recorded in the journal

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

### Recorded output (3 rows, excerpt)

| team | league_team_count | xg_per_match | league_xg_per_match | xg_per_shot | league_xg_per_shot | xga_per_match | league_xga_per_match | points_per_match | league_points_per_match |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 20 | 1.941 | 1.485 | 0.1109 | 0.1087 | 1.368 | 1.485 | 1.833 | 1.363 |
| Real Betis | 20 | 1.531 | 1.462 | 0.0952 | 0.1046 | 1.719 | 1.461 | 1.929 | 1.374 |
| Como | 20 | 1.567 | 1.540 | 0.0863 | 0.1056 | 1.209 | 1.540 | 2.231 | 1.412 |

### Calculation and verification

Compute the league average before display rounding. Como recorded more final-third entries per match and lower xG per shot than its league average.

## Exercise 4 — Find two same-league clubs with the closest squad values

Join the November 30 squad valuations by league and mapped club name. For each target club, select the two other clubs in its league with the smallest absolute value difference. Break ties by team name.

### Example input (illustrative)

| team | squad_value_eur |
| --- | --- |
| A | 100000000 |
| B | 95000000 |
| C | 108000000 |
| D | 90000000 |

### Expected output (illustrative)

| target_team | comparison_team | value_gap_eur |
| --- | --- | --- |
| A | B | 5000000 |
| A | C | 8000000 |

### Final query recorded in the journal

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

### Recorded output (9 rows, excerpt)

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

### Calculation and verification

Map the 37 differing labels and check the one-to-one join for all 60 clubs. No club is unmatched. A peer_rank of 0 labels the target club. Ranks 1 and 2 identify its peers.

## Exercise 5 — Compare match-level xG difference with points earned

For each match played by a target club, show its xG, xGA, their difference, goals for and against, and points.

### Example input (illustrative)

| team | xg_for | xg_against | goals_for | goals_against |
| --- | --- | --- | --- | --- |
| A | 1.50 | 0.80 | 1 | 1 |

### Expected output (illustrative)

| team | xg_diff | points |
| --- | --- | --- |
| A | 0.70 | 1 |

### Final query recorded in the journal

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

### Recorded output (39 rows, excerpt)

| team | match_date | opponent | goals_for | goals_against | xg_for | xg_against | xg_diff | points |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Brighton & Hove Albion | 2026-08-23 | Aston Villa | 4 | 0 | 3.770000 | 0.290000 | 3.480000 | 3 |
| Real Betis | 2026-10-25 | Celta Vigo | 0 | 0 | 1.150000 | 0.760000 | 0.390000 | 1 |
| Como | 2026-08-22 | Udinese | 1 | 1 | 1.500000 | 2.140000 | -0.640000 | 1 |

### Calculation and verification

In six matches with a positive xG difference, Betis recorded five wins and a draw. In eight matches with a negative difference, it recorded three wins, two draws and three losses. Against Celta Vigo it recorded 1.15 xG against 0.76 xGA and drew 0–0.

## Verification scope and interpretation

Read-only MySQL results were checked against an independent Python and Decimal recomputation from the source CSV. No checked keys or values differed. Tables show representative rows. Schedule, opponent strength and match state are uncontrolled. Squad value serves as the peer selection criterion.
