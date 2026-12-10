-- Day 33: three-league football profile and comparisons.
-- Load papo_matches_raw and prepare the temporary papo_values_input in this session before Exercise 4.
-- Input file names and temporary table definition are documented in the bilingual Day 33 notes.
USE papo_study;

-- Question 1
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

-- Question 2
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

-- Question 3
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

-- Question 4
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

-- Question 5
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
