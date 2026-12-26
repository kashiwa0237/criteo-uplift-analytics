"""Publication-grade Matplotlib styling utilities inspired by The Economist,
Nature, and leading open-source causal ML repositories (CausalML / scikit-uplift).
"""

from pathlib import Path
import matplotlib.pyplot as plt
import matplotlib as mpl

# Colorblind-safe, high-contrast editorial palette (Okabe-Ito / Economist inspired)
PALETTE = {
    "navy": "#1B365D",       # Primary structure / headlines / deep contrast
    "blue": "#2E6F9E",       # Primary metric / RF X-Learner / ITT
    "coral": "#D1495B",      # Accent / Champion highlight / Bias callout
    "teal": "#2A9D8F",       # Positive causal effect / LATE / Uplift
    "amber": "#E09F3E",      # Secondary highlight / TARNet / Traffic saved
    "purple": "#7A5C91",     # Secondary model / ClassTransform
    "cyan": "#4EA8DE",       # Auxiliary model / T-Learner
    "sage": "#52796F",       # Auxiliary model / S-Learner
    "slate": "#64748B",      # Baseline / Control group / muted annotations
    "charcoal": "#0F172A",   # Title text
    "muted": "#475569",      # Subtitle / secondary text
    "grid": "#E2E8F0",       # Subtle gridlines
    "spine": "#94A3B8",      # Clean thin axis spines
    "tint_green": "#E6F4F1", # Safe zone shading (Love Plot)
    "tint_cream": "#FFFBEB", # Callout box fill
}

MODEL_STYLES = {
    "RF_X_Learner":         {"label": "RF X-Learner",          "color": PALETTE["blue"],   "lw": 2.6, "ls": "-"},
    "PyTorch_DragonNet":    {"label": "PyTorch DragonNet",     "color": PALETTE["coral"],  "lw": 2.6, "ls": "-"},
    "PyTorch_TARNet":       {"label": "PyTorch TARNet",        "color": PALETTE["amber"],  "lw": 2.1, "ls": "-."},
    "RF_ClassTransform":    {"label": "RF ClassTransform",     "color": PALETTE["purple"], "lw": 1.8, "ls": ":"},
    "RF_S_Learner":         {"label": "RF S-Learner",          "color": PALETTE["sage"],   "lw": 1.7, "ls": ":"},
    "RF_T_Learner":         {"label": "RF T-Learner",          "color": PALETTE["cyan"],   "lw": 1.7, "ls": "--"},
    "RF_Response_Baseline": {"label": "RF Response Baseline",  "color": PALETTE["slate"],  "lw": 2.0, "ls": "--"},
}


def resolve_project_root() -> Path:
    """Locate project root seamlessly whether run from repo root or notebooks/."""
    cwd = Path.cwd()
    if (cwd / "outputs").exists() and (cwd / "data").exists():
        return cwd
    if (cwd.parent / "outputs").exists() and (cwd.parent / "data").exists():
        return cwd.parent
    return Path(r"D:/criteo-uplift-analytics")


def apply_pub_style() -> None:
    """Apply clean, modern editorial defaults to Matplotlib."""
    plt.rcParams.update({
        "font.family": "sans-serif",
        "font.sans-serif": ["DejaVu Sans", "Arial", "Helvetica", "Segoe UI"],
        "axes.unicode_minus": False,
        "figure.facecolor": "white",
        "axes.facecolor": "white",
        "savefig.facecolor": "white",
        "savefig.dpi": 300,
        "axes.edgecolor": PALETTE["spine"],
        "axes.linewidth": 0.85,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.titlesize": 12.5,
        "axes.titleweight": "bold",
        "axes.titlecolor": PALETTE["charcoal"],
        "axes.labelsize": 10.5,
        "axes.labelcolor": PALETTE["charcoal"],
        "xtick.color": PALETTE["muted"],
        "ytick.color": PALETTE["muted"],
        "xtick.labelsize": 9.5,
        "ytick.labelsize": 9.5,
        "grid.color": PALETTE["grid"],
        "grid.linestyle": "--",
        "grid.linewidth": 0.75,
        "grid.alpha": 0.85,
        "legend.frameon": False,
        "legend.fontsize": 9.2,
    })


def style_axis(ax: mpl.axes.Axes, grid_axis: str = "y") -> None:
    """Polish individual axis with subtle gridlines behind artists."""
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)
    ax.spines["left"].set_color(PALETTE["spine"])
    ax.spines["bottom"].set_color(PALETTE["spine"])
    ax.set_axisbelow(True)
    if grid_axis in ("x", "y", "both"):
        ax.grid(True, axis=grid_axis, color=PALETTE["grid"], linestyle="--", linewidth=0.75)
    else:
        ax.grid(False)


def set_panel_header(ax: mpl.axes.Axes, title: str, subtitle: str | None = None) -> None:
    """Add left-aligned title and optional muted subtitle above a subplot."""
    if subtitle:
        ax.text(
            0.0, 1.09, title,
            transform=ax.transAxes, ha="left", va="bottom",
            fontsize=12.0, fontweight="bold", color=PALETTE["charcoal"]
        )
        ax.text(
            0.0, 1.025, subtitle,
            transform=ax.transAxes, ha="left", va="bottom",
            fontsize=9.2, color=PALETTE["muted"]
        )
    else:
        ax.set_title(title, loc="left", fontsize=12.0, fontweight="bold",
                     color=PALETTE["charcoal"], pad=12)


def add_figure_footer(fig: mpl.figure.Figure, text: str) -> None:
    """Place a subtle editorial source note at the bottom-left of the figure."""
    fig.text(0.01, -0.02, text, ha="left", va="top", fontsize=8.5, color=PALETTE["slate"])
