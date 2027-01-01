"""plot altitude and vertical velocity from the openrocket motor-compare exports.

run from anywhere:  python scripts/plot_flight_profile.py
reads  simulation/openrocket/Motor_Compare_*_v1.2.csv
writes simulation/openrocket/flight_profile.png
"""
import csv
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

root = Path(__file__).resolve().parent.parent
sim = root / "simulation" / "openrocket"
runs = [
    ("G61W-6", sim / "Motor_Compare_G61W-6_v1.2.csv", "#555555"),
    ("H123W-8", sim / "Motor_Compare_H123W-8_v1.2.csv", "#e07b39"),
]


def load(path):
    t, alt, vel = [], [], []
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.reader(r for r in f if not r.startswith("#")):
            t.append(float(row[0]))
            alt.append(float(row[1]))
            vel.append(float(row[2]))
    return t, alt, vel


fig, (ax_alt, ax_vel) = plt.subplots(2, 1, figsize=(8, 6), sharex=True)
for name, path, color in runs:
    t, alt, vel = load(path)
    ax_alt.plot(t, alt, color=color, label=f"{name} (apogee {max(alt):.0f} m)")
    ax_vel.plot(t, vel, color=color, label=f"{name} (max {max(vel):.0f} m/s)")

ax_alt.set_ylabel("altitude (m)")
ax_vel.set_ylabel("vertical velocity (m/s)")
ax_vel.set_xlabel("time (s)")
ax_alt.set_title("tvr-1 flight profile, openrocket v1.2 (placeholder masses)")
for ax in (ax_alt, ax_vel):
    ax.grid(alpha=0.3)
    ax.legend(loc="upper right")
fig.tight_layout()
out = sim / "flight_profile.png"
fig.savefig(out, dpi=120)
print(f"wrote {out}")
