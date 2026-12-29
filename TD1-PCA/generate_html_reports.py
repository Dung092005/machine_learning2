"""Generate standalone HTML statistical profiling reports for TD1-PCA.

Primary method: fg-data-profiling (successor to ydata-profiling).
Fallback method: standalone pandas + Matplotlib HTML report (zero extra deps
beyond the core notebook environment).

Outputs:
    html/wine.html
    html/breast_cancer.html
"""

from __future__ import annotations

import argparse
import base64
import html
import io
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.datasets import load_breast_cancer, load_wine


def load_dataset_copy(loader_fn) -> pd.DataFrame:
    ds = loader_fn(as_frame=True)
    df = ds.data.copy()
    label_map = {int(i): str(name) for i, name in enumerate(ds.target_names)}
    df["target"] = ds.target.copy()
    df["target_name"] = df["target"].map(label_map)
    return df


def generate_with_profiling(df: pd.DataFrame, title: str, out_path: Path) -> None:
    from data_profiling import ProfileReport  # type: ignore

    # Keep Overview, Variables, Distributions, Missing, Duplicates, and Pearson Correlations.
    # Turn off heavy n x n scatter interactions on wide datasets so the downloaded HTML stays fast and compact.
    profile = ProfileReport(
        df,
        title=title,
        minimal=False,
        interactions={"continuous": False},
        correlations={
            "auto": {"calculate": False},
            "pearson": {"calculate": True},
            "spearman": {"calculate": False},
            "kendall": {"calculate": False},
            "phi_k": {"calculate": False},
            "cramers": {"calculate": False},
        },
        missing_diagrams={
            "bar": True,
            "matrix": False,
            "heatmap": False,
        },
        samples={"head": 5, "tail": 5, "random": 0},
        progress_bar=False,
    )
    profile.to_file(out_path)


def _fig_to_base64(fig: plt.Figure) -> str:
    buf = io.BytesIO()
    fig.savefig(buf, format="png", dpi=130, bbox_inches="tight")
    plt.close(fig)
    return base64.b64encode(buf.getvalue()).decode("ascii")


def generate_with_pandas(df: pd.DataFrame, title: str, out_path: Path) -> None:
    feature_cols = [c for c in df.columns if c not in ("target", "target_name")]
    X = df[feature_cols]
    n_rows, n_cols = df.shape
    missing_cells = int(df.isna().sum().sum())
    dup_rows = int(df.duplicated().sum())
    inf_cells = int(np.isinf(X.to_numpy(dtype=float)).sum())

    # Descriptive stats
    stats = pd.DataFrame({
        "dtype": X.dtypes.astype(str),
        "missing": X.isna().sum(),
        "nunique": X.nunique(),
        "mean": X.mean(),
        "std (ddof=1)": X.std(ddof=1),
        "var (ddof=1)": X.var(ddof=1),
        "min": X.min(),
        "25%": X.quantile(0.25),
        "median": X.median(),
        "75%": X.quantile(0.75),
        "max": X.max(),
    })

    # Target summary
    vc = df["target_name"].value_counts()
    target_tbl = pd.DataFrame({
        "Class": vc.index,
        "Count": vc.values,
        "Percentage (%)": [round(100 * v / n_rows, 2) for v in vc.values],
    })

    # Missing table
    miss_tbl = pd.DataFrame({
        "Column": df.columns,
        "Missing Count": [int(df[c].isna().sum()) for c in df.columns],
        "Missing (%)": [round(100 * float(df[c].isna().mean()), 2) for c in df.columns],
        "Dtype": [str(df[c].dtype) for c in df.columns],
    })

    # Distributions figure
    ncols_grid = 4
    nrows_grid = int(np.ceil(len(feature_cols) / ncols_grid))
    fig, axes = plt.subplots(nrows_grid, ncols_grid, figsize=(13, 2.5 * nrows_grid))
    axes_flat = np.atleast_1d(axes).ravel()
    for ax, col in zip(axes_flat, feature_cols):
        ax.hist(X[col], bins=18, color="#4C78A8", alpha=0.85, edgecolor="white")
        ax.set_title(col, fontsize=8.5)
        ax.tick_params(labelsize=7)
    for ax in axes_flat[len(feature_cols):]:
        ax.axis("off")
    fig.tight_layout()
    dist_b64 = _fig_to_base64(fig)

    # Pearson correlation heatmap
    corr = X.corr(method="pearson")
    fig_size = (9, 7.5) if len(feature_cols) <= 15 else (11.5, 9.8)
    fig, ax = plt.subplots(figsize=fig_size)
    im = ax.imshow(corr.to_numpy(), vmin=-1, vmax=1, cmap="coolwarm")
    ax.set_xticks(range(len(feature_cols)))
    ax.set_yticks(range(len(feature_cols)))
    ax.set_xticklabels(feature_cols, rotation=45, ha="right", fontsize=7.5)
    ax.set_yticklabels(feature_cols, fontsize=7.5)
    ax.set_title(f"{title} — Pearson Correlation Matrix", fontsize=11, pad=10)
    fig.colorbar(im, ax=ax, shrink=0.8, label="Pearson r")
    fig.tight_layout()
    corr_b64 = _fig_to_base64(fig)

    doc = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{html.escape(title)} — Statistical Profile</title>
<style>
  body {{ font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; margin: 28px auto; max-width: 1200px; color: #1f2937; padding: 0 18px; line-height: 1.45; }}
  h1 {{ border-bottom: 2px solid #2563eb; padding-bottom: 8px; }}
  h2 {{ margin-top: 28px; color: #1e3a8a; border-bottom: 1px solid #e5e7eb; padding-bottom: 4px; }}
  .kpi-grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap: 12px; margin: 16px 0; }}
  .kpi {{ background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 8px; padding: 12px; }}
  .kpi .label {{ font-size: 12px; color: #64748b; text-transform: uppercase; }}
  .kpi .value {{ font-size: 22px; font-weight: 700; color: #0f172a; margin-top: 4px; }}
  .table-wrap {{ overflow-x: auto; margin: 12px 0; }}
  table {{ border-collapse: collapse; width: 100%; font-size: 12.5px; }}
  th, td {{ border: 1px solid #e2e8f0; padding: 6px 8px; text-align: right; }}
  th {{ background: #f1f5f9; font-weight: 600; text-align: center; }}
  td:first-child, th:first-child {{ text-align: left; }}
  tr:nth-child(even) {{ background: #f9fafb; }}
  img {{ max-width: 100%; height: auto; border: 1px solid #e5e7eb; border-radius: 6px; padding: 4px; background: #fff; }}
  .note {{ font-size: 12px; color: #475569; margin-top: 24px; border-top: 1px solid #e5e7eb; padding-top: 10px; }}
</style>
</head>
<body>
  <h1>{html.escape(title)} — Statistical Profile Report</h1>
  <p>Generated locally with <strong>pandas + matplotlib</strong> (standalone offline HTML; no external CDN required).</p>

  <h2>1. Overview</h2>
  <div class="kpi-grid">
    <div class="kpi"><div class="label">Rows (Samples)</div><div class="value">{n_rows}</div></div>
    <div class="kpi"><div class="label">Features (X)</div><div class="value">{len(feature_cols)}</div></div>
    <div class="kpi"><div class="label">Total Columns (incl. target)</div><div class="value">{n_cols}</div></div>
    <div class="kpi"><div class="label">Missing Cells</div><div class="value">{missing_cells}</div></div>
    <div class="kpi"><div class="label">Duplicate Rows</div><div class="value">{dup_rows}</div></div>
    <div class="kpi"><div class="label">Infinite Cells</div><div class="value">{inf_cells}</div></div>
  </div>

  <h2>2. Target Class Distribution</h2>
  <div class="table-wrap">{target_tbl.to_html(index=False)}</div>

  <h2>3. Descriptive Statistics (Original Units, ddof=1)</h2>
  <div class="table-wrap">{stats.round(4).to_html()}</div>

  <h2>4. Missing Values &amp; Data Types</h2>
  <div class="table-wrap">{miss_tbl.to_html(index=False)}</div>

  <h2>5. Feature Distributions</h2>
  <img src="data:image/png;base64,{dist_b64}" alt="Feature distributions">

  <h2>6. Pearson Correlation Matrix</h2>
  <img src="data:image/png;base64,{corr_b64}" alt="Pearson correlation matrix">

  <h2>7. Sample Rows (First 5)</h2>
  <div class="table-wrap">{df.head(5).round(4).to_html(index=False)}</div>

  <div class="note">Note: This HTML profile supplements—and does not replace—the written analysis and commentary in TD1_PCA.ipynb and TD1_PCA_Report.pdf.</div>
</body>
</html>
"""
    out_path.write_text(doc, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--mode",
        choices=["auto", "profiling", "pandas"],
        default="auto",
        help="Report generator backend (default: auto tries fg-data-profiling then pandas fallback).",
    )
    args = parser.parse_args()

    out_dir = Path("html")
    out_dir.mkdir(parents=True, exist_ok=True)

    jobs = [
        ("Wine", load_wine, out_dir / "wine.html"),
        ("Breast Cancer Wisconsin Diagnostic", load_breast_cancer, out_dir / "breast_cancer.html"),
    ]

    use_profiling = args.mode in ("auto", "profiling")
    if use_profiling:
        try:
            import data_profiling  # noqa: F401
            backend = "fg-data-profiling"
        except Exception as exc:
            if args.mode == "profiling":
                raise
            print(f"fg-data-profiling unavailable ({exc}); falling back to standalone pandas HTML.")
            use_profiling = False
            backend = "pandas-fallback"
    else:
        backend = "pandas-fallback"

    print(f"Using HTML report backend: {backend}")
    for title, loader, out_path in jobs:
        df = load_dataset_copy(loader)
        if use_profiling:
            generate_with_profiling(df, title, out_path)
        else:
            generate_with_pandas(df, title, out_path)
        size_kb = out_path.stat().st_size / 1024
        print(f"  Generated {out_path} ({size_kb:,.1f} KB)")


if __name__ == "__main__":
    main()
