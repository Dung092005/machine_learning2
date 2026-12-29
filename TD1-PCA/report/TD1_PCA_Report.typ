// TD1 — Principal Component Analysis (PCA) Academic Report
// All numerical metrics are loaded dynamically from results.json (exported by TD1_PCA.ipynb).

#let data = json("results.json")
#let wine = data.datasets.wine
#let bc = data.datasets.breast_cancer
#let env = data.environment

#let s1_name = sys.inputs.at("student_1_name", default: "[YOUR FULL NAME]")
#let s1_id = sys.inputs.at("student_1_id", default: "[YOUR STUDENT ID]")
#let s2_name = sys.inputs.at("student_2_name", default: "")
#let s2_id = sys.inputs.at("student_2_id", default: "")
#let is_draft = sys.inputs.at("is_draft", default: "true") == "true"

// --- Formatting helpers ---
#let code(s) = raw(str(s))

#let fmt(val, d: 2) = {
  if d == 0 {
    return str(int(calc.round(val)))
  }
  let sign = if val < 0 { "-" } else { "" }
  let aval = calc.abs(val)
  let factor = calc.pow(10, d)
  let scaled = int(calc.round(aval * factor))
  let whole = int(calc.floor(scaled / factor))
  let frac = int(scaled - whole * factor)
  let frac_str = str(frac)
  while frac_str.len() < d {
    frac_str = "0" + frac_str
  }
  sign + str(whole) + "." + frac_str
}

#let sfmt(val, d: 4) = {
  let prefix = if val > 0 { "+" } else { "" }
  prefix + fmt(val, d: d)
}

#let pct(val, d: 2) = fmt(val, d: d) + "%"

#let fmt_int(val) = {
  let s = str(int(calc.round(val)))
  if s.len() <= 3 { return s }
  let out = ""
  let count = 0
  for i in range(s.len() - 1, -1, step: -1) {
    if count > 0 and calc.rem(count, 3) == 0 {
      out = "," + out
    }
    out = s.at(i) + out
    count += 1
  }
  out
}

#let fmt_large(val) = {
  if calc.abs(val) >= 1000 {
    fmt_int(val)
  } else {
    fmt(val, d: 2)
  }
}

// --- Styling ---
#let primary = rgb("#1E3A5F")
#let accent = rgb("#2B6CB0")
#let muted = rgb("#4A5568")
#let lightbg = rgb("#F4F7FA")
#let border = rgb("#CBD5E0")
#let warnbg = rgb("#FFF8E6")
#let warnborder = rgb("#D69E2E")

#set document(
  title: "TD1 - Principal Component Analysis (PCA)",
  author: s1_name,
)

#set page(
  paper: "a4",
  margin: (top: 1.45cm, bottom: 1.5cm, left: 1.5cm, right: 1.5cm),
  header: context {
    if counter(page).get().first() > 1 {
      text(size: 7.6pt, fill: muted)[
        TD1 — Principal Component Analysis (PCA)
        #h(1fr)
        Wine & Breast Cancer Wisconsin Diagnostic
      ]
      v(-6pt)
      line(length: 100%, stroke: 0.4pt + border)
    }
  },
  footer: context {
    let p = counter(page).get().first()
    let t = counter(page).final().first()
    line(length: 100%, stroke: 0.4pt + border)
    v(2pt)
    text(size: 7.6pt, fill: muted)[
      #if is_draft { [Public Draft — Fill Student Info Before Submission] } else { [Machine Learning — TD1 Lab Report] }
      #h(1fr)
      Page #p of #t
    ]
  },
)

#set text(
  font: ("DejaVu Sans", "Segoe UI", "Arial"),
  size: 8.5pt,
  fill: rgb("#1A202C"),
  lang: "en",
)

#set par(
  justify: true,
  leading: 0.52em,
  spacing: 0.58em,
)

#show heading.where(level: 1): it => {
  v(6pt)
  block(
    width: 100%,
    inset: (bottom: 3pt),
    stroke: (bottom: 1.2pt + primary),
    text(size: 11.6pt, weight: "bold", fill: primary, it.body),
  )
  v(3pt)
}

#show heading.where(level: 2): it => {
  v(5.5pt)
  text(size: 9.4pt, weight: "bold", fill: accent, it.body)
  v(1.5pt)
}

#let callout(title, body, bg: lightbg, stroke_col: accent) = {
  block(
    width: 100%,
    fill: bg,
    stroke: (left: 2.5pt + stroke_col, top: 0.4pt + border, right: 0.4pt + border, bottom: 0.4pt + border),
    inset: (x: 8.5pt, y: 5.5pt),
    radius: (right: 3pt),
    breakable: false,
  )[
    #text(weight: "bold", size: 8.2pt, fill: primary)[#title] \
    #text(size: 8.0pt)[#body]
  ]
}

#let styled_table(columns: auto, align: left, headers, rows, font_size: 7.3pt, pad_y: 2.9pt) = {
  set text(size: font_size)
  table(
    columns: columns,
    align: align,
    stroke: (x, y) => if y == 0 {
      (bottom: 1pt + primary, top: 0.7pt + primary)
    } else if y == rows.len() {
      (bottom: 0.8pt + primary)
    } else {
      (bottom: 0.35pt + border)
    },
    fill: (x, y) => if y == 0 { primary } else if calc.even(y) { lightbg } else { white },
    inset: (x: 4pt, y: pad_y),
    ..headers.map(h => text(fill: white, weight: "bold")[#h]),
    ..rows.flatten(),
  )
}

// ============================================================================
// PAGE 1 — BANNER, 1.1, 1.2 (complete, zero table split!)
// ============================================================================
#block(
  width: 100%,
  fill: primary,
  inset: (x: 14pt, y: 10pt),
  radius: 4pt,
)[
  #text(fill: rgb("#BEE3F8"), size: 8pt, weight: "bold")[MACHINE LEARNING — LABORATORY TD1 REPORT]
  #v(1pt)
  #text(fill: white, size: 15.5pt, weight: "bold")[Principal Component Analysis (PCA)]
  #v(1pt)
  #text(fill: rgb("#E2E8F0"), size: 8.8pt)[
    Exploratory Data Study and Dimensionality Reduction on the Wine and Breast Cancer Wisconsin Diagnostic Datasets
  ]
]

#v(4pt)
#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  block(
    width: 100%,
    fill: lightbg,
    stroke: 0.5pt + border,
    inset: 6.5pt,
    radius: 3pt,
  )[
    #text(size: 7.7pt, weight: "bold", fill: primary)[Student Information] \
    #text(size: 7.9pt)[
      *Full Name:* #s1_name \
      *Student ID:* #s1_id
      #if s2_name != "" [
        \ *Partner:* #s2_name (#s2_id)
      ]
    ]
  ],
  block(
    width: 100%,
    fill: lightbg,
    stroke: 0.5pt + border,
    inset: 6.5pt,
    radius: 3pt,
  )[
    #text(size: 7.7pt, weight: "bold", fill: primary)[Reproducibility Snapshot] \
    #text(size: 7.9pt)[
      *Environment:* Python #env.python, scikit-learn #env.scikit_learn \
      *Companion Files:* #code("TD1_PCA.ipynb"), #code("html/*.html"), #code("report/results.json") \
      *Provenance:* All numbers are loaded directly from notebook output.
    ]
  ],
)

#if is_draft [
  #v(3pt)
  #callout(
    "Draft Notice (Public Repository Copy)",
    [Student name and ID use explicit placeholders on GitHub to protect personal data. Generate your private submission PDF locally via #code("python report/build_report.py --name \"...\" --student-id \"...\" --output report/TD1_PCA_Report_Submission.pdf") before uploading to Google Classroom.],
    bg: warnbg,
    stroke_col: warnborder,
  )
]

#v(3pt)
#grid(
  columns: (1fr, 1fr, 1fr, 1fr),
  gutter: 6pt,
  ..((
    ("Wine Dataset", str(wine.quality.n_rows) + " × " + str(wine.quality.n_cols), "3 classes · 0 missing"),
    ("Wine 2D / ≥95% PCA", pct(wine.pca.first_two_pct) + " / k=" + str(wine.pca.k_95), "Strongest |r| = " + fmt(wine.correlation.strongest.abs_r, d: 3)),
    ("Breast Cancer Dataset", str(bc.quality.n_rows) + " × " + str(bc.quality.n_cols), "2 classes · 0 missing"),
    ("BC 2D / ≥95% PCA", pct(bc.pca.first_two_pct) + " / k=" + str(bc.pca.k_95), "Strongest |r| = " + fmt(bc.correlation.strongest.abs_r, d: 3)),
  )).map(((k, v_main, sub)) => block(
    width: 100%,
    fill: white,
    stroke: (top: 2pt + accent, left: 0.45pt + border, right: 0.45pt + border, bottom: 0.45pt + border),
    inset: (x: 6pt, y: 4.5pt),
    radius: (bottom: 3pt),
  )[
    #text(size: 6.7pt, fill: muted, weight: "bold")[#k] \
    #text(size: 9.8pt, fill: primary, weight: "bold")[#v_main] \
    #text(size: 6.7pt, fill: muted)[#sub]
  ])
)

= Part 1 — Study the Dataset

== 1.1 Dataset Descriptions

Two publicly available benchmark datasets distributed through #code("scikit-learn") (originally curated on the UCI Machine Learning Repository) were selected. Both strictly exceed the minimum requirement of more than six features, and each is analyzed independently using #code("as_frame=True"), keeping feature matrices #code("X") separate from target labels #code("y").

#styled_table(
  columns: (1.45fr, 0.75fr, 0.75fr, 1.45fr, 2.9fr),
  align: (left, center, center, left, left),
  ("Dataset", "Samples", "Features", "Classes", "What One Row Represents & Source"),
  (
    (
      [*Wine*],
      str(wine.quality.n_rows),
      str(wine.quality.n_cols),
      [3 (#code("class_0"), #code("class_1"), #code("class_2"))],
      [Chemical analysis of one Italian wine sample from one of three grape cultivars. Sources: #code("load_wine") / UCI #109.],
    ),
    (
      [*Breast Cancer Wisconsin Diagnostic*],
      str(bc.quality.n_rows),
      str(bc.quality.n_cols),
      [2 (#code("malignant"), #code("benign"))],
      [Cell-nucleus morphology from a digitized fine-needle aspirate (FNA) image of a breast mass. Sources: #code("load_breast_cancer") / UCI #17.],
    ),
  ),
  font_size: 7.2pt,
  pad_y: 2.8pt,
)

Because Wine has #wine.quality.n_cols measurements and Breast Cancer has #bc.quality.n_cols measurements per observation, direct inspection of raw tables cannot reveal multivariate redundancy or class geometry. First-5 sample rows for both datasets appear in #code("TD1_PCA.ipynb") Section 1.1 and in the standalone HTML profiling reports (#code("html/wine.html"), #code("html/breast_cancer.html")).

== 1.2 Feature Types and Classification

Every input feature in both datasets is *quantitative* and *numerical*. Although #code("magnesium") and #code("proline") in Wine are recorded at integer precision, they represent physically *continuous* chemical concentrations (mg/L) rather than discrete counts. Crucially, the target columns (#code("0/1/2") in Wine; #code("0/1") in Breast Cancer) are *qualitative, categorical, nominal* labels despite integer encoding—no arithmetic ordering or distance holds between class codes.

#grid(
  columns: (1.06fr, 1fr),
  gutter: 7pt,
  [
    #text(size: 7.4pt, weight: "bold", fill: primary)[Table 1.2a — Wine: All 13 Features + Target]
    #styled_table(
      columns: (1.58fr, 0.85fr, 1.3fr),
      align: (left, center, left),
      ("Column Name", "Type", "Scale / Note"),
      (
        (code("alcohol"), "Quant. / Num.", "Continuous (% vol.)"),
        (code("malic_acid"), "Quant. / Num.", "Continuous"),
        (code("ash"), "Quant. / Num.", "Continuous"),
        (code("alcalinity_of_ash"), "Quant. / Num.", "Continuous"),
        (code("magnesium"), "Quant. / Num.", "Continuous (int-rounded)"),
        (code("total_phenols"), "Quant. / Num.", "Continuous"),
        (code("flavanoids"), "Quant. / Num.", "Continuous"),
        (code("nonflavanoid_phenols"), "Quant. / Num.", "Continuous"),
        (code("proanthocyanins"), "Quant. / Num.", "Continuous"),
        (code("color_intensity"), "Quant. / Num.", "Continuous"),
        (code("hue"), "Quant. / Num.", "Continuous"),
        (code("od280/od315_of_diluted_wines"), "Quant. / Num.", "Continuous ratio"),
        (code("proline"), "Quant. / Num.", "Continuous (int-rounded)"),
        ([#code("target") (excl. from X)], "Qual. / Cat.", "Nominal (3 cultivars)"),
      ),
      font_size: 6.2pt,
      pad_y: 2.05pt,
    )
  ],
  [
    #text(size: 7.4pt, weight: "bold", fill: primary)[Table 1.2b — Breast Cancer: 30 Features (10 × 3) + Target]
    #styled_table(
      columns: (1.05fr, 2.35fr),
      align: (left, left),
      ("Base (×3)", "Exact Columns (mean / error / worst)"),
      (
        ("radius", [#code("mean radius"), #code("radius error"), #code("worst radius")]),
        ("texture", [#code("mean texture"), #code("texture error"), #code("worst texture")]),
        ("perimeter", [#code("mean perimeter"), #code("perimeter error"), #code("worst perimeter")]),
        ("area", [#code("mean area"), #code("area error"), #code("worst area")]),
        ("smoothness", [#code("mean smoothness"), #code("smoothness error"), #code("worst smoothness")]),
        ("compactness", [#code("mean compactness"), #code("compactness error"), #code("worst compactness")]),
        ("concavity", [#code("mean concavity"), #code("concavity error"), #code("worst concavity")]),
        ("concave pts", [#code("mean concave points"), #code("concave points error"), #code("worst concave points")]),
        ("symmetry", [#code("mean symmetry"), #code("symmetry error"), #code("worst symmetry")]),
        ("fractal dim.", [#code("mean fractal dimension"), #code("fractal dimension error"), #code("worst fractal dimension")]),
        (code("target"), [Qual. / Cat. Nominal (#code("0=malignant"), #code("1=benign"))]),
      ),
      font_size: 6.0pt,
      pad_y: 2.05pt,
    )
    #v(2pt)
    #text(size: 6.8pt, fill: muted)[All 30 input features are quantitative, numerical, and continuous (#code("float64")). Full unique counts appear in #code("TD1_PCA.ipynb") Section 1.2.]
  ],
)

*Concrete examples:* In Wine, #code("proline") is stored as #code("float64") with integer-valued measurements across samples—conceptually continuous mass concentration recorded to the nearest mg/L. In Breast Cancer, #code("mean area") takes hundreds of distinct decimal values and is directly continuous. Numeric target codes (#code("0/1/2") and #code("0/1")) are nominal identifiers and must never enter PCA or mean/variance calculations.

// ============================================================================
// PAGE 2 — 1.3, 1.4, 1.5, 1.6, 1.7, 1.8 (compact single page, zero overflow!)
// ============================================================================
#pagebreak()
#[
#set text(size: 7.75pt)
#set par(leading: 0.44em, spacing: 0.36em)
#show heading.where(level: 2): it => {
  v(3.5pt)
  text(size: 8.9pt, weight: "bold", fill: accent, it.body)
  v(1pt)
}

== 1.3 Data Quality Audit

Systematic checks evaluated missing cells (#code("NaN")), duplicate records (feature-only #code("X") and full rows via #code("dataset.frame")), infinite values, wrong dtypes, domain-implausible negatives, invalid labels, and univariate Tukey IQR outliers outside $[Q_1 - 1.5 times "IQR", thick Q_3 + 1.5 times "IQR"]$. Zero values in #code("concavity") and #code("concave points") of Breast Cancer (#bc.quality.zero_cells zero cells) are geometrically valid for convex nuclei.

#styled_table(
  columns: (1.4fr, 0.65fr, 0.6fr, 0.68fr, 0.5fr, 0.5fr, 0.55fr, 1.48fr, 1.35fr),
  align: (left, center, center, center, center, center, center, center, center),
  ("Dataset", "Missing", "Dup. X", "Dup. Full", "Inf.", "Neg.", "Bad y", "IQR Flagged Cells", "Rows ≥1 Outlier"),
  (
    (
      [*Wine*],
      str(wine.quality.missing_cells),
      str(wine.quality.dup_features),
      str(wine.quality.dup_full_rows),
      str(wine.quality.inf_cells),
      str(wine.quality.negative_cells),
      str(wine.quality.invalid_labels),
      str(wine.quality.outlier_cells) + " / " + fmt_int(wine.quality.total_cells) + " (" + pct(wine.quality.outlier_cells_pct) + ")",
      str(wine.quality.outlier_rows) + " / " + str(wine.quality.n_rows) + " (" + pct(wine.quality.outlier_rows_pct, d: 1) + ")",
    ),
    (
      [*Breast Cancer*],
      str(bc.quality.missing_cells),
      str(bc.quality.dup_features),
      str(bc.quality.dup_full_rows),
      str(bc.quality.inf_cells),
      str(bc.quality.negative_cells),
      str(bc.quality.invalid_labels),
      str(bc.quality.outlier_cells) + " / " + fmt_int(bc.quality.total_cells) + " (" + pct(bc.quality.outlier_cells_pct) + ")",
      str(bc.quality.outlier_rows) + " / " + str(bc.quality.n_rows) + " (" + pct(bc.quality.outlier_rows_pct, d: 1) + ")",
    ),
  ),
  font_size: 6.6pt,
  pad_y: 1.8pt,
)

*Top IQR-flagged features:* Wine — #wine.quality.top_outlier_cols.slice(0, 3).map(it => [#code(it.feature) (#it.count, #pct(it.pct, d: 1))]).join(", "). Breast Cancer — #bc.quality.top_outlier_cols.slice(0, 3).map(it => [#code(it.feature) (#it.count, #pct(it.pct, d: 1))]).join(", "). \
*Impact on analysis:* Missing or infinite values break SVD/PCA; duplicates bias sample weights and covariance. Extreme outliers pull *means*, inflate *variances/covariances*, distort *Pearson correlations*, and can rotate principal components toward isolated extremes—requiring informed review rather than blind deletion.

== 1.4 Data Cleaning Decisions (Before vs. After)

No structural corruption was detected and no synthetic errors were added. Blindly dropping every row with ≥1 IQR-flagged cell would delete *#wine.quality.outlier_rows / #wine.quality.n_rows rows (#pct(wine.quality.outlier_rows_pct, d: 1))* in Wine and *#bc.quality.outlier_rows / #bc.quality.n_rows rows (#pct(bc.quality.outlier_rows_pct, d: 1))* in Breast Cancer—discarding valid extreme observations (e.g., large malignant tumors). All records are retained with aligned indices (#code("X_clean.index.equals(y_clean.index)")).

#styled_table(
  columns: (1.45fr, 0.85fr, 0.9fr, 0.65fr, 0.78fr, 0.72fr, 0.6fr, 1.45fr),
  align: (left, center, center, center, center, center, center, left),
  ("Dataset", "Stage", "Rows × Cols", "Missing", "Duplicates", "Inf / Neg", "Bad y", "IQR Outliers"),
  (
    ("Wine", "Before", str(wine.quality.n_rows) + " × " + str(wine.quality.n_cols), "0", "0", "0 / 0", "0", str(wine.quality.outlier_rows) + " rows flagged"),
    ("Wine", "After", str(wine.quality.n_rows) + " × " + str(wine.quality.n_cols), "0", "0", "0 / 0", "0", "Retained (valid extremes)"),
    ("Breast Cancer", "Before", str(bc.quality.n_rows) + " × " + str(bc.quality.n_cols), "0", "0", "0 / 0", "0", str(bc.quality.outlier_rows) + " rows flagged"),
    ("Breast Cancer", "After", str(bc.quality.n_rows) + " × " + str(bc.quality.n_cols), "0", "0", "0 / 0", "0", "Retained (valid extremes)"),
  ),
  font_size: 6.5pt,
  pad_y: 1.7pt,
)

== 1.5 Data Integration Assessment

*Merging the two datasets:* Wine and Breast Cancer observe unrelated entities (chemical wine samples vs. clinical breast biopsies) with no shared key; merging them would be semantically invalid. \
*External integration:* Neither requires external sources for TD1. In production extensions, *Wine* could join vineyard/harvest metadata via #code("sample_id")/#code("batch_id") (checking unit consistency and unique keys); *Breast Cancer* could join anonymized clinical variables (age, histology) via #code("patient_id") (facing HIPAA/GDPR privacy, repeat biopsies, and cross-hospital drift). Post-join checks must verify row counts, unmatched/duplicate keys, and newly introduced #code("NaN") values.

== 1.6 Data Transformation and Feature Scaling

Because PCA maximizes variance, features with numerically large units dominate unscaled PCs regardless of true information content. Table 1.6 contrasts the smallest- and largest-variance feature in each dataset.

#styled_table(
  columns: (1.25fr, 1.8fr, 0.9fr, 1.0fr, 1.05fr, 1.35fr),
  align: (left, left, right, right, right, right),
  ("Dataset", "Feature (Extreme Scale)", "Std (ddof=1)", "Var (ddof=1)", "Std Ratio", "Var Ratio"),
  (
    ("Wine", [#code(wine.scale_example.min_col) (min)], fmt(wine.scale_example.min_std, d: 4), fmt(wine.scale_example.min_var, d: 6), "—", "—"),
    ("Wine", [#code(wine.scale_example.max_col) (max)], fmt(wine.scale_example.max_std, d: 2), fmt_large(wine.scale_example.max_var), fmt(wine.scale_example.std_ratio, d: 1) + "×", fmt_int(wine.scale_example.var_ratio) + "×"),
    ("Breast Cancer", [#code(bc.scale_example.min_col) (min)], fmt(bc.scale_example.min_std, d: 5), fmt(bc.scale_example.min_var, d: 7), "—", "—"),
    ("Breast Cancer", [#code(bc.scale_example.max_col) (max)], fmt(bc.scale_example.max_std, d: 2), fmt_large(bc.scale_example.max_var), fmt(bc.scale_example.std_ratio, d: 1) + "×", fmt_int(bc.scale_example.var_ratio) + "×"),
  ),
  font_size: 6.5pt,
  pad_y: 1.7pt,
)

Consequently, *z-score standardization* ($z_(i j) = (x_(i j) - mu_j) / sigma_j$ via #code("StandardScaler")) is mandatory before PCA so every feature has mean 0 and std 1. *Categorical encoding is unnecessary* for #code("X") (all inputs are numeric; #code("target") is excluded). Unscaled #code("X_clean") is preserved for original-unit statistics.

== 1.7 Target Variable (Label) Analysis

Both datasets provide labels for supervised classification, though TD1 does *not* train classifiers or compute accuracy. Labels stay outside #code("StandardScaler") and #code("PCA") and are used only to color Section 2.4 plots.

#styled_table(
  columns: (1.35fr, 1.4fr, 1.35fr, 0.65fr, 0.78fr, 1.45fr),
  align: (left, left, left, center, center, center),
  ("Dataset", "ML Task Type", "Class (Code)", "Count", "Share (%)", "Mode / Imbalance"),
  (
    ("Wine", "Multiclass (3 classes)", [#code("class_0") (0)], str(wine.target.classes.at(0).count), pct(wine.target.classes.at(0).pct, d: 1), [Mode: #code(wine.target.mode_name)]),
    ("Wine", "Multiclass (3 classes)", [#code("class_1") (1)], str(wine.target.classes.at(1).count), pct(wine.target.classes.at(1).pct, d: 1), [Ratio: #fmt(wine.target.imbalance_ratio, d: 2):1]),
    ("Wine", "Multiclass (3 classes)", [#code("class_2") (2)], str(wine.target.classes.at(2).count), pct(wine.target.classes.at(2).pct, d: 1), "—"),
    ("Breast Cancer", "Binary (2 classes)", [#code("malignant") (0)], str(bc.target.classes.at(0).count), pct(bc.target.classes.at(0).pct, d: 1), [Mode: #code(bc.target.mode_name)]),
    ("Breast Cancer", "Binary (2 classes)", [#code("benign") (1)], str(bc.target.classes.at(1).count), pct(bc.target.classes.at(1).pct, d: 1), [Ratio: #fmt(bc.target.imbalance_ratio, d: 2):1]),
  ),
  font_size: 6.5pt,
  pad_y: 1.7pt,
)

== 1.8 Descriptive Statistics, Covariance, and Correlation

On unscaled #code("X_clean") (*#code("ddof = 1")*), we computed mean, sample variance, sample std, full covariance matrix, and Pearson correlation matrix. Categorical variables use *frequencies, percentages, and mode* (Table 1.7)—never numeric means—and extend to contingency tables, chi-square tests, and entropy. Representative features appear below; full tables for all 13 Wine and 30 Breast Cancer columns are in #code("TD1_PCA.ipynb") Section 1.8 and #code("html/*.html").

#let get_stat(ds, fname) = ds.stats.summary_table.find(r => r.feature == fname)
#let w_s_alc = get_stat(wine, "alcohol")
#let w_s_flv = get_stat(wine, "flavanoids")
#let w_s_pro = get_stat(wine, "proline")
#let w_s_nfp = get_stat(wine, "nonflavanoid_phenols")
#let b_s_rad = get_stat(bc, "mean radius")
#let b_s_are = get_stat(bc, "mean area")
#let b_s_wa  = get_stat(bc, "worst area")
#let b_s_fde = get_stat(bc, "fractal dimension error")

#styled_table(
  columns: (1.2fr, 1.75fr, 0.78fr, 1.05fr, 0.92fr, 0.72fr, 0.78fr),
  align: (left, left, right, right, right, right, right),
  ("Dataset", "Representative Feature", "Mean", "Var (ddof=1)", "Std (ddof=1)", "Min", "Max"),
  (
    ("Wine", code("alcohol"), fmt(w_s_alc.mean, d: 2), fmt(w_s_alc.var, d: 4), fmt(w_s_alc.std, d: 3), fmt(w_s_alc.min, d: 2), fmt(w_s_alc.max, d: 2)),
    ("Wine", code("flavanoids"), fmt(w_s_flv.mean, d: 2), fmt(w_s_flv.var, d: 4), fmt(w_s_flv.std, d: 3), fmt(w_s_flv.min, d: 2), fmt(w_s_flv.max, d: 2)),
    ("Wine", code("nonflavanoid_phenols"), fmt(w_s_nfp.mean, d: 3), fmt(w_s_nfp.var, d: 5), fmt(w_s_nfp.std, d: 4), fmt(w_s_nfp.min, d: 2), fmt(w_s_nfp.max, d: 2)),
    ("Wine", code("proline"), fmt(w_s_pro.mean, d: 1), fmt_large(w_s_pro.var), fmt(w_s_pro.std, d: 1), fmt(w_s_pro.min, d: 0), fmt(w_s_pro.max, d: 0)),
    ("Breast Cancer", code("mean radius"), fmt(b_s_rad.mean, d: 2), fmt(b_s_rad.var, d: 3), fmt(b_s_rad.std, d: 3), fmt(b_s_rad.min, d: 2), fmt(b_s_rad.max, d: 2)),
    ("Breast Cancer", code("mean area"), fmt(b_s_are.mean, d: 1), fmt_large(b_s_are.var), fmt(b_s_are.std, d: 1), fmt(b_s_are.min, d: 1), fmt(b_s_are.max, d: 1)),
    ("Breast Cancer", code("fractal dimension error"), fmt(b_s_fde.mean, d: 5), fmt(b_s_fde.var, d: 7), fmt(b_s_fde.std, d: 5), fmt(b_s_fde.min, d: 5), fmt(b_s_fde.max, d: 4)),
    ("Breast Cancer", code("worst area"), fmt(b_s_wa.mean, d: 1), fmt_large(b_s_wa.var), fmt(b_s_wa.std, d: 1), fmt(b_s_wa.min, d: 1), fmt(b_s_wa.max, d: 1)),
  ),
  font_size: 6.45pt,
  pad_y: 1.65pt,
)

Sample covariance scales directly with raw units (dominated by #code("proline") in Wine and #code("worst area") in Breast Cancer), whereas Pearson correlation normalizes every pair onto $[-1, +1]$ for scale-free comparison.
]

// ============================================================================
// PAGE 3 — 1.9 WINE HEATMAP + TOP-5
// ============================================================================
#pagebreak()

== 1.9 Correlation Heatmaps and Strongest Feature Pairs

Each Pearson correlation matrix is plotted on a fixed diverging scale from $-1$ to $+1$. Strongest feature pairs were extracted programmatically from the *strict upper triangle* (excluding the trivial diagonal $r = 1$), ranked by $|r|$ while preserving the true sign of $r$.

#figure(
  image("figures/wine_corr_heatmap.png", width: 84%),
  caption: [Wine — Pearson correlation matrix across all 13 chemical features (annotated with rounded $r$ values; scale fixed to $[-1, 1]$).],
)

#styled_table(
  columns: (0.6fr, 2.1fr, 2.1fr, 1.0fr, 1.0fr),
  align: (center, left, left, right, right),
  ("Rank", "Wine Feature 1", "Wine Feature 2", "Signed r", "|r|"),
  wine.correlation.top_5.enumerate().map(((i, p)) => (
    str(i + 1),
    code(p.feature_1),
    code(p.feature_2),
    sfmt(p.r, d: 4),
    fmt(p.abs_r, d: 4),
  )),
  font_size: 7.3pt,
  pad_y: 2.8pt,
)

*Wine interpretation:* The strongest correlation occurs between *#code(wine.correlation.strongest.feature_1)* and *#code(wine.correlation.strongest.feature_2)* ($r = #sfmt(wine.correlation.strongest.r, d: 4)$). Chemically, flavonoids constitute a major fraction of total phenolic compounds, explaining their tight co-variation across grape cultivars. A second coherent block links #code("flavanoids"), #code("od280/od315_of_diluted_wines"), and #code("proanthocyanins") positively while opposing #code("nonflavanoid_phenols"). *Correlation measures linear association, not causation.*

// ============================================================================
// PAGE 4 — 1.9 BREAST CANCER HEATMAP + TOP-5 + 1.10 SUMMARY
// ============================================================================
#pagebreak()

#figure(
  image("figures/breast_cancer_corr_heatmap.png", width: 88%),
  caption: [Breast Cancer Wisconsin Diagnostic — Pearson correlation matrix across all 30 morphological features (scale fixed to $[-1, 1]$). Dense red blocks reveal severe multicollinearity among size and boundary-complexity descriptors.],
)

#styled_table(
  columns: (0.6fr, 2.1fr, 2.1fr, 1.0fr, 1.0fr),
  align: (center, left, left, right, right),
  ("Rank", "Breast Cancer Feature 1", "Breast Cancer Feature 2", "Signed r", "|r|"),
  bc.correlation.top_5.enumerate().map(((i, p)) => (
    str(i + 1),
    code(p.feature_1),
    code(p.feature_2),
    sfmt(p.r, d: 4),
    fmt(p.abs_r, d: 4),
  )),
  font_size: 7.2pt,
  pad_y: 2.6pt,
)

*Breast Cancer interpretation:* The strongest pair is *#code(bc.correlation.strongest.feature_1)* and *#code(bc.correlation.strongest.feature_2)* ($r = #sfmt(bc.correlation.strongest.r, d: 4)$), reflecting the near-linear geometric relationship between radius and perimeter. Multiple redundant blocks span #code("radius")–#code("perimeter")–#code("area") (across #code("mean")/#code("error")/#code("worst")) and #code("compactness")–#code("concavity")–#code("concave points"). Again, high correlation indicates co-variation rather than causation and confirms strong compressibility under PCA.

== 1.10 Summary of Part 1

#callout(
  "How Data Cleaning, Integration, and Transformation Shape PCA Reliability",
  [
    - *Cleaning verification:* Zero missing values, duplicates, infinities, negative values, or invalid labels exist in either dataset (#wine.quality.n_rows × #wine.quality.n_cols Wine; #bc.quality.n_rows × #bc.quality.n_cols Breast Cancer). Retaining all IQR-flagged rows (#wine.quality.outlier_rows in Wine, #bc.quality.outlier_rows in Breast Cancer) preserves genuine tail observations rather than artificially shrinking variance.
    - *Integration decision:* Keeping both datasets separate prevents nonsensical cross-domain joins; avoiding ad-hoc external tables eliminates key-mismatch and missingness risks while keeping the analysis reproducible.
    - *Transformation impact:* Because raw variances span *#fmt_int(wine.scale_example.var_ratio)×* (Wine) and *#fmt_int(bc.scale_example.var_ratio)×* (Breast Cancer), z-score standardization is essential so PCA captures correlation structure rather than arbitrary measurement units.
    - *Multicollinearity preview:* Peak correlations of $r = #sfmt(wine.correlation.strongest.r, d: 4)$ (Wine) and $r = #sfmt(bc.correlation.strongest.r, d: 4)$ (Breast Cancer) strongly motivate dimensionality reduction in Part 2.
  ],
)

// ============================================================================
// PAGE 5 — PART 2: 2.1, 2.2
// ============================================================================
#pagebreak()
= Part 2 — Principal Component Analysis (PCA)

== 2.1 Applying PCA on Standardized Features

For each dataset independently, we computed #code("Z = StandardScaler().fit_transform(X_clean)") (verified mean ≈ 0, std = 1, with exactly #wine.pca.n_features and #bc.pca.n_features numeric columns and *no label or index column*), followed by full singular value decomposition #code("PCA(svd_solver=\"full\")") yielding all $p$ principal components.

*Mechanism:* SVD factorizes the standardized matrix as $Z = U Sigma V^T$. Rows of $V^T$ (#code("pca.components_")) define mutually orthogonal axes ordered by descending variance ($lambda_1 >= lambda_2 >= dots.c >= lambda_p$). Projecting gives uncorrelated scores $T = Z V$. The number of components $k$ is chosen either to reach a cumulative variance threshold (90% or 95%) or fixed at $k = 2$ for 2D visualization.

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  [
    #text(size: 7.4pt, weight: "bold", fill: primary)[Table 2.1a — Wine Top-5 PC1 Loadings (#pct(wine.pca.explained_variance_ratio.at(0) * 100))]
    #styled_table(
      columns: (2.15fr, 0.85fr, 0.85fr),
      align: (left, right, right),
      ("Feature", "Loading", "|Loading|"),
      wine.pca.pc1_top_loadings.map(it => (
        code(it.feature),
        sfmt(it.loading, d: 4),
        fmt(it.abs_loading, d: 4),
      )),
      font_size: 6.7pt,
      pad_y: 2.2pt,
    )
  ],
  [
    #text(size: 7.4pt, weight: "bold", fill: primary)[Table 2.1b — Breast Cancer Top-5 PC1 Loadings (#pct(bc.pca.explained_variance_ratio.at(0) * 100))]
    #styled_table(
      columns: (2.15fr, 0.85fr, 0.85fr),
      align: (left, right, right),
      ("Feature", "Loading", "|Loading|"),
      bc.pca.pc1_top_loadings.map(it => (
        code(it.feature),
        sfmt(it.loading, d: 4),
        fmt(it.abs_loading, d: 4),
      )),
      font_size: 6.7pt,
      pad_y: 2.2pt,
    )
  ],
)

In Wine, PC1 summarizes *phenolic and antioxidant intensity* (led by #code(wine.pca.pc1_top_loadings.at(0).feature) and #code(wine.pca.pc1_top_loadings.at(1).feature)). In Breast Cancer, PC1 captures *overall boundary irregularity and concavity severity* (led by #code(bc.pca.pc1_top_loadings.at(0).feature) and #code(bc.pca.pc1_top_loadings.at(1).feature)).

== 2.2 Explained Variance Analysis

Figure 2.2 shows individual and cumulative explained variance across all components for both datasets. Table 2.2 compares the first two PCs (PC1 + PC2) directly against the last two PCs.

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  figure(
    image("figures/wine_pca_variance.png", width: 100%),
    caption: [Wine — Explained variance across 13 PCs with 90% and 95% thresholds.],
  ),
  figure(
    image("figures/breast_cancer_pca_variance.png", width: 100%),
    caption: [Breast Cancer — Explained variance across 30 PCs with 90% and 95% thresholds.],
  ),
)

#styled_table(
  columns: (1.5fr, 0.85fr, 0.85fr, 1.05fr, 1.15fr, 1.1fr),
  align: (left, right, right, right, right, right),
  ("Dataset", "PC1 (%)", "PC2 (%)", "First 2 PCs (%)", "Last 2 PCs (%)", "Ratio (First/Last)"),
  (
    (
      [*Wine*],
      pct(wine.pca.explained_variance_ratio.at(0) * 100),
      pct(wine.pca.explained_variance_ratio.at(1) * 100),
      pct(wine.pca.first_two_pct),
      pct(wine.pca.last_two_pct),
      fmt(wine.pca.first_vs_last_ratio, d: 1) + "×",
    ),
    (
      [*Breast Cancer*],
      pct(bc.pca.explained_variance_ratio.at(0) * 100),
      pct(bc.pca.explained_variance_ratio.at(1) * 100),
      pct(bc.pca.first_two_pct),
      pct(bc.pca.last_two_pct, d: 4),
      fmt_int(bc.pca.first_vs_last_ratio) + "×",
    ),
  ),
  font_size: 7.1pt,
  pad_y: 2.3pt,
)

#grid(
  columns: (1fr, 1.25fr),
  gutter: 8pt,
  [
    #text(size: 7.2pt, weight: "bold", fill: primary)[Wine — All 13 Components]
    #styled_table(
      columns: (0.65fr, 0.85fr, 0.85fr, 0.85fr),
      align: (center, right, right, right),
      ("PC", "Eigenval.", "Ratio %", "Cum. %"),
      range(0, wine.pca.n_features).map(i => (
        "PC" + str(i + 1),
        fmt(wine.pca.explained_variance.at(i), d: 3),
        fmt(wine.pca.explained_variance_ratio.at(i) * 100, d: 2),
        fmt(wine.pca.cumulative_variance_ratio.at(i) * 100, d: 2),
      )),
      font_size: 6.3pt,
      pad_y: 2.0pt,
    )
  ],
  [
    #text(size: 7.2pt, weight: "bold", fill: primary)[Breast Cancer — Key PCs (PC1–PC12, PC29–PC30; full table in notebook)]
    #styled_table(
      columns: (0.65fr, 0.85fr, 0.85fr, 0.85fr),
      align: (center, right, right, right),
      ("PC", "Eigenval.", "Ratio %", "Cum. %"),
      (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 28, 29).map(i => (
        "PC" + str(i + 1),
        fmt(bc.pca.explained_variance.at(i), d: 4),
        fmt(bc.pca.explained_variance_ratio.at(i) * 100, d: 3),
        fmt(bc.pca.cumulative_variance_ratio.at(i) * 100, d: 2),
      )),
      font_size: 6.3pt,
      pad_y: 1.85pt,
    )
  ],
)

*High vs. low variance components:* Leading PCs capture shared global structure across correlated features and serve compression and visualization. Trailing PCs capture near-constant linear combinations arising from multicollinearity (PC29 + PC30 hold only *#pct(bc.pca.last_two_pct, d: 4)* in Breast Cancer). However, *low explained variance does not automatically imply uselessness for every task*: trailing axes can flag subtle anomalies, measurement errors, or rare patterns distinguishing minority subgroups.

// ============================================================================
// PAGE 6 — 2.3 COMPONENT SWEEP + 2.4 BOTH 2D PLOTS?
// Let's keep 2.4 BOTH plots together on Page 6? No, 2.3 + 2.5 + Refs OR:
// Page 6: 2.4 Both 2D Scatter Plots (clean & big!)
// Page 7: 2.3 + 2.5? No, keep section order strictly 2.3 -> 2.4 -> 2.5!
// Let's place 2.3 + Wine 2D? No, better:
// Page 6: 2.3 Component Sweep + 2.4 Wine 2D? Let's test 2.3 + 2.4 BOTH plots!
// Wait: 2.3 takes ~30% page, Wine 2D + text ~35%, BC 2D + text ~35% — too tight.
// Cleanest readable order:
//   Page 6: 2.4? No, keep 2.3 + 2.4 Wine + BC cleanly across Pages 6–7!
//   Let's put 2.3 + both 2.4 plots if compact? Actually let's check:
//   Page 6: 2.3 (complete) + 2.4 heading + Wine 2D plot & commentary (fills 90% nicely!)
//   Page 7: 2.4 Breast Cancer 2D plot & commentary + 2.5 comparison table + Final Selection callout + References (fills 92% nicely!)
// ZERO half-empty pages! Strict 2.1 -> 2.2 -> 2.3 -> 2.4 -> 2.5 order! Total = 7 PERFECT pages!
// ============================================================================
#pagebreak()

== 2.3 Varying the Number of Principal Components (`k`)

Thresholds for *≥90%* and *≥95%* cumulative explained variance were computed using *unrounded* cumulative ratios, verifying both $k$ (meets threshold) and $k - 1$ (strictly below threshold). Dimensionality reduction is reported as $100 times (1 - k \/ p)$.

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  [
    #text(size: 7.4pt, weight: "bold", fill: primary)[Table 2.3a — Wine Component Sweep (p = #wine.pca.n_features)]
    #styled_table(
      columns: (0.48fr, 0.85fr, 0.78fr, 0.88fr, 1.05fr),
      align: (center, right, right, right, left),
      ("k", "Retained %", "Lost %", "Reduct. %", "Role"),
      wine.pca.k_table.map(r => (
        str(r.k),
        fmt(r.at("Retained (%)"), d: 2),
        fmt(r.at("Lost (%)"), d: 2),
        fmt(r.at("Dim. Reduction (%)"), d: 1),
        r.at("Ghi chú"),
      )),
      font_size: 6.7pt,
      pad_y: 2.3pt,
    )
  ],
  [
    #text(size: 7.4pt, weight: "bold", fill: primary)[Table 2.3b — Breast Cancer Component Sweep (p = #bc.pca.n_features)]
    #styled_table(
      columns: (0.48fr, 0.85fr, 0.78fr, 0.88fr, 1.05fr),
      align: (center, right, right, right, left),
      ("k", "Retained %", "Lost %", "Reduct. %", "Role"),
      bc.pca.k_table.map(r => (
        str(r.k),
        fmt(r.at("Retained (%)"), d: 2),
        fmt(r.at("Lost (%)"), d: 2),
        fmt(r.at("Dim. Reduction (%)"), d: 1),
        r.at("Ghi chú"),
      )),
      font_size: 6.7pt,
      pad_y: 2.3pt,
    )
  ],
)

*Recommended #code("k") per dataset:*
- *Wine (#code("p = 13")):* Reaching 90% requires *#code("k = " + str(wine.pca.k_90))* (#pct(wine.pca.k_90_retained_pct); #code("k−1") gives #pct(wine.pca.k_90_prev_pct)). Reaching 95% requires *#code("k = " + str(wine.pca.k_95))* (#pct(wine.pca.k_95_retained_pct); #code("k−1") gives #pct(wine.pca.k_95_prev_pct)), trimming #pct(wine.pca.k_95_reduction_pct, d: 1) of dimensions while losing under 5% variance.
- *Breast Cancer (#code("p = 30")):* Reaching 90% requires only *#code("k = " + str(bc.pca.k_90))* (#pct(bc.pca.k_90_retained_pct); #code("k−1") gives #pct(bc.pca.k_90_prev_pct)), and reaching 95% requires only *#code("k = " + str(bc.pca.k_95))* (#pct(bc.pca.k_95_retained_pct); #code("k−1") gives #pct(bc.pca.k_95_prev_pct))—a substantial *#pct(bc.pca.k_95_reduction_pct, d: 1)* reduction driven by heavy multicollinearity.

== 2.4 Two-Dimensional Visualization (PC1 vs. PC2)

Projecting observations onto the first two principal components reveals global cluster geometry using colorblind-friendly colors and distinct markers mapped to true class names. *Explained variance is not classification accuracy:* it quantifies how much input spread remains in 2D, not predictive error rate.

#figure(
  image("figures/wine_pca_2d.png", width: 79%),
  caption: [Wine — 2D PCA projection (#code("PC1") + #code("PC2") = #pct(wine.pca.first_two_pct) total explained variance). Points are colored by cultivar after unsupervised PCA fitting.],
)

*Wine 2D observations:* Although PCA never saw class labels, the three cultivars form three *clearly distinct clusters*. #code("class_0") lies predominantly on positive PC1 (mean = #sfmt(wine.pca.centroids_2d.class_0.pc1_mean, d: 2), PC2 = #sfmt(wine.pca.centroids_2d.class_0.pc2_mean, d: 2)), #code("class_2") occupies negative PC1 (mean = #sfmt(wine.pca.centroids_2d.class_2.pc1_mean, d: 2), PC2 = #sfmt(wine.pca.centroids_2d.class_2.pc2_mean, d: 2)), and #code("class_1") sits centered below (mean PC1 = #sfmt(wine.pca.centroids_2d.class_1.pc1_mean, d: 2), PC2 = #sfmt(wine.pca.centroids_2d.class_1.pc2_mean, d: 2)), with only a few boundary points touching adjacent clusters. Still, #pct(100 - wine.pca.first_two_pct) of total variance resides in PC3–PC13.

// ============================================================================
// PAGE 7 — 2.4 BC 2D + 2.5 COMPARISON + REFERENCES
// ============================================================================
#pagebreak()

#figure(
  image("figures/breast_cancer_pca_2d.png", width: 78%),
  caption: [Breast Cancer Wisconsin Diagnostic — 2D PCA projection (#code("PC1") + #code("PC2") = #pct(bc.pca.first_two_pct) total explained variance).],
)

*Breast Cancer 2D observations:* The two diagnostic groups show a strong directional trend along PC1: #code("malignant") samples skew positive with broad dispersion (mean PC1 = #sfmt(bc.pca.centroids_2d.malignant.pc1_mean, d: 2), std = #fmt(bc.pca.centroids_2d.malignant.pc1_std, d: 2)), while #code("benign") samples cluster tightly on negative PC1 (mean PC1 = #sfmt(bc.pca.centroids_2d.benign.pc1_mean, d: 2), std = #fmt(bc.pca.centroids_2d.benign.pc1_std, d: 2)). A visible *overlap zone appears near PC1 ≈ 0*—reminding us that #pct(100 - bc.pca.first_two_pct) of variance is discarded in 2D and boundary cases benefit from retaining higher dimensions (such as #code("k = " + str(bc.pca.k_95))).

== 2.5 Comparison: Original Data vs. PCA Representations

Table 2.5 contrasts the original feature space, the 2D projection, and the ≥95%-variance representation across dimensionality, variance loss, interpretability, and visual utility.

#styled_table(
  columns: (1.25fr, 1.35fr, 0.55fr, 0.85fr, 0.78fr, 0.78fr, 1.45fr, 1.4fr),
  align: (left, left, center, right, right, right, left, left),
  ("Dataset", "Representation", "Dims", "Retained", "Lost", "Reduct.", "Axis Interpretability", "Visualization"),
  (
    ("Wine", "Original", str(wine.pca.n_features), "100.00%", "0.00%", "0.0%", "High (physical units)", "Impractical directly"),
    ("Wine", [PCA 2D (#code("k=2"))], "2", pct(wine.pca.first_two_pct), pct(100 - wine.pca.first_two_pct), pct(100 * (1 - 2 / wine.pca.n_features), d: 1), "Moderate (linear mix)", "Excellent (3 clusters)"),
    ("Wine", [PCA ≥95% (#code("k=" + str(wine.pca.k_95)))], str(wine.pca.k_95), pct(wine.pca.k_95_retained_pct), pct(100 - wine.pca.k_95_retained_pct), pct(wine.pca.k_95_reduction_pct, d: 1), "Low (10 mixed axes)", "Not directly plottable"),
    ("Breast Cancer", "Original", str(bc.pca.n_features), "100.00%", "0.00%", "0.0%", "High (morphology)", "Impractical directly"),
    ("Breast Cancer", [PCA 2D (#code("k=2"))], "2", pct(bc.pca.first_two_pct), pct(100 - bc.pca.first_two_pct), pct(100 * (1 - 2 / bc.pca.n_features), d: 1), "Moderate (linear mix)", "Good (trend + overlap)"),
    ("Breast Cancer", [PCA ≥95% (#code("k=" + str(bc.pca.k_95)))], str(bc.pca.k_95), pct(bc.pca.k_95_retained_pct), pct(100 - bc.pca.k_95_retained_pct), pct(bc.pca.k_95_reduction_pct, d: 1), "Low (10 mixed axes)", "Not directly plottable"),
  ),
  font_size: 6.9pt,
  pad_y: 2.5pt,
)

#callout(
  "Key Advantages, Limitations, and Final Selection",
  [
    *Advantages of PCA:* Removes linear redundancy, decorrelates features into orthogonal axes, enables clear 2D visual inspection, and shrinks Breast Cancer by *#pct(bc.pca.k_95_reduction_pct, d: 1)* (30 → #bc.pca.k_95) while preserving >95% variance. \
    *Limitations of PCA:* Principal components are dense linear combinations of all scaled features, reducing domain interpretability compared to raw measurements; PCA is strictly linear and sensitive to scaling and extreme outliers; 2D projections discard *#pct(100 - wine.pca.first_two_pct)* (Wine) and *#pct(100 - bc.pca.first_two_pct)* (Breast Cancer) of total variance. \
    *Final Recommendations:*
    - *For visualization:* Choose *#code("k = 2")* for both datasets (#code("PC1 + PC2") = #pct(wine.pca.first_two_pct) for Wine; #pct(bc.pca.first_two_pct) for Breast Cancer).
    - *For variance preservation:* Choose *#code("k = " + str(wine.pca.k_95))* for Wine (#pct(wine.pca.k_95_retained_pct) retained) and *#code("k = " + str(bc.pca.k_95))* for Breast Cancer (#pct(bc.pca.k_95_retained_pct) retained).
  ],
)

= References

#set text(size: 7.9pt)
+ scikit-learn developers. #code("sklearn.datasets.load_wine"). #link(wine.source_url)[#wine.source_url] (UCI Wine Dataset #109: #link(wine.uci_url)[#wine.uci_url]).
+ scikit-learn developers. #code("sklearn.datasets.load_breast_cancer"). #link(bc.source_url)[#bc.source_url] (UCI Breast Cancer Wisconsin Diagnostic #17: #link(bc.uci_url)[#bc.uci_url]).
+ scikit-learn developers. #code("StandardScaler") & #code("PCA") (#code("svd_solver=\"full\"")). #link("https://scikit-learn.org/stable/modules/generated/sklearn.decomposition.PCA.html")[scikit-learn PCA Documentation].
+ Companion repository artifacts: #code("TD1-PCA/TD1_PCA.ipynb") (Vietnamese walkthrough & code), #code("TD1-PCA/html/wine.html") & #code("TD1-PCA/html/breast_cancer.html") (standalone statistical profiles), and #code("TD1-PCA/report/results.json") (exported metrics powering this PDF).
