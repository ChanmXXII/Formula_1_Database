"""F1 database explorer (Streamlit). Run from the project folder:  streamlit run dashboard/app.py"""
import os

import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st
from sqlalchemy import URL, create_engine, text

st.set_page_config(page_title="F1 Database Explorer", page_icon="🏎️", layout="wide")

TYRE_COLOURS = {"SOFT": "#E10600", "MEDIUM": "#FFD12E", "HARD": "#EDEDED",
                "INTERMEDIATE": "#43B02A", "WET": "#0067AD", "UNKNOWN": "#777777"}


# ---------- database ----------
@st.cache_resource
def get_engine():
    password = os.environ.get("F1_DB_PASSWORD")
    if not password:
        st.error("Set the F1_DB_PASSWORD environment variable, then restart the dashboard.")
        st.stop()
    return create_engine(URL.create(
        "mysql+pymysql",
        username=os.environ.get("F1_DB_USER", "root"),
        password=password,                       # never written in the code
        host=os.environ.get("F1_DB_HOST", "localhost"),
        port=int(os.environ.get("F1_DB_PORT", "3306")),
        database="f1_portfolio",
        query={"charset": "utf8mb4"},
    ))


@st.cache_data
def query(sql, params=None):
    """All values go in as bound parameters, never pasted into the SQL text."""
    with get_engine().connect() as conn:
        return pd.read_sql(text(sql), conn, params=params)


def seasons():
    return query("SELECT DISTINCT year FROM races ORDER BY year DESC")["year"].tolist()


def pick_race(year, only_with_tyres=False):
    sql = "SELECT r.raceId, r.name FROM races r WHERE r.year = :year"
    if only_with_tyres:
        sql += " AND EXISTS (SELECT 1 FROM tire_stints t WHERE t.raceId = r.raceId)"
    races = query(sql + " ORDER BY r.round", {"year": year})
    names = dict(zip(races["raceId"].tolist(), races["name"]))
    return st.selectbox("Grand Prix", list(names), format_func=names.get)


# ---------- pages ----------
def race_results():
    st.header("🏁 Race results")
    left, right = st.columns(2)
    with left:
        year = st.selectbox("Season", seasons())
    with right:
        race_id = pick_race(year)

    df = query("""
        SELECT res.positionOrder AS Position, res.grid AS Grid,
               CONCAT(d.forename, ' ', d.surname) AS Driver, c.name AS Constructor,
               res.points AS Points, res.laps AS Laps, s.status AS Status,
               res.fastestLapTime AS `Fastest lap`
        FROM results res
        JOIN drivers d      ON d.driverId = res.driverId
        JOIN constructors c ON c.constructorId = res.constructorId
        JOIN status s       ON s.statusId = res.statusId
        WHERE res.raceId = :race
        ORDER BY res.positionOrder""", {"race": race_id})
    st.dataframe(df, width="stretch", hide_index=True)

    st.subheader("Grid position against finishing position")
    st.caption("Below the dotted line = gained places. Grid 0 = started from the pit lane.")
    fig = px.scatter(df, x="Grid", y="Position", color="Constructor", hover_name="Driver")
    edge = int(max(df["Position"].max(), df["Grid"].max()))
    fig.add_shape(type="line", x0=0, y0=0, x1=edge, y1=edge, line=dict(color="gray", dash="dot"))
    st.plotly_chart(fig)


def season_standings():
    st.header("🏆 Championship standings")
    year = st.selectbox("Season", seasons())
    df = query("""
        SELECT ds.position AS Pos, CONCAT(d.forename, ' ', d.surname) AS Driver,
               ds.points AS Points, ds.wins AS Wins
        FROM v_season_final f
        JOIN driver_standings ds ON ds.raceId = f.finalRaceId
        JOIN drivers d ON d.driverId = ds.driverId
        WHERE f.year = :year AND ds.position <= 10
        ORDER BY ds.position""", {"year": year})
    left, right = st.columns([1, 1.5])
    with left:
        st.dataframe(df, width="stretch", hide_index=True)
    with right:
        fig = px.bar(df, x="Driver", y="Points", color="Wins", text="Points",
                     color_continuous_scale="Reds")
        st.plotly_chart(fig)


def head_to_head():
    st.header("⚔️ Driver head-to-head")
    winners = query("""SELECT driverId, driver FROM v_driver_career
                       WHERE wins > 0 ORDER BY driver""")
    names = dict(zip(winners["driverId"].tolist(), winners["driver"]))
    ids = list(names)

    def start(name):
        return next((i for i, k in enumerate(ids) if names[k] == name), 0)

    left, right = st.columns(2)
    with left:
        a = st.selectbox("Driver A", ids, index=start("Lewis Hamilton"), format_func=names.get)
    with right:
        b = st.selectbox("Driver B", ids, index=start("Max Verstappen"), format_func=names.get)

    df = query("""SELECT driver AS Driver, world_titles AS Titles, races AS Races,
                         wins AS Wins, podiums AS Podiums
                  FROM v_driver_career WHERE driverId IN (:a, :b)""", {"a": a, "b": b})
    fig = go.Figure([go.Bar(name=m, x=df["Driver"], y=df[m]) for m in ("Titles", "Wins", "Podiums")])
    fig.update_layout(barmode="group")
    st.plotly_chart(fig)
    st.dataframe(df, width="stretch", hide_index=True)


def strategy_and_weather():
    st.header("🛞 Tyre strategy and weather")
    years = query("""SELECT DISTINCT r.year FROM races r
                     JOIN tire_stints t ON t.raceId = r.raceId ORDER BY r.year DESC""")["year"].tolist()
    left, right = st.columns(2)
    with left:
        year = st.selectbox("Season", years)
    with right:
        race_id = pick_race(year, only_with_tyres=True)

    w = query("SELECT * FROM weather WHERE raceId = :race", {"race": race_id})
    if not w.empty:
        row = w.iloc[0]
        cols = st.columns(4)
        cols[0].metric("Air temperature", f"{row['airTempAvg']:.1f} °C")
        cols[1].metric("Track temperature", f"{row['trackTempAvg']:.1f} °C")
        cols[2].metric("Humidity", f"{row['humidityAvg']:.0f} %")
        cols[3].metric("Rain recorded", "Yes" if row["rainfall"] else "No")

    df = query("""
        SELECT CONCAT(d.forename, ' ', d.surname) AS Driver, res.positionOrder AS Finish,
               t.stint AS Stint, COALESCE(t.compound, 'UNKNOWN') AS Tyre,
               t.startLap, t.endLap, t.lapsOnTire AS Laps
        FROM tire_stints t
        JOIN results res ON res.raceId = t.raceId AND res.driverId = t.driverId
        JOIN drivers d   ON d.driverId = t.driverId
        WHERE t.raceId = :race
        ORDER BY res.positionOrder, t.stint""", {"race": race_id})
    fig = go.Figure()
    for tyre, part in df.groupby("Tyre"):
        fig.add_bar(name=tyre, y=part["Driver"], x=part["Laps"], base=part["startLap"] - 1,
                    orientation="h", marker=dict(color=TYRE_COLOURS.get(tyre, "#777777"),
                                                 line=dict(color="#0E1117", width=2)),
                    customdata=part[["Stint", "startLap", "endLap"]],
                    hovertemplate="%{y}<br>Stint %{customdata[0]}: laps "
                                  "%{customdata[1]}-%{customdata[2]}")
    order = df.drop_duplicates("Driver")["Driver"].tolist()
    fig.update_layout(barmode="overlay", height=640, xaxis_title="Lap",
                      yaxis=dict(categoryorder="array", categoryarray=order[::-1]))
    st.plotly_chart(fig)
    st.caption("Drivers are listed in finishing order. Each bar is one stint.")


PAGES = {
    "🏁 Race results": race_results,
    "🏆 Season standings": season_standings,
    "⚔️ Head-to-head": head_to_head,
    "🛞 Tyres and weather": strategy_and_weather,
}
st.sidebar.title("F1 Database Explorer")
PAGES[st.sidebar.radio("Page", list(PAGES))]()
