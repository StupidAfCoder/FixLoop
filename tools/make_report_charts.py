"""Draw the report's data figures from the live analytics response.

Reads docs/report/assets/analytics_live.json (captured from
GET /api/v1/analytics/summary) and writes the three EDA charts used in
Section 6.2 of the report. No values are invented: every number comes from
the captured JSON.
"""
from __future__ import annotations

import json
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib import rcParams  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "docs" / "report" / "assets"
DATA = json.loads((ASSETS / "analytics_live.json").read_text(encoding="utf-8"))

rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 10,
    "axes.titlesize": 12,
    "axes.titleweight": "bold",
    "axes.edgecolor": "#5a3a1a",
    "axes.labelcolor": "#3b2a1a",
    "text.color": "#2b1d12",
    "figure.dpi": 200,
})

BROWN = "#7a4a12"
TAN = "#d8b98a"
RED = "#b3261e"


def status_label(api: str) -> str:
    return {
        "REPORTED": "Received",
        "ASSIGNED": "Assigned",
        "IN_PROGRESS": "In progress",
        "RESOLVED": "Fixed, check",
        "VERIFIED": "Closed",
        "REOPENED": "Reopened",
        "REJECTED": "Not accepted",
    }.get(api, api.title())


def save(fig, name: str) -> None:
    path = ASSETS / name
    fig.tight_layout()
    fig.savefig(path, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    print("wrote", path.name)


# 6.1 status distribution
rows = DATA["byStatus"]
labels = [status_label(r["status"]) for r in rows]
values = [r["count"] for r in rows]
colors = [RED if r["status"] in ("REOPENED", "REJECTED") else BROWN for r in rows]
fig, ax = plt.subplots(figsize=(6.4, 3.4))
bars = ax.bar(labels, values, color=colors, width=0.62)
ax.bar_label(bars, padding=2, fontweight="bold")
ax.set_ylabel("Complaints")
ax.set_title(f"Complaints by status (n = {sum(values)})")
ax.spines[["top", "right"]].set_visible(False)
ax.margins(y=0.15)
save(fig, "fig6_1_status.png")

# 6.2 department performance
depts = DATA["departmentPerformance"]
codes = [d["departmentCode"] for d in depts]
opened = [d["openCount"] for d in depts]
resolved = [d["resolvedCount"] for d in depts]
fig, ax = plt.subplots(figsize=(6.4, 3.6))
x = range(len(codes))
ax.bar([i - 0.2 for i in x], opened, width=0.4, color=BROWN, label="Open")
ax.bar([i + 0.2 for i in x], resolved, width=0.4, color=TAN, label="Resolved")
for i, d in enumerate(depts):
    hours = d.get("averageResolutionHours")
    if hours:
        ax.annotate(f"{hours:.1f} h", (i, max(opened[i], resolved[i]) + 0.15),
                    ha="center", fontsize=8, color="#5a3a1a")
ax.set_xticks(list(x), codes)
ax.set_ylabel("Complaints")
ax.set_title("Open and resolved complaints by department\n(label: mean resolution time)")
ax.legend(frameon=False, loc="upper right")
ax.spines[["top", "right"]].set_visible(False)
ax.margins(y=0.22)
save(fig, "fig6_2_departments.png")

# 6.3 location hotspots
spots = DATA["hotspots"]
names = [s["locationName"] for s in spots][::-1]
counts = [s["count"] for s in spots][::-1]
fig, ax = plt.subplots(figsize=(6.4, 3.2))
bars = ax.barh(names, counts, color=BROWN, height=0.55)
ax.bar_label(bars, padding=3, fontweight="bold")
ax.set_xlabel("Complaints")
ax.set_title("Location hotspots (five busiest locations)")
ax.spines[["top", "right"]].set_visible(False)
ax.margins(x=0.12)
save(fig, "fig6_3_hotspots.png")

print("MTTR hours:", DATA["mttrHours"])
