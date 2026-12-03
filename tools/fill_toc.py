"""Fill the report's contents pages from the exported PDF.

Headings are read from the DOCX in document order (Heading 1/2), then looked up
in the PDF case-sensitively and in order; chapter titles are uppercase while the
contents entries are title-case, so the two never match each other. Figure and
table rows use their caption text, searched from the body onwards in order.

The front matter is numbered with lower-case roman numerals from ii, the body
with arabic numerals from 1, starting at "1. ABSTRACT".
"""
from __future__ import annotations

import os
import re
import sys
from pathlib import Path

import docx
import pypdfium2 as pdfium

ROOT = Path(__file__).resolve().parents[1]
DOCX = ROOT / "FixLoop_Project_IV_Report.docx"
PDF = Path(os.environ.get("TEMP", "/tmp")) / "fixloop_pagination.pdf"


def roman(n: int) -> str:
    values = [(1000, "m"), (900, "cm"), (500, "d"), (400, "cd"), (100, "c"),
              (90, "xc"), (50, "l"), (40, "xl"), (10, "x"), (9, "ix"),
              (5, "v"), (4, "iv"), (1, "i")]
    out = ""
    for value, letters in values:
        while n >= value:
            out += letters
            n -= value
    return out


def flat(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def norm(text: str) -> str:
    text = re.sub(r"^\s*\d+(\.\d+)*\.?\s*", "", text)
    return re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()


def find(pages, needle, start=0):
    for i in range(start, len(pages)):
        if needle in pages[i]:
            return i
    return None


def main() -> int:
    doc = docx.Document(str(DOCX))
    pdf = pdfium.PdfDocument(str(PDF))
    pages = [flat(pdf[i].get_textpage().get_text_range()) for i in range(len(pdf))]

    body_start = find(pages, "1. ABSTRACT")
    if body_start is None:
        print("could not find the abstract in the PDF", file=sys.stderr)
        return 1

    heads = [flat(p.text) for p in doc.paragraphs
             if p.style.name in ("Heading 1", "Heading 2") and p.text.strip()]
    positioned, cursor = [], 0
    for text in heads:
        idx = find(pages, text, cursor)
        if idx is None:
            print("heading not found in pdf:", text[:50], file=sys.stderr)
            idx = cursor
        cursor = idx
        positioned.append((text, idx))

    def label(page_index):
        page = page_index + 1  # 1-based absolute page
        if page < body_start + 1:
            return roman(page) if page > 1 else "i"
        return str(page - body_start)

    used = 0
    for table in doc.tables:
        header = flat(table.rows[0].cells[0].text).lower()
        kind = {"chapter": "toc", "figure no.": "figures",
                "table no.": "tables"}.get(header)
        if kind is None:
            continue
        cap_cursor = body_start
        for row in table.rows[1:]:
            if kind == "toc":
                title = flat(row.cells[0 if header == "chapter" and False else 1].text)
                if title.lower() == "title page":
                    page = 0
                else:
                    while used < len(positioned) and norm(positioned[used][0]) != norm(title):
                        used += 1
                    if used >= len(positioned):
                        print("  no heading for:", title, file=sys.stderr)
                        continue
                    page = positioned[used][1]
                    used += 1
            elif kind == "figures":
                m = re.match(r"Figure (\d+(?:\.\d+)?)", flat(row.cells[0].text))
                page = find(pages, f"Figure {m.group(1)}.", cap_cursor) if m else None
            else:
                m = re.match(r"Table (\d+)", flat(row.cells[0].text))
                page = find(pages, f"Table {m.group(1)}:", cap_cursor) if m else None
            if page is None:
                print("  no page for:", flat(row.cells[0].text), file=sys.stderr)
                continue
            if kind != "toc":
                cap_cursor = page
            cell = row.cells[2]
            cell.text = ""
            run = cell.paragraphs[0].add_run(label(page))
            run.font.name = "Times New Roman"
            run.font.size = docx.shared.Pt(11 if kind == "toc" else 10.5)
        print(f"{kind}: {len(table.rows) - 1} rows")

    doc.save(str(DOCX))
    print("pdf pages:", len(pages), "| body starts on pdf page", body_start + 1)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
