// TD1 — Principal Component Analysis (PCA) Academic Report (USTH Edition)
// All numerical metrics are loaded dynamically from results.json (exported by TD1_PCA.ipynb).

#let data = json("results.json")
#let wine = data.datasets.wine
#let bc = data.datasets.breast_cancer
#let env = data.environment

#let w_qb = wine.quality_before
#let w_qa = wine.quality_after
#let b_qb = bc.quality_before
#let b_qa = bc.quality_after

#let s1_name = sys.inputs.at("student_1_name", default: "[YOUR FULL NAME]")
#let s1_id = sys.inputs.at("student_1_id", default: "[YOUR STUDENT ID]")
#let s2_name = sys.inputs.at("student_2_name", default: "")
#let s2_id = sys.inputs.at("student_2_id", default: "")
#let is_draft = sys.inputs.at("is_draft", default: "true") == "true"
#let has_partner = s2_name.trim() != ""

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

// --- USTH Academic Palette ---
#let usth_navy = rgb("#1D357A")
#let usth_red = rgb("#D62828")
#let accent = rgb("#2B59A2")
#let muted = rgb("#4A5568")
#let lightbg = rgb("#F4F6FB")
#let border = rgb("#CBD5E1")
#let warnbg = rgb("#FFF8E6")
#let warnborder = rgb("#D69E2E")

#set document(
  title: "TD1 - Principal Component Analysis (PCA)",
  author: if has_partner { s1_name + ", " + s2_name } else { s1_name },
)

#set page(
  paper: "a4",
  margin: (top: 2.1cm, bottom: 1.95cm, left: 1.6cm, right: 1.6cm),
  header-ascent: 28%,
  footer-descent: 28%,
  header: context {
    if counter(page).get().first() > 1 {
      block(
        width: 100%,
        inset: (bottom: 4.5pt),
        stroke: (bottom: 0.6pt + border),
      )[
        #text(size: 7.9pt, fill: usth_navy, weight: "bold")[USTH · Machine Learning — TD1]
        #h(1fr)
        #text(size: 7.9pt, fill: muted)[Principal Component Analysis (PCA)]
      ]
    }
  },
  footer: context {
    if counter(page).get().first() > 1 {
      let p = counter(page).get().first()
      let t = counter(page).final().first()
      block(
        width: 100%,
        inset: (top: 4.5pt),
        stroke: (top: 0.6pt + border),
      )[
        #text(size: 7.9pt, fill: muted)[
          #if is_draft {
            [Public Draft — Fill Student Information Locally Before Submission]
          } else {
            [University of Science and Technology of Hanoi (USTH)]
          }
        ]
        #h(1fr)
        #text(size: 7.9pt, fill: muted)[Page #p of #t]
      ]
    }
  },
)

#set text(
  font: ("Segoe UI", "DejaVu Sans", "Arial"),
  size: 9.0pt,
  fill: rgb("#1A202C"),
  lang: "en",
)

#set par(
  justify: true,
  leading: 0.56em,
  spacing: 0.68em,
)

#show heading.where(level: 1): it => {
  v(6pt)
  block(
    width: 100%,
    inset: (bottom: 4pt),
    stroke: (bottom: 1.4pt + usth_navy),
    text(size: 13pt, weight: "bold", fill: usth_navy, it.body),
  )
  v(4pt)
}

#show heading.where(level: 2): it => {
  v(8pt)
  block(sticky: true, text(size: 10.2pt, weight: "bold", fill: accent, it.body))
  v(2.5pt)
}

#let callout(title, body, bg: lightbg, stroke_col: usth_navy) = {
  block(
    width: 100%,
    fill: bg,
    stroke: (left: 3pt + stroke_col, top: 0.45pt + border, right: 0.45pt + border, bottom: 0.45pt + border),
    inset: (x: 10pt, y: 7pt),
    radius: (right: 3.5pt),
    breakable: false,
  )[
    #text(weight: "bold", size: 8.8pt, fill: usth_navy)[#title] \
    #v(1.5pt)
    #text(size: 8.5pt)[#body]
  ]
}

#let styled_table(columns: auto, align: left, headers, rows, font_size: 7.9pt, pad_y: 3.6pt) = {
  set text(size: font_size)
  table(
    columns: columns,
    align: align,
    stroke: (x, y) => if y == 0 {
      (bottom: 1.1pt + usth_navy, top: 0.8pt + usth_navy)
    } else if y == rows.len() {
      (bottom: 0.9pt + usth_navy)
    } else {
      (bottom: 0.35pt + border)
    },
    fill: (x, y) => if y == 0 { usth_navy } else if calc.even(y) { lightbg } else { white },
    inset: (x: 5pt, y: pad_y),
    ..headers.map(h => text(fill: white, weight: "bold")[#h]),
    ..rows.flatten(),
  )
}

// ============================================================================
// PAGE 1 — DEDICATED USTH COVER PAGE
// ============================================================================
#page(margin: (top: 0cm, bottom: 0cm, left: 0cm, right: 0cm), header: none, footer: none)[
  // Top USTH Dual Accent Bar
  #grid(
    columns: (3.2fr, 1fr),
    rect(width: 100%, height: 10pt, fill: usth_navy),
    rect(width: 100%, height: 10pt, fill: usth_red),
  )

  #pad(x: 2.1cm, top: 1.55cm, bottom: 1.25cm)[
    #align(center)[
      // Official USTH Logo
      #image("assets/usth_logo.png", width: 5.5cm)
      #v(0.55cm)
      #text(size: 11.2pt, weight: "bold", fill: usth_navy, tracking: 0.06em)[
        UNIVERSITY OF SCIENCE AND TECHNOLOGY OF HANOI
      ]
      #v(2pt)
      #text(size: 9.2pt, fill: muted, style: "italic")[
        Vietnam – France University
      ]

      #v(0.55cm)
      #grid(
        columns: (4cm, 0.25cm, 1.4cm),
        gutter: 0pt,
        align: horizon,
        rect(width: 100%, height: 1.5pt, fill: usth_navy),
        [],
        rect(width: 100%, height: 1.5pt, fill: usth_red),
      )

      #v(1.1cm)
      // Course & Lab Pill
      #box(
        fill: usth_navy,
        inset: (x: 16pt, y: 6pt),
        radius: 999pt,
      )[
        #text(size: 8.8pt, weight: "bold", fill: white, tracking: 0.09em)[
          MACHINE LEARNING  ·  LABORATORY REPORT TD1
        ]
      ]

      #v(0.75cm)
      #text(size: 25pt, weight: "bold", fill: usth_navy)[
        Principal Component\ Analysis (PCA)
      ]

      #v(0.42cm)
      #block(width: 86%)[
        #set par(justify: false, leading: 0.62em)
        #text(size: 10.6pt, fill: muted)[
          Exploratory Data Study, Feature Correlation Analysis, and Dimensionality Reduction on the *Wine* and *Breast Cancer Wisconsin Diagnostic* Datasets
        ]
      ]
    ]

    #v(1.1cm)
    // Dynamic KPI Snapshot Strip
    #grid(
      columns: (1fr, 1fr, 1fr, 1fr),
      gutter: 8pt,
      ..((
        ("WINE DATASET", str(w_qa.n_rows) + " × " + str(w_qa.n_cols), str(wine.target.classes.len()) + " classes · " + str(w_qa.missing_cells) + " missing"),
        ("WINE 2D / ≥95%", pct(wine.pca.first_two_pct) + " / k=" + str(wine.pca.k_95), "Peak |r| = " + fmt(wine.correlation.strongest.abs_r, d: 3)),
        ("BREAST CANCER", str(b_qa.n_rows) + " × " + str(b_qa.n_cols), str(bc.target.classes.len()) + " classes · " + str(b_qa.missing_cells) + " missing"),
        ("BC 2D / ≥95%", pct(bc.pca.first_two_pct) + " / k=" + str(bc.pca.k_95), "Peak |r| = " + fmt(bc.correlation.strongest.abs_r, d: 3)),
      )).map(((lbl, val, sub)) => block(
        width: 100%,
        fill: lightbg,
        stroke: (top: 2.4pt + accent, left: 0.45pt + border, right: 0.45pt + border, bottom: 0.45pt + border),
        inset: (x: 7pt, y: 7pt),
        radius: (bottom: 3pt),
      )[
        #align(center)[
          #text(size: 6.7pt, fill: muted, weight: "bold", tracking: 0.04em)[#lbl] \
          #v(2pt)
          #text(size: 11.2pt, fill: usth_navy, weight: "bold")[#val] \
          #v(1pt)
          #text(size: 6.9pt, fill: muted)[#sub]
        ]
      ])
    )

    #v(1.0cm)
    // Student Information Card (clean 1-row solo OR 2-row pair — zero leftover partner text!)
    #block(
      width: 100%,
      stroke: 0.7pt + usth_navy,
      radius: 4pt,
      clip: true,
    )[
      #block(
        width: 100%,
        fill: usth_navy,
        inset: (x: 12pt, y: 6.5pt),
      )[
        #text(size: 8.6pt, weight: "bold", fill: white, tracking: 0.06em)[
          #if has_partner { [SUBMITTED BY (PAIR WORK)] } else { [SUBMITTED BY] }
        ]
      ]
      #table(
        columns: (0.9fr, 2.2fr, 1.3fr),
        align: (left, left, center),
        stroke: (x, y) => if y == 0 { (bottom: 0.6pt + border) } else { (bottom: 0.35pt + border) },
        fill: (x, y) => if y == 0 { lightbg } else { white },
        inset: (x: 12pt, y: 7.5pt),
        text(size: 8.2pt, weight: "bold", fill: usth_navy)[Member],
        text(size: 8.2pt, weight: "bold", fill: usth_navy)[Full Name],
        text(size: 8.2pt, weight: "bold", fill: usth_navy)[Student ID],
        text(size: 9.2pt, fill: muted)[#if has_partner { [Student 1] } else { [Student] }],
        text(size: 9.6pt, weight: "bold", fill: rgb("#0F172A"))[#s1_name],
        text(size: 9.5pt, weight: "bold", fill: usth_navy)[#s1_id],
        ..(if has_partner {
          (
            text(size: 9.2pt, fill: muted)[Student 2],
            text(size: 9.6pt, weight: "bold", fill: rgb("#0F172A"))[#s2_name],
            text(size: 9.5pt, weight: "bold", fill: usth_navy)[#s2_id],
          )
        } else { () }),
      )
    ]

    #v(0.55cm)
    // Reproducibility Card
    #block(
      width: 100%,
      fill: lightbg,
      stroke: 0.5pt + border,
      inset: (x: 12pt, y: 8pt),
      radius: 4pt,
    )[
      #grid(
        columns: (1fr, 1fr),
        gutter: 14pt,
        [
          #text(size: 7.6pt, weight: "bold", fill: usth_navy)[REPRODUCIBILITY & SOFTWARE] \
          #v(2pt)
          #text(size: 8.2pt, fill: rgb("#2D3748"))[
            Python #env.python · scikit-learn #env.scikit_learn \
            NumPy #env.numpy · Pandas #env.pandas
          ]
        ],
        [
          #text(size: 7.6pt, weight: "bold", fill: usth_navy)[COMPANION ARTIFACTS] \
          #v(2pt)
          #text(size: 8.2pt, fill: rgb("#2D3748"))[
            #code("TD1_PCA.ipynb") · #code("html/*.html") \
            #code("report/results.json") *(auto-exported metrics)*
          ]
        ],
      )
    ]

    #if is_draft [
      #v(0.55cm)
      #callout(
        "Draft Notice — Public Repository Copy",
        [
          Student names and IDs use explicit placeholders on GitHub to avoid publishing personal data. Generate a private submission PDF locally (gitignored) with: \
          #v(1.5pt)
          #text(size: 7.4pt)[
            *Solo:* #code("python report/build_report.py --name \"Full Name\" --student-id \"ID\" --output report/TD1_PCA_Report_Submission.pdf") \
            *Pair:* add #code("--partner-name \"Partner Name\" --partner-id \"Partner ID\"")
          ]
        ],
        bg: warnbg,
        stroke_col: warnborder,
      )
    ]

    #v(1fr)
    #align(center)[
      #text(size: 8.6pt, fill: muted, weight: "bold")[Hanoi, Vietnam] \
      #v(2pt)
      #text(size: 7.8pt, fill: muted)[Academic Year 2026–2027 · Generated directly from notebook outputs]
    ]
  ]

  // Bottom USTH Dual Accent Bar
  #place(
    bottom,
    grid(
      columns: (1fr, 3.2fr),
      rect(width: 100%, height: 9pt, fill: usth_red),
      rect(width: 100%, height: 9pt, fill: usth_navy),
    ),
  )
]

// ============================================================================
// PART 1: STUDY THE DATASET
// ============================================================================
= Part 1 — Study the Dataset

== 1.1 Dataset Descriptions

Two publicly available benchmark datasets distributed through #code("scikit-learn") (originally curated on the UCI Machine Learning Repository) were selected. Both strictly exceed the minimum requirement of more than six features, and each is analyzed independently using #code("as_frame=True"), keeping feature matrices #code("X") separate from target labels #code("y").

#styled_table(
  columns: (1.5fr, 0.8fr, 0.8fr, 1.55fr, 2.8fr),
  align: (left, center, center, left, left),
  ("Dataset", "Samples", "Features", "Classes", "What One Row Represents & Source"),
  (
    (
      [*Wine*],
      str(w_qb.n_rows),
      str(w_qb.n_cols),
      [3 (#code("class_0"), #code("class_1"), #code("class_2"))],
      [Chemical analysis of a single Italian wine sample from one of three grape cultivars. Sources: #code("load_wine") / UCI #109.],
    ),
    (
      [*Breast Cancer Wisconsin Diagnostic*],
      str(b_qb.n_rows),
      str(b_qb.n_cols),
      [2 (#code("malignant"), #code("benign"))],
      [Cell-nucleus morphology computed from a digitized fine-needle aspirate (FNA) image of a breast mass. Sources: #code("load_breast_cancer") / UCI #17.],
    ),
  ),
  font_size: 8.0pt,
  pad_y: 4pt,
)

Because Wine has #w_qb.n_cols measurements and Breast Cancer has #b_qb.n_cols measurements per observation, direct inspection of raw tables cannot easily reveal multivariate redundancy or class geometry. First-5 sample rows for both datasets appear in #code("TD1_PCA.ipynb") Section 1.1 and in the standalone HTML profiling reports (#code("html/wine.html") and #code("html/breast_cancer.html")).

== 1.2 Feature Types and Classification

Every input feature in both datasets is *quantitative* and *numerical*. Although #code("magnesium") and #code("proline") in Wine are recorded at integer precision, they represent physically *continuous* chemical concentrations (mg/L) rather than discrete counts. Crucially, the target columns (#code("0/1/2") in Wine; #code("0/1") in Breast Cancer) are *qualitative, categorical, nominal* labels despite integer encoding—no arithmetic ordering or distance holds between class codes.

#text(size: 8.4pt, weight: "bold", fill: usth_navy)[Table 1.2a — Wine: Complete Column Classification (13 Features + Target)]
#v(2pt)
#styled_table(
  columns: (2.25fr, 1.35fr, 1.35fr, 2.45fr),
  align: (left, center, center, left),
  ("Column Name", "Quant. / Qual.", "Num. / Cat.", "Scale / Note"),
  (
    (code("alcohol"), "Quantitative", "Numerical", "Continuous (% vol.)"),
    (code("malic_acid"), "Quantitative", "Numerical", "Continuous (g/L)"),
    (code("ash"), "Quantitative", "Numerical", "Continuous (g/L)"),
    (code("alcalinity_of_ash"), "Quantitative", "Numerical", "Continuous"),
    (code("magnesium"), "Quantitative", "Numerical", "Continuous (integer-rounded mg/L)"),
    (code("total_phenols"), "Quantitative", "Numerical", "Continuous"),
    (code("flavanoids"), "Quantitative", "Numerical", "Continuous"),
    (code("nonflavanoid_phenols"), "Quantitative", "Numerical", "Continuous"),
    (code("proanthocyanins"), "Quantitative", "Numerical", "Continuous"),
    (code("color_intensity"), "Quantitative", "Numerical", "Continuous"),
    (code("hue"), "Quantitative", "Numerical", "Continuous (absorbance ratio)"),
    (code("od280/od315_of_diluted_wines"), "Quantitative", "Numerical", "Continuous ratio"),
    (code("proline"), "Quantitative", "Numerical", "Continuous (integer-rounded mg/L)"),
    ([#code("target") (excluded from X)], "Qualitative", "Categorical", "Discrete nominal (3 grape cultivars)"),
  ),
  font_size: 7.7pt,
  pad_y: 3.1pt,
)

#v(5pt)
#text(size: 8.4pt, weight: "bold", fill: usth_navy)[Table 1.2b — Breast Cancer: Complete Column Classification (30 Features = 10 × 3 + Target)]
#v(2pt)
#styled_table(
  columns: (1.25fr, 3.65fr, 1.75fr),
  align: (left, left, center),
  ("Base Measure (×3)", "Exact Column Names (mean / error / worst)", "Type"),
  (
    ("radius", [#code("mean radius"), #code("radius error"), #code("worst radius")], "Quant. / Num. / Cont."),
    ("texture", [#code("mean texture"), #code("texture error"), #code("worst texture")], "Quant. / Num. / Cont."),
    ("perimeter", [#code("mean perimeter"), #code("perimeter error"), #code("worst perimeter")], "Quant. / Num. / Cont."),
    ("area", [#code("mean area"), #code("area error"), #code("worst area")], "Quant. / Num. / Cont."),
    ("smoothness", [#code("mean smoothness"), #code("smoothness error"), #code("worst smoothness")], "Quant. / Num. / Cont."),
    ("compactness", [#code("mean compactness"), #code("compactness error"), #code("worst compactness")], "Quant. / Num. / Cont."),
    ("concavity", [#code("mean concavity"), #code("concavity error"), #code("worst concavity")], "Quant. / Num. / Cont."),
    ("concave points", [#code("mean concave points"), #code("concave points error"), #code("worst concave points")], "Quant. / Num. / Cont."),
    ("symmetry", [#code("mean symmetry"), #code("symmetry error"), #code("worst symmetry")], "Quant. / Num. / Cont."),
    ("fractal dim.", [#code("mean fractal dimension"), #code("fractal dimension error"), #code("worst fractal dimension")], "Quant. / Num. / Cont."),
    (code("target"), [Excluded from X: #code("0 = malignant"), #code("1 = benign")], "Qual. / Cat. Nominal"),
  ),
  font_size: 7.5pt,
  pad_y: 3.1pt,
)

*Concrete examples:* In Wine, #code("proline") is stored as #code("float64") with integer-valued measurements across samples—conceptually continuous mass concentration rounded to the nearest mg/L. In Breast Cancer, #code("mean area") takes hundreds of distinct decimal values and is directly continuous. Numeric target codes (#code("0/1/2") and #code("0/1")) are nominal labels and must never enter PCA or mean/variance formulas. Full per-column unique counts are tabulated in #code("TD1_PCA.ipynb") Section 1.2.

// ============================================================================
// PAGE 3 — 1.3, 1.4, 1.5
// ============================================================================
#pagebreak()

== 1.3 Data Quality Audit

Systematic checks evaluated missing cells (#code("NaN")), duplicate records (both feature-only #code("X") and full rows via #code("dataset.frame")), infinite values, wrong dtypes, domain-implausible negative values, invalid labels, and univariate Tukey IQR outliers outside $[Q_1 - 1.5 times "IQR", thick Q_3 + 1.5 times "IQR"]$. Zero values in #code("concavity") and #code("concave points") columns of Breast Cancer (#b_qb.zero_cells zero cells total) are geometrically valid because perfectly convex nuclei have no concave segments.

#styled_table(
  columns: (1.45fr, 0.7fr, 0.65fr, 0.72fr, 0.55fr, 0.55fr, 0.62fr, 1.55fr, 1.45fr),
  align: (left, center, center, center, center, center, center, center, center),
  ("Dataset", "Missing", "Dup. X", "Dup. Full", "Inf.", "Neg.", "Bad y", "IQR Flagged Cells", "Rows ≥1 Outlier"),
  (
    (
      [*Wine*],
      str(w_qb.missing_cells),
      str(w_qb.dup_features),
      str(w_qb.dup_full_rows),
      str(w_qb.inf_cells),
      str(w_qb.negative_cells),
      str(w_qb.invalid_labels),
      str(w_qb.outlier_cells) + " / " + fmt_int(w_qb.total_cells) + " (" + pct(w_qb.outlier_cells_pct) + ")",
      str(w_qb.outlier_rows) + " / " + str(w_qb.n_rows) + " (" + pct(w_qb.outlier_rows_pct, d: 1) + ")",
    ),
    (
      [*Breast Cancer*],
      str(b_qb.missing_cells),
      str(b_qb.dup_features),
      str(b_qb.dup_full_rows),
      str(b_qb.inf_cells),
      str(b_qb.negative_cells),
      str(b_qb.invalid_labels),
      str(b_qb.outlier_cells) + " / " + fmt_int(b_qb.total_cells) + " (" + pct(b_qb.outlier_cells_pct) + ")",
      str(b_qb.outlier_rows) + " / " + str(b_qb.n_rows) + " (" + pct(b_qb.outlier_rows_pct, d: 1) + ")",
    ),
  ),
  font_size: 7.7pt,
  pad_y: 3.6pt,
)

*Top IQR-flagged features:*
- *Wine:* #w_qb.top_outlier_cols.slice(0, 3).map(it => [#code(it.feature) (#it.count cells, #pct(it.pct, d: 1))]).join(", ").
- *Breast Cancer:* #b_qb.top_outlier_cols.slice(0, 3).map(it => [#code(it.feature) (#it.count cells, #pct(it.pct, d: 1))]).join(", ").

*Impact on analysis:* Missing or infinite values break SVD/PCA directly; duplicates bias sample weights and covariance estimates. Extreme outliers pull *means*, inflate *variances and covariances*, distort *Pearson correlations*, and can rotate high-variance principal components toward isolated extreme observations—so outliers must be audited thoughtfully rather than ignored or blindly deleted.

== 1.4 Data Cleaning Decisions (Before vs. After)

No structural corruption was detected in either dataset, and no synthetic errors were added. Blindly discarding every row with at least one IQR-flagged cell would eliminate *#w_qb.outlier_rows / #w_qb.n_rows rows (#pct(w_qb.outlier_rows_pct, d: 1))* in Wine and *#b_qb.outlier_rows / #b_qb.n_rows rows (#pct(b_qb.outlier_rows_pct, d: 1))* in Breast Cancer—losing legitimate extreme chemical or biological observations (e.g., large malignant tumors). All verified records are therefore retained with aligned indices (#code("X_clean.index.equals(y_clean.index)")). Every value in Table 1.4 below is read dynamically from `quality_before` and `quality_after` in #code("results.json").

#styled_table(
  columns: (1.45fr, 0.85fr, 0.95fr, 0.72fr, 0.82fr, 0.78fr, 0.68fr, 1.5fr),
  align: (left, center, center, center, center, center, center, left),
  ("Dataset", "Stage", "Rows × Cols", "Missing", "Dup. Full", "Inf / Neg", "Bad y", "IQR Outliers"),
  (
    ("Wine", "Before", str(w_qb.n_rows) + " × " + str(w_qb.n_cols), str(w_qb.missing_cells), str(w_qb.dup_full_rows), str(w_qb.inf_cells) + " / " + str(w_qb.negative_cells), str(w_qb.invalid_labels), str(w_qb.outlier_rows) + " rows flagged"),
    ("Wine", "After", str(w_qa.n_rows) + " × " + str(w_qa.n_cols), str(w_qa.missing_cells), str(w_qa.dup_full_rows), str(w_qa.inf_cells) + " / " + str(w_qa.negative_cells), str(w_qa.invalid_labels), str(w_qa.outlier_rows) + " rows retained"),
    ("Breast Cancer", "Before", str(b_qb.n_rows) + " × " + str(b_qb.n_cols), str(b_qb.missing_cells), str(b_qb.dup_full_rows), str(b_qb.inf_cells) + " / " + str(b_qb.negative_cells), str(b_qb.invalid_labels), str(b_qb.outlier_rows) + " rows flagged"),
    ("Breast Cancer", "After", str(b_qa.n_rows) + " × " + str(b_qa.n_cols), str(b_qa.missing_cells), str(b_qa.dup_full_rows), str(b_qa.inf_cells) + " / " + str(b_qa.negative_cells), str(b_qa.invalid_labels), str(b_qa.outlier_rows) + " rows retained"),
  ),
  font_size: 7.7pt,
  pad_y: 3.6pt,
)

== 1.5 Data Integration Assessment

*Merging the two datasets:* Wine and Breast Cancer observe completely unrelated entities (chemical wine samples vs. clinical breast biopsies) with no shared entity key. Merging them into one table would be semantically invalid.

*External integration:* Neither dataset requires external tables to fulfill TD1. If extended in real-world practice:
- *Wine* could join vineyard, harvest year, or fermentation logs via #code("sample_id") / #code("batch_id"), checking unit consistency and key uniqueness.
- *Breast Cancer* could join anonymized clinical variables (age, histology) via #code("patient_id"), facing privacy governance (HIPAA/GDPR), repeated biopsies per patient, and cross-hospital measurement drift.
- Post-join validation should always check row counts before and after merging, unmatched key rates, duplicate keys, and newly introduced #code("NaN") values.

== 1.6 Data Transformation and Feature Scaling

PCA relies on *mean-centering* to identify orthogonal axes maximizing variance. Note, however, that *z-score standardization is not universally mandatory for every PCA application*: when all features share the same physical unit and variance differences represent genuine signal magnitude, covariance-based PCA without unit-variance rescaling can be preferable. By contrast, when features carry incompatible units spanning orders of magnitude, raw large-unit variables dominate unscaled principal components. Table 1.6 contrasts the smallest- and largest-variance feature in each dataset.

#styled_table(
  columns: (1.3fr, 1.85fr, 0.95fr, 1.05fr, 1.05fr, 1.35fr),
  align: (left, left, right, right, right, right),
  ("Dataset", "Feature (Extreme Scale)", "Std (ddof=1)", "Var (ddof=1)", "Std Ratio", "Var Ratio"),
  (
    ("Wine", [#code(wine.scale_example.min_col) (min)], fmt(wine.scale_example.min_std, d: 4), fmt(wine.scale_example.min_var, d: 6), "—", "—"),
    ("Wine", [#code(wine.scale_example.max_col) (max)], fmt(wine.scale_example.max_std, d: 2), fmt_large(wine.scale_example.max_var), fmt(wine.scale_example.std_ratio, d: 1) + "×", fmt_int(wine.scale_example.var_ratio) + "×"),
    ("Breast Cancer", [#code(bc.scale_example.min_col) (min)], fmt(bc.scale_example.min_std, d: 5), fmt(bc.scale_example.min_var, d: 7), "—", "—"),
    ("Breast Cancer", [#code(bc.scale_example.max_col) (max)], fmt(bc.scale_example.max_std, d: 2), fmt_large(bc.scale_example.max_var), fmt(bc.scale_example.std_ratio, d: 1) + "×", fmt_int(bc.scale_example.var_ratio) + "×"),
  ),
  font_size: 7.7pt,
  pad_y: 3.5pt,
)

Because raw variances span *#fmt_int(wine.scale_example.var_ratio)×* (Wine) and *#fmt_int(bc.scale_example.var_ratio)×* (Breast Cancer) across heterogeneous units, *z-score standardization* ($z_(i j) = (x_(i j) - mu_j) / sigma_j$ via #code("StandardScaler")) is *appropriate and necessary for these two datasets* so that every feature contributes on an equal variance scale. *Categorical encoding is unnecessary* for #code("X") because all input columns are numeric and #code("target") is excluded from scaling and PCA. Unscaled #code("X_clean") is retained for original-unit descriptive statistics.

#pagebreak()

== 1.7 Target Variable (Label) Analysis

Both datasets provide ground-truth labels supporting supervised classification, though TD1 does *not* train classifiers or compute accuracy. Labels remain strictly outside #code("StandardScaler") and #code("PCA") and are used only to color the 2D scatter plots in Section 2.4.

#styled_table(
  columns: (1.4fr, 1.45fr, 1.4fr, 0.72fr, 0.85fr, 1.45fr),
  align: (left, left, left, center, center, center),
  ("Dataset", "ML Task Type", "Class (Code)", "Count", "Share (%)", "Mode / Imbalance"),
  (
    ("Wine", "Multiclass (3 classes)", [#code("class_0") (0)], str(wine.target.classes.at(0).count), pct(wine.target.classes.at(0).pct, d: 1), [Mode: #code(wine.target.mode_name)]),
    ("Wine", "Multiclass (3 classes)", [#code("class_1") (1)], str(wine.target.classes.at(1).count), pct(wine.target.classes.at(1).pct, d: 1), [Ratio: #fmt(wine.target.imbalance_ratio, d: 2):1]),
    ("Wine", "Multiclass (3 classes)", [#code("class_2") (2)], str(wine.target.classes.at(2).count), pct(wine.target.classes.at(2).pct, d: 1), "—"),
    ("Breast Cancer", "Binary (2 classes)", [#code("malignant") (0)], str(bc.target.classes.at(0).count), pct(bc.target.classes.at(0).pct, d: 1), [Mode: #code(bc.target.mode_name)]),
    ("Breast Cancer", "Binary (2 classes)", [#code("benign") (1)], str(bc.target.classes.at(1).count), pct(bc.target.classes.at(1).pct, d: 1), [Ratio: #fmt(bc.target.imbalance_ratio, d: 2):1]),
  ),
  font_size: 7.8pt,
  pad_y: 3.5pt,
)

== 1.8 Descriptive Statistics, Covariance, and Correlation

Using unscaled #code("X_clean") (original units) with sample convention *#code("ddof = 1")*, we computed the mean, sample variance, sample standard deviation, full covariance matrix, and Pearson correlation matrix. Categorical variables are summarized using *frequency counts, proportions, and the mode* (Table 1.7) rather than means or variances; multi-variable categorical analysis extends to contingency tables, chi-square tests, and entropy. Representative features appear below; complete tables for all #w_qa.n_cols Wine and #b_qa.n_cols Breast Cancer columns reside in #code("TD1_PCA.ipynb") Section 1.8 and #code("html/*.html").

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
  columns: (1.25fr, 1.85fr, 0.8fr, 1.05fr, 0.92fr, 0.72fr, 0.82fr),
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
  font_size: 7.7pt,
  pad_y: 3.4pt,
)

Sample covariance scales directly with raw measurement units (dominated by #code("proline") in Wine and #code("worst area") in Breast Cancer), whereas Pearson correlation normalizes every pair onto $[-1, +1]$ for scale-free comparison of linear association.

// ============================================================================
// SECTION 1.9 — WINE HEATMAP
// ============================================================================
#pagebreak()

== 1.9 Correlation Heatmaps and Strongest Feature Pairs

Each Pearson correlation matrix is plotted on a fixed diverging scale from $-1$ to $+1$. Strongest feature pairs were extracted programmatically from the *strict upper triangle* (excluding the trivial diagonal $r = 1$), ranked by $|r|$ while preserving the true sign of $r$.

#figure(
  image("figures/wine_corr_heatmap.png", width: 84%),
  caption: [Wine — Pearson correlation matrix across all #w_qa.n_cols chemical features (annotated with rounded $r$ values; scale fixed to $[-1, 1]$).],
)

#styled_table(
  columns: (0.6fr, 2.2fr, 2.2fr, 1.0fr, 1.0fr),
  align: (center, left, left, right, right),
  ("Rank", "Wine Feature 1", "Wine Feature 2", "Signed r", "|r|"),
  wine.correlation.top_5.enumerate().map(((i, p)) => (
    str(i + 1),
    code(p.feature_1),
    code(p.feature_2),
    sfmt(p.r, d: 4),
    fmt(p.abs_r, d: 4),
  )),
  font_size: 8.0pt,
  pad_y: 3.6pt,
)

*Wine interpretation:* The strongest correlation occurs between *#code(wine.correlation.strongest.feature_1)* and *#code(wine.correlation.strongest.feature_2)* ($r = #sfmt(wine.correlation.strongest.r, d: 4)$). Chemically, flavonoids constitute a major fraction of total phenolic compounds, explaining their tight co-variation across grape cultivars. A second coherent block links #code("flavanoids"), #code("od280/od315_of_diluted_wines"), and #code("proanthocyanins") positively while opposing #code("nonflavanoid_phenols"). *Correlation measures linear association, not causation.*

// ============================================================================
// SECTION 1.9 — BREAST CANCER HEATMAP + 1.10 SUMMARY
// ============================================================================
#pagebreak()

#figure(
  image("figures/breast_cancer_corr_heatmap.png", width: 88%),
  caption: [Breast Cancer Wisconsin Diagnostic — Pearson correlation matrix across all #b_qa.n_cols morphological features (scale fixed to $[-1, 1]$). Dense red blocks reveal strong multicollinearity among size and boundary-complexity descriptors.],
)

#styled_table(
  columns: (0.6fr, 2.2fr, 2.2fr, 1.0fr, 1.0fr),
  align: (center, left, left, right, right),
  ("Rank", "Breast Cancer Feature 1", "Breast Cancer Feature 2", "Signed r", "|r|"),
  bc.correlation.top_5.enumerate().map(((i, p)) => (
    str(i + 1),
    code(p.feature_1),
    code(p.feature_2),
    sfmt(p.r, d: 4),
    fmt(p.abs_r, d: 4),
  )),
  font_size: 7.9pt,
  pad_y: 3.4pt,
)

*Breast Cancer interpretation:* The strongest pair is *#code(bc.correlation.strongest.feature_1)* and *#code(bc.correlation.strongest.feature_2)* ($r = #sfmt(bc.correlation.strongest.r, d: 4)$), reflecting the near-linear geometric relationship between radius and perimeter. Multiple redundant blocks span #code("radius")–#code("perimeter")–#code("area") (across #code("mean")/#code("error")/#code("worst")) and #code("compactness")–#code("concavity")–#code("concave points"). Again, high correlation indicates co-variation rather than causation and confirms strong compressibility under PCA.

== 1.10 Summary of Part 1

#callout(
  "How Data Cleaning, Integration, and Transformation Shape PCA Reliability",
  [
    - *Cleaning verification:* Wine (#w_qa.n_rows × #w_qa.n_cols) recorded #w_qa.missing_cells missing, #w_qa.dup_full_rows full-row duplicates, #w_qa.inf_cells infinite, #w_qa.negative_cells negative, and #w_qa.invalid_labels invalid labels; Breast Cancer (#b_qa.n_rows × #b_qa.n_cols) recorded #b_qa.missing_cells, #b_qa.dup_full_rows, #b_qa.inf_cells, #b_qa.negative_cells, and #b_qa.invalid_labels respectively. Retaining all IQR-flagged rows (#w_qa.outlier_rows in Wine, #b_qa.outlier_rows in Breast Cancer) preserves genuine tail observations rather than artificially shrinking variance.
    - *Integration decision:* Keeping both datasets separate prevents nonsensical cross-domain joins; avoiding ad-hoc external tables eliminates key-mismatch and missingness risks while keeping the analysis reproducible.
    - *Transformation impact:* Although unit-variance standardization is not universally mandatory for every PCA task (e.g., equal-unit features), raw variances here span *#fmt_int(wine.scale_example.var_ratio)×* (Wine) and *#fmt_int(bc.scale_example.var_ratio)×* (Breast Cancer) across incompatible units—making z-score standardization appropriate and necessary for these two datasets.
    - *Multicollinearity preview:* Peak correlations of $r = #sfmt(wine.correlation.strongest.r, d: 4)$ (Wine) and $r = #sfmt(bc.correlation.strongest.r, d: 4)$ (Breast Cancer) motivate dimensionality reduction in Part 2.
  ],
)

// ============================================================================
// PART 2: 2.1, 2.2
// ============================================================================
#pagebreak()
= Part 2 — Principal Component Analysis (PCA)

== 2.1 Applying PCA on Standardized Features

For each dataset independently, we computed #code("Z = StandardScaler().fit_transform(X_clean)") (verified mean ≈ 0, std = 1, with exactly #wine.pca.n_features and #bc.pca.n_features numeric columns and *no label or index column*), followed by full singular value decomposition #code("PCA(svd_solver=\"full\")") yielding all $p$ principal components.

*Mechanism:* SVD factorizes the centered, standardized matrix as $Z = U Sigma V^T$. Rows of $V^T$ (#code("pca.components_")) define mutually orthogonal axes ordered by descending variance ($lambda_1 >= lambda_2 >= dots.c >= lambda_p$). Projecting gives uncorrelated scores $T = Z V$. The number of components $k$ is selected either to reach a cumulative variance threshold (90% or 95%) or fixed at $k = 2$ for 2D visualization.

#grid(
  columns: (1fr, 1fr),
  gutter: 10pt,
  [
    #text(size: 8.0pt, weight: "bold", fill: usth_navy)[Table 2.1a — Wine Top-5 PC1 Loadings (#pct(wine.pca.explained_variance_ratio.at(0) * 100))]
    #v(2pt)
    #styled_table(
      columns: (2.2fr, 0.85fr, 0.85fr),
      align: (left, right, right),
      ("Feature", "Loading", "|Loading|"),
      wine.pca.pc1_top_loadings.map(it => (
        code(it.feature),
        sfmt(it.loading, d: 4),
        fmt(it.abs_loading, d: 4),
      )),
      font_size: 7.4pt,
      pad_y: 3.1pt,
    )
  ],
  [
    #text(size: 8.0pt, weight: "bold", fill: usth_navy)[Table 2.1b — Breast Cancer Top-5 PC1 Loadings (#pct(bc.pca.explained_variance_ratio.at(0) * 100))]
    #v(2pt)
    #styled_table(
      columns: (2.2fr, 0.85fr, 0.85fr),
      align: (left, right, right),
      ("Feature", "Loading", "|Loading|"),
      bc.pca.pc1_top_loadings.map(it => (
        code(it.feature),
        sfmt(it.loading, d: 4),
        fmt(it.abs_loading, d: 4),
      )),
      font_size: 7.4pt,
      pad_y: 3.1pt,
    )
  ],
)

In Wine, PC1 summarizes *phenolic and antioxidant intensity* (led by #code(wine.pca.pc1_top_loadings.at(0).feature) and #code(wine.pca.pc1_top_loadings.at(1).feature)). In Breast Cancer, PC1 captures *overall boundary irregularity and concavity severity* (led by #code(bc.pca.pc1_top_loadings.at(0).feature) and #code(bc.pca.pc1_top_loadings.at(1).feature)).

== 2.2 Explained Variance Analysis

Figure 2.2 plots individual and cumulative explained variance across all components for both datasets. Table 2.2 directly compares the two leading components (PC1 + PC2) against the two trailing components.

#grid(
  columns: (1fr, 1fr),
  gutter: 9pt,
  figure(
    image("figures/wine_pca_variance.png", width: 100%),
    caption: [Wine — Explained variance across #wine.pca.n_features PCs with 90% and 95% thresholds.],
  ),
  figure(
    image("figures/breast_cancer_pca_variance.png", width: 100%),
    caption: [Breast Cancer — Explained variance across #bc.pca.n_features PCs with 90% and 95% thresholds.],
  ),
)

#styled_table(
  columns: (1.5fr, 0.85fr, 0.85fr, 1.05fr, 1.15fr, 1.15fr),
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
  font_size: 7.9pt,
  pad_y: 3.4pt,
)

#grid(
  columns: (1fr, 1.25fr),
  gutter: 10pt,
  [
    #text(size: 7.9pt, weight: "bold", fill: usth_navy)[Wine — All #wine.pca.n_features Components]
    #v(1.5pt)
    #styled_table(
      columns: (0.68fr, 0.88fr, 0.88fr, 0.88fr),
      align: (center, right, right, right),
      ("PC", "Eigenval.", "Ratio %", "Cum. %"),
      range(0, wine.pca.n_features).map(i => (
        "PC" + str(i + 1),
        fmt(wine.pca.explained_variance.at(i), d: 3),
        fmt(wine.pca.explained_variance_ratio.at(i) * 100, d: 2),
        fmt(wine.pca.cumulative_variance_ratio.at(i) * 100, d: 2),
      )),
      font_size: 7.0pt,
      pad_y: 2.35pt,
    )
  ],
  [
    #text(size: 7.9pt, weight: "bold", fill: usth_navy)[Breast Cancer — Key PCs (PC1–PC12, PC29–PC30)]
    #v(1.5pt)
    #styled_table(
      columns: (0.68fr, 0.88fr, 0.88fr, 0.88fr),
      align: (center, right, right, right),
      ("PC", "Eigenval.", "Ratio %", "Cum. %"),
      (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 28, 29).map(i => (
        "PC" + str(i + 1),
        fmt(bc.pca.explained_variance.at(i), d: 4),
        fmt(bc.pca.explained_variance_ratio.at(i) * 100, d: 3),
        fmt(bc.pca.cumulative_variance_ratio.at(i) * 100, d: 2),
      )),
      font_size: 7.0pt,
      pad_y: 2.15pt,
    )
  ],
)

*High vs. low variance components:* Leading PCs capture shared global structure across correlated features and serve compression and visualization. Trailing PCs capture near-constant linear combinations created by multicollinearity (PC29 + PC30 hold only *#pct(bc.pca.last_two_pct, d: 4)* in Breast Cancer). However, *low explained variance does not automatically imply uselessness for every task*: trailing axes can flag subtle anomalies, measurement noise, or rare patterns distinguishing minority subgroups.

// ============================================================================
// PART 2: 2.3 & 2.4 (WINE)
// ============================================================================
#pagebreak()

== 2.3 Varying the Number of Principal Components (`k`)

Thresholds for *≥90%* and *≥95%* cumulative explained variance were computed using *unrounded* cumulative ratios, verifying both $k$ (meets threshold) and $k - 1$ (strictly below threshold). Dimensionality reduction is reported as $100 times (1 - k \/ p)$.

#grid(
  columns: (1fr, 1fr),
  gutter: 10pt,
  [
    #text(size: 8.0pt, weight: "bold", fill: usth_navy)[Table 2.3a — Wine Component Sweep (p = #wine.pca.n_features)]
    #v(2pt)
    #styled_table(
      columns: (0.48fr, 0.85fr, 0.78fr, 0.88fr, 1.1fr),
      align: (center, right, right, right, left),
      ("k", "Retained %", "Lost %", "Reduct. %", "Role"),
      wine.pca.k_table.map(r => (
        str(r.k),
        fmt(r.at("Retained (%)"), d: 2),
        fmt(r.at("Lost (%)"), d: 2),
        fmt(r.at("Dim. Reduction (%)"), d: 1),
        r.at("Ghi chú"),
      )),
      font_size: 7.5pt,
      pad_y: 3.1pt,
    )
  ],
  [
    #text(size: 8.0pt, weight: "bold", fill: usth_navy)[Table 2.3b — Breast Cancer Component Sweep (p = #bc.pca.n_features)]
    #v(2pt)
    #styled_table(
      columns: (0.48fr, 0.85fr, 0.78fr, 0.88fr, 1.1fr),
      align: (center, right, right, right, left),
      ("k", "Retained %", "Lost %", "Reduct. %", "Role"),
      bc.pca.k_table.map(r => (
        str(r.k),
        fmt(r.at("Retained (%)"), d: 2),
        fmt(r.at("Lost (%)"), d: 2),
        fmt(r.at("Dim. Reduction (%)"), d: 1),
        r.at("Ghi chú"),
      )),
      font_size: 7.5pt,
      pad_y: 3.1pt,
    )
  ],
)

*Recommended #code("k") per dataset:*
- *Wine (#code("p = " + str(wine.pca.n_features))):* Reaching 90% requires *#code("k = " + str(wine.pca.k_90))* (#pct(wine.pca.k_90_retained_pct); #code("k−1") gives #pct(wine.pca.k_90_prev_pct)). Reaching 95% requires *#code("k = " + str(wine.pca.k_95))* (#pct(wine.pca.k_95_retained_pct); #code("k−1") gives #pct(wine.pca.k_95_prev_pct)), trimming #pct(wine.pca.k_95_reduction_pct, d: 1) of dimensions while losing under 5% variance.
- *Breast Cancer (#code("p = " + str(bc.pca.n_features))):* Reaching 90% requires only *#code("k = " + str(bc.pca.k_90))* (#pct(bc.pca.k_90_retained_pct); #code("k−1") gives #pct(bc.pca.k_90_prev_pct)), and reaching 95% requires only *#code("k = " + str(bc.pca.k_95))* (#pct(bc.pca.k_95_retained_pct); #code("k−1") gives #pct(bc.pca.k_95_prev_pct))—a substantial *#pct(bc.pca.k_95_reduction_pct, d: 1)* reduction driven by heavy multicollinearity.

== 2.4 Two-Dimensional Visualization (PC1 vs. PC2)

Projecting observations onto the first two principal components reveals global cluster geometry using colorblind-friendly colors and distinct markers mapped to true class names. *Explained variance is not classification accuracy:* it quantifies how much input spread survives projection onto two axes, without measuring predictive error rate.

#figure(
  image("figures/wine_pca_2d.png", width: 82%),
  caption: [Wine — 2D PCA projection (#code("PC1") + #code("PC2") = #pct(wine.pca.first_two_pct) total explained variance). Points are colored by cultivar after unsupervised PCA fitting.],
)

*Wine 2D observations:* Although PCA never saw class labels, the three cultivars form three *clearly distinct clusters*. #code("class_0") lies predominantly on positive PC1 (mean = #sfmt(wine.pca.centroids_2d.class_0.pc1_mean, d: 2), PC2 = #sfmt(wine.pca.centroids_2d.class_0.pc2_mean, d: 2)), #code("class_2") occupies negative PC1 (mean = #sfmt(wine.pca.centroids_2d.class_2.pc1_mean, d: 2), PC2 = #sfmt(wine.pca.centroids_2d.class_2.pc2_mean, d: 2)), and #code("class_1") sits centered below (mean PC1 = #sfmt(wine.pca.centroids_2d.class_1.pc1_mean, d: 2), PC2 = #sfmt(wine.pca.centroids_2d.class_1.pc2_mean, d: 2)), with only a few boundary points touching adjacent clusters. Still, #pct(100 - wine.pca.first_two_pct) of total variance resides in PC3–PC#wine.pca.n_features.

// ============================================================================
// PART 2: 2.4 (BREAST CANCER) + 2.5 COMPARISON + REFERENCES
// ============================================================================
#pagebreak()

#figure(
  image("figures/breast_cancer_pca_2d.png", width: 75%),
  caption: [Breast Cancer Wisconsin Diagnostic — 2D PCA projection (#code("PC1") + #code("PC2") = #pct(bc.pca.first_two_pct) total explained variance).],
)

*Breast Cancer 2D observations:* The two diagnostic groups show a strong directional trend along PC1: #code("malignant") samples skew positive with broad dispersion (mean PC1 = #sfmt(bc.pca.centroids_2d.malignant.pc1_mean, d: 2), std = #fmt(bc.pca.centroids_2d.malignant.pc1_std, d: 2)), while #code("benign") samples cluster tightly on negative PC1 (mean PC1 = #sfmt(bc.pca.centroids_2d.benign.pc1_mean, d: 2), std = #fmt(bc.pca.centroids_2d.benign.pc1_std, d: 2)). A visible *overlap zone appears near PC1 ≈ 0*, reflecting that *#pct(100 - bc.pca.first_two_pct)* of total variance lies outside the 2D plane (in PC3–PC#bc.pca.n_features). However, *2D PCA alone cannot prove whether retaining more components reduces class overlap or improves classification accuracy*; verifying downstream predictive impact requires a separate supervised experiment.

== 2.5 Comparison: Original Data vs. PCA Representations

Table 2.5 contrasts the original feature space, the 2D projection, and the ≥95%-variance representation across dimensionality, variance loss, interpretability, and visual utility.

#styled_table(
  columns: (1.28fr, 1.4fr, 0.55fr, 0.85fr, 0.78fr, 0.78fr, 1.45fr, 1.42fr),
  align: (left, left, center, right, right, right, left, left),
  ("Dataset", "Representation", "Dims", "Retained", "Lost", "Reduct.", "Axis Interpretability", "Visualization"),
  (
    ("Wine", "Original", str(wine.pca.n_features), "100.00%", "0.00%", "0.0%", "High (physical units)", "Impractical directly"),
    ("Wine", [PCA 2D (#code("k=2"))], "2", pct(wine.pca.first_two_pct), pct(100 - wine.pca.first_two_pct), pct(100 * (1 - 2 / wine.pca.n_features), d: 1), "Moderate (linear mix)", "Excellent (3 clusters)"),
    ("Wine", [PCA ≥95% (#code("k=" + str(wine.pca.k_95)))], str(wine.pca.k_95), pct(wine.pca.k_95_retained_pct), pct(100 - wine.pca.k_95_retained_pct), pct(wine.pca.k_95_reduction_pct, d: 1), "Low (" + str(wine.pca.k_95) + " mixed axes)", "Not directly plottable"),
    ("Breast Cancer", "Original", str(bc.pca.n_features), "100.00%", "0.00%", "0.0%", "High (morphology)", "Impractical directly"),
    ("Breast Cancer", [PCA 2D (#code("k=2"))], "2", pct(bc.pca.first_two_pct), pct(100 - bc.pca.first_two_pct), pct(100 * (1 - 2 / bc.pca.n_features), d: 1), "Moderate (linear mix)", "Good (trend + overlap)"),
    ("Breast Cancer", [PCA ≥95% (#code("k=" + str(bc.pca.k_95)))], str(bc.pca.k_95), pct(bc.pca.k_95_retained_pct), pct(100 - bc.pca.k_95_retained_pct), pct(bc.pca.k_95_reduction_pct, d: 1), "Low (" + str(bc.pca.k_95) + " mixed axes)", "Not directly plottable"),
  ),
  font_size: 7.5pt,
  pad_y: 3.3pt,
)

#callout(
  "Key Advantages, Limitations, and Final Selection",
  [
    *Advantages of PCA:* Removes linear redundancy, decorrelates features into orthogonal axes, enables clear 2D visual inspection, and shrinks Breast Cancer by *#pct(bc.pca.k_95_reduction_pct, d: 1)* (#bc.pca.n_features → #bc.pca.k_95) while preserving >95% variance. \
    *Limitations of PCA:* Principal components are dense linear combinations of all scaled features, reducing domain interpretability compared to raw measurements; PCA is strictly linear and sensitive to scaling and extreme outliers; 2D projections discard *#pct(100 - wine.pca.first_two_pct)* (Wine) and *#pct(100 - bc.pca.first_two_pct)* (Breast Cancer) of total variance. \
    *Final Recommendations:*
    - *For visualization:* Choose *#code("k = 2")* for both datasets (#code("PC1 + PC2") = #pct(wine.pca.first_two_pct) for Wine; #pct(bc.pca.first_two_pct) for Breast Cancer).
    - *For variance preservation:* Choose *#code("k = " + str(wine.pca.k_95))* for Wine (#pct(wine.pca.k_95_retained_pct) retained) and *#code("k = " + str(bc.pca.k_95))* for Breast Cancer (#pct(bc.pca.k_95_retained_pct) retained).
  ],
)

= References

#set text(size: 8.3pt)
+ scikit-learn developers. #code("sklearn.datasets.load_wine"). #link(wine.source_url)[#wine.source_url] (UCI Wine Dataset #109: #link(wine.uci_url)[#wine.uci_url]).
+ scikit-learn developers. #code("sklearn.datasets.load_breast_cancer"). #link(bc.source_url)[#bc.source_url] (UCI Breast Cancer Wisconsin Diagnostic #17: #link(bc.uci_url)[#bc.uci_url]).
+ scikit-learn developers. #code("StandardScaler") & #code("PCA") (#code("svd_solver=\"full\"")). #link("https://scikit-learn.org/stable/modules/generated/sklearn.decomposition.PCA.html")[scikit-learn PCA Documentation].
+ Companion repository artifacts: #code("TD1-PCA/TD1_PCA.ipynb") (Vietnamese walkthrough & code), #code("TD1-PCA/html/wine.html") & #code("TD1-PCA/html/breast_cancer.html") (standalone statistical profiles), and #code("TD1-PCA/report/results.json") (exported metrics powering this PDF).
