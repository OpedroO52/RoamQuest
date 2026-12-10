import sys
from pathlib import Path

sys.path.insert(0, "/private/tmp/roamquest_pptx")

from pptx import Presentation
from pptx.enum.shapes import MSO_AUTO_SHAPE_TYPE
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.dml.color import RGBColor
from pptx.util import Inches, Pt


OUT = Path("RoamQuest_Documentacao_Entrega.pptx")
HERO = Path("presentation_assets/roamquest-hero.png")
prs = Presentation()
prs.slide_width, prs.slide_height = Inches(13.333), Inches(7.5)

INK = RGBColor(17, 35, 54)
INK_2 = RGBColor(26, 51, 75)
BLUE = RGBColor(41, 101, 218)
CYAN = RGBColor(83, 208, 236)
MINT = RGBColor(105, 220, 184)
ORANGE = RGBColor(255, 171, 83)
PAPER = RGBColor(247, 250, 252)
PALE_BLUE = RGBColor(231, 242, 255)
PALE_MINT = RGBColor(232, 249, 243)
MID = RGBColor(93, 113, 132)
WHITE = RGBColor(255, 255, 255)


def rect(slide, x, y, w, h, color, radius=False, transparency=0):
    kind = MSO_AUTO_SHAPE_TYPE.ROUNDED_RECTANGLE if radius else MSO_AUTO_SHAPE_TYPE.RECTANGLE
    s = slide.shapes.add_shape(kind, Inches(x), Inches(y), Inches(w), Inches(h))
    s.fill.solid(); s.fill.fore_color.rgb = color; s.fill.transparency = transparency
    s.line.fill.background()
    return s


def text(slide, x, y, w, h, value, pt, color=INK, bold=False, align=PP_ALIGN.LEFT, font="Aptos"):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    frame = box.text_frame; frame.clear(); frame.word_wrap = True; frame.vertical_anchor = MSO_ANCHOR.MIDDLE
    for i, line in enumerate(value.split("\n")):
        p = frame.paragraphs[0] if i == 0 else frame.add_paragraph()
        p.text = line; p.alignment = align; p.font.name = font; p.font.size = Pt(pt); p.font.bold = bold; p.font.color.rgb = color
        p.space_after = Pt(2)
    return box


def image(slide, path, x, y, w, h):
    return slide.shapes.add_picture(str(path), Inches(x), Inches(y), Inches(w), Inches(h))


def top_label(slide, label, page):
    text(slide, 0.72, 0.42, 4.5, 0.22, label.upper(), 9.5, BLUE, True)
    text(slide, 12.02, 0.42, 0.55, 0.22, f"0{page}", 9.5, MID, True, PP_ALIGN.RIGHT)


def footer(slide):
    rect(slide, 0.72, 6.93, 11.9, 0.02, PALE_BLUE)
    text(slide, 0.72, 7.04, 5.2, 0.18, "RoamQuest · Projeto Individual · iOS / SwiftUI", 8.5, MID)


def card(slide, x, y, w, h, title, body, accent, number=None):
    rect(slide, x, y, w, h, WHITE, True)
    rect(slide, x, y, 0.07, h, accent, True)
    if number:
        rect(slide, x + 0.3, y + 0.28, 0.42, 0.42, accent, True)
        text(slide, x + 0.3, y + 0.31, 0.42, 0.24, number, 11, WHITE, True, PP_ALIGN.CENTER)
        title_x = x + 0.86
    else:
        title_x = x + 0.3
    text(slide, title_x, y + 0.23, w - (title_x - x) - 0.26, 0.35, title, 14, INK, True)
    text(slide, x + 0.3, y + 0.8, w - 0.55, h - 1.0, body, 10.5, MID)


def blank():
    s = prs.slides.add_slide(prs.slide_layouts[6])
    rect(s, 0, 0, 13.333, 7.5, PAPER)
    return s


# 1 cover
s = blank()
image(s, HERO, 0, 0, 13.333, 7.5)
rect(s, 0, 0, 7.35, 7.5, INK, transparency=5)
rect(s, 0, 0, 7.35, 7.5, INK, transparency=18)
text(s, 0.82, 0.68, 3.7, 0.28, "PROJETO INDIVIDUAL · iOS", 10, CYAN, True)
text(s, 0.8, 1.58, 5.9, 1.05, "RoamQuest", 43, WHITE, True)
text(s, 0.84, 2.85, 5.3, 0.8, "Descobrir uma cidade,\numa quest de cada vez.", 23, RGBColor(225, 238, 248), False)
rect(s, 0.84, 4.48, 1.1, 0.06, CYAN)
text(s, 0.84, 4.8, 5.5, 0.75, "Exploração urbana com IA, mapas,\nprogressão e comunidade.", 13, WHITE)
text(s, 0.84, 6.55, 5.3, 0.25, "Desenvolvimento para Dispositivos Móveis · 2026", 9.5, RGBColor(198, 219, 234))

# 2 product story
s = blank(); top_label(s, "A ideia", 2); footer(s)
text(s, 0.72, 0.95, 11.3, 0.7, "Transformar uma visita numa cidade numa pequena aventura.", 25, INK, True)
text(s, 0.72, 1.77, 9.9, 0.5, "RoamQuest cria percursos pedonais que levam o utilizador a descobrir locais reais, com objetivos, desafios e recompensas.", 12.5, MID)
card(s, 0.72, 2.7, 3.75, 2.35, "Descobrir", "Uma localização é o ponto de partida. A app sugere lugares próximos que fazem sentido explorar.", CYAN)
card(s, 4.79, 2.7, 3.75, 2.35, "Completar", "Cada checkpoint transforma um percurso normal numa experiência guiada e gamificada.", MINT)
card(s, 8.86, 2.7, 3.75, 2.35, "Partilhar", "Uma conta desbloqueia XP, classificação, avaliações e evidências fotográficas para a comunidade.", ORANGE)
text(s, 0.74, 5.72, 11.7, 0.35, "Uma app nativa iOS pensada para tornar a exploração mais simples, relevante e divertida.", 15, BLUE, True, PP_ALIGN.CENTER)

# 3 interaction flow
s = blank(); top_label(s, "A experiência", 3); footer(s)
text(s, 0.72, 0.95, 11.2, 0.55, "Um fluxo simples, da primeira abertura até à quest concluída.", 25, INK, True)
steps = [("01", "Conhecer", "Onboarding apresenta o conceito e orienta as permissões."), ("02", "Escolher", "Entrar como guest ou autenticar para desbloquear a comunidade."), ("03", "Explorar", "Gerar três quests e selecionar a que melhor se adapta ao momento."), ("04", "Concluir", "Seguir a rota, fazer check-in e ganhar XP pelos desafios.")]
for i, (n, title, body) in enumerate(steps):
    x = 0.72 + i * 3.03
    rect(s, x, 2.25, 2.58, 2.85, WHITE, True)
    rect(s, x + 0.27, 2.55, 0.54, 0.54, [BLUE, CYAN, MINT, ORANGE][i], True)
    text(s, x + 0.27, 2.68, 0.54, 0.18, n, 9.5, WHITE, True, PP_ALIGN.CENTER)
    text(s, x + 0.28, 3.38, 2.0, 0.3, title, 16, INK, True)
    text(s, x + 0.28, 3.92, 1.98, 0.75, body, 10.3, MID)
    if i < 3:
        text(s, x + 2.65, 3.35, 0.32, 0.25, "→", 16, BLUE, True, PP_ALIGN.CENTER)
text(s, 1.2, 5.75, 10.9, 0.42, "A utilização como guest é intencionalmente simples; as funcionalidades sociais exigem autenticação.", 13, INK_2, True, PP_ALIGN.CENTER)

# 4 core innovation
s = blank(); top_label(s, "O que torna a app diferente", 4); footer(s)
rect(s, 0.72, 0.95, 5.15, 5.55, INK, True)
text(s, 1.08, 1.35, 3.95, 0.26, "IA + validação real", 12, CYAN, True)
text(s, 1.08, 1.8, 4.2, 1.35, "Não basta sugerir\num lugar bonito.", 27, WHITE, True)
text(s, 1.08, 3.45, 4.1, 1.35, "Cada quest é validada para garantir que os lugares e as coordenadas correspondem a pontos reais no mapa.", 12, RGBColor(218, 234, 244))
rect(s, 1.08, 5.35, 1.25, 0.06, CYAN)
text(s, 1.08, 5.66, 4.1, 0.4, "Quest inteligente, não aleatória.", 12, WHITE, True)
card(s, 6.35, 1.25, 2.82, 2.05, "1 · Gerar", "OpenRouter devolve três propostas, cada uma com 2–5 checkpoints.", BLUE)
card(s, 9.52, 1.25, 2.82, 2.05, "2 · Confirmar", "Apple Maps confirma o nome e as coordenadas de cada local.", MINT)
card(s, 6.35, 3.72, 5.99, 2.05, "3 · Percorrer", "MapKit calcula rotas pedonais. A app rejeita locais sem percurso viável ou demasiado distante.", ORANGE)

# 5 features
s = blank(); top_label(s, "Para além da rota", 5); footer(s)
text(s, 0.72, 0.95, 11.6, 0.55, "Exploração que também cria progressão e comunidade.", 25, INK, True)
card(s, 0.72, 1.95, 3.75, 3.7, "Progresso guardado", "Guardar quests, retomar percursos, acompanhar XP, conquistas e histórico. Os dados locais ficam separados por perfil.", BLUE)
card(s, 4.79, 1.95, 3.75, 3.7, "Desafios extra", "Fotografia, observação e quiz tornam cada checkpoint mais ativo e permitem ganhar XP adicional.", MINT)
card(s, 8.86, 1.95, 3.75, 3.7, "Comunidade", "Avaliar quests, reportar problemas, partilhar evidências e comparar a classificação no leaderboard.", ORANGE)

# 6 cloud
s = blank(); top_label(s, "Conta e comunidade", 6); footer(s)
text(s, 0.72, 0.95, 11.5, 0.55, "O mesmo produto, duas formas de entrar.", 25, INK, True)
rect(s, 0.72, 1.85, 5.55, 3.95, PALE_BLUE, True)
text(s, 1.1, 2.2, 4.3, 0.35, "Explorar como guest", 18, INK, True)
text(s, 1.1, 2.85, 4.3, 1.45, "• Gerar quests por IA\n• Consultar mapa e rotas\n• Guardar progresso local\n• Retomar uma quest", 12, INK_2)
text(s, 1.1, 5.08, 3.9, 0.25, "Sem obrigar a criar conta para experimentar.", 10.5, MID, True)
rect(s, 7.05, 1.85, 5.55, 3.95, PALE_MINT, True)
text(s, 7.43, 2.2, 4.3, 0.35, "Entrar com conta Firebase", 18, INK, True)
text(s, 7.43, 2.85, 4.3, 1.45, "• Desafios e bónus de XP\n• Leaderboard global\n• Fotos de prova partilhadas\n• Ratings e reports", 12, INK_2)
text(s, 7.43, 5.08, 3.9, 0.25, "Firebase mantém a componente online da app.", 10.5, MID, True)

# 7 architecture
s = blank(); top_label(s, "Construção técnica", 7); footer(s)
text(s, 0.72, 0.95, 11.5, 0.55, "Tecnologias escolhidas para uma experiência nativa e conectada.", 25, INK, True)
items = [("SwiftUI", "Interface nativa\niOS", BLUE), ("MapKit", "Mapas, pesquisa\ne rotas", CYAN), ("Core Location", "Localização\ne check-ins", MINT), ("Firebase", "Auth, Firestore,\nStorage e App Check", ORANGE), ("OpenRouter", "Geração de\nquests por IA", BLUE), ("OnboardingKit", "Introdução\nà experiência", CYAN)]
for i, (name, body, color) in enumerate(items):
    row, col = divmod(i, 3); x, y = 0.72 + col * 4.05, 1.9 + row * 2.0
    rect(s, x, y, 3.65, 1.5, WHITE, True); rect(s, x, y, 3.65, 0.07, color, True)
    text(s, x + 0.28, y + 0.38, 3.05, 0.28, name, 15, INK, True)
    text(s, x + 0.28, y + 0.86, 2.9, 0.38, body, 10.5, MID)

# 8 final
s = blank()
rect(s, 0, 0, 13.333, 7.5, INK)
image(s, HERO, 7.25, 0, 6.083, 7.5)
rect(s, 6.55, 0, 2.3, 7.5, INK, transparency=18)
text(s, 0.82, 0.8, 4.2, 0.25, "VERSÃO ENTREGUE", 10, CYAN, True)
text(s, 0.82, 1.45, 5.3, 1.18, "RoamQuest está pronto para explorar.", 31, WHITE, True)
text(s, 0.84, 3.05, 5.15, 1.2, "Uma app que junta um percurso real, uma quest criada por IA e uma razão para continuar a descobrir.", 16, RGBColor(218, 234, 244))
rect(s, 0.84, 4.78, 1.15, 0.06, CYAN)
text(s, 0.84, 5.12, 4.9, 0.8, "Código-fonte, configuração e instruções de execução documentados no README do repositório.", 11.5, WHITE)
text(s, 0.84, 6.65, 5.4, 0.22, "Desenvolvimento para Dispositivos Móveis · Projeto Individual", 9, RGBColor(198, 219, 234))

prs.save(OUT)
print(f"Created {OUT.resolve()} with {len(prs.slides)} slides")
