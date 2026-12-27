#!/usr/bin/env python3
"""Recorta os paineis dos posters de cenarios que o Hiago manda e gera
scripts/fundos_fase.gd (JPEG otimizado em base64, sem moldura/HUD).

Para adicionar um poster novo: acrescente os paineis em POSTERS com
nome original do Arcane War e a fase (indice 0..75) de cada painel,
rode este script e confira a folha /tmp/fundos-sheet.jpg.
"""
import base64
import io
import os

from PIL import Image, ImageEnhance, ImageFilter
import numpy as np

RAIZ = os.path.join(os.path.dirname(__file__), "..")

# (arquivo, grade, paineis [(nome, fase 0..75), ...] em ordem de leitura)
POSTERS = [
    ("cenarios-referencia/poster-76-fases.png", "3x4", [
        ("trem", 12), ("vila_nevada", 59), ("cabana_aranhas", 11),
        ("campo_voo", 8), ("salao", 36), ("pocoes", 27),
        ("basilisco", 45), ("escadaria", 28), ("biblioteca", 25),
        ("xadrez", 63), ("batalha", 71), ("duelo_final", 75),
    ]),
    ("cenarios-referencia/poster-fases-13-28.png", "4x4", [
        ("estacao", 0), ("ponte_dragoes", 57), ("loja_doces", 13),
        ("casa_assombrada", 20), ("tuneis_arvore", 5),
        ("portoes_gargulas", 21), ("patio_relogio", 32), ("estufa", 33),
        ("carro_floresta", 2), ("cozinha", 17), ("masmorra_verde", 39),
        ("galeria_retratos", 29), ("observatorio", 30),
        ("salao_fogo", 68), ("mina", 53), ("ponte_gigantes", 74),
    ]),
    ("cenarios-referencia/poster-fases-29-44.png", "4x4", [
        ("margem_lago", 3), ("estufa_mandragoras", 7),
        ("borda_floresta", 6), ("covil_aranhas", 10),
        ("corredor_armaduras", 24), ("covil_cao_tres_cabecas", 22),
        ("sala_chaves", 34), ("lago_submerso", 40),
        ("vila_submersa", 41), ("esgotos_verdes", 42),
        ("torre_adivinhacao", 26), ("torre_corujas", 19),
        ("sala_objetos", 31), ("sala_espelho", 35),
        ("cofre_dragao", 61), ("batalha_relampago", 69),
    ]),
    ("cenarios-referencia/poster-terra-media.png", "4x4", [
        ("colinas_verdes", 1), ("vila_chuvosa", 18),
        ("ruina_relampago", 37), ("cachoeiras_ponte", 4),
        ("passagem_neve", 51), ("portao_mina_polvo", 38),
        ("minas_troll", 43), ("ponte_lava_demonio", 64),
        ("arvore_viva", 9), ("muralha_chuva", 65),
        ("torre_inundada", 44), ("covil_aranha_gigante", 46),
        ("cerco_cidade_branca", 23), ("campo_elefante", 66),
        ("portao_negro", 67), ("vulcao_lava", 72),
    ]),
    ("cenarios-referencia/poster-terra-media-2.png", "4x4", [
        ("floresta_velha", 14), ("colinas_tumbas", 47),
        ("pantano_insetos", 15), ("rio_cavaleiros", 16),
        ("ruinas_pedra", 48), ("tumba_goblins", 49),
        ("caverna_cristais", 54), ("escadaria_infinita", 70),
        ("penhasco_rio", 50), ("pantano_morto", 52),
        ("montanhas_brancas", 56), ("forja_lava", 73),
        ("vila_madeira_chamas", 55), ("cachoeira_arqueiros", 58),
        ("cidade_verde_fantasma", 62), ("torre_negra_ponte", 60),
    ]),
]


def _inpaint(img, mask):
    """Difusao multiescala: preenche a mascara com as cores vizinhas."""
    a = img.astype(np.float32).copy()
    if mask.sum() == 0 or mask.all():
        return img
    a[mask] = a[~mask].mean(axis=0)
    for scale in (4, 2, 1):
        small = a[::scale, ::scale].copy()
        sm = mask[::scale, ::scale]
        for _ in range(160 // scale):
            avg = (np.roll(small, 1, 0) + np.roll(small, -1, 0)
                   + np.roll(small, 1, 1) + np.roll(small, -1, 1)) / 4
            small[sm] = avg[sm]
        up = np.array(Image.fromarray(small.astype(np.uint8)).resize(
            (a.shape[1], a.shape[0]), Image.BILINEAR)).astype(np.float32)
        a[mask] = up[mask]
    return np.clip(a, 0, 255).astype(np.uint8)


def limpar(crop):
    """Limpeza pedida pelo Hiago: os paineis tem personagem desenhado
    e HUD (barra de vida/score) dentro da arte. Recorta a faixa
    superior do cenario (abaixo da HUD, acima do personagem no chao),
    estica para o fundo inteiro, apaga explosoes/magia muito claras
    com inpainting e suaviza (fundo com profundidade, leitura limpa).
    Criaturas voadoras do proprio cenario podem restar em alguns
    paineis como parte do cenario; HUD e personagem do chao, nao."""
    w, h = crop.size
    banda = crop.crop((0, int(h * 0.15), w, int(h * 0.52)))
    banda = banda.resize((w, h), Image.LANCZOS)
    a = np.asarray(banda).astype(int)
    mx, mn = a.max(axis=2), a.min(axis=2)
    mask = (mx > 185) & (mx - mn > 105)  # explosao/fogo/magia
    mimg = Image.fromarray((mask * 255).astype(np.uint8))
    mask = np.asarray(mimg.filter(ImageFilter.MaxFilter(9))) > 0
    out = _inpaint(np.asarray(banda), mask)
    return Image.fromarray(out).filter(ImageFilter.GaussianBlur(1.1))


def recorte(im, grade, idx):
    if grade == "3x4":
        x = [18, 398, 778][idx % 3]
        y = [128, 318, 508, 688][idx // 3]
        return im.crop((x + 10, y + 30, x + 354, y + 144))
    x = [10, 295, 580, 865][idx % 4]
    y = [98, 288, 478, 668][idx // 4]
    return im.crop((x + 8, y + 34, x + 267, y + 172))


def main():
    itens = []
    folha = Image.new("RGB", (4 * 384, 19 * 160), (20, 20, 40))
    n = 0
    for arquivo, grade, paineis in POSTERS:
        im = Image.open(os.path.join(RAIZ, arquivo)).convert("RGB")
        for idx, (nome, fase) in enumerate(paineis):
            crop = limpar(recorte(im, grade, idx))
            crop = crop.resize((512, int(512 * crop.height / crop.width)),
                               Image.LANCZOS)
            crop = ImageEnhance.Brightness(crop).enhance(0.82)
            crop = ImageEnhance.Color(crop).enhance(0.92)
            folha.paste(crop.resize((384, 160)),
                        ((n % 4) * 384, (n // 4) * 160))
            buf = io.BytesIO()
            crop.save(buf, "JPEG", quality=55, optimize=True)
            b64 = base64.b64encode(buf.getvalue()).decode()
            itens.append((nome, fase, b64))
            print(nome, "fase", fase + 1, len(buf.getvalue()), "bytes")
            n += 1
    folha.save("/tmp/fundos-sheet.jpg", quality=88)
    fases = [f for _, f, _ in itens]
    assert len(fases) == len(set(fases)), "fase repetida com fundo proprio"
    total = sum(len(b) for _, _, b in itens)
    linhas = []
    for nome, fase, b64 in itens:
        chunks = [b64[i:i + 180] for i in range(0, len(b64), 180)]
        linhas.append('\t{"nome": "%s", "fase": %d, "b64":\n%s},' % (
            nome, fase, " +\n".join('\t\t"%s"' % c for c in chunks)))
    codigo = (
        "extends RefCounted\n"
        "## Fundos de fase recortados dos paineis dos posters que o Hiago\n"
        "## mandou (cenarios-referencia/poster-*.png), sem moldura, sem\n"
        "## titulo e sem a HUD desenhada do painel. JPEG otimizado em\n"
        "## base64 (o connector do GitHub so envia texto). Gerado por\n"
        "## tools/gerar_fundos_fase.py; para trocar/adicionar fundo de\n"
        "## uma fase, edite o mapeamento la e rode o script.\n"
        "## Nomes sao originais do Arcane War. %d fases com fundo proprio.\n"
        "## Total embutido: %d KB de base64.\n\n"
        "const DADOS := [\n%s\n]\n"
    ) % (len(itens), total // 1024, "\n".join(linhas))
    with open(os.path.join(RAIZ, "scripts/fundos_fase.gd"), "w") as f:
        f.write(codigo)
    print(len(itens), "fundos; total base64", total)


if __name__ == "__main__":
    main()
