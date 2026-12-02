"""Smoke tests for the report helper scripts in reports/."""

import fitz
from convert_figures import convert_pdf_to_png
from docx import Document
from merge_cover_page import prepend_cover_page
from PIL import Image


def test_convert_pdf_to_png(tmp_path):
    pdf_path = tmp_path / "figure.pdf"
    doc = fitz.open()
    doc.new_page(width=72, height=144)
    doc.save(str(pdf_path))
    doc.close()

    assert convert_pdf_to_png(pdf_path, dpi=72)

    with Image.open(tmp_path / "figure.png") as img:
        assert img.size == (72, 144)


def test_prepend_cover_page(tmp_path):
    cover_path = tmp_path / "cover.docx"
    cover = Document()
    cover.add_paragraph("COVER PAGE")
    cover.save(str(cover_path))

    report_path = tmp_path / "report.docx"
    report = Document()
    # The first four paragraphs are the auto-generated title block
    for text in ["Title", "Subtitle", "Author", "Date", "REPORT BODY"]:
        report.add_paragraph(text)
    report.save(str(report_path))

    output_path = tmp_path / "final.docx"
    prepend_cover_page(cover_path, report_path, output_path)

    text = [p.text for p in Document(str(output_path)).paragraphs]
    assert "COVER PAGE" in text
    assert "REPORT BODY" in text
    assert "Title" not in text
    assert not (tmp_path / "temp_report.docx").exists()
