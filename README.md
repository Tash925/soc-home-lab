# SOC Home Lab

Ingesting public Windows Security event logs into TimescaleDB to baseline authentication activity and detect anomalies like password spraying and brute force.

Companion to the [Event ID Decoder](https://github.com/Tash925/event-id-decoder), which serves as this lab's reference layer.

**Status:** Milestone 1 complete and verified on local TimescaleDB (Docker). Detection and baselining (Milestone 2) in progress.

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

### Platform Move — Tiger Cloud to Local TimescaleDB (Dec 8)

- The Tiger Cloud trial ended with no free plan available, so the lab moved to **TimescaleDB 2.32.2 running in Docker** on macOS.
- Rebuilt the database from this repo and re-ran all three queries. Results matched exactly: **7, 26, and 0 rows**.
- The rebuild exposed two gaps, both now fixed or documented:
  - The `create_hypertable` call had been run in the cloud console but never saved to `sql/01_create_table.sql`. It's now in the file.
  - The parser writes Windows-style (`\r\n`) line endings. Tiger Cloud's upload tool accepted them; PostgreSQL's `\copy` did not. A cleanup step is included below until the parser is updated.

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

**Requirements:** Python 3 and Docker Desktop. Run all commands from the repo folder.

**1. Start TimescaleDB.** Choose your own password; don't commit it.

```bash
docker run -d --name soc-timescale \
  -p 5432:5432 \
  -e POSTGRES_PASSWORD=choose-a-password \
  -v soc-timescale-data:/var/lib/postgresql/data \
  timescale/timescaledb:latest-pg17
```

**2. Parse the dataset.** Place `purplesharp_ad_playbook_I_2020-10-22042947.json` in `data/`, then run:

```bash
python3 scripts/parse_security_events.py
```

This generates `data/security_events.csv`.

**3. Prepare the CSV.** Rename the header to match the table, then strip Windows line endings. (Mac `sed` syntax; on Linux, use `sed -i` without `''`.)

```bash
sed -i '' '1s/.*/event_time,event_id,source_name,hostname,target_user_name,subject_user_name,ip_address,logon_type,status,sub_status,workstation_name,process_name/' data/security_events.csv
tr -d '\r' < data/security_events.csv > data/security_events_lf.csv
```

**4. Create the table and hypertable.**

```bash
docker exec -i soc-timescale psql -U postgres < sql/01_create_table.sql
```

**5. Load the data.** Expect `COPY 2843`.

```bash
docker cp data/security_events_lf.csv soc-timescale:/tmp/security_events.csv
docker exec -it soc-timescale psql -U postgres -c "\copy security_events FROM '/tmp/security_events.csv' WITH (FORMAT csv, HEADER true)"
```

**6. Run the queries.** Each file lists its expected result (7, 26, and 0 rows).

```bash
docker exec -i soc-timescale psql -U postgres < sql/02_spray_failed_logons.sql
docker exec -i soc-timescale psql -U postgres < sql/03_logon_timeline.sql
docker exec -i soc-timescale psql -U postgres < sql/04_spray_outcome.sql
```

## Next Steps — Milestone 2

- Update the parser to write snake_case headers and Unix line endings, removing step 3.
- Build continuous aggregates for authentication activity.
- Explore statistical baselining for failed-logon spikes.
- Visualize logon trends in Grafana.

## Project Goal

Build a reproducible SOC investigation workflow that connects security telemetry, Python data processing, SQL analysis, and detection engineering.

The goal is to investigate what the logs actually show, validate suspicious patterns, and distinguish observations from confirmed security incidents.
