#!/usr/bin/env python3
"""Draw graphs from the queries in ev_adoption_queries.sql.

python3 make_charts.py            # all graphs
python3 make_charts.py drawbacks  # just one
"""
import argparse
import math
import re
import sqlite3
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = Path(__file__).parent

# name: (query number, label column, value column, title, note)
CHARTS = {
    "intent": (2, "label", "share_pct", "Would you buy an EV?",
               "Share of 95 survey respondents, 2019"),
    "drawbacks": (4, "label", "share_pct", "Main drawback of EVs",
                  "Share of 95 survey respondents, 2019"),
    "market": (10, "segment", "ev_share_pct", "EV share of sales by segment",
               "FY2026, except cars under Rs 12 lakh (Feb 2026)"),
}


def load():
    text = (HERE / "ev_adoption_queries.sql").read_text(encoding="utf-8")
    setup, part2 = text.split("-- PART 2. QUERIES")
    db = sqlite3.connect(":memory:")
    db.row_factory = sqlite3.Row
    db.create_function("SQRT", 1, math.sqrt)
    db.create_function("EXP", 1, math.exp)
    db.executescript(setup)
    queries = {}
    for block in re.split(r"(?m)^-- @", part2)[1:]:
        title, sql = block.split("\n", 1)
        queries[int(title.split()[0])] = sql[: sql.rindex(";")]
    return db, queries


def draw(db, queries, name, out_dir):
    number, label, value, title, note = CHARTS[name]
    rows = db.execute(queries[number]).fetchall()
    fig, ax = plt.subplots(figsize=(8, 0.6 * len(rows) + 1.6), facecolor="#fcfcfb")
    bars = ax.barh([r[label] for r in rows], [r[value] for r in rows],
                   color="#2a78d6", height=0.6)
    ax.bar_label(bars, fmt="%.1f%%", padding=4, color="#0b0b0b")
    ax.invert_yaxis()
    ax.set_facecolor("#fcfcfb")
    ax.set_xlim(0, max(r[value] for r in rows) * 1.15)
    ax.set_xticks([])
    ax.tick_params(length=0, labelcolor="#0b0b0b")
    for side in ("top", "right", "bottom"):
        ax.spines[side].set_visible(False)
    ax.spines["left"].set_color("#c3c2b7")
    fig.suptitle(title, x=0.02, ha="left", fontsize=14, fontweight="bold")
    fig.text(0.02, 0.04, note, color="#52514e", fontsize=9)
    fig.tight_layout(rect=(0, 0.08, 1, 0.96))
    path = out_dir / f"{name}.png"
    fig.savefig(path, dpi=160)
    plt.close(fig)
    print(f"Saved {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("chart", nargs="?", choices=CHARTS, help="default: all")
    args = parser.parse_args()
    out_dir = HERE / "charts"
    out_dir.mkdir(exist_ok=True)
    db, queries = load()
    for name in [args.chart] if args.chart else CHARTS:
        draw(db, queries, name, out_dir)


if __name__ == "__main__":
    main()
