#!/usr/bin/env python3
"""Gera scripts/sprites_prontos.gd a partir dos packs CC0 do LuizMelo
(itch.io), baixados em /tmp/sprites/x. Ver docs/CREDITOS-SPRITES.md.
Cada personagem vira um atlas (tira horizontal, celula uniforme,
recorte na uniao dos quadros) em PNG quantizado base64.
Jogador: mago (modelos 1-4) e cacadora (5-8) com 4 cores cada,
recolorizacao por rotacao de matiz dos pixels saturados."""
import base64, colorsys, io, os
from PIL import Image

BASE = "/tmp/sprites/x"
OUT = os.path.join(os.path.dirname(__file__), "..", "scripts",
                   "sprites_prontos.gd")

# nome -> (pasta, largura do quadro, {estado: arquivo})
CHARS = {
    "mago": ("wizard-0/Wizard Pack", 231, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack1.png", "hit": "Hit.png"}),
    "maga": ("evil3-0/Evil Wizard 3/Sprites", 140, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack.png", "hit": "Get hit.png"}),
    "esqueleto": ("monsters-0/Monsters_Creatures_Fantasy/Skeleton", 150, {
        "idle": "Idle.png", "run": "Walk.png", "attack": "Attack.png",
        "hit": "Take Hit.png", "shield": "Shield.png"}),
    "goblin": ("monsters-0/Monsters_Creatures_Fantasy/Goblin", 150, {
        "idle": "Idle.png", "run": "Run.png", "attack": "Attack.png",
        "hit": "Take Hit.png"}),
    "cogumelo": ("monsters-0/Monsters_Creatures_Fantasy/Mushroom", 150, {
        "idle": "Idle.png", "run": "Run.png", "attack": "Attack.png",
        "hit": "Take Hit.png"}),
    "olho": ("monsters-0/Monsters_Creatures_Fantasy/Flying eye", 150, {
        "idle": "Flight.png", "run": "Flight.png", "attack": "Attack.png",
        "hit": "Take Hit.png"}),
    "morcego": ("monsters2-0/Monsters Creatures Fantasy 2/Bat", 87, {
        "idle": "fly.png", "run": "fly.png", "attack": "attack.png",
        "hit": "hurt.png"}),
    "mago_mau1": ("evil1-0/Evil Wizard/Sprites", 150, {
        "idle": "Idle.png", "run": "Move.png", "attack": "Attack.png",
        "hit": "Take Hit.png"}),
    "mago_mau2": ("evil2-0/EVil Wizard 2/Sprites", 250, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack1.png", "hit": "Take hit.png"}),
    "maga_ma": ("evil3-0/Evil Wizard 3/Sprites", 140, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack.png", "hit": "Get hit.png"}),
    "guerreiro": ("warrior-0/Fantasy Warrior/Sprites", 162, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack1.png", "hit": "Take hit.png"}),
    "cacadora1": ("huntress-0/Huntress/Sprites", 150, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack1.png",
        "hit": "Take hit.png"}),
    "cacadora2": ("huntress2-0/Huntress 2/Sprites/Character", 100, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack.png",
        "hit": "Get Hit.png"}),
    "cavaleiro": ("knight-0/Hero Knight/Sprites", 180, {
        "idle": "Idle.png", "run": "Run.png", "jump": "Jump.png",
        "fall": "Fall.png", "attack": "Attack1.png", "hit": "Take Hit.png"}),
}
# deslocamento de matiz por modelo (0 = cor original do pack)
CORES_JOGADOR = {"mago": [-0.16, 0.22, 0.0, 0.34],
                 "maga": [0.62, 0.0, -0.22, 0.12]}


def quadros(pasta, fw, estados):
    """Retorna {estado: [frames]}, celula recortada na uniao."""
    bruto = {}
    caixa = None
    for estado, arq in estados.items():
        im = Image.open(os.path.join(BASE, pasta, arq)).convert("RGBA")
        n = im.width // fw
        frames = [im.crop((i * fw, 0, (i + 1) * fw, im.height))
                  for i in range(n)]
        bruto[estado] = frames
        for f in frames:
            b = f.getbbox()
            if b:
                caixa = b if caixa is None else (
                    min(caixa[0], b[0]), min(caixa[1], b[1]),
                    max(caixa[2], b[2]), max(caixa[3], b[3]))
    # margem de 2px
    caixa = (max(0, caixa[0] - 2), max(0, caixa[1] - 2),
             caixa[2] + 2, caixa[3] + 2)
    return {e: [f.crop(caixa) for f in fs] for e, fs in bruto.items()}, caixa


def recolorir(im, dh):
    if dh == 0:
        return im
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 10:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s < 0.25:  # pele/cinza/metal ficam
                continue
            r2, g2, b2 = colorsys.hsv_to_rgb((h + dh) % 1.0, s, v)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return im


def atlas(frames_por_estado):
    estados = list(frames_por_estado.keys())
    total = sum(len(v) for v in frames_por_estado.values())
    cw = frames_por_estado[estados[0]][0].width
    ch = frames_por_estado[estados[0]][0].height
    img = Image.new("RGBA", (cw * total, ch), (0, 0, 0, 0))
    meta, pos = {}, 0
    for e in estados:
        meta[e] = [pos, len(frames_por_estado[e])]
        for f in frames_por_estado[e]:
            img.alpha_composite(f, (pos * cw, 0))
            pos += 1
    buf = io.BytesIO()
    img.quantize(colors=160, method=Image.FASTOCTREE).save(
        buf, "PNG", optimize=True)
    return base64.b64encode(buf.getvalue()).decode(), cw, ch, meta, len(buf.getvalue())


def main():
    linhas = ["extends RefCounted",
              "## Sprites prontos CC0 (LuizMelo, itch.io) em atlas base64.",
              "## Gerado por tools/gerar_sprites_prontos.py; creditos e",
              "## licencas em docs/CREDITOS-SPRITES.md.",
              "## DADOS[nome] = {cw, ch, estados: {estado: [inicio, n]}, b64}",
              "const DADOS := {"]
    total_bytes = 0
    for nome, (pasta, fw, estados) in CHARS.items():
        frames, caixa = quadros(pasta, fw, estados)
        variantes = CORES_JOGADOR.get(nome, [0.0])
        for vi, dh in enumerate(variantes):
            chave = nome if len(variantes) == 1 else f"{nome}{vi + 1}"
            copia = {e: [recolorir(f.copy(), dh) for f in fs]
                     for e, fs in frames.items()}
            b64, cw, ch, meta, nbytes = atlas(copia)
            total_bytes += nbytes
            meta_gd = ", ".join(f'"{e}": [{v[0]}, {v[1]}]'
                                for e, v in meta.items())
            linhas.append(f'\t"{chave}": {{"cw": {cw}, "ch": {ch}, '
                          f'"estados": {{{meta_gd}}}, "b64":')
            for i in range(0, len(b64), 6000):
                fim = "}," if i + 6000 >= len(b64) else " +"
                linhas.append(f'\t\t"{b64[i:i+6000]}"{fim}')
            print(chave, cw, ch, meta, nbytes)
    linhas.append("}")
    with open(OUT, "w") as f:
        f.write("\n".join(linhas) + "\n")
    print("total PNG:", total_bytes, "->", OUT)


if __name__ == "__main__":
    main()
