#!/usr/bin/env python3
"""Record aggregate runner load without process arguments or app data."""

import datetime
import json
import os
from pathlib import Path
import subprocess
import sys
import time


def process_load():
    # macOS -c limits command output to the executable name, without arguments.
    rows = subprocess.check_output(
        ["ps", "-Ac", "-o", "pcpu=,rss=,comm="], text=True, timeout=5
    ).splitlines()
    processes = []
    for row in rows:
        cpu, rss, name = row.split(maxsplit=2)
        processes.append({"name": Path(name).name, "cpu": float(cpu), "rss_kib": int(rss)})
    return sorted(processes, key=lambda item: item["cpu"], reverse=True)[:5]


root = Path(sys.argv[1])
with (root / "FinAI-RunnerSamples.jsonl").open("a", buffering=1) as output:
    while True:
        phase_file = root / "FinAI-Phase.txt"
        sample = {
            "time": datetime.datetime.now(datetime.timezone.utc).isoformat(),
            "phase": phase_file.read_text().strip() if phase_file.exists() else "setup",
            "load_average": os.getloadavg(),
        }
        if os.environ.get("GITHUB_EVENT_NAME") == "workflow_dispatch":
            try:
                sample["top_cpu"] = process_load()
                sample["swap"] = subprocess.check_output(
                    ["sysctl", "-n", "vm.swapusage"], text=True, timeout=5
                ).strip()
            except (OSError, ValueError, subprocess.SubprocessError):
                # Diagnostics must never interrupt the build.
                sample["metrics_unavailable"] = True
        output.write(json.dumps(sample) + "\n")
        time.sleep(15)
