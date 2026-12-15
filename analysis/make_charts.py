"""
Runs the questions in sql/08_insights.sql, saves each answer as a CSV file
and draws one chart per question.

Run from the project folder (after sql/01-08):
    PowerShell:     $env:F1_DB_PASSWORD="your password"; python analysis/make_charts.py
    macOS / Linux:  F1_DB_PASSWORD="your password" python analysis/make_charts.py

Output:
    analysis/results/*.csv   the data behind each chart (open in Excel)
    docs/charts/*.png        the charts used in the README
"""
import os
import re
from pathlib import Path

import matplotlib
matplotlib.use("Agg")                     # draw to files, no window needed
import matplotlib.pyplot as plt
import pandas as pd
from sqlalchemy import URL, create_engine, text

ROOT = Path(__file__).resolve().parent.parent
RESULTS = ROOT / "analysis" / "results"
CHARTS = ROOT / "docs" / "charts"

# Colours: checked for colour-blind safety. Text is always dark grey, never a series colour.
BLUE, ORANGE, AQUA, YELLOW = "#257de0", "#f47230", "#00b894", "#f2a600"
INK, MUTED, GRID, AXIS = "#191919", "#666666", "#e7e7e7", "#c2c2c2"

plt.rcParams.update({
    "font.size": 11, "axes.titlesize": 14, "axes.titleweight": "bold",
    "axes.titlelocation": "left", "axes.edgecolor": AXIS, "axes.labelcolor": MUTED,
    "xtick.color": MUTED, "ytick.color": MUTED, "text.color": INK,
    "axes.spines.top": False, "axes.spines.right": False,
    "figure.dpi": 150, "savefig.bbox": "tight", "savefig.facecolor": "white",
})


# ---------- 1. Get the data ----------
def connect():
    password = os.environ.get("F1_DB_PASSWORD")
    if not password:
        raise SystemExit("Set F1_DB_PASSWORD first (see the top of this file).")
    return create_engine(URL.create(
        "mysql+pymysql", username=os.environ.get("F1_DB_USER", "root"), password=password,
        host=os.environ.get("F1_DB_HOST", "localhost"), port=int(os.environ.get("F1_DB_PORT", "3306")),
        database="f1_portfolio", query={"charset": "utf8mb4"}))


def load_queries():
    """Split 08_insights.sql into {'I1': 'WITH ...', 'I3': ...} using the '-- I1.' headers,
    so the SQL lives in one place and this script never repeats it."""
    sql = (ROOT / "sql" / "08_insights.sql").read_text(encoding="utf-8")
    parts = re.split(r"^-- (I\d+b?)\. .*$", sql, flags=re.M)
    queries = {}
    for name, body in zip(parts[1::2], parts[2::2]):
        lines = [l for l in body.splitlines() if not l.strip().startswith("--")]
        queries[name] = "\n".join(lines).strip().rstrip(";")
    return queries


def run_all():
    engine, data = connect(), {}
    RESULTS.mkdir(parents=True, exist_ok=True)
    with engine.connect() as conn:
        for name, sql in load_queries().items():
            df = pd.read_sql(text(sql), conn)
            df.to_csv(RESULTS / f"{name}.csv", index=False, encoding="utf-8-sig")
            data[name] = df
            print(f"{name}: {len(df)} rows -> analysis/results/{name}.csv")
    return data


# ---------- 2. Draw the charts ----------
def finish(fig, ax, name, source="Source: f1_portfolio database", grid_axis="y"):
    if grid_axis:
        ax.grid(axis=grid_axis, color=GRID, linewidth=0.8)
        ax.set_axisbelow(True)
    below = -48 if ax.get_xlabel() else (-30 if len(ax.get_xticks()) else -8)   # room for the axis
    ax.annotate(source, xy=(0, 0), xycoords="axes fraction", xytext=(0, below),
                textcoords="offset points", color=MUTED, fontsize=9, va="top",
                annotation_clip=False)
    CHARTS.mkdir(parents=True, exist_ok=True)
    fig.savefig(CHARTS / f"{name}.png")
    plt.close(fig)


def ranked_bars(df, label_col, value_col, title, subtitle, name, fmt="{:.0f}", colour=BLUE):
    """Horizontal bars, biggest at the top, value printed at the end of each bar."""
    df = df.iloc[::-1]
    fig, ax = plt.subplots(figsize=(8, 0.4 * len(df) + 0.9))
    bars = ax.barh(df[label_col], df[value_col], color=colour, height=0.62)
    for bar, v in zip(bars, df[value_col]):
        ax.text(bar.get_width(), bar.get_y() + bar.get_height() / 2, "  " + fmt.format(v),
                va="center", color=INK, fontsize=10)
    ax.set_title(title, pad=24)
    ax.text(0, 1.02, subtitle, transform=ax.transAxes, color=MUTED, fontsize=10)
    ax.set_xticks([]); ax.spines["bottom"].set_visible(False); ax.tick_params(axis="y", length=0)
    ax.set_xlim(0, df[value_col].max() * 1.12)
    ax.set_ylim(-0.6, len(df) - 0.4)
    finish(fig, ax, name, grid_axis=None)


def chart_pole(df):
    fig, ax = plt.subplots(figsize=(8, 4.2))
    ax.plot(df["decade"], df["pct_won_from_pole"], color=BLUE, linewidth=2, marker="o", markersize=7)
    for i in (0, df["pct_won_from_pole"].idxmin(), len(df) - 1):   # label only the key points
        ax.annotate(f"{df.pct_won_from_pole[i]:.0f}%", (i, df.pct_won_from_pole[i]),
                    textcoords="offset points", xytext=(0, 10), ha="center", fontsize=10)
    ax.set_ylim(0, 70); ax.set_ylabel("Races won from pole (%)")
    ax.set_title("Starting first matters more than ever", pad=24)
    ax.text(0, 1.03, "Share of races won by the driver who started first on the grid",
            transform=ax.transAxes, color=MUTED, fontsize=10)
    finish(fig, ax, "I1_pole_position")


def chart_reliability(df):
    parts = [("pct_finished", "Finished", BLUE, "white"), ("pct_mechanical", "Mechanical failure", ORANGE, "white"),
             ("pct_crash", "Crash", AQUA, "white"), ("pct_other", "Other", YELLOW, INK)]
    fig, ax = plt.subplots(figsize=(9, 4.8))
    bottom = pd.Series(0.0, index=df.index)
    for col, label, colour, label_ink in parts:
        bars = ax.bar(df["decade"], df[col], bottom=bottom, color=colour, label=label,
                      width=0.7, edgecolor="white", linewidth=2)
        for bar, v in zip(bars, df[col]):          # print the share inside big enough blocks
            if v >= 9:
                ax.text(bar.get_x() + bar.get_width() / 2, bar.get_y() + v / 2, f"{v:.0f}%",
                        ha="center", va="center", fontsize=9, color=label_ink)
        bottom += df[col]
    ax.set_ylim(0, 100); ax.set_ylabel("Share of starters (%)")
    ax.legend(ncol=4, loc="upper left", bbox_to_anchor=(0, 1.13), frameon=False, fontsize=10)
    ax.set_title("Cars now break down far less often", pad=40)
    finish(fig, ax, "I3_reliability")


def chart_midseason(df):
    df = df[df["era"].notna()]
    ranked_bars(df.assign(label=df["era"] + "  (" + df["seasons"].astype(str) + " seasons)"),
                "label", "pct", "Leading at half-distance usually means the title",
                "Share of seasons where the leader at the halfway race became champion",
                "I4_midseason_leader", fmt="{:.0f}%")


def chart_streaks(df):
    df = df.assign(label=df["driver"] + "  (" + df["seasons"] + ")")
    ranked_bars(df, "label", "consecutive_wins", "Longest winning streaks",
                "Consecutive championship races won by one driver", "I5_win_streaks")


def chart_teammates(df):
    df = df.assign(label=df["driver"] + "  (" + df["teammate_duels"].astype(str) + " duels)")
    ranked_bars(df, "label", "pct_won", "Best record against their own teammate",
                "Qualifying sessions where the driver beat their teammate, 1994-2026 (100+ duels)",
                "I6_teammates", fmt="{:.0f}%")


def chart_comebacks(df):
    df = df[df["started"] != "Pit lane"].assign(grid=lambda d: d["started"].astype(int))
    df = df.assign(label=df["winner"] + ", " + df["year"].astype(str) + " " +
                   df["race"].str.replace(" Grand Prix", " GP"))
    ranked_bars(df, "label", "grid", "Biggest comeback wins",
                "Grid position the winner started from", "I9_comebacks")


def chart_stops(df):
    """Dumbbell: where drivers started (grid) and where they finished, by number of pit stops."""
    fig, ax = plt.subplots(figsize=(8, 3.4))
    y = range(len(df))
    for i, r in df.iterrows():
        ax.plot([r.avg_grid, r.avg_finish], [i, i], color=AXIS, linewidth=2, zorder=1)
    ax.scatter(df["avg_grid"], y, s=90, color=ORANGE, label="Average grid", zorder=2, edgecolor="white", linewidth=2)
    ax.scatter(df["avg_finish"], y, s=90, color=BLUE, label="Average finish", zorder=3, edgecolor="white", linewidth=2)
    ax.set_yticks(list(y), [f"{n} stop{'s' if n > 1 else ''}  ({c} finishes)" for n, c in zip(df.pit_stops, df.finishers)])
    ax.set_xlim(8, 13); ax.invert_xaxis(); ax.set_xlabel("Position (further right = better)")
    ax.tick_params(axis="y", length=0)
    ax.legend(ncol=2, loc="upper left", bbox_to_anchor=(0, 1.16), frameon=False, fontsize=10)
    ax.set_title("Strategy barely changes where drivers finish", pad=34)
    finish(fig, ax, "I10_pit_stops", "Source: f1_portfolio database, dry races 2025-2026", grid_axis="x")


if __name__ == "__main__":
    d = run_all()
    chart_pole(d["I1"]); chart_reliability(d["I3"]); chart_midseason(d["I4"])
    chart_streaks(d["I5"]); chart_teammates(d["I6"]); chart_comebacks(d["I9"]); chart_stops(d["I10"])
    print("Charts saved in docs/charts/")
