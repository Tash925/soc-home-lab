-- Query 3: Successful logons (4624) by the other sprayed accounts
-- Purpose: Check whether the spray succeeded, i.e. whether any targeted
--          account (excluding pgustavo, the account already in use)
--          later logged on successfully.
-- Expected (PurpleSharp AD Playbook I): 0 rows

SELECT
    event_time,
    event_id,
    hostname,
    target_user_name,
    logon_type,
    ip_address
FROM security_events
WHERE event_id = 4624
  AND target_user_name IN (
      'lrodriguez',
      'sysmonsvc',
      'sbeavers',
      'mscott',
      'pbeesly',
      'nxlogsvc'
  )
ORDER BY event_time;