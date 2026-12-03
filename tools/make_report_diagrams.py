"""Draw the report's structural figures (1-5) from the implemented design.

These are authored diagrams generated from the facts the report states: the
three deployed tiers, the four roles, the transition matrix in V1__init.sql,
the eleven tables, and the four API processes. Nothing is copied from a
third-party figure.
"""
from __future__ import annotations

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Ellipse, FancyArrowPatch, FancyBboxPatch  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "docs" / "report" / "assets"

INK = "#2b1d12"
BROWN = "#7a4a12"
FILL = "#f6ead8"
FILL2 = "#efe0c6"
GREY = "#6b5b4a"
RED = "#b3261e"

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "figure.dpi": 200})


def canvas(w=6.6, h=4.0):
    fig, ax = plt.subplots(figsize=(w, h))
    ax.set_xlim(0, 100)
    ax.set_ylim(0, 100)
    ax.axis("off")
    return fig, ax


def box(ax, x, y, w, h, text, fill=FILL, edge=BROWN, size=8, weight="bold", color=INK):
    ax.add_patch(FancyBboxPatch(
        (x - w / 2, y - h / 2), w, h,
        boxstyle="round,pad=0.5,rounding_size=2.0",
        linewidth=1.1, edgecolor=edge, facecolor=fill, zorder=2,
    ))
    ax.text(x, y, text, ha="center", va="center", fontsize=size,
            fontweight=weight, color=color, zorder=3, linespacing=1.45)


def arrow(ax, p1, p2, label=None, color=BROWN, rad=0.0, lpos=0.5, size=7, lx=0, ly=0):
    ax.add_patch(FancyArrowPatch(
        p1, p2, arrowstyle="-|>", mutation_scale=11, linewidth=1.1,
        color=color, connectionstyle=f"arc3,rad={rad}", zorder=1,
    ))
    if label:
        x = p1[0] + (p2[0] - p1[0]) * lpos + lx
        y = p1[1] + (p2[1] - p1[1]) * lpos + ly
        ax.text(x, y, label, ha="center", va="center", fontsize=size, color=GREY,
                style="italic", bbox=dict(facecolor="white", edgecolor="none", pad=0.8), zorder=4)


def line(ax, p1, p2, color="#c4b29a"):
    ax.add_patch(FancyArrowPatch(p1, p2, arrowstyle="-", linewidth=0.9, color=color, zorder=1))


def save(fig, name):
    path = ASSETS / name
    fig.savefig(path, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    print("wrote", path.name)


# ---------------------------------------------------------------- figure 1
def architecture():
    fig, ax = canvas(6.6, 4.4)
    box(ax, 50, 84, 56, 15, "Flutter client  (Dart 3.11 / Flutter 3.41)\nAndroid APK on a phone  ·  web build for demonstration")
    box(ax, 50, 55, 56, 15, "REST API  (Spring Boot 3.5, Java 21)\nstateless bearer token, bcrypt, deny-by-default chain")
    box(ax, 50, 26, 56, 15, "PostgreSQL 17 on Supabase\nsession pooler · TLS verified with the Supabase root CA")
    arrow(ax, (50, 76.2), (50, 62.8), "HTTPS + JWT access and refresh tokens", ly=-1, size=7)
    arrow(ax, (50, 47.2), (50, 33.8), "JDBC, pool of 4, sslmode=verify-full", ly=-1, size=7)
    box(ax, 92, 54, 14, 13, "Attachment\nstore\n(photos)", fill=FILL2, size=6.8)
    arrow(ax, (78.4, 54), (84.6, 54), "", size=7)
    ax.text(50, 6, "The release build compiles in one HTTPS host and refuses to start without it.",
            ha="center", fontsize=7, color=GREY, style="italic")
    save(fig, "fig1_architecture.png")


# ---------------------------------------------------------------- figure 2
def usecase():
    fig, ax = canvas(6.6, 5.2)
    ax.add_patch(FancyBboxPatch((31, 3), 66, 89, boxstyle="round,pad=0.6,rounding_size=1.6",
                                linewidth=1.0, edgecolor=GREY, facecolor="#fbf6ee", zorder=0))
    ax.text(64, 88.5, "FixLoop system boundary", ha="center", va="center",
            fontsize=7.4, color=GREY, style="italic")

    actors = [
        ("Student", ["Report a complaint", "Track my complaints", "Verify a fix / reopen"]),
        ("Staff", ["Claim from dept. pool", "Resolve with evidence", "Release back to pool"]),
        ("Supervisor", ["Route / reassign", "Reject with a reason", "Department analytics"]),
        ("Administrator", ["Manage accounts", "Assign from triage"]),
    ]
    flat = [(a, c) for a, names in actors for c in names]
    top, bottom = 82.0, 8.0
    step = (top - bottom) / (len(flat) - 1)
    ys = {c: top - i * step for i, (_, c) in enumerate(flat)}

    for name, names in actors:
        y = sum(ys[c] for c in names) / len(names)
        box(ax, 14, y, 22, 7, name, fill=FILL2, size=7.6)
        for c in names:
            line(ax, (25.4, y), (35.6, ys[c]))
    for _, c in flat:
        ax.add_patch(Ellipse((66, ys[c]), 58, 5.4, facecolor=FILL, edgecolor=BROWN, linewidth=0.9, zorder=2))
        ax.text(66, ys[c], c, ha="center", va="center", fontsize=7.2, color=INK, zorder=3)
    save(fig, "fig2_usecase.png")


# ---------------------------------------------------------------- figure 3
def lifecycle():
    fig, ax = canvas(6.6, 3.6)
    box(ax, 18, 78, 26, 12, "REPORTED", size=8)
    box(ax, 50, 78, 26, 12, "ASSIGNED", size=8)
    box(ax, 82, 78, 26, 12, "IN PROGRESS", size=8)
    box(ax, 50, 46, 26, 12, "RESOLVED", size=8)
    box(ax, 82, 46, 26, 12, "VERIFIED", size=8)
    box(ax, 18, 46, 26, 11, "REJECTED", fill="#fbe3e1", edge=RED, size=8)
    box(ax, 82, 15, 26, 11, "REOPENED", fill="#fbe3e1", edge=RED, size=8)

    arrow(ax, (31.4, 78), (36.6, 78), "route", ly=5)
    arrow(ax, (63.4, 78), (68.6, 78), "claim", ly=5)
    arrow(ax, (82, 71.8), (82, 52.4), "resolve", lx=9, size=6.8)
    arrow(ax, (63.4, 46), (68.6, 46), "verify by reporter", ly=5.5, size=6.8)
    arrow(ax, (18, 71.8), (18, 51.8), "reject (note)", lx=10, size=6.8)
    arrow(ax, (82, 40), (82, 20.8), "reopen (note)", lx=10, size=6.8)
    arrow(ax, (76, 20.8), (57.5, 71.9), "auto-route\nSYSTEM only", rad=-0.35, lx=6, ly=-6, size=6.4)
    ax.text(50, 3, "Each arrow is a row in status_transitions: from, to, allowed roles, note required.",
            ha="center", fontsize=7, color=GREY, style="italic")
    save(fig, "fig3_lifecycle.png")


# ---------------------------------------------------------------- figure 4
def dfd():
    fig, ax = canvas(6.6, 5.0)
    ax.text(2, 97, "(a) Level 0", fontsize=8.2, fontweight="bold", color=BROWN)
    box(ax, 19, 80, 28, 12, "Student · Staff\nSupervisor · Admin", fill=FILL2, size=7.2)
    ax.add_patch(Ellipse((56, 80), 24, 15, facecolor=FILL, edgecolor=BROWN, linewidth=1.1, zorder=2))
    ax.text(56, 80, "FixLoop\nAPI", ha="center", va="center", fontsize=8, fontweight="bold", zorder=3)
    box(ax, 87, 80, 22, 12, "PostgreSQL\ncomplaints, events", fill=FILL2, size=7)
    arrow(ax, (33.4, 80), (43.6, 80), "requests", ly=4, size=6.4)
    arrow(ax, (68.4, 80), (75.6, 80), "SQL", ly=4, size=6.4)
    box(ax, 87, 62, 22, 9, "Attachment store", fill=FILL2, size=7)
    line(ax, (64, 73.6), (76.5, 63.5))

    ax.text(2, 52, "(b) Level 1", fontsize=8.2, fontweight="bold", color=BROWN)
    procs = [
        (16, 38, "1. Identity\nlogin · refresh\npassword change"),
        (40, 38, "2. Intake\nand routing"),
        (64, 38, "3. Workflow\ntransitions"),
        (88, 38, "4. Analytics\nand admin"),
    ]
    for x, y, name in procs:
        box(ax, x, y, 21, 14, name, size=7)
    box(ax, 16, 13, 21, 10, "users\nrefresh_tokens", fill=FILL2, size=6.4)
    box(ax, 52, 13, 34, 10, "complaints · complaint_events\n(append-only)", fill=FILL2, size=6.2)
    box(ax, 88, 13, 21, 10, "status_transitions\nrouting_rules\nsla_policies", fill=FILL2, size=6)
    for x in (16, 40, 64, 88):
        line(ax, (x, 30.4), (x, 18.4))
    save(fig, "fig4_dfd.png")


# ---------------------------------------------------------------- figure 5
def er():
    fig, ax = canvas(6.6, 4.6)
    ents = {
        "USERS": (14, 86, 20, 9),
        "REFRESH_TOKENS": (14, 64, 24, 9),
        "NOTIFICATIONS_OUTBOX": (14, 42, 28, 9),
        "COMPLAINTS": (50, 70, 22, 11),
        "COMPLAINT_EVENTS": (87, 70, 24, 10),
        "ATTACHMENTS": (87, 44, 22, 9),
        "DEPARTMENTS": (50, 93, 24, 8),
        "CATEGORIES": (14, 20, 20, 8),
        "LOCATIONS": (50, 20, 20, 8),
        "ROUTING_RULES": (87, 20, 22, 8),
        "SLA_POLICIES": (87, 5, 22, 8),
    }
    for name, (x, y, w, h) in ents.items():
        box(ax, x, y, w, h, name, size=6.8, fill="#f2dfbf" if name == "COMPLAINTS" else FILL)
    def rel(p1, p2, label, rad=0.0, lpos=0.5, ly=2.5):
        arrow(ax, p1, p2, label, color=GREY, rad=rad, lpos=lpos, size=6.2, ly=ly)
        ax.patches[-1].set_arrowstyle("-")
    rel((24.5, 86), (39.2, 74), "1—N reporter", rad=-0.1)
    rel((26.5, 64), (39.2, 69), "1—N session")
    rel((28.5, 42), (39.2, 66), "1—N notify", rad=-0.15)
    rel((61.2, 72), (75.2, 71), "1—N events")
    rel((87, 64.8), (87, 48.8), "N—1")
    rel((50, 88.8), (50, 75.8), "N—1")
    rel((24, 20), (39.2, 65), "N—1 category", rad=0.22)
    rel((50, 24.2), (50, 64.2), "N—1 location")
    rel((87, 24.2), (60.8, 65.2), "N—1 routing", rad=0.2)
    rel((84, 5), (61, 24), "N—1 policy", rad=-0.25)
    ax.text(50, 0.5, "COMPLAINTS has two links to USERS: reporter_id (verification) and assigned_to (claiming).",
            ha="center", fontsize=6.8, color=GREY, style="italic")
    save(fig, "fig5_er.png")


if __name__ == "__main__":
    architecture()
    usecase()
    lifecycle()
    dfd()
    er()
