# SOC Home Lab

Ingesting public Windows Security event logs into TimescaleDB (Tiger Cloud) to baseline authentication activity and detect anomalies like password spraying and brute force.

Companion to the [Event ID Decoder](https://github.com/Tash925/event-id-decoder), which serves as this lab's reference layer.

**Status:** Milestone 1 — Python ingestion parser completed and validated. TimescaleDB ingestion next.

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
├── data/                  # Raw JSON and generated CSV (not committed)
├── scripts/
│   └── parse_security_events.py
├── sql/                   # SQL schema and detection queries
├── .gitignore
├── LICENSE
└── README.md
```

## Running the Parser

After obtaining the source JSON dataset, place `purplesharp_ad_playbook_I_2020-10-22042947.json` in the `data/` directory.

Run:

```bash
python3 scripts/parse_security_events.py
```

The parser generates `data/security_events.csv` containing the extracted Windows Security events.

## Next Steps — Day 3

- Create the TimescaleDB table schema.
- Import the validated CSV into Tiger Cloud.
- Begin SQL-based authentication analysis.
- Explore detection logic for suspicious authentication patterns.

## Project Goal

Build a reproducible SOC investigation workflow that connects security telemetry, Python data processing, SQL analysis, and detection engineering.

The goal is to investigate what the logs actually show, validate suspicious patterns, and distinguish observations from confirmed security incidents.
