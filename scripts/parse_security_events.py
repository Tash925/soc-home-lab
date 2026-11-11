
import json
from pathlib import Path
import csv

# Locate the dataset relative to this script
project_dir = Path(__file__).resolve().parent.parent
input_file = project_dir / "data" / "purplesharp_ad_playbook_I_2020-10-22042947.json"

# Read the dataset one JSON record at a time

output_file = project_dir / "data" / "security_events.csv"

columns = [
    "@timestamp",
    "EventID",
    "SourceName",
    "Hostname",
    "TargetUserName",
    "SubjectUserName",
    "IpAddress",
    "LogonType",
    "Status",
    "SubStatus",
    "WorkstationName",
    "ProcessName"
]

security_count = 0

with input_file.open("r", encoding="utf-8") as source, \
     output_file.open("w", newline="", encoding="utf-8") as destination:

    writer = csv.DictWriter(destination, fieldnames=columns)
    writer.writeheader()

    for line in source:
        event = json.loads(line)

        if event.get("Channel") == "Security":
            row = {
                column: event.get(column, "")
                for column in columns
            }

            writer.writerow(row)
            security_count += 1

print(f"Security events exported: {security_count}")
print(f"CSV saved to: {output_file}")


