# SOC Home Lab

Ingesting public Windows Security event logs into TimescaleDB (Tiger Cloud) to baseline authentication activity and detect anomalies like password spraying and brute force.

Companion to the [Event ID Decoder](https://github.com/Tash925/event-id-decoder), which serves as this lab's reference layer.

**Status:** Milestone 1 complete. Events parsed, loaded into a TimescaleDB hypertable, and investigated with SQL. Detection and baselining (Milestone 2) next.

Uses public/sample datasets only.

## Project Progress

### Day 1 — Environment Setup

- Set up TimescaleDB on Tiger Cloud.
- Established the initial lab environment and ingestion plan.

### Day 2 — Dataset Exploration and Python Parser

- Selected the PurpleSharp Active Directory Playbook I attack-simulation dataset.
- Examined Windows Security events and investigated authentication activity.
- Identified seven failed logons (Event ID 4625) across seven accounts on WORKSTATION5.
- Examined successful Kerberos logons (Event ID 4624) across multiple systems.
- Built a Python parser to extract Security channel events from newline-delimited JSON.
- Exported and validated 2,843 Windows Security events into a CSV.

**Validation results:**

| Check | Result |
|---|---|
| Extracted Security events | 2,843 |
| Failed logons (4625) | 7 |
| Distinct accounts targeted | 7 |
| Missing timestamps | 0 |
| Missing Event IDs | 0 |

### Day 3 — TimescaleDB Ingestion and SQL Investigation

- Created the `security_events` table and converted it to a hypertable partitioned on `event_time`.
- Imported the validated CSV into Tiger Cloud.
- Investigated the failed logons in context with three SQL queries.

**Ingestion validation:** counts matched at every stage (JSON → CSV → database).

| Check | Parser (CSV) | Database |
|---|---|---|
| Security events | 2,843 | 2,843 |
| Failed logons (4625) | 7 | 7 |

**Findings:**

| Query | Result |
|---|---|
| `02_spray_failed_logons.sql` | 7 accounts, 1 attempt each, SubStatus `0xC000006A` (wrong password), within 12 ms, from one process on WORKSTATION5 |
| `03_logon_timeline.sql` | `pgustavo` network logons to MORDORDC occurred *before* the failures; 17 more followed to MORDORDC, WORKSTATION6, and WORKSTATION7 within ~13 seconds |
| `04_spray_outcome.sql` | 0 rows. None of the other six sprayed accounts logged on successfully |

**What the evidence supports, and what it doesn't:**

- **Observed:** a burst of failed logons across seven accounts, one attempt each, from a single process.
- **Supports:** activity consistent with automated password spraying that did not succeed; follow-on network logons used `pgustavo`, an account already in use.
- **Doesn't establish:** what `pgustavo` did on the remote hosts. A 4624 records that a logon occurred, not what followed. Answering that would require share-access, PowerShell/WinRM, or Sysmon logs.
- **Also notable:** no account lockouts (4740) were recorded, and the source IP was unavailable (`-`) on all failed logons.

These conclusions apply to the hosts and timeframe captured in this simulation dataset.

## Dataset Source

**Dataset:** PurpleSharp Active Directory Playbook I  
**Provider:** OTRF Security-Datasets (Mordor)  
**Dataset ID:** SDWIN-201022042947  
**Simulation date:** October 22, 2020

[Original dataset documentation](https://securitydatasets.com/notebooks/atomic/windows/credential_access/SDWIN-201022042947.html)

This dataset contains simulated Active Directory attack activity, including credential-access and lateral-movement techniques.

The original JSON dataset and generated CSV are stored locally in `data/` and excluded from Git tracking. The source data is available through the OTRF Security-Datasets project.

## Repository Structure

```text
soc-home-lab/
├── data/                              # Raw JSON and generated CSV (not committed)
├── scripts/
│   └── parse_security_events.py
├── sql/
│   ├── 01_create_table.sql            # Table schema + hypertable
│   ├── 02_spray_failed_logons.sql     # Failed logons by account
│   ├── 03_logon_timeline.sql          # Failures in context with successes
│   └── 04_spray_outcome.sql           # Did any sprayed account succeed?
├── .gitignore
├── LICENSE
└── README.md
```

## Reproducing the Lab

**1. Parse the dataset.** Place `purplesharp_ad_playbook_I_2020-10-22042947.json` in `data/`, then run:

```bash
python3 scripts/parse_security_events.py
```

This generates `data/security_events.csv`.

**2. Rename the CSV header to match the table.** (Mac syntax; on Linux, use `sed -i` without `''`.)

```bash
sed -i '' '1s/.*/event_time,event_id,source_name,hostname,target_user_name,subject_user_name,ip_address,logon_type,status,sub_status,workstation_name,process_name/' data/security_events.csv
```

**3. Create the table.** Run `sql/01_create_table.sql` in your TimescaleDB instance.

**4. Import the CSV** into `security_events` (Tiger Cloud console: Upload CSV → *Ingest data to an existing table*, with Skip header on).

**5. Run the queries** in `sql/02`–`04`. Each file lists its expected result.

## Next Steps — Milestone 2

- Build continuous aggregates for authentication activity.
- Explore statistical baselining for failed-logon spikes.
- Visualize logon trends in Grafana.

## Project Goal

Build a reproducible SOC investigation workflow that connects security telemetry, Python data processing, SQL analysis, and detection engineering.

The goal is to investigate what the logs actually show, validate suspicious patterns, and distinguish observations from confirmed security incidents.
