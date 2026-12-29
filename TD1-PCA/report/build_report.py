"""Compile TD1_PCA_Report.typ into a PDF using Typst.

Public draft (uses placeholders from student_info.json):
    python report/build_report.py

Local private solo submission (do NOT commit to Git):
    python report/build_report.py ^
        --name "Nguyen Van A" ^
        --student-id "23BA00001" ^
        --output report/TD1_PCA_Report_Submission.pdf

Local private pair submission (do NOT commit to Git):
    python report/build_report.py ^
        --name "Nguyen Van A" ^
        --student-id "23BA00001" ^
        --partner-name "Nguyen Van B" ^
        --partner-id "23BA00002" ^
        --output report/TD1_PCA_Report_Submission.pdf
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import typst


def _is_placeholder(value: str) -> bool:
    s = value.strip()
    return "[" in s or "]" in s


def main() -> None:
    report_dir = Path(__file__).resolve().parent
    typ_file = report_dir / "TD1_PCA_Report.typ"
    results_file = report_dir / "results.json"
    info_file = report_dir / "student_info.json"

    if not results_file.exists():
        raise FileNotFoundError(
            f"Missing {results_file}. Run TD1_PCA.ipynb first to export notebook results."
        )

    info = json.loads(info_file.read_text(encoding="utf-8"))

    parser = argparse.ArgumentParser(description="Build TD1 PCA PDF report.")
    parser.add_argument("--name", default=None, help="Student 1 full name override")
    parser.add_argument("--student-id", default=None, help="Student 1 ID override")
    parser.add_argument(
        "--partner-name",
        default=None,
        help="Student 2 full name override (omit or pass empty string for solo)",
    )
    parser.add_argument(
        "--partner-id",
        default=None,
        help="Student 2 ID override (omit or pass empty string for solo)",
    )
    parser.add_argument(
        "--output",
        default=str(report_dir / "TD1_PCA_Report.pdf"),
        help="Output PDF path",
    )
    args = parser.parse_args()

    s1_name = (args.name if args.name is not None else info.get("student_1_name", "")).strip()
    s1_id = (args.student_id if args.student_id is not None else info.get("student_1_id", "")).strip()

    student_1_overridden = args.name is not None or args.student_id is not None

    if args.partner_name is not None:
        s2_name = args.partner_name.strip()
    else:
        raw_s2_name = str(info.get("student_2_name", "")).strip()
        # Never carry over bracketed partner placeholders when student 1 is specified via CLI
        s2_name = "" if (student_1_overridden and _is_placeholder(raw_s2_name)) else raw_s2_name

    if args.partner_id is not None:
        s2_id = args.partner_id.strip()
    else:
        raw_s2_id = str(info.get("student_2_id", "")).strip()
        s2_id = "" if (student_1_overridden and (_is_placeholder(raw_s2_id) or s2_name == "")) else raw_s2_id

    if s2_name == "" and args.partner_id is None:
        s2_id = ""

    is_draft = (
        s1_name == ""
        or s1_id == ""
        or _is_placeholder(s1_name)
        or _is_placeholder(s1_id)
        or (s2_name != "" and _is_placeholder(s2_name))
        or (s2_id != "" and _is_placeholder(s2_id))
    )

    sys_inputs = {
        "student_1_name": s1_name,
        "student_1_id": s1_id,
        "student_2_name": s2_name,
        "student_2_id": s2_id,
        "is_draft": "true" if is_draft else "false",
    }

    out_path = Path(args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)

    typst.compile(
        str(typ_file),
        output=str(out_path),
        root=str(report_dir),
        sys_inputs=sys_inputs,
    )
    print(f"Compiled PDF: {out_path} ({out_path.stat().st_size:,} bytes) | draft={is_draft} | pair={bool(s2_name)}")


if __name__ == "__main__":
    main()
