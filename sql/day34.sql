-- Day 34: team defence recap. Prepare papo_matches_raw as in Day 33.
USE papo_study;

-- Question 1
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

-- Question 2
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
