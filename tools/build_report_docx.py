"""Build the Project-IV report DOCX from the report markdown.

Layout follows the two files supplied by the university:
  * "Project-I File Front.docx"  -> title page (1in margins, 18/22/24 pt lines, logo)
  * "Body Format (3).docx"       -> body styles, headings, Times New Roman 12 pt

Figures are the real captures in docs/report/assets (app screenshots, charts
drawn from the live analytics response, authored diagrams).
"""
from __future__ import annotations

import re
from pathlib import Path

import docx
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_LINE_SPACING
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "Body Format (3).docx"
PART1 = ROOT / "docs" / "report" / "FixLoop_Report_part1.md"
PART2 = ROOT / "docs" / "report" / "FixLoop_Report_part2.md"
ASSETS = ROOT / "docs" / "report" / "assets"
OUT = ROOT / "FixLoop_Project_IV_Report.docx"

BODY_FONT = "Times New Roman"

TITLE = ("FixLoop: A Role-Based Campus Complaint Workflow with Routing, "
         "Verification and Closure")

# ---------------------------------------------------------------- figures
FIGURES = {
    "Figure 1": ("fig1_architecture.png", 6.0),
    "Figure 2": ("fig2_usecase.png", 5.6),
    "Figure 3": ("fig3_lifecycle.png", 6.0),
    "Figure 4": ("fig4_dfd.png", 6.0),
    "Figure 5": ("fig5_er.png", 6.0),
    "Figure 6": ("fig06_signin.png", 3.1),
    "Figure 6.1": ("fig6_1_status.png", 5.2),
    "Figure 6.2": ("fig6_2_departments.png", 5.4),
    "Figure 6.3": ("fig6_3_hotspots.png", 5.6),
    "Figure 7": ("fig07_student_home.png", 3.1),
    "Figure 8": ("fig08_queue.png", 3.1),
    "Figure 9": ("fig09_detail.png", 3.1),
    "Figure 10": ("fig10_analytics.png", 3.1),
    "Figure 11": ("fig11_admin_people.png", 3.1),
    "Figure 12": ("fig12_admin_assign.png", 3.1),
    "Figure 13": ("fig13_admin_new.png", 3.1),
}

CAPTIONS = {
    "Figure 1": "System architecture: Flutter client, Spring Boot REST API and Supabase PostgreSQL 17, "
                "with the attachment store behind the API.",
    "Figure 2": "Use case model for the four roles. Each use case is restricted on the server by role and, "
                "for verification and reopening, by reporter identity.",
    "Figure 3": "Complaint lifecycle. Only a student may verify or reopen, and the REOPENED to ASSIGNED "
                "transition is applied by the system inside the reopen transaction.",
    "Figure 4": "Level-0 and Level-1 data flow diagrams. Configuration stores are read by the workflow "
                "process, never written by it.",
    "Figure 5": "Entity-relationship diagram of the schema. complaints carries two distinct links to users: "
                "reporter_id and assigned_to.",
    "Figure 6": "Sign-in screen. A stored refresh token skips this screen on the next launch; the Register "
                "tab creates student accounts only.",
    "Figure 6.1": "Complaints by status, plotted from the response of GET /api/v1/analytics/summary "
                  "(28 complaints).",
    "Figure 6.2": "Open and resolved complaints by department, with mean resolution hours where the "
                  "department has resolved a complaint.",
    "Figure 6.3": "Location hotspots: the five locations with the most reports.",
    "Figure 7": "Student home. Status pills, the complaint row with its code, place and state, and the "
                "single action for reporting a new problem.",
    "Figure 8": "Operations queue, captured from an administrator account. Supervisors see the same screen "
                "and filters, restricted to their department.",
    "Figure 9": "Complaint detail: code, state, severity, department, description, category, location, "
                "reporter, SLA line and the append-only timeline.",
    "Figure 10": "Campus analytics: totals, in-progress, awaiting verification, closed and overdue counts, "
                 "and the per-status breakdown.",
    "Figure 11": "Administrator console, People tab: every account with its role and department, filterable "
                 "by role or by name and email.",
    "Figure 12": "Administrator console, Assign tab: reported complaints that no department owns, in priority "
                 "order, each assignable to a department and optionally to a staff member.",
    "Figure 13": "Administrator console, New account: the form that creates a staff, supervisor or "
                 "administrator account with a server-generated one-time password.",
}

# ---------------------------------------------------------------- inline text
def tokenize(text: str, flags: dict | None = None):
    """Scan inline markup left to right so `code` wins over **bold**."""
    flags = flags or {}
    out = []
    i = 0
    while i < len(text):
        if text[i] == "`":
            j = text.find("`", i + 1)
            if j != -1:
                out.append((text[i + 1:j], {**flags, "code": True}))
                i = j + 1
                continue
        if text.startswith("**", i):
            j = text.find("**", i + 2)
            if j != -1:
                out.extend(tokenize(text[i + 2:j], {**flags, "bold": True}))
                i = j + 2
                continue
            out.append(("**", dict(flags)))
            i += 2
            continue
        if text[i] == "*":
            j = text.find("*", i + 1)
            if j != -1:
                out.extend(tokenize(text[i + 1:j], {**flags, "italic": True}))
                i = j + 1
                continue
        j = i
        while j < len(text) and text[j] not in "*`":
            j += 1
        if j == i:
            j = i + 1
        out.append((text[i:j], dict(flags)))
        i = j
    return out


def add_runs(paragraph, text, size=None, bold_all=False):
    text = text.replace("\\*", "*")
    for part, flags in tokenize(text):
        if not part:
            continue
        run = paragraph.add_run(part)
        run.bold = bool(flags.get("bold") or bold_all)
        run.italic = flags.get("italic", False)
        if flags.get("code"):
            run.font.name = "Consolas"
            rfonts = run._element.get_or_add_rPr().get_or_add_rFonts()
            rfonts.set(qn("w:ascii"), "Consolas")
            rfonts.set(qn("w:hAnsi"), "Consolas")
        else:
            run.font.name = BODY_FONT
        if size is not None:
            run.font.size = size


# ---------------------------------------------------------------- helpers
def page_break(doc):
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(0)
    p.add_run().add_break(WD_BREAK.PAGE)


def shade(cell, fill):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    tcPr.append(shd)


def table_borders(table):
    tblPr = table._tbl.tblPr
    borders = OxmlElement("w:tblBorders")
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        el = OxmlElement(f"w:{edge}")
        el.set(qn("w:val"), "single")
        el.set(qn("w:sz"), "4")
        el.set(qn("w:space"), "0")
        el.set(qn("w:color"), "808080")
        borders.append(el)
    tblPr.append(borders)


def row_flags(row, keep_together=False):
    trPr = row._tr.get_or_add_trPr()
    cant = OxmlElement("w:cantSplit")
    cant.set(qn("w:val"), "true")
    trPr.append(cant)
    if keep_together:
        for cell in row.cells:
            for p in cell.paragraphs:
                p.paragraph_format.keep_with_next = True


def repeat_header(row):
    trPr = row._tr.get_or_add_trPr()
    el = OxmlElement("w:tblHeader")
    el.set(qn("w:val"), "true")
    trPr.append(el)


def split_row(line):
    cells, buf, in_code = [], [], False
    for ch in line.strip():
        if ch == "`":
            in_code = not in_code
            buf.append(ch)
        elif ch == "|" and not in_code:
            cells.append("".join(buf).strip())
            buf = []
        else:
            buf.append(ch)
    cells.append("".join(buf).strip())
    if cells and cells[0] == "":
        cells = cells[1:]
    if cells and cells[-1] == "":
        cells = cells[:-1]
    return cells


def is_separator_row(line):
    return bool(re.fullmatch(r"\|?[\s:|-]+\|?", line.strip())) and "-" in line


def add_table(doc, rows):
    cols = max(len(r) for r in rows)
    table = doc.add_table(rows=len(rows), cols=cols)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = True
    width = (doc.sections[-1].page_width - doc.sections[-1].left_margin
             - doc.sections[-1].right_margin)
    size = Pt(9) if cols >= 4 else Pt(10)
    small_table = len(rows) <= 6
    for r_idx, row in enumerate(rows):
        last = r_idx == len(rows) - 1
        # keep short tables whole and never break right under the header
        keep = (small_table and not last) or r_idx < min(3, len(rows) - 1)
        row_flags(table.rows[r_idx], keep_together=keep)
        for c_idx in range(cols):
            cell = table.cell(r_idx, c_idx)
            cell.width = int(width / cols)
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing_rule = WD_LINE_SPACING.SINGLE
            add_runs(p, row[c_idx] if c_idx < len(row) else "", size=size,
                     bold_all=(r_idx == 0))
            if r_idx == 0:
                shade(cell, "E7E6E6")
    table_borders(table)
    repeat_header(table.rows[0])
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(0)


def add_figure(doc, fig_id):
    """Insert the captured image and its caption."""
    name, width = FIGURES[fig_id]
    path = ASSETS / name
    if not path.exists():
        return False
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.keep_with_next = True
    p.add_run().add_picture(str(path), width=Inches(width))
    cap = doc.add_paragraph(style="Body Text")
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    cap.paragraph_format.space_after = Pt(12)
    cap.paragraph_format.line_spacing = 1.0
    run = cap.add_run(f"{fig_id}. {CAPTIONS[fig_id]}")
    run.italic = True
    run.font.size = Pt(10)
    run.font.name = BODY_FONT
    return True


# ---------------------------------------------------------------- blocks
def parse(markdown):
    blocks, lines = [], markdown.splitlines()
    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        if not stripped:
            i += 1
            continue
        if stripped.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                if not is_separator_row(lines[i]):
                    rows.append(split_row(lines[i]))
                i += 1
            blocks.append(("table", rows))
            continue
        if stripped.startswith(">"):
            quote = []
            while i < len(lines) and (lines[i].strip().startswith(">") or not lines[i].strip()):
                if not lines[i].strip():
                    if i + 1 < len(lines) and lines[i + 1].strip().startswith(">"):
                        quote.append("")
                        i += 1
                        continue
                    break
                quote.append(lines[i].strip()[1:].strip())
                i += 1
            blocks.append(("quote", quote))
            continue
        if re.fullmatch(r"-{3,}", stripped):
            blocks.append(("divider", None))
            i += 1
            continue
        m = re.match(r"^(#{1,4})\s+(.*)$", stripped)
        if m:
            blocks.append((f"h{len(m.group(1))}", m.group(2).strip()))
            i += 1
            continue
        m = re.match(r"^(\d+)\.\s+(.*)$", stripped)
        if m:
            blocks.append(("num", (m.group(1), m.group(2))))
            i += 1
            continue
        m = re.match(r"^[-*]\s+(.*)$", stripped)
        if m:
            blocks.append(("bullet", m.group(1).strip()))
            i += 1
            continue
        blocks.append(("para", stripped))
        i += 1
    return blocks


# ---------------------------------------------------------------- sections
def set_page_numbering(section, fmt, start):
    sectPr = section._sectPr
    pg = sectPr.find(qn("w:pgNumType"))
    if pg is None:
        pg = OxmlElement("w:pgNumType")
        sectPr.append(pg)
    pg.set(qn("w:fmt"), fmt)
    pg.set(qn("w:start"), str(start))


def add_page_field(paragraph):
    run = paragraph.add_run()
    run.font.name = BODY_FONT
    run.font.size = Pt(10)
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = "PAGE"
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.append(begin)
    run._r.append(instr)
    run._r.append(end)


def title_page(doc):
    section = doc.sections[0]
    section.page_width = 7560310
    section.page_height = 10692130
    for attr in ("left_margin", "right_margin", "top_margin", "bottom_margin"):
        setattr(section, attr, 914400)

    def line(text, size, after=12, bold=False):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(after)
        p.paragraph_format.line_spacing = 1.0
        run = p.add_run(text)
        run.font.name = BODY_FONT
        run.font.size = Pt(size)
        run.bold = bold
        return p

    line("A", 18)
    line("PROJECT-IV REPORT", 22)
    line("on", 18)
    line(TITLE, 20, after=18, bold=True)
    line("Submitted by:", 18)
    line("[Student Name]", 22, after=4)
    line("([Enrollment No.])", 18)
    line("under mentorship of", 18)
    line("[Dr. Mentor Name]", 22, after=4)
    line("(Assistant / Associate / Professor)", 18)

    logo = ASSETS / "front_image1.png"
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(10)
    p.paragraph_format.space_after = Pt(10)
    if logo.exists():
        p.add_run().add_picture(str(logo), width=4688274)

    line("Department of Computer Science Engineering", 18, after=2)
    line("School of Engineering and Technology", 18, after=2)
    line("BML MUNJAL UNIVERSITY, GURUGRAM (INDIA)", 18, after=2)
    line("[Month Year]", 18, after=2)


# ---------------------------------------------------------------- writer
def build():
    markdown = (PART1.read_text(encoding="utf-8").rstrip("\n") + " "
                + PART2.read_text(encoding="utf-8").lstrip("\n"))
    blocks = parse(markdown)
    first_divider = next(i for i, b in enumerate(blocks) if b[0] == "divider")
    body_blocks = blocks[first_divider + 1:]

    doc = docx.Document(str(TEMPLATE))
    body = doc.element.body
    for child in list(body):
        if child.tag != qn("w:sectPr"):
            body.remove(child)

    # The template's running header is a text box reading "Appendix (Any additional
    # Information regarding ...)" on every page, and its first-page footer carries a
    # PAGE field. Neither belongs in this report.
    for part in (doc.sections[0].header._element, doc.sections[0].footer._element):
        for child in list(part):
            part.remove(child)

    normal = doc.styles["Normal"]
    normal.font.name = BODY_FONT
    normal.font.size = Pt(12)
    rfonts = normal.element.get_or_add_rPr().get_or_add_rFonts()
    for attr in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
        rfonts.set(qn(attr), BODY_FONT)

    if "Heading 3" not in [s.name for s in doc.styles]:
        h3 = doc.styles.add_style("Heading 3", WD_STYLE_TYPE.PARAGRAPH)
        h3.base_style = doc.styles["Heading 2"]
        h3.font.size = Pt(12.5)
        h3.font.bold = True
        h3.paragraph_format.first_line_indent = Pt(0)
        h3.paragraph_format.space_before = Pt(10)
        h3.paragraph_format.space_after = Pt(4)

    for name in ("Heading 1", "Heading 2", "Heading 3"):
        st = doc.styles[name]
        st.font.name = BODY_FONT
        st.font.color.rgb = RGBColor(0, 0, 0)
        r = st.element.get_or_add_rPr().get_or_add_rFonts()
        for attr in ("w:ascii", "w:hAnsi", "w:cs"):
            r.set(qn(attr), BODY_FONT)

    title_page(doc)

    # front matter section: roman numerals starting at ii
    front = doc.add_section(WD_SECTION.NEW_PAGE)
    set_page_numbering(front, "lowerRoman", 2)
    front.footer.is_linked_to_previous = False
    fp = front.footer.paragraphs[0]
    fp.text = ""
    fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_page_field(fp)

    body_started = False
    seen_any = False
    for idx, block in enumerate(body_blocks):
        kind = block[0]
        if kind == "divider":
            nxt = next((b for b in body_blocks[idx + 1:] if b[0] != "divider"), None)
            if nxt is None:
                continue
            if not body_started and nxt[0] == "h2" and nxt[1].strip().startswith("1."):
                sec = doc.add_section(WD_SECTION.NEW_PAGE)
                set_page_numbering(sec, "decimal", 1)
                sec.page_width = 7569200
                sec.page_height = 10706100
                sec.left_margin = 1066800
                sec.right_margin = 482600
                sec.top_margin = 952500
                sec.bottom_margin = 177800
                sec.footer.is_linked_to_previous = False
                fp2 = sec.footer.paragraphs[0]
                fp2.text = ""
                fp2.alignment = WD_ALIGN_PARAGRAPH.CENTER
                add_page_field(fp2)
                body_started = True
            elif seen_any:
                page_break(doc)
            continue
        seen_any = True

        if kind == "h1":
            p = doc.add_paragraph(style="Heading 1")
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            add_runs(p, block[1], size=Pt(17), bold_all=True)
        elif kind == "h2":
            p = doc.add_paragraph(style="Heading 1")
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.first_line_indent = Pt(0)
            p.paragraph_format.space_before = Pt(12)
            p.paragraph_format.space_after = Pt(8)
            p.paragraph_format.keep_with_next = True
            add_runs(p, block[1], size=Pt(17), bold_all=True)
        elif kind == "h3":
            p = doc.add_paragraph(style="Heading 2")
            p.paragraph_format.first_line_indent = Pt(0)
            p.paragraph_format.space_before = Pt(10)
            p.paragraph_format.space_after = Pt(4)
            p.paragraph_format.keep_with_next = True
            add_runs(p, block[1], size=Pt(12.5), bold_all=True)
        elif kind == "h4":
            p = doc.add_paragraph(style="Heading 3")
            p.paragraph_format.first_line_indent = Pt(0)
            p.paragraph_format.keep_with_next = True
            add_runs(p, block[1], size=Pt(12), bold_all=True)
        elif kind == "para":
            p = doc.add_paragraph(style="Body Text")
            p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
            p.paragraph_format.space_after = Pt(8)
            p.paragraph_format.line_spacing = 1.15
            p.paragraph_format.widow_control = True
            add_runs(p, block[1])
        elif kind == "num":
            number, text = block[1]
            p = doc.add_paragraph(style="Body Text")
            p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
            p.paragraph_format.left_indent = Inches(0.3)
            p.paragraph_format.first_line_indent = Inches(-0.3)
            p.paragraph_format.space_after = Pt(6)
            p.paragraph_format.widow_control = True
            add_runs(p, f"{number}. {text}")
        elif kind == "bullet":
            p = doc.add_paragraph(style="Body Text")
            p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
            p.paragraph_format.left_indent = Inches(0.3)
            p.paragraph_format.first_line_indent = Inches(-0.3)
            p.paragraph_format.space_after = Pt(6)
            add_runs(p, f"\u2022\u2002{block[1]}")
        elif kind == "quote":
            joined = " ".join(x for x in block[1] if x)
            if "How to use this template" in joined:
                continue  # an instruction to the author, not part of the report
            for line in block[1]:
                if not line:
                    continue
                m = re.match(r"\*\*(Figure \d+(?:\.\d+)?)", line)
                if m and m.group(1) in FIGURES and add_figure(doc, m.group(1)):
                    continue
                p = doc.add_paragraph(style="Body Text")
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.paragraph_format.space_after = Pt(6)
                p.paragraph_format.line_spacing = 1.0
                add_runs(p, line, size=Pt(11))
        elif kind == "table":
            add_table(doc, block[1])

    doc.core_properties.title = "FixLoop — Project-IV Report"
    doc.core_properties.subject = "A Project-IV Report"
    doc.core_properties.author = "[Student Name]"
    doc.save(str(OUT))
    print(f"wrote {OUT} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    build()
