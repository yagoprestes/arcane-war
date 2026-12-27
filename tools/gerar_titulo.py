#!/usr/bin/env python3
"""Gera scripts/titulo_fundo.gd: interface do titulo do Hiago limpa.

Recorta o conteudo (sem barras pretas), apaga por inpainting por
difusao as areas que o jogo desenha de verdade (subtitulo traduzido,
placa de status REMOVIDA a pedido dele, menu, caixa SOM, versao e
frase) e embute JPEG em base64 (o connector do GitHub so envia texto).
"""
import base64
import io
import pathlib

import numpy as np
from PIL import Image, ImageFilter

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SRC = RAIZ / "cenarios-referencia" / "interface-titulo.png"

# areas a limpar na imagem original (1472x695): x0, y0, x1, y1
LIMPAR = [
    (355, 222, 1145, 332),   # subtitulo + placa de status (removida)
    (535, 314, 1045, 682),    # menu (botoes reais por cima)
    (1262, 12, 1366, 92),    # caixa SOM (botao real por cima)
    (104, 650, 320, 695),    # versao antiga
    (1040, 650, 1368, 695),  # frase (texto real traduzido por cima)
]


def inpaint(img: Image.Image, rects) -> Image.Image:
    """Difusao multiescala: preenche as areas com as cores das bordas."""
    a = np.asarray(img).astype(np.float32)
    mask = np.zeros(a.shape[:2], dtype=bool)
    for x0, y0, x1, y1 in rects:
        mask[y0:y1, x0:x1] = True
    # piramide: resolve grosso -> fino
    niveis = []
    cur_a, cur_m = a, mask
    for _ in range(5):
        niveis.append((cur_a, cur_m))
        h, w = cur_m.shape
        cur_a = np.asarray(Image.fromarray(cur_a.astype(np.uint8)).resize(
            (max(1, w // 2), max(1, h // 2)), Image.BILINEAR)).astype(np.float32)
        cur_m = np.asarray(Image.fromarray((cur_m * 255).astype(np.uint8)).resize(
            (max(1, w // 2), max(1, h // 2)), Image.BILINEAR)) > 40
    preenchido = None
    for nivel_a, nivel_m in reversed(niveis):
        h, w = nivel_m.shape
        if preenchido is None:
            trab = nivel_a.copy()
            trab[nivel_m] = nivel_a[~nivel_m].mean(axis=0)
        else:
            trab = np.asarray(Image.fromarray(
                preenchido.astype(np.uint8)).resize((w, h), Image.BILINEAR)
            ).astype(np.float32)
            trab[~nivel_m] = nivel_a[~nivel_m]
        for _ in range(60):
            viz = (np.roll(trab, 1, 0) + np.roll(trab, -1, 0)
                   + np.roll(trab, 1, 1) + np.roll(trab, -1, 1)) / 4.0
            trab[nivel_m] = viz[nivel_m]
        preenchido = trab
    out = a.copy()
    out[mask] = preenchido[mask]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def main() -> None:
    img = Image.open(SRC).convert("RGB")
    print("original", img.size)
    img = inpaint(img, LIMPAR)
    # recorta o conteudo (sem as barras pretas laterais) e ajusta 1152x648
    img = img.crop((108, 0, 1364, 695)).resize((1152, 648), Image.LANCZOS)
    img = img.filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=2))
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=70, optimize=True)
    dados = buf.getvalue()
    b64 = base64.b64encode(dados).decode()
    print(f"jpeg {len(dados)} bytes, base64 {len(b64)} chars")
    linhas = [b64[i:i + 6000] for i in range(0, len(b64), 6000)]
    corpo = " +\n\t".join(f'"{l}"' for l in linhas)
    (RAIZ / "scripts" / "titulo_fundo.gd").write_text(
        "extends RefCounted\n"
        "## Fundo da tela de titulo: interface enviada pelo Hiago, limpa\n"
        "## (sem placa de status, menu, SOM, versao e frase da imagem -\n"
        "## isso o jogo desenha de verdade por cima, animado e traduzido).\n"
        "## Gerado por tools/gerar_titulo.py a partir de\n"
        "## cenarios-referencia/interface-titulo.png. JPEG 1152x648.\n\n"
        f"const B64 := ({corpo})\n")
    print("scripts/titulo_fundo.gd escrito")


if __name__ == "__main__":
    main()
