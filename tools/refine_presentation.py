import sys

sys.path.insert(0, "/private/tmp/roamquest_pptx")

from pptx import Presentation
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.dml.color import RGBColor
from pptx.util import Inches, Pt


PRESENTATION = "RoamQuest_Documentacao_Entrega.pptx"
FINAL_VISUAL = "presentation_assets/roamquest-final.png"

INK = RGBColor(17, 35, 54)
MID = RGBColor(93, 113, 132)
BLUE = RGBColor(41, 101, 218)
PALE_BLUE = RGBColor(231, 242, 255)
WHITE = RGBColor(255, 255, 255)


def add_text(slide, x, y, w, h, value, pt, color=INK, bold=False, align=PP_ALIGN.LEFT):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    frame = box.text_frame
    frame.clear()
    frame.word_wrap = True
    frame.vertical_anchor = MSO_ANCHOR.MIDDLE
    for i, line in enumerate(value.split("\n")):
        paragraph = frame.paragraphs[0] if i == 0 else frame.add_paragraph()
        paragraph.text = line
        paragraph.alignment = align
        paragraph.font.name = "Aptos"
        paragraph.font.size = Pt(pt)
        paragraph.font.bold = bold
        paragraph.font.color.rgb = color
    return box


def add_rule(slide, x, y, w, color):
    shape = slide.shapes.add_shape(1, Inches(x), Inches(y), Inches(w), Inches(0.035))
    shape.fill.solid()
    shape.fill.fore_color.rgb = color
    shape.line.fill.background()


prs = Presentation(PRESENTATION)

# Add short, concrete implementation detail without turning the deck into a report.
slide = prs.slides[1]
add_rule(slide, 2.4, 6.05, 8.5, PALE_BLUE)
add_text(slide, 1.15, 6.2, 11.0, 0.3, "A versão entregue começa sem quests pré-carregadas: são geradas por IA ou recuperadas do catálogo comunitário.", 10.5, MID, False, PP_ALIGN.CENTER)

slide = prs.slides[4]
add_rule(slide, 1.1, 5.95, 11.1, PALE_BLUE)
add_text(slide, 1.1, 6.1, 11.1, 0.36, "Implementado: guardado de quests · progresso ativo · XP e conquistas · biblioteca/câmara · quizzes · observações", 10.5, BLUE, True, PP_ALIGN.CENTER)

slide = prs.slides[5]
add_rule(slide, 1.05, 5.95, 11.25, PALE_BLUE)
add_text(slide, 1.05, 6.1, 11.25, 0.36, "Cloud Firestore suporta o catálogo de quests, ratings, reports e leaderboard; Cloud Storage guarda as fotografias de prova.", 10.5, MID, False, PP_ALIGN.CENTER)

slide = prs.slides[6]
add_rule(slide, 1.2, 6.05, 10.9, PALE_BLUE)
add_text(slide, 1.2, 6.18, 10.9, 0.3, "Arquitetura organizada por Models, Views, Navigation e Services para separar interface, estado, mapas, IA e Firebase.", 10.5, MID, False, PP_ALIGN.CENTER)

# The old right-hand art is covered by a composition deliberately made for this final slide.
slide = prs.slides[7]
slide.shapes.add_picture(FINAL_VISUAL, Inches(7.25), Inches(0), Inches(6.083), Inches(7.5))

prs.save(PRESENTATION)
print("Presentation refined")
