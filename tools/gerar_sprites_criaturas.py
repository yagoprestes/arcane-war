#!/usr/bin/env python3
"""Adiciona ao scripts/sprites_prontos.gd os atlas das criaturas que
ainda eram desenho em codigo (v4.6.2: sprite em TODAS as criaturas).

Fontes gratuitas CC0/CC-BY baixadas em /tmp/sprites-novos-a e -b;
creditos/licencas em docs/CREDITOS-SPRITES.md. Idempotente: remove
as chaves antigas destas criaturas e regrava.
"""
import base64, colorsys, io, os, re
from PIL import Image

A = "/tmp/sprites-novos-a"
B = "/tmp/sprites-novos-b"
OUT = os.path.join(os.path.dirname(__file__), "..", "scripts",
                   "sprites_prontos.gd")


def folha(caminho, fw, fh=None, linha=0, n=None):
    im = Image.open(caminho).convert("RGBA")
    fh = fh or im.height
    total = im.width // fw
    n = n or total
    return [im.crop((i * fw, linha * fh, (i + 1) * fw, (linha + 1) * fh))
            for i in range(min(n, total))]


def arquivos(pasta, nomes):
    return [Image.open(os.path.join(pasta, n)).convert("RGBA")
            for n in nomes]


def gif_frames(caminho):
    im = Image.open(caminho)
    frames = []
    try:
        while True:
            frames.append(im.convert("RGBA").copy())
            im.seek(im.tell() + 1)
    except EOFError:
        pass
    return frames


def recolorir(im, dh=0.0, ds=1.0, dv=1.0, so_saturados=True):
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 10:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if so_saturados and s < 0.25:
                continue
            r2, g2, b2 = colorsys.hsv_to_rgb(
                (h + dh) % 1.0, min(1.0, s * ds), min(1.0, v * dv))
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return im


def apagar_lanca(im):
    """Guardian (basilisco): apaga a lanca horizontal fora do corpo."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 10:
                continue
            # cabo marrom escuro / ponta clara na faixa da lanca
            if 54 <= y <= 66 and (x < 30 or x > 64):
                px[x, y] = (0, 0, 0, 0)
    return im


def tres_cabecas(im):
    """Skull Wolf (CC0) -> cao de tres cabecas: duplica a cabeca
    duas vezes atras, em leque. Lobo encara a esquerda."""
    corpo = im.crop((0, 30, im.width, im.height))
    cabeca = corpo.crop((0, 2, 28, 26))
    novo = Image.new("RGBA", (corpo.width + 14, corpo.height + 12),
                     (0, 0, 0, 0))
    novo.alpha_composite(cabeca, (24, 0))
    novo.alpha_composite(cabeca, (12, 5))
    novo.alpha_composite(corpo, (0, 12))
    return novo


def yeti_cor(im):
    """Troll verde -> yeti: pelo branco-azulado, clava marrom fica."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 10:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if 0.18 < h < 0.48 and s > 0.25:  # verde do troll
                r2, g2, b2 = colorsys.hsv_to_rgb(
                    0.58, s * 0.32, min(1.0, v * 1.55 + 0.18))
                px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return im


def coletar():
    """nome -> {estado: [frames]}"""
    out = {}
    # aranha: Gothicvania Swamp (ansimuz, CC0), walk 4 frames
    walk = arquivos(f"{A}/aranha/gothicvania/Sprites/Spider/walk",
                    [f"spider{i}.png" for i in range(1, 5)])
    out["aranha"] = {"idle": walk[:1], "run": walk,
                     "attack": [walk[2], walk[0]], "hit": walk[1:2]}
    # fantasma: Balmer (CC0), folha 25x35, 5x2
    ghost = f"{A}/fantasma/balmer/ghost-25x35.png"
    out["fantasma"] = {"idle": folha(ghost, 25, 35, 0),
                       "run": folha(ghost, 25, 35, 0) + folha(ghost, 25, 35, 1),
                       "attack": folha(ghost, 25, 35, 1),
                       "hit": folha(ghost, 25, 35, 1, 1)}
    # cao de tres cabecas: Skull Wolf (Atari Boy, CC0) + edicao
    wolf = f"{A}/cao-tres-cabecas/skullwolf/Massacre Sprite Sheet.png"
    out["cao"] = {
        "idle": [tres_cabecas(f) for f in folha(wolf, 64, 64, 0, 6)],
        "run": [tres_cabecas(f) for f in folha(wolf, 64, 64, 1, 5)],
        "attack": [tres_cabecas(f) for f in folha(wolf, 64, 64, 1, 5)],
        "hit": [tres_cabecas(f) for f in folha(wolf, 64, 64, 2, 4)]}
    # basilisco: Guardian do Critters Enemy Pack 2 (Foozle/Baldur, CC0)
    guard = (f"{A}/basilisco/foozle/Foozle_2DC0025_Critters_EnemyPack2"
             "_Pixel_Art/Guardian/Spritesheet")
    out["basilisco"] = {
        "idle": [apagar_lanca(f) for f in folha(f"{guard}/Guardian Idle.png", 96)],
        "run": [apagar_lanca(f) for f in folha(f"{guard}/Guardian Walk.png", 96)],
        "attack": [apagar_lanca(f) for f in folha(f"{guard}/Guardian Attack.png", 96)],
        "hit": [apagar_lanca(f) for f in folha(f"{guard}/Guardian Hurt.png", 96)]}
    # dragao: Emberwing Dragon (PulsarCP, CC0)
    drag = (f"{A}/dragao/pulsar/Fantasy_Creatures_Bundle"
            "/Emberwing_Dragon/ember")
    out["dragao"] = {
        "idle": folha(f"{drag}/idle_sheet.png", 264, 184, 0, 6),
        "run": folha(f"{drag}/fly_sheet.png", 264, 184, 0, 6),
        "attack": folha(f"{drag}/bite_sheet.png", 264, 184, 0, 5),
        "hit": folha(f"{drag}/hurt_sheet.png", 264, 184, 0, 3)}
    # yeti: Troll Classic Hero Edit (Umz, CC0) recolorido p/ branco.
    # Folha Ogre-All.png: grade ~41x30, poses por linha.
    ogre = Image.open(f"{A}/yeti/Ogre-All.png").convert("RGBA")
    def pose(col, lin):
        return yeti_cor(ogre.crop((col * 41 + 2, lin * 30 + 1,
                                   col * 41 + 40, lin * 30 + 29)))
    out["yeti"] = {"idle": [pose(c, 0) for c in range(4)],
                   "run": [pose(c, 1) for c in range(4)],
                   "attack": [pose(c, 3) for c in range(4)],
                   "hit": [pose(4, 2)]}
    # homem-peixe: sereia com enguia eletrica (Kiovenn, CC-BY 4.0)
    eel = Image.open(f"{B}/homem-peixe/eelwielder_0.png").convert("RGBA")
    out["homem_peixe"] = {"idle": [eel], "run": [eel],
                          "attack": [eel], "hit": [eel]}
    # polvo: Octopus Swim (ChickenTeddy, CC-BY 4.0), magenta -> roxo
    octo_im = Image.open(f"{B}/polvo/octoplayer.png").convert("RGBA")
    octo = []
    for lin in range(3):
        for col in range(2):
            f = octo_im.crop((col * 120, lin * 120,
                              (col + 1) * 120, (lin + 1) * 120))
            octo.append(recolorir(f, dh=-0.07))
    out["polvo"] = {"idle": octo[:3], "run": octo,
                    "attack": octo[3:], "hit": octo[1:2]}
    # demonio de fogo: Fire Worm (LuizMelo, CC0)
    worm = f"{B}/demonio-fogo/unpacked-fire-worm/Fire Worm/Sprites/Worm"
    out["demonio"] = {"idle": folha(f"{worm}/Idle.png", 90),
                      "run": folha(f"{worm}/Walk.png", 90),
                      "attack": folha(f"{worm}/Attack.png", 90, None, 0, 10),
                      "hit": folha(f"{worm}/Get Hit.png", 90)}
    # escorpiao: Scorpy Scorp (madameberry, CC0), GIFs 128x96
    walk_s = gif_frames(f"{B}/escorpiao/Scorpion_walk_sheet.gif")
    stab_s = gif_frames(f"{B}/escorpiao/Scorpion_stab_sheet.gif")
    # os GIFs de folha vem como 1 frame largo: fatiar em 128
    def fatiar(frames, fw):
        if len(frames) == 1 and frames[0].width > fw:
            return folha_img(frames[0], fw)
        return frames
    walk_s = fatiar(walk_s, 128)
    stab_s = fatiar(stab_s, 128)
    out["escorpiao"] = {"idle": walk_s[:1], "run": walk_s,
                        "attack": stab_s, "hit": walk_s[1:2]}
    # golem de lava: Rune Golem magma (PulsarCP, CC0)
    golem = (f"{B}/golem-lava/unpacked-pulsar/Fantasy_Creatures_Bundle"
             "/Rune_Golem/magma")
    out["golem"] = {
        "idle": folha(f"{golem}/idle_sheet.png", 208, 184, 0, 6),
        "run": folha(f"{golem}/walk_sheet.png", 208, 184, 0, 6),
        "attack": folha(f"{golem}/slam_sheet.png", 208, 184, 0, 6),
        "hit": folha(f"{golem}/hurt_sheet.png", 208, 184, 0, 3)}
    # peixe menor: Swimming Fish (Mepavi, CC0)
    out["peixe"] = {"idle": folha(f"{B}/peixe-menor/fish1.png", 50, 100),
                    "run": folha(f"{B}/peixe-menor/fish1.png", 50, 100),
                    "attack": folha(f"{B}/peixe-menor/fish2.png", 50, 100),
                    "hit": folha(f"{B}/peixe-menor/fish3.png", 50, 100, 0, 1)}
    return out


def folha_img(im, fw):
    return [im.crop((i * fw, 0, (i + 1) * fw, im.height))
            for i in range(im.width // fw)]


def atlas(frames_por_estado, max_larg=192):
    # celula = uniao dos quadros, reduzida se passar do teto
    caixa = None
    for fs in frames_por_estado.values():
        for f in fs:
            b = f.getbbox()
            if b:
                caixa = b if caixa is None else (
                    min(caixa[0], b[0]), min(caixa[1], b[1]),
                    max(caixa[2], b[2]), max(caixa[3], b[3]))
    caixa = (max(0, caixa[0] - 2), max(0, caixa[1] - 2),
             caixa[2] + 2, caixa[3] + 2)
    cw, ch = caixa[2] - caixa[0], caixa[3] - caixa[1]
    escala = min(1.0, max_larg / cw)
    tw, th = max(1, int(cw * escala)), max(1, int(ch * escala))
    estados = list(frames_por_estado.keys())
    total = sum(len(v) for v in frames_por_estado.values())
    img = Image.new("RGBA", (tw * total, th), (0, 0, 0, 0))
    meta, pos = {}, 0
    for e in estados:
        meta[e] = [pos, len(frames_por_estado[e])]
        for f in frames_por_estado[e]:
            recorte = f.crop(caixa)
            if escala < 1.0:
                recorte = recorte.resize((tw, th), Image.LANCZOS)
            img.alpha_composite(recorte, (pos * tw, 0))
            pos += 1
    buf = io.BytesIO()
    img.quantize(colors=192, method=Image.FASTOCTREE).save(
        buf, "PNG", optimize=True)
    return (base64.b64encode(buf.getvalue()).decode(), tw, th, meta,
            len(buf.getvalue()))


def main():
    dados = coletar()
    with open(OUT) as f:
        texto = f.read()
    # remove entradas antigas destas chaves (idempotente)
    for nome in dados:
        texto = re.sub(r'\t"%s": \{.*?\},\n' % nome, "", texto,
                       flags=re.S)
    linhas = []
    total = 0
    for nome, frames in dados.items():
        b64, cw, ch, meta, nbytes = atlas(frames)
        total += nbytes
        meta_gd = ", ".join(f'"{e}": [{v[0]}, {v[1]}]'
                            for e, v in meta.items())
        linhas.append(f'\t"{nome}": {{"cw": {cw}, "ch": {ch}, '
                      f'"estados": {{{meta_gd}}}, "b64":')
        for i in range(0, len(b64), 6000):
            fim = "}," if i + 6000 >= len(b64) else " +"
            linhas.append(f'\t\t"{b64[i:i+6000]}"{fim}')
        print(nome, cw, ch, meta, nbytes)
    # insere antes do } final do dicionario
    idx = texto.rstrip().rfind("}")
    texto = texto[:idx] + "\n".join(linhas) + "\n" + texto[idx:]
    with open(OUT, "w") as f:
        f.write(texto)
    print("total PNG novo:", total)


if __name__ == "__main__":
    main()
