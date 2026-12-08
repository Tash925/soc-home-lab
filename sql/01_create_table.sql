
CREATE TABLE IF NOT EXISTS security_events (
    event_time TIMESTAMPTZ NOT NULL,
    event_id INTEGER NOT NULL,
    source_name TEXT,
    hostname TEXT,
    target_user_name TEXT,
    subject_user_name TEXT,
    ip_address TEXT,
    logon_type INTEGER,
    status TEXT,
    sub_status TEXT,
    workstation_name TEXT,
    process_name TEXT
);

SELECT create_hypertable('security_events', by_range('event_time'), if_not_exists => TRUE);

