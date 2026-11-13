-- Query 2: Logon timeline for pgustavo and WORKSTATION5
-- Purpose: Place the failed logons (4625) in context with successful
--          logons (4624) to see what happened before and after.
-- Expected (PurpleSharp AD Playbook I): 26 rows

SELECT
    event_time,
    event_id,
    hostname,
    target_user_name,
    logon_type,
    ip_address
FROM security_events
WHERE event_id IN (4624, 4625)
  AND (
      target_user_name = 'pgustavo'
      OR workstation_name = 'WORKSTATION5'
  )
ORDER BY event_time;