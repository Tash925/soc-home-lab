-- Query 1: Failed logons (4625) by target account
-- Purpose: Check for a spray pattern: many accounts, few attempts each.
-- Expected (PurpleSharp AD Playbook I): 7 rows, 1 attempt each, 12 ms span

SELECT
    target_user_name,
    COUNT(*) AS attempt_count,
    MIN(event_time) AS first_attempt,
    MAX(event_time) AS last_attempt,
    sub_status
FROM security_events
WHERE event_id = 4625
GROUP BY
    target_user_name,
    sub_status
ORDER BY first_attempt;
