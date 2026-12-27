#!/usr/bin/env python3
"""Gera scripts/fundos_fase.gd: 76 fundos de fase DESENHADOS em codigo
(pixel art via PIL, sem recortar poster/foto nenhuma). Os posters que o
Hiago mandou sao so referencia de tema; aqui cada tema vira cenario em
camadas (ceu -> longe -> meio/tema -> perto -> chao) desenhado por
primitivas com contorno duro em 480x270 (pixel nitido, sem blur nem
veu). Tamanho: medido nos 76, 960x540 q72 daria ~4,3 MB de base64 e
576x324 q72 ~2,2 MB; 480x270 q72 e o que cabe no alvo de ~1,6 MB sem
apagar o detalhe. Se um dia o orcamento subir, basta ESCALA=2.

Bases de cena (11): campo, floresta, vila, interior, estufa,
masmorra (masmorra/caverna/mina), montanha, fortaleza (muralha/
batalha), agua (lago/rio/cachoeira), pantano (pantano/ruina),
submerso, lava. Sobre a base entra o elemento-heroi do tema (trem,
xadrez gigante, basilisco, cofre do dragao...) + elementos laterais,
paleta por horario/mundo, clima (chuva, neve, relampago, brasas,
nevoa, vagalumes) e semente deterministica por fase: silhuetas,
nuvens, arvores, janelas acesas e textura variam de fase para fase
mesmo dentro da mesma base.

Uso: python3 tools/gerar_fundos_fase.py
Saidas: scripts/fundos_fase.gd, /tmp/fundos-sheet.jpg (folha 76) e
/tmp/fundos-amostras/ (amostras ampliadas). Nenhum texto, nenhuma HUD,
nenhum personagem; criatura so como silhueta distante/de cenario.
"""
import base64
import io
import math
import os
import random

from PIL import Image, ImageDraw, ImageEnhance

RAIZ = os.path.join(os.path.dirname(__file__), "..")
W, H = 480, 270          # resolucao de desenho (pixel art)
ESCALA = 1               # 480x270 final (ver nota de tamanho no topo)
QUALIDADE = 72
HORIZONTE = 192          # linha do chao exterior / inicio do piso

# (fase, nome, base, clima_visual(mood), longe, chao, tempo, heroi, laterais)
# nome/fase = mesmo mapeamento do gerador antigo (posters de referencia).
SPECS = [
 (0,"estacao","vila","amanhecer","colinas","trilho","limpo","estacao",("lampiao","caixas")),
 (1,"colinas_verdes","campo","amanhecer","colinas","grama","limpo","casa_colina",("arvore","cerca")),
 (2,"carro_floresta","floresta","entardecer","floresta","grama","vagalumes","carro_voador",("cogumelos","arvore")),
 (3,"margem_lago","agua","amanhecer","castelo","margem","limpo","barco",("junco","arvore")),
 (4,"cachoeiras_ponte","agua","amanhecer","montanhas","margem","nevoa","cachoeira_ponte",("pinheiro","rochas")),
 (5,"tuneis_arvore","floresta","entardecer","floresta","grama","vagalumes","tuneis",("cogumelos","lampiao")),
 (6,"borda_floresta","floresta","amanhecer","colinas","grama","limpo","placa",("cerca","flores")),
 (7,"estufa_mandragoras","estufa","dia","vidro","terra","limpo","mandragoras",("vasos","vasos")),
 (8,"campo_voo","campo","dia","castelo","gramado","limpo","aros_voo",("torre_bandeira","torre_bandeira")),
 (9,"arvore_viva","floresta","entardecer","floresta","grama","vagalumes","arvore_viva",("rochas","cogumelos")),
 (10,"covil_aranhas","floresta","noite","floresta","terra","nevoa","teia_aranha",("arvore_morta","arvore_morta")),
 (11,"cabana_aranhas","floresta","noite","floresta","terra","nevoa","cabana",("teia","aboboras")),
 (12,"trem","campo","entardecer","montanhas","trilho","limpo","trem",("lampiao","pinheiro")),
 (13,"loja_doces","vila","dia","colinas","pedra","limpo","loja_doces",("casa","casa")),
 (14,"floresta_velha","floresta","nublado","floresta","grama","nevoa","arvore_velha",("pedras_runa","cogumelos")),
 (15,"pantano_insetos","pantano","entardecer","floresta","pantano","vagalumes","libelulas",("arvore_morta","junco")),
 (16,"rio_cavaleiros","agua","amanhecer","castelo","margem","limpo","ponte_bandeiras",("estatua_cavaleiro","lampiao")),
 (17,"cozinha","interior","quente","janelas","madeira","limpo","fogao",("panelas","mesa")),
 (18,"vila_chuvosa","vila","tempestade","colinas","pedra","chuva","casas_chuva",("lampiao","casa")),
 (19,"torre_corujas","vila","noite","colinas","pedra","limpo","torre_corujas",("casa","arvore_morta")),
 (20,"casa_assombrada","vila","noite","colinas","terra","nevoa","casa_assombrada",("arvore_morta","cerca_ferro")),
 (21,"portoes_gargulas","fortaleza","entardecer","castelo","pedra","limpo","portao_gargulas",("muro","muro")),
 (22,"covil_cao_tres_cabecas","masmorra","masmorra","arcos","pedra","limpo","cao_tres_cabecas",("ossos","tocha")),
 (23,"cerco_cidade_branca","fortaleza","amanhecer","cidade_branca","terra","fumaca","catapulta",("tenda","tenda")),
 (24,"corredor_armaduras","interior","frio","janelas","tapete","limpo","armaduras",("armadura","armadura")),
 (25,"biblioteca","interior","quente","estantes","madeira","limpo","biblioteca",("escada_biblio","globo")),
 (26,"torre_adivinhacao","interior","noite_int","janela_redonda","tapete","limpo","bola_cristal",("cortina","prateleira_xicaras")),
 (27,"pocoes","interior","masmorra","estantes","pedra","limpo","caldeirao",("frascos","frascos")),
 (28,"escadaria","interior","quente","quadros","tapete","limpo","escadaria",("candelabro","quadro")),
 (29,"galeria_retratos","interior","frio","quadros","tapete","limpo","retratos",("candelabro","armadura")),
 (30,"observatorio","interior","noite_int","cupula","pedra","limpo","telescopio",("planetas","globo")),
 (31,"sala_objetos","interior","quente","estantes","madeira","limpo","pilha_objetos",("bau","espelho_pequeno")),
 (32,"patio_relogio","fortaleza","amanhecer","castelo","pedra","limpo","torre_relogio",("colunata","fonte")),
 (33,"estufa","estufa","dia","vidro","terra","limpo","plantas_grandes",("vasos","vasos")),
 (34,"sala_chaves","interior","frio","arcos_int","pedra","limpo","chaves_voadoras",("porta_grande","tocha_int")),
 (35,"sala_espelho","interior","noite_int","colunas","tapete","limpo","espelho_grande",("velas","velas")),
 (36,"salao","interior","quente","janelas_altas","pedra","limpo","mesas_salao",("velas_flutuantes","velas_flutuantes")),
 (37,"ruina_relampago","pantano","tempestade","colinas","terra","chuva","ruina_colunas",("arvore_morta","rochas")),
 (38,"portao_mina_polvo","montanha","nublado","montanhas","margem","nevoa","portao_polvo",("rochas","pinheiro")),
 (39,"masmorra_verde","masmorra","verde","arcos","pedra","limpo","grades",("correntes","tocha_verde")),
 (40,"lago_submerso","submerso","submerso","ruinas_sub","areia_sub","bolhas","colunas_sub",("algas","algas")),
 (41,"vila_submersa","submerso","submerso","ruinas_sub","areia_sub","bolhas","casas_sub",("algas","rochas_sub")),
 (42,"esgotos_verdes","masmorra","verde","tunel","canal","limpo","canal_esgoto",("canos","grades")),
 (43,"minas_troll","masmorra","masmorra","tunel","trilho_mina","limpo","vagonete",("cristais","lanterna_mina")),
 (44,"torre_inundada","agua","tempestade","montanhas","agua","chuva","torre_inundada",("rochas","junco")),
 (45,"basilisco","masmorra","verde","colunas_serpente","agua_piso","limpo","basilisco",("tocha_verde","tocha_verde")),
 (46,"covil_aranha_gigante","masmorra","masmorra","arcos","terra","nevoa","aranha_gigante",("sacos_ovos","ossos")),
 (47,"colinas_tumbas","campo","entardecer","colinas","grama_escura","nevoa","tumbas",("lapide","arvore_morta")),
 (48,"ruinas_pedra","pantano","entardecer","colinas","grama","limpo","ruina_arco",("estatua_quebrada","coluna_quebrada")),
 (49,"tumba_goblins","masmorra","masmorra","arcos","pedra","limpo","porta_tumba",("tesouro","ossos")),
 (50,"penhasco_rio","montanha","amanhecer","montanhas","rocha","nevoa","ponte_corda",("pinheiro","pinheiro")),
 (51,"passagem_neve","montanha","neve","montanhas","neve","neve","passagem_neve",("pinheiro_neve","pinheiro_neve")),
 (52,"pantano_morto","pantano","cinza","floresta","pantano","nevoa","arvore_morta_grande",("lapide","junco")),
 (53,"mina","montanha","nublado","montanhas","terra","limpo","entrada_mina",("vagonete_pequeno","minerios")),
 (54,"caverna_cristais","masmorra","cristal","arcos","pedra","limpo","cristais_grandes",("cristais","lago_caverna")),
 (55,"vila_madeira_chamas","vila","noite","colinas","terra","brasas","casas_chamas",("casa_chamas","casa")),
 (56,"montanhas_brancas","montanha","neve","montanhas","neve","neve","picos_brancos",("pinheiro_neve","lago_gelo")),
 (57,"ponte_dragoes","agua","entardecer","montanhas","margem","limpo","ponte_dragoes",("torre","torre")),
 (58,"cachoeira_arqueiros","agua","amanhecer","montanhas","margem","nevoa","cachoeira_alvos",("torre_vigia","alvo")),
 (59,"vila_nevada","vila","neve_entardecer","colinas","neve","neve","casas_nevada",("pinheiro_luzes","boneco_neve")),
 (60,"torre_negra_ponte","fortaleza","noite_vermelha","montanhas","rocha","brasas","torre_negra",("ponte_escura","rochas")),
 (61,"cofre_dragao","masmorra","masmorra","colunas","ouro","limpo","dragao_cofre",("pilha_ouro","bau")),
 (62,"cidade_verde_fantasma","fortaleza","fantasma","cidade_fantasma","pedra","nevoa","torres_fantasma",("ruina_casa","lampiao_verde")),
 (63,"xadrez","interior","frio","colunas","xadrez","limpo","pecas_xadrez",("tocha_int","tocha_int")),
 (64,"ponte_lava_demonio","lava","lava","montanhas","lava","brasas","ponte_demonio",("rocha_lava","rocha_lava")),
 (65,"muralha_chuva","fortaleza","tempestade","castelo","pedra","chuva","muralha",("torre","torre")),
 (66,"campo_elefante","campo","entardecer","colinas","savana","fumaca","elefante",("tenda","arvore_savana")),
 (67,"portao_negro","fortaleza","noite_vermelha","montanhas","cinza","brasas","portao_negro",("torre_espinhos","torre_espinhos")),
 (68,"salao_fogo","interior","fogo","colunas","pedra","brasas","lareiras",("mesa","candelabro")),
 (69,"batalha_relampago","fortaleza","tempestade","castelo","terra","chuva","catapulta",("tenda","bandeiras")),
 (70,"escadaria_infinita","interior","noite_int","arcos_int","pedra","limpo","escadas_infinitas",("porta_grande","quadro")),
 (71,"batalha","fortaleza","entardecer","castelo","terra","fumaca","bandeiras_campo",("catapulta_pequena","tenda")),
 (72,"vulcao_lava","lava","lava","montanhas","lava","brasas","vulcao",("rocha_lava","arvore_morta")),
 (73,"forja_lava","masmorra","fogo","arcos","pedra","brasas","fornalha",("bigorna","ferramentas")),
 (74,"ponte_gigantes","montanha","amanhecer","montanhas","rocha","nevoa","ponte_gigantes",("pinheiro","rochas")),
 (75,"duelo_final","fortaleza","noite_roxa","castelo","pedra","limpo","arena_duelo",("cristais","bandeiras")),
]

# ---------- cor ----------
def hx(s):
    return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)

def tint(c, f):
    return mix(c, (255, 255, 255), f)

# mood: (ceu_topo, ceu_base, longe, nuvem, astro) astro: sol/lua/lua_vermelha/nenhum
MOODS = {
 "dia":            ("1f5fa8", "9fd0e8", "5d8eb0", "e8f2f7", "sol"),
 "amanhecer":      ("2c4478", "e8a86e", "6e5f8e", "f7c9a0", "sol_baixo"),
 "entardecer":     ("2c265e", "d97a45", "54456e", "e69a6e", "sol_baixo"),
 "noite":          ("101a3d", "33507e", "24365e", "4a5f8e", "lua"),
 "noite_vermelha": ("2a1026", "7a2e35", "4a2438", "6e3a44", "lua_vermelha"),
 "noite_roxa":     ("1c1440", "5a3a8e", "3a2a66", "5f4a96", "lua"),
 "tempestade":     ("2e3d55", "7d93ad", "4c6076", "5d718c", "nenhum"),
 "nublado":        ("3d5a78", "8ea8b8", "546e80", "b8c8d2", "nenhum"),
 "neve":           ("4d84b8", "c2dcee", "84a8c2", "eef6fb", "sol"),
 "neve_entardecer":("4a5f9e", "f2b98a", "8d94b8", "ffd9c2", "sol_baixo"),
 "cinza":          ("4d5a55", "a8b3a4", "6d7d72", "c2ccc0", "nenhum"),
 "fantasma":       ("0e2e2a", "2e6e5e", "1e4d42", "3d7d6a", "lua"),
 "lava":           ("33131f", "8e3524", "57222e", "7a4038", "nenhum"),
 "submerso":       ("0d4d6e", "2e8eaa", "1a6e8a", "3da8c2", "nenhum"),
 # interiores: (parede, parede_escura, trim, janela)
 "quente":    ("6e4630", "452a1c", "a87d4d", "ffd98a"),
 "frio":      ("46587a", "2c3a54", "7d94b5", "bfe0f2"),
 "noite_int": ("3a2f5c", "211a38", "6e5c9e", "cfe0ff"),
 "masmorra":  ("4d4a42", "2c2a24", "736e60", "ffb35c"),
 "verde":     ("2f4d3d", "1a2e24", "548064", "a8ffb0"),
 "cristal":   ("2f2c4a", "181630", "554f8e", "a8e6ff"),
 "fogo":      ("573023", "331a12", "96603c", "ffb35c"),
}
CHAOS = {  # (base, escuro, claro, detalhe)
 "grama": ("3d8433", "274d20", "5da34d", "ffd94d"),
 "grama_escura": ("3d7a35", "2a5524", "5da34d", "c9b8e6"),
 "gramado": ("458a35", "2c5c20", "66b84d", "ffffff"),
 "terra": ("755636", "4d3820", "94744d", "c9b088"),
 "pedra": ("66625a", "403d36", "88847a", "c9c4b8"),
 "rocha": ("6e6258", "4a4038", "94867a", "b8a894"),
 "cinza": ("5d5550", "3d3633", "7d736c", "ff8a3d"),
 "neve": ("d9e6f2", "a8c2d9", "eef6fb", "9dc4e0"),
 "savana": ("b8a04d", "8a7535", "d9c476", "7a9e3d"),
 "pantano": ("4d6e45", "2e4a2c", "6e8e5e", "8ee6c9"),
 "margem": ("488a3d", "2c5c27", "66a84d", "e6d9a8"),
 "agua": ("2e7da8", "1a5578", "57b2d9", "bfeaff"),
 "lava": ("4a2e2a", "2c1a18", "6e453c", "ff7a26"),
 "ouro": ("c9a83d", "8e7524", "f2d964", "fff2a8"),
 "trilho": ("6e6258", "4a4038", "94867a", "3d3633"),
 "trilho_mina": ("5d5248", "3d352e", "7d7062", "2c2622"),
 "canal": ("5d6e5a", "3d4a3a", "7d8e78", "57e68e"),
 "agua_piso": ("25665f", "173f3d", "3d8e86", "a8ffb0"),
 "areia_sub": ("c2b088", "8e7d5e", "e6d9b0", "57c9b8"),
 "madeira": ("75502f", "4d331c", "9e7045", "d9b088"),
 "tapete": ("752633", "4d1620", "9e3d4d", "f2c94d"),
 "xadrez": ("d9d2c2", "3d3a44", "ffffff", "8e2e3d"),
}

class Ctx:
    def __init__(self, fase, nome, mood):
        self.rng = random.Random(fase * 7919 + 104729)
        self.img = Image.new("RGB", (W, H), (0, 0, 0))
        self.d = ImageDraw.Draw(self.img, "RGBA")
        self.fase, self.nome, self.mood = fase, nome, mood
        m = MOODS[mood]
        self.ceu_t, self.ceu_b, self.longe, self.nuvem = hx(m[0]), hx(m[1]), hx(m[2]), hx(m[3])
        self.astro = m[4] if mood not in ("quente", "frio", "noite_int", "masmorra",
                                           "verde", "cristal", "fogo") else None
        self.noite = mood.startswith("noite") or mood in ("fantasma", "lava")
        self.janela = hx("ffd98a")

    # primitivas com contorno duro
    def rect(self, x, y, w, h, cor, contorno=None):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=cor,
                         outline=contorno or shade(cor, 0.48))
    def poly(self, pts, cor, contorno=None, largura=1):
        self.d.polygon(pts, fill=cor, outline=contorno or shade(cor, 0.48), width=largura)
    def ell(self, x, y, w, h, cor, contorno=None):
        self.d.ellipse([x, y, x + w, y + h], fill=cor,
                       outline=contorno or shade(cor, 0.48))
    def line(self, pts, cor, largura=2):
        self.d.line(pts, fill=cor, width=largura, joint="curve")
    def glow(self, x, y, r, cor, alfa=70):
        for i in range(4, 0, -1):
            rr = r * i / 4
            self.d.ellipse([x - rr, y - rr, x + rr, y + rr],
                           fill=cor + (max(6, alfa * 2 // 5),))
    def janela_luz(self, x, y, w=7, h=10, cor=None):
        cor = cor or self.janela
        self.glow(x + w / 2, y + h / 2, w * 1.35, cor, 40)
        self.rect(x, y, w, h, cor, shade(cor, 0.6))
        self.line([(x + w / 2, y), (x + w / 2, y + h)], shade(cor, 0.65), 1)
        self.line([(x, y + h / 2), (x + w, y + h / 2)], shade(cor, 0.65), 1)

# ---------- ceu / longe / chao ----------
def ceu(c):
    for i in range(18):
        cor = mix(c.ceu_t, c.ceu_b, i / 17)
        c.d.rectangle([0, i * 15, W, i * 15 + 14], fill=cor)
    rng = c.rng
    if c.noite or c.mood in ("tempestade",):
        for _ in range(38 if c.noite else 0):
            x, y = rng.randrange(W), rng.randrange(120)
            c.d.rectangle([x, y, x + (1 if rng.random() < .8 else 2), y],
                          fill=(255, 250, 225, rng.randrange(120, 255)))
    # astro longe das bordas (ladrilho espelhado nao corta)
    ax = rng.choice([120, 150, 330, 360])
    if c.astro == "sol":
        c.glow(ax, 46, 44, hx("fff2a8"), 60)
        c.ell(ax - 17, 29, 34, 34, hx("ffe98a"), hx("f2b84d"))
        c.ell(ax - 12, 34, 24, 24, hx("fff7c2"), hx("ffe98a"))
    elif c.astro == "sol_baixo":
        c.glow(ax, 128, 58, hx("ffb35c"), 70)
        c.ell(ax - 24, 104, 48, 48, hx("ffb35c"), hx("e67a2e"))
        c.ell(ax - 17, 111, 34, 34, hx("ffd98a"), hx("ffb35c"))
    elif c.astro in ("lua", "lua_vermelha"):
        cor = hx("f2ead2") if c.astro == "lua" else hx("e65e4d")
        c.glow(ax, 44, 40, cor, 55)
        c.ell(ax - 16, 28, 32, 32, cor, shade(cor, 0.7))
        for dx, dy, r in ((-6, -4, 5), (5, 6, 4), (7, -8, 3)):
            c.ell(ax + dx - r, 44 + dy - r, r * 2, r * 2, shade(cor, 0.86), shade(cor, 0.78))
    # nuvens pixel: blocos achatados com base sombreada
    ncor, nsom = c.nuvem, shade(c.nuvem, 0.78)
    if c.mood in ("tempestade", "lava", "cinza"):
        ncor, nsom = shade(c.nuvem, 0.85), shade(c.nuvem, 0.62)
    for _ in range(rng.randrange(3, 6)):
        x, y, s = rng.randrange(50, 400), rng.randrange(14, 92), rng.uniform(0.7, 1.5)
        for dx, dy, w, h in ((0, 6, 52, 14), (10, 0, 34, 16), (30, 3, 30, 13)):
            c.ell(x + dx * s, y + dy * s, w * s, h * s, ncor, nsom)
        c.d.rectangle([x + 4 * s, y + 14 * s, x + 58 * s, y + 19 * s], fill=nsom)
        c.d.rectangle([x + 10 * s, y + 1 * s, x + 44 * s, y + 4 * s],
                      fill=tint(ncor, .35))

def longe_montanhas(c, neve=False, cor=None):
    rng, base = c.rng, cor or c.longe
    pts, x = [(0, HORIZONTE)], 0
    picos = []
    while x < W:
        larg = rng.randrange(70, 130); alt = rng.randrange(58, 118)
        picos.append((x + larg // 2, HORIZONTE - alt, larg, alt))
        pts += [(x + larg // 2, HORIZONTE - alt), (x + larg, HORIZONTE - rng.randrange(8, 30))]
        x += larg
    pts.append((W, HORIZONTE))
    c.poly(pts, base, shade(base, 0.8))
    for px, py, larg, alt in picos:  # faceta sombreada + neve
        c.poly([(px, py), (px + larg // 2, HORIZONTE - 14), (px, HORIZONTE - 14)],
               shade(base, 0.82), shade(base, 0.82))
        if neve or alt > 96:
            s = alt // 4
            c.poly([(px, py), (px - s // 2, py + s), (px - s // 5, py + s - 4),
                    (px + s // 6, py + s + 3), (px + s // 2, py + s)], hx("f4f9ff"),
                   hx("c2d5e6"))

def longe_colinas(c, cor=None):
    rng, base = c.rng, cor or mix(c.longe, hx("4d8e4d"), 0.45)
    for camada, (dy, f) in enumerate(((46, 0.75), (22, 0.92))):
        cor_c = shade(base, f + 0.25) if camada == 0 else base
        pts = [(0, HORIZONTE)]
        for x in range(0, W + 1, 24):
            pts.append((x, HORIZONTE - dy - int(16 * math.sin(x / 71 + camada * 2 + c.fase))
                        - rng.randrange(0, 6)))
        pts.append((W, HORIZONTE))
        c.poly(pts, cor_c, shade(cor_c, 0.8))

def longe_castelo(c, cor=None, branco=False, fantasma=False):
    rng = c.rng
    base = cor or (hx("e8e2d2") if branco else hx("57c9a8") if fantasma else c.longe)
    esc = shade(base, 0.78)
    longe_colinas(c, shade(base, 0.9) if not branco else hx("8eb8a8"))
    cx = rng.choice([150, 240, 330])
    c.rect(cx - 95, HORIZONTE - 58, 190, 58, base, esc)          # muralha
    for dx in range(-95, 96, 16):
        c.rect(cx + dx, HORIZONTE - 66, 9, 9, base, esc)          # ameias
    for dx, alt, larg in ((-95, 96, 30), (65, 96, 30), (-26, 132, 52)):
        c.rect(cx + dx, HORIZONTE - alt, larg, alt, base, esc)
        c.poly([(cx + dx - 4, HORIZONTE - alt), (cx + dx + larg + 4, HORIZONTE - alt),
                (cx + dx + larg // 2, HORIZONTE - alt - 30)],
               hx("8e3d4d") if not fantasma else hx("2e8e6e"), esc)
        for wy in range(HORIZONTE - alt + 14, HORIZONTE - 16, 22):
            if rng.random() < 0.75:
                c.janela_luz(cx + dx + larg // 2 - 3, wy, 6, 9,
                             hx("a8ffb0") if fantasma else None)
    c.poly([(cx - 15, HORIZONTE), (cx - 15, HORIZONTE - 34), (cx, HORIZONTE - 46),
            (cx + 15, HORIZONTE - 34), (cx + 15, HORIZONTE)], shade(base, 0.45), esc)

def longe_floresta(c, cor=None):
    base = cor or mix(c.longe, hx("2e6e3d"), 0.5)
    longe_colinas(c, shade(base, 1.15))
    rng = c.rng
    for camada, (y, alt, f) in enumerate(((HORIZONTE, 52, 0.8), (HORIZONTE + 4, 72, 0.62))):
        cor_c = shade(base, f)
        x = -10
        while x < W + 10:
            larg = rng.randrange(20, 34); a = alt + rng.randrange(-12, 14)
            c.poly([(x, y), (x + larg // 2, y - a), (x + larg, y)], cor_c, shade(cor_c, 0.85))
            c.poly([(x + larg * .22, y - a * .45), (x + larg // 2, y - a * .78),
                    (x + larg * .78, y - a * .45)], shade(cor_c, 1.12), shade(cor_c, 0.85))
            x += larg - rng.randrange(2, 9)

def chao(c, tipo, y0=HORIZONTE):
    base, esc, cla, det = (hx(v) for v in CHAOS[tipo])
    if tipo == "xadrez":
        for lin in range(5):
            y = y0 + lin * 16
            for col in range(10):
                x = col * 48
                cor = base if (col + lin) % 2 == 0 else esc
                c.rect(x, y, 48, 16, cor, shade(cor, 0.7))
        return
    for i in range(4):  # faixas de profundidade
        cor = mix(cla, esc, i / 3)
        c.d.rectangle([0, y0 + i * 21, W, y0 + i * 21 + 20], fill=cor)
    c.d.rectangle([0, y0, W, y0 + 3], fill=tint(cla, 0.25))
    rng = c.rng
    if tipo in ("grama", "grama_escura", "gramado", "margem", "savana"):
        if tipo == "gramado":  # listras de campo
            for i in range(6):
                if i % 2 == 0:
                    c.d.rectangle([i * 80, y0, i * 80 + 79, H], fill=mix(cla, base, .45))
            c.line([(0, y0 + 34), (W, y0 + 34)], (255, 255, 255), 3)
            c.ell(196, y0 + 16, 88, 34, base, (255, 255, 255))
        for _ in range(34):  # tufos + flores
            x, y = rng.randrange(W), rng.randrange(y0 + 4, H - 4)
            s = 2 + (y - y0) // 22
            c.line([(x, y), (x - s, y - s * 2)], esc, 1)
            c.line([(x, y), (x + s, y - s * 2)], shade(base, 1.1), 1)
            if rng.random() < 0.16:
                c.ell(x - 2, y - s * 2 - 3, 4, 4, det, shade(det, .7))
    elif tipo in ("pedra", "rocha", "cinza", "terra", "trilho", "trilho_mina"):
        for lin in range(4):  # juntas de pedra / terra batida
            y = y0 + 12 + lin * 18
            c.line([(0, y), (W, y)], mix(base, esc, .55), 2)
            for col in range(7):
                x = col * 72 + (lin % 2) * 36 + rng.randrange(-6, 6)
                c.line([(x, y), (x - 8, y + 18)], mix(base, esc, .55), 2)
        for _ in range(18):
            x, y = rng.randrange(W), rng.randrange(y0 + 5, H - 5)
            r = rng.randrange(2, 6)
            c.ell(x, y, r * 2, r, mix(base, cla, rng.random()), esc)
        if tipo.startswith("trilho"):  # trilhos laterais continuos
            for i in range(12):
                c.rect(6 + i * 40, y0 + 26, 26, 7, hx("5e4630"), hx("3d2c1c"))
            for dy in (18, 40):
                c.line([(0, y0 + dy), (W, y0 + dy)], hx("4a4038"), 5)
                c.line([(0, y0 + dy - 2), (W, y0 + dy - 2)], hx("b8c2cc"), 2)
    elif tipo == "neve":
        for _ in range(26):
            x, y = rng.randrange(W), rng.randrange(y0 + 6, H - 8)
            c.ell(x, y, rng.randrange(26, 70), rng.randrange(6, 12),
                  tint(base, .4), esc)
        for _ in range(40):
            x, y = rng.randrange(W), rng.randrange(y0 + 4, H - 3)
            c.d.rectangle([x, y, x + 2, y], fill=(255, 255, 255))
    elif tipo in ("agua", "canal", "agua_piso"):
        for _ in range(26):  # reflexos
            x, y = rng.randrange(W), rng.randrange(y0 + 5, H - 4)
            larg = rng.randrange(8, 30)
            c.line([(x, y), (x + larg, y)], mix(cla, det, rng.random()), 2)
    elif tipo == "lava":
        for _ in range(16):  # veios de lava brilhantes
            x, y = rng.randrange(10, W - 60), rng.randrange(y0 + 8, H - 10)
            pts = [(x, y)]
            for _ in range(4):
                x += rng.randrange(10, 26); y += rng.randrange(-4, 6); pts.append((x, y))
            c.line(pts, hx("e65e1a"), 5); c.line(pts, hx("ffb35c"), 2)
        for _ in range(30):
            x, y = rng.randrange(W), rng.randrange(y0 + 4, H - 5)
            c.ell(x, y, rng.randrange(8, 26), rng.randrange(4, 9), esc, shade(esc, .7))
    elif tipo == "pantano":
        for _ in range(14):
            x, y = rng.randrange(W - 70), rng.randrange(y0 + 6, H - 14)
            c.ell(x, y, rng.randrange(36, 84), rng.randrange(8, 16),
                  mix(base, hx("2e6e7d"), .55), esc)
            c.line([(x + 8, y + 5), (x + 30, y + 5)], hx("bfeaff"), 2)
        for _ in range(24):  # nenufares
            x, y = rng.randrange(W), rng.randrange(y0 + 8, H - 6)
            c.ell(x, y, 12, 5, hx("3d9e57"), hx("2a703d"))
    elif tipo == "ouro":
        for _ in range(48):
            x, y = rng.randrange(W), rng.randrange(y0 + 3, H - 4)
            c.ell(x, y, rng.randrange(4, 9), 3, mix(base, cla, rng.random()), esc)
    elif tipo == "areia_sub":
        for _ in range(50):
            x, y = rng.randrange(W), rng.randrange(y0 + 4, H - 4)
            c.ell(x, y, rng.randrange(4, 12), 3, mix(base, cla, rng.random()), esc)
    elif tipo in ("madeira", "tapete"):
        for lin in range(4):  # tabuas laterais com juntas deslocadas
            y = y0 + 14 + lin * 18
            c.line([(0, y), (W, y)], esc, 2)
            for col in range(6):
                px = col * 84 + (lin % 2) * 42
                c.line([(px, y - 14), (px, y)], mix(base, esc, .6), 2)
        if tipo == "tapete":  # faixa de tapete lateral continua
            c.d.rectangle([0, y0 + 8, W, y0 + 62], fill=base)
            c.d.rectangle([0, y0 + 8, W, y0 + 13], fill=det)
            c.d.rectangle([0, y0 + 57, W, y0 + 62], fill=det)
            for i in range(8):
                px = 30 + i * 60
                c.poly([(px, y0 + 22), (px + 16, y0 + 35), (px, y0 + 48),
                        (px - 16, y0 + 35)], mix(base, det, .45), esc)

# ---------- elementos reutilizaveis ----------
def el_arvore(c, x, y, s=1.0, cor_folha="3d8e3d", morta=False, neve=False):
    rng = c.rng
    tronco = hx("5e4630")
    c.poly([(x - 5 * s, y), (x - 3 * s, y - 34 * s), (x + 3 * s, y - 34 * s),
            (x + 6 * s, y)], tronco, shade(tronco, .6))
    c.line([(x, y - 26 * s), (x - 16 * s, y - 44 * s)], tronco, max(2, int(4 * s)))
    c.line([(x, y - 30 * s), (x + 17 * s, y - 48 * s)], tronco, max(2, int(4 * s)))
    if morta:
        for dx, dy in ((-16, -44), (17, -48), (0, -38)):
            c.line([(x + dx * s, y + dy * s), (x + dx * 1.7 * s, y + (dy - 16) * s)],
                   tronco, 2)
            c.line([(x + dx * 1.4 * s, y + (dy - 10) * s),
                    (x + dx * 2.0 * s, y + (dy - 14) * s)], tronco, 1)
        return
    folha, esc, cla = hx(cor_folha), shade(hx(cor_folha), .62), tint(hx(cor_folha), .28)
    for dx, dy, r in ((-20, -52, 22), (20, -54, 23), (0, -72, 27), (-8, -44, 20), (12, -42, 18)):
        c.ell(x + (dx - r) * s, y + (dy - r) * s, r * 2 * s, r * 2 * s, folha, esc)
    for _ in range(5):
        dx, dy = rng.randrange(-30, 31), rng.randrange(-92, -38)
        c.ell(x + dx * s, y + dy * s, 7 * s, 5 * s,
              cla if rng.random() < .6 else esc, esc)
    if neve:
        for dx, dy in ((-18, -70), (4, -94), (20, -72)):
            c.ell(x + (dx - 12) * s, y + (dy - 5) * s, 24 * s, 9 * s,
                  hx("f4f9ff"), hx("c2d5e6"))

def el_pinheiro(c, x, y, s=1.0, neve=False, cor="2e6e45"):
    tronco = hx("4a3524")
    c.rect(x - 3 * s, y - 14 * s, 6 * s, 14 * s, tronco, shade(tronco, .6))
    folha, esc = hx(cor), shade(hx(cor), .6)
    for i, (larg, alt) in enumerate(((52, 30), (42, 28), (30, 26))):
        yy = y - 10 * s - i * 20 * s
        c.poly([(x - larg / 2 * s, yy), (x, yy - alt * s), (x + larg / 2 * s, yy)],
               folha if i % 2 == 0 else shade(folha, 1.12), esc)
        if neve:
            c.poly([(x - larg / 4 * s, yy - alt * .52 * s), (x, yy - alt * s),
                    (x + larg / 4 * s, yy - alt * .52 * s)], hx("f4f9ff"), hx("c2d5e6"))

def el_casa(c, x, y, s=1.0, parede="e6d3ae", telhado="a84d35", neve=False,
            chamas=False, torta=False):
    rng = c.rng
    p, t = hx(parede), hx(telhado)
    larg, alt = 74 * s, 52 * s
    incl = 5 * s if torta else 0
    c.rect(x - larg / 2, y - alt, larg, alt, p, shade(p, .6))
    c.rect(x + larg / 2 - 12 * s, y - alt, 12 * s, alt, shade(p, .82), shade(p, .55))
    for i in range(3):  # vigas de madeira
        c.line([(x - larg / 2, y - alt + i * 17 * s), (x + larg / 2, y - alt + i * 17 * s)],
               shade(p, .72), 2)
    c.poly([(x - larg / 2 - 9 * s, y - alt), (x + incl, y - alt - 34 * s),
            (x + larg / 2 + 9 * s, y - alt)], t, shade(t, .55))
    c.poly([(x + incl, y - alt - 34 * s), (x + larg / 2 + 9 * s, y - alt),
            (x + larg / 2 - 8 * s, y - alt)], shade(t, .8), shade(t, .5))
    if neve:
        c.poly([(x - larg / 2 - 9 * s, y - alt - 2), (x + incl, y - alt - 36 * s),
                (x + larg / 2 + 9 * s, y - alt - 2), (x + larg / 2, y - alt - 8 * s),
                (x - larg / 2, y - alt - 8 * s)], hx("f4f9ff"), hx("c2d5e6"))
    c.rect(x + larg / 4, y - alt - 30 * s, 10 * s, 20 * s, hx("8e7a6a"), hx("5e4f42"))
    if not chamas:  # fumaca da chamine
        for i in range(3):
            c.ell(x + larg / 4 + i * 7 * s, y - alt - (42 + i * 11) * s,
                  (13 + i * 5) * s, (9 + i * 3) * s, (240, 244, 248, 150), (200, 208, 218, 120))
    c.rect(x - 8 * s, y - 30 * s, 16 * s, 30 * s, hx("6e4630"), hx("452a1c"))
    c.ell(x + 3 * s, y - 16 * s, 4, 4, hx("f2c94d"), hx("b8872e"))
    for dx in (-larg / 2 + 9 * s, larg / 2 - 22 * s):
        if rng.random() < 0.85:
            c.janela_luz(x + dx, y - alt + 13 * s, 13 * s, 16 * s)
        else:
            c.rect(x + dx, y - alt + 13 * s, 13 * s, 16 * s, hx("33507e"), hx("1c2c4a"))
    if chamas:
        for i in range(9):
            fx = x + rng.randrange(int(-larg / 2), int(larg / 2))
            fy = y - alt - rng.randrange(0, int(26 * s))
            alt_f = rng.randrange(18, 40) * s
            c.poly([(fx - 7 * s, fy), (fx, fy - alt_f), (fx + 7 * s, fy)],
                   hx("f27a26"), hx("c94d1a"))
            c.poly([(fx - 3.5 * s, fy), (fx, fy - alt_f * .62), (fx + 3.5 * s, fy)],
                   hx("ffd94d"), hx("f2a83d"))
        c.glow(x, y - alt - 12 * s, 52 * s, hx("ff9a3d"), 60)

def el_torre(c, x, y, s=1.0, parede="9db2cc", telhado="4a5f9e", espinhos=False,
             relogio=False, corujas=False):
    p, t = hx(parede), hx(telhado)
    larg, alt = 46 * s, 118 * s
    c.rect(x - larg / 2, y - alt, larg, alt, p, shade(p, .55))
    c.rect(x + larg / 6, y - alt, larg / 3, alt, shade(p, .8), shade(p, .5))
    for yy in range(int(y - alt + 16 * s), int(y - 8), int(18 * s)):
        c.line([(x - larg / 2, yy), (x + larg / 2, yy)], shade(p, .78), 1)
    c.rect(x - larg / 2 - 5 * s, y - alt - 8 * s, larg + 10 * s, 10 * s,
           shade(p, .9), shade(p, .55))
    if espinhos:
        for dx in (-larg / 2, 0, larg / 2):
            c.poly([(x + dx - 5 * s, y - alt - 6 * s), (x + dx, y - alt - 34 * s),
                    (x + dx + 5 * s, y - alt - 6 * s)], hx("2c2c38"), hx("14141c"))
    else:
        c.poly([(x - larg / 2 - 8 * s, y - alt - 6 * s), (x, y - alt - 46 * s),
                (x + larg / 2 + 8 * s, y - alt - 6 * s)], t, shade(t, .55))
        c.line([(x, y - alt - 46 * s), (x, y - alt - 60 * s)], hx("3d3633"), 2)
        c.poly([(x, y - alt - 60 * s), (x + 18 * s, y - alt - 55 * s),
                (x, y - alt - 49 * s)], hx("c93d4d"), hx("8e2433"))
    if relogio:
        cy = y - alt + 30 * s
        c.ell(x - 17 * s, cy - 17 * s, 34 * s, 34 * s, hx("f7ecd2"), hx("8e6e35"))
        c.ell(x - 14 * s, cy - 14 * s, 28 * s, 28 * s, hx("fff7e0"), hx("c9a85e"))
        for ang in range(0, 360, 30):
            r1, r2 = 11 * s, 13.5 * s
            c.line([(x + r1 * math.cos(math.radians(ang)), cy + r1 * math.sin(math.radians(ang))),
                    (x + r2 * math.cos(math.radians(ang)), cy + r2 * math.sin(math.radians(ang)))],
                   hx("5e4630"), 2)
        c.line([(x, cy), (x + 6 * s, cy - 8 * s)], hx("33302c"), 3)
        c.line([(x, cy), (x - 9 * s, cy + 3 * s)], hx("33302c"), 3)
    for i, wy in enumerate(range(int(y - alt + 52 * s), int(y - 26 * s), int(30 * s))):
        c.janela_luz(x - 5 * s + (8 * s if i % 2 else -6 * s), wy, 10 * s, 14 * s)
    c.poly([(x - 9 * s, y), (x - 9 * s, y - 24 * s), (x, y - 32 * s),
            (x + 9 * s, y - 24 * s), (x + 9 * s, y)], hx("452a1c"), hx("2c1a10"))
    if corujas:
        for dx, dy, s2 in ((-larg / 2 - 4, -alt - 16, .8), (larg / 2 + 2, -alt - 30, .65),
                           (-30, -alt - 66, .55), (38, -alt - 84, .5)):
            el_coruja(c, x + dx * s, y + dy * s, s2 * s)

def el_coruja(c, x, y, s=1.0):
    cor = hx("2c2c44")
    c.ell(x - 7 * s, y - 9 * s, 14 * s, 18 * s, cor, hx("14142a"))
    c.poly([(x - 7 * s, y - 8 * s), (x - 9 * s, y - 15 * s), (x - 2 * s, y - 10 * s)], cor, cor)
    c.poly([(x + 7 * s, y - 8 * s), (x + 9 * s, y - 15 * s), (x + 2 * s, y - 10 * s)], cor, cor)
    c.ell(x - 5 * s, y - 7 * s, 4 * s, 4 * s, hx("ffd94d"), hx("ffd94d"))
    c.ell(x + 1.5 * s, y - 7 * s, 4 * s, 4 * s, hx("ffd94d"), hx("ffd94d"))
    c.poly([(x - 14 * s, y - 2 * s), (x - 6 * s, y + 2 * s), (x - 13 * s, y + 6 * s)], cor, cor)
    c.poly([(x + 14 * s, y - 2 * s), (x + 6 * s, y + 2 * s), (x + 13 * s, y + 6 * s)], cor, cor)

def el_lampiao(c, x, y, s=1.0, cor_luz="ffd98a"):
    ferro = hx("2c3438")
    c.rect(x - 2 * s, y - 52 * s, 4 * s, 52 * s, ferro, hx("141a1e"))
    c.poly([(x - 9 * s, y - 60 * s), (x, y - 70 * s), (x + 9 * s, y - 60 * s)], ferro, ferro)
    c.glow(x, y - 52 * s, 22 * s, hx(cor_luz), 80)
    c.rect(x - 6 * s, y - 60 * s, 12 * s, 14 * s, hx(cor_luz), hx("8e6e35"))
    c.rect(x - 5 * s, y - 4 * s, 10 * s, 4 * s, ferro, ferro)

def el_cerca(c, x, y, s=1.0, ferro=False):
    cor = hx("2c2c38") if ferro else hx("8a6a45")
    for i in range(6):
        px = x - 42 * s + i * 17 * s
        c.rect(px, y - 26 * s, 4 * s, 26 * s, cor, shade(cor, .6))
        c.poly([(px, y - 26 * s), (px + 2 * s, y - 32 * s), (px + 4 * s, y - 26 * s)],
               cor, shade(cor, .6))
    for dy in (-20, -9):
        c.rect(x - 44 * s, y + dy * s, 92 * s, 4 * s, shade(cor, 1.1), shade(cor, .6))

def el_rochas(c, x, y, s=1.0, cor="7d7a72"):
    rng, base = c.rng, hx(cor)
    for dx, larg, alt in ((-26, 40, 24), (8, 48, 34), (34, 30, 18)):
        px = x + dx * s
        c.poly([(px - larg / 2 * s, y), (px - larg / 4 * s, y - alt * s),
                (px + larg / 5 * s, y - alt * 1.1 * s), (px + larg / 2 * s, y)],
               base, shade(base, .55))
        c.poly([(px - larg / 4 * s, y - alt * s), (px + larg / 5 * s, y - alt * 1.1 * s),
                (px + larg / 6 * s, y - alt * .4 * s)], tint(base, .22), shade(base, .6))
    for _ in range(5):
        c.ell(x + rng.randrange(-44, 45) * s, y - rng.randrange(2, 8) * s,
              rng.randrange(5, 11) * s, 4 * s, shade(base, 1.1), shade(base, .6))

def el_cristais(c, x, y, s=1.0, cor="57c9e6"):
    base = hx(cor)
    c.glow(x, y - 22 * s, 40 * s, base, 55)
    for dx, alt, larg, incl in ((-24, 34, 13, -8), (0, 58, 17, 0), (24, 42, 14, 9),
                                (-40, 22, 10, -12), (40, 26, 11, 12)):
        px = x + dx * s
        c.poly([(px - larg / 2 * s, y), (px + incl * s, y - alt * s),
                (px + larg / 2 * s, y)], base, shade(base, .5))
        c.poly([(px, y), (px + incl * s, y - alt * s), (px + larg / 2 * s, y)],
               shade(base, .72), shade(base, .5))
        c.line([(px + incl * s, y - alt * s), (px - larg / 5 * s, y - alt * .35 * s)],
               tint(base, .55), 2)

def el_bandeira(c, x, y, s=1.0, cor="c93d4d"):
    c.rect(x - 2 * s, y - 78 * s, 4 * s, 78 * s, hx("5e4630"), hx("3d2c1c"))
    c.ell(x - 4 * s, y - 84 * s, 8 * s, 8 * s, hx("f2c94d"), hx("b8872e"))
    base = hx(cor)
    c.poly([(x + 2 * s, y - 78 * s), (x + 34 * s, y - 72 * s), (x + 26 * s, y - 64 * s),
            (x + 34 * s, y - 56 * s), (x + 2 * s, y - 50 * s)], base, shade(base, .6))
    c.ell(x + 10 * s, y - 70 * s, 9 * s, 9 * s, hx("f2c94d"), shade(base, .7))

def el_tenda(c, x, y, s=1.0, cor="b84d3d"):
    base = hx(cor)
    c.poly([(x - 38 * s, y), (x, y - 46 * s), (x + 38 * s, y)], base, shade(base, .55))
    c.poly([(x, y - 46 * s), (x + 38 * s, y), (x + 12 * s, y)], shade(base, .8), shade(base, .5))
    c.poly([(x - 11 * s, y), (x, y - 28 * s), (x + 11 * s, y)], hx("2c1a12"), hx("180e08"))
    c.line([(x, y - 46 * s), (x, y - 58 * s)], hx("5e4630"), 2)
    c.poly([(x, y - 58 * s), (x + 16 * s, y - 54 * s), (x, y - 49 * s)],
           hx("f2c94d"), hx("b8872e"))

def el_catapulta(c, x, y, s=1.0):
    madeira, esc = hx("7a5636"), hx("4a3520")
    for dx in (-26, 22):
        c.ell(x + dx * s - 11 * s, y - 22 * s, 22 * s, 22 * s, madeira, esc)
        c.ell(x + dx * s - 4 * s, y - 15 * s, 8 * s, 8 * s, esc, esc)
    c.rect(x - 40 * s, y - 30 * s, 82 * s, 8 * s, madeira, esc)
    c.poly([(x - 30 * s, y - 30 * s), (x - 4 * s, y - 66 * s), (x + 4 * s, y - 66 * s),
            (x - 12 * s, y - 30 * s)], madeira, esc)
    c.poly([(x + 30 * s, y - 30 * s), (x + 2 * s, y - 66 * s), (x - 6 * s, y - 66 * s),
            (x + 14 * s, y - 30 * s)], shade(madeira, .85), esc)
    c.line([(x - 2 * s, y - 62 * s), (x + 44 * s, y - 96 * s)], madeira, max(3, int(6 * s)))
    c.ell(x + 36 * s, y - 104 * s, 18 * s, 14 * s, hx("6e6258"), hx("40382f"))
    c.line([(x - 2 * s, y - 62 * s), (x - 34 * s, y - 34 * s)], hx("d9c9a8"), 2)

def el_ponte(c, x, y, s=1.0, cor="9a948a", arcos=3, corda=False, cor_vao="24566e"):
    base = hx(cor)
    larg = 300 * s
    if corda:
        for lado in (-1, 1):
            c.rect(x + lado * larg / 2 - 4 * s, y - 52 * s, 8 * s, 52 * s,
                   hx("6e4630"), hx("452a1c"))
        pts = [(x - larg / 2 + i * larg / 12, y - 14 * s + 16 * s * math.sin(math.pi * i / 12))
               for i in range(13)]
        c.line([(px, py - 26 * s) for px, py in pts], hx("d9c9a8"), 3)
        c.line(pts, hx("8a6a45"), 5)
        for px, py in pts[::2]:
            c.line([(px, py - 26 * s), (px, py)], hx("d9c9a8"), 2)
            c.rect(px - 9 * s, py - 3 * s, 18 * s, 5 * s, hx("a87d4d"), hx("6e4f2c"))
        return
    c.rect(x - larg / 2, y - 34 * s, larg, 16 * s, base, shade(base, .55))
    c.rect(x - larg / 2, y - 42 * s, larg, 9 * s, tint(base, .18), shade(base, .6))
    for i in range(14):
        c.rect(x - larg / 2 + 6 * s + i * 21 * s, y - 52 * s, 7 * s, 11 * s,
               base, shade(base, .55))
    for i in range(arcos):
        cx = x - larg / 2 + larg * (i + .5) / arcos
        aw = larg / arcos * .62
        c.poly([(cx - aw / 2, y + 26 * s), (cx - aw / 2, y - 6 * s), (cx, y - 26 * s),
                (cx + aw / 2, y - 6 * s), (cx + aw / 2, y + 26 * s)],
               shade(base, .42), shade(base, .3))
        c.poly([(cx - aw / 2 + 5 * s, y + 26 * s), (cx - aw / 2 + 5 * s, y - 4 * s),
                (cx, y - 20 * s), (cx + aw / 2 - 5 * s, y - 4 * s),
                (cx + aw / 2 - 5 * s, y + 26 * s)], hx(cor_vao), shade(hx(cor_vao), .65))
    for i in range(arcos + 1):
        px = x - larg / 2 + larg * i / arcos
        c.rect(px - 8 * s, y - 20 * s, 16 * s, 48 * s, shade(base, .88), shade(base, .55))

def el_cachoeira(c, x, y, s=1.0, larg=64):
    rocha = hx("6e7d72")
    for lado in (-1, 1):
        c.poly([(x + lado * larg / 2 * s, y + 30 * s), (x + lado * larg / 2 * s, y - 118 * s),
                (x + lado * (larg / 2 + 58) * s, y - 96 * s),
                (x + lado * (larg / 2 + 74) * s, y + 30 * s)], rocha, shade(rocha, .55))
        c.poly([(x + lado * (larg / 2 + 58) * s, y - 96 * s),
                (x + lado * (larg / 2 + 74) * s, y + 30 * s),
                (x + lado * (larg / 2 + 34) * s, y + 30 * s)], shade(rocha, .8), shade(rocha, .5))
        for i in range(4):
            c.ell(x + lado * (larg / 2 + 16 + i * 13) * s - 9 * s, y - (104 - i * 5) * s,
                  18 * s, 10 * s, hx("4d8e4d"), hx("2e5e2e"))
    agua, espuma = hx("57b8e6"), hx("eaf8ff")
    c.rect(x - larg / 2 * s, y - 116 * s, larg * s, 146 * s, agua, hx("2e7da8"))
    rng = c.rng
    for i in range(9):
        fx = x - larg / 2 * s + 5 * s + i * (larg - 10) / 8 * s
        c.line([(fx, y - 112 * s), (fx + rng.randrange(-3, 4), y + 24 * s)],
               espuma if i % 2 else hx("a8e0f7"), 3)
    for i in range(7):
        c.ell(x - larg / 2 * s + i * larg / 6 * s - 12 * s, y + 16 * s, 26 * s, 14 * s,
              espuma, hx("a8d8ee"))
    c.ell(x - larg * .8 * s, y + 22 * s, larg * 1.6 * s, 20 * s,
          (220, 245, 255, 110), (220, 245, 255, 60))

def el_teia(c, x, y, s=1.0, aranha=False):
    cor = (235, 240, 245, 205)
    centro = (x, y - 52 * s)
    raios = []
    for ang in range(0, 360, 36):
        px = centro[0] + 52 * s * math.cos(math.radians(ang))
        py = centro[1] + 52 * s * math.sin(math.radians(ang)) * .92
        raios.append((px, py))
        c.line([centro, (px, py)], cor, 1)
    for f in (.3, .55, .8, 1.0):
        pts = [(centro[0] + (px - centro[0]) * f, centro[1] + (py - centro[1]) * f)
               for px, py in raios] + [raios[0]]
        pts = [(centro[0] + (px - centro[0]) * f, centro[1] + (py - centro[1]) * f)
               for px, py in raios]
        c.line(pts + [pts[0]], cor, 1)
    if aranha:
        el_aranha(c, centro[0], centro[1] + 6 * s, .8 * s)

def el_aranha(c, x, y, s=1.0):
    cor = hx("241f2e")
    for lado in (-1, 1):
        for i, (dx, dy, dy2) in enumerate(((16, -8, -20), (20, -2, -8), (20, 5, 8), (16, 10, 20))):
            c.line([(x + lado * 6 * s, y + (i * 4 - 6) * s),
                    (x + lado * dx * s, y + dy * s),
                    (x + lado * (dx + 12) * s, y + dy2 * s)], cor, max(2, int(3 * s)))
    c.ell(x - 13 * s, y - 11 * s, 26 * s, 22 * s, cor, hx("100d18"))
    c.ell(x - 7 * s, y - 16 * s, 14 * s, 13 * s, shade(cor, 1.35), hx("100d18"))
    for dx in (-4, 0, 4):
        c.ell(x + dx * s - 1.5, y - 11 * s, 3, 3, hx("ff4d4d"), hx("ff4d4d"))
    c.ell(x - 5 * s, y - 4 * s, 10 * s, 6 * s, hx("8e2e4d"), hx("5e1c33"))

def el_dragao_longe(c, x, y, s=1.0, cor="33283d"):
    base = hx(cor)
    c.poly([(x - 34 * s, y), (x - 6 * s, y - 7 * s), (x + 22 * s, y - 5 * s),
            (x + 40 * s, y + 2 * s), (x + 24 * s, y + 6 * s), (x - 8 * s, y + 7 * s),
            (x - 30 * s, y + 10 * s), (x - 44 * s, y + 16 * s)], base, shade(base, .7))
    c.poly([(x - 4 * s, y - 5 * s), (x - 26 * s, y - 34 * s), (x - 8 * s, y - 26 * s),
            (x + 2 * s, y - 36 * s), (x + 8 * s, y - 8 * s)], shade(base, 1.25), shade(base, .7))
    c.poly([(x + 12 * s, y - 5 * s), (x + 30 * s, y - 28 * s), (x + 34 * s, y - 12 * s),
            (x + 42 * s, y - 18 * s), (x + 30 * s, y + 2 * s)], shade(base, 1.1), shade(base, .7))
    c.poly([(x + 38 * s, y - 2 * s), (x + 54 * s, y - 8 * s), (x + 56 * s, y + 1 * s),
            (x + 42 * s, y + 5 * s)], base, shade(base, .7))
    c.poly([(x + 48 * s, y - 7 * s), (x + 44 * s, y - 15 * s), (x + 54 * s, y - 9 * s)], base, base)
    c.ell(x + 47 * s, y - 5 * s, 3.5, 3.5, hx("ffd94d"), hx("ffd94d"))

def el_tocha(c, x, y, s=1.0, cor_chama="ffb35c"):
    c.rect(x - 2.5 * s, y - 30 * s, 5 * s, 30 * s, hx("5e4630"), hx("3d2c1c"))
    c.poly([(x - 7 * s, y - 30 * s), (x + 7 * s, y - 30 * s), (x + 4 * s, y - 40 * s),
            (x - 4 * s, y - 40 * s)], hx("3d3633"), hx("211d1a"))
    c.glow(x, y - 48 * s, 26 * s, hx(cor_chama), 85)
    c.poly([(x - 7 * s, y - 40 * s), (x, y - 62 * s), (x + 7 * s, y - 40 * s)],
           hx("f27a26") if cor_chama == "ffb35c" else hx("57e68e"), hx("c94d1a"))
    c.poly([(x - 3.5 * s, y - 40 * s), (x, y - 54 * s), (x + 3.5 * s, y - 40 * s)],
           hx("ffe98a") if cor_chama == "ffb35c" else hx("d9ffb0"), hx("f2a83d"))

def el_armadura(c, x, y, s=1.0):
    aco, esc = hx("b8c4d2"), hx("5d6e80")
    c.rect(x - 16 * s, y - 6 * s, 32 * s, 6 * s, hx("5e4630"), hx("3d2c1c"))
    for dx in (-8, 3):
        c.rect(x + dx * s, y - 34 * s, 7 * s, 28 * s, aco, esc)
    c.poly([(x - 14 * s, y - 34 * s), (x - 12 * s, y - 66 * s), (x + 12 * s, y - 66 * s),
            (x + 14 * s, y - 34 * s)], aco, esc)
    c.poly([(x, y - 66 * s), (x + 12 * s, y - 66 * s), (x + 14 * s, y - 34 * s),
            (x, y - 34 * s)], shade(aco, .82), esc)
    c.ell(x - 6 * s, y - 58 * s, 12 * s, 14 * s, hx("f2c94d"), hx("b8872e"))
    for dx in (-19, 13):
        c.rect(x + dx * s, y - 64 * s, 7 * s, 30 * s, shade(aco, .9), esc)
        c.ell(x + dx * s - 1, y - 36 * s, 9 * s, 9 * s, aco, esc)
    c.ell(x - 10 * s, y - 88 * s, 20 * s, 24 * s, aco, esc)
    c.rect(x - 10 * s, y - 78 * s, 20 * s, 4 * s, hx("2c3438"), hx("141a1e"))
    for i in range(4):
        c.rect(x - 7 * s + i * 4 * s, y - 72 * s, 2 * s, 7 * s, esc, esc)
    c.poly([(x - 3 * s, y - 88 * s), (x + 3 * s, y - 104 * s), (x + 9 * s, y - 88 * s)],
           hx("c93d4d"), hx("8e2433"))
    # escudo + espada encostados
    c.poly([(x + 17 * s, y - 52 * s), (x + 33 * s, y - 52 * s), (x + 33 * s, y - 30 * s),
            (x + 25 * s, y - 18 * s), (x + 17 * s, y - 30 * s)], hx("8e2e3d"), hx("5e1c28"))
    c.poly([(x + 25 * s, y - 52 * s), (x + 33 * s, y - 52 * s), (x + 33 * s, y - 30 * s),
            (x + 25 * s, y - 18 * s)], hx("b84d5e"), hx("5e1c28"))
    c.ell(x + 21 * s, y - 44 * s, 8 * s, 8 * s, hx("f2c94d"), hx("b8872e"))
    c.line([(x - 22 * s, y - 58 * s), (x - 22 * s, y - 8 * s)], hx("d9e4ee"), 3)
    c.line([(x - 28 * s, y - 52 * s), (x - 16 * s, y - 52 * s)], hx("f2c94d"), 3)

def el_estante(c, x, y, s=1.0, larg=86, alt=104, frascos=False):
    madeira, esc = hx("6e4630"), hx("452a1c")
    c.rect(x - larg / 2 * s, y - alt * s, larg * s, alt * s, madeira, esc)
    c.rect(x - larg / 2 * s + 5 * s, y - alt * s + 5 * s, (larg - 10) * s, (alt - 10) * s,
           shade(madeira, .62), esc)
    rng = c.rng
    cores = ["c93d4d", "2e7da8", "3d9e57", "f2a83d", "7a4da8", "e6d9b0", "b84d7a"]
    prateleiras = 4
    for p in range(prateleiras):
        py = y - 8 * s - p * (alt - 16) / prateleiras * s
        c.rect(x - larg / 2 * s + 4 * s, py, (larg - 8) * s, 4 * s, madeira, esc)
        bx = x - larg / 2 * s + 8 * s
        while bx < x + larg / 2 * s - 12 * s:
            if frascos:
                cor = hx(rng.choice(cores))
                bw, bh = rng.randrange(9, 14) * s, rng.randrange(12, 20) * s
                c.glow(bx + bw / 2, py - bh / 2, 9 * s, cor, 34)
                c.rect(bx, py - bh, bw, bh, cor, shade(cor, .55))
                c.rect(bx + bw / 2 - 2 * s, py - bh - 5 * s, 4 * s, 5 * s,
                       shade(cor, .8), shade(cor, .5))
                c.ell(bx + 1.5 * s, py - bh + 2 * s, 3 * s, 5 * s, tint(cor, .5), tint(cor, .5))
                bx += bw + 3 * s
            else:
                bw, bh = rng.randrange(7, 12) * s, rng.randrange(16, 23) * s
                cor = hx(rng.choice(cores))
                if rng.random() < .08:
                    bx += 7 * s; continue
                c.rect(bx, py - bh, bw, bh, cor, shade(cor, .55))
                c.line([(bx + 1, py - bh + 4 * s), (bx + bw - 1, py - bh + 4 * s)],
                       hx("f2d964"), 1)
                bx += bw + 1.5 * s

def el_quadro(c, x, y, s=1.0, retrato=True):
    # y = centro
    c.rect(x - 24 * s, y - 32 * s, 48 * s, 64 * s, hx("b8872e"), hx("7a5a1c"))
    c.rect(x - 19 * s, y - 27 * s, 38 * s, 54 * s, hx("33455e"), hx("1c2c42"))
    if retrato:
        c.ell(x - 9 * s, y - 20 * s, 18 * s, 20 * s, hx("e6c39a"), hx("b8875e"))
        c.poly([(x - 16 * s, y + 24 * s), (x - 10 * s, y + 2 * s), (x + 10 * s, y + 2 * s),
                (x + 16 * s, y + 24 * s)], hx("5e2e4d"), hx("3d1c33"))
        c.poly([(x - 10 * s, y - 14 * s), (x, y - 26 * s), (x + 10 * s, y - 14 * s),
                (x + 6 * s, y - 20 * s), (x - 6 * s, y - 20 * s)], hx("4a3524"), hx("2c1f14"))
        c.ell(x - 5 * s, y - 12 * s, 3, 3, hx("2c2118"), hx("2c2118"))
        c.ell(x + 3 * s, y - 12 * s, 3, 3, hx("2c2118"), hx("2c2118"))
    else:
        c.ell(x - 12 * s, y - 18 * s, 16 * s, 16 * s, hx("ffe98a"), hx("f2b84d"))
        c.poly([(x - 18 * s, y + 24 * s), (x - 4 * s, y - 2 * s), (x + 8 * s, y + 14 * s),
                (x + 14 * s, y + 4 * s), (x + 18 * s, y + 24 * s)], hx("3d7a45"), hx("2a552f"))

def el_coluna(c, x, y, s=1.0, alt=150, cor="c9bda6"):
    base = hx(cor)
    c.rect(x - 11 * s, y - 10 * s, 22 * s, 10 * s, shade(base, .85), shade(base, .55))
    c.rect(x - 8 * s, y - alt * s, 16 * s, (alt - 10) * s, base, shade(base, .55))
    c.rect(x + 2 * s, y - alt * s, 6 * s, (alt - 10) * s, shade(base, .8), shade(base, .55))
    for dx in (-4, 0):
        c.line([(x + dx * s, y - alt * s + 8), (x + dx * s, y - 14 * s)], shade(base, .78), 1)
    c.rect(x - 12 * s, y - alt * s - 9 * s, 24 * s, 10 * s, shade(base, .92), shade(base, .55))
    c.ell(x - 7 * s, y - alt * s - 16 * s, 14 * s, 8 * s, shade(base, .85), shade(base, .55))

def el_arco_porta(c, x, y, s=1.0, larg=64, alt=104, cor="8e887a", dentro="241f2e"):
    base = hx(cor)
    c.poly([(x - larg / 2 * s, y), (x - larg / 2 * s, y - alt * .62 * s),
            (x, y - alt * s), (x + larg / 2 * s, y - alt * .62 * s),
            (x + larg / 2 * s, y)], base, shade(base, .5))
    il, ia = larg - 16, alt - 14
    c.poly([(x - il / 2 * s, y), (x - il / 2 * s, y - ia * .62 * s), (x, y - ia * s),
            (x + il / 2 * s, y - ia * .62 * s), (x + il / 2 * s, y)],
           hx(dentro), shade(base, .4))
    for i in range(5):  # aduelas do arco
        ang = math.radians(180 - i * 36)
        px = x + (larg / 2 - 4) * s * math.cos(ang)
        py = y - alt * .62 * s + (alt * .38) * s * math.sin(ang) * -1
        c.rect(px - 5 * s, py - 5 * s, 10 * s, 10 * s, tint(base, .15), shade(base, .55))

def el_bau(c, x, y, s=1.0):
    madeira, esc = hx("7a4a2a"), hx("4a2c18")
    c.rect(x - 30 * s, y - 26 * s, 60 * s, 26 * s, madeira, esc)
    c.poly([(x - 30 * s, y - 26 * s), (x - 24 * s, y - 42 * s), (x + 24 * s, y - 42 * s),
            (x + 30 * s, y - 26 * s)], shade(madeira, 1.12), esc)
    for dx in (-20, 14):
        c.rect(x + dx * s, y - 42 * s, 7 * s, 42 * s, hx("3d3633"), hx("211d1a"))
    c.rect(x - 7 * s, y - 32 * s, 14 * s, 16 * s, hx("f2c94d"), hx("b8872e"))
    c.ell(x - 3 * s, y - 27 * s, 6 * s, 7 * s, hx("5e4630"), hx("3d2c1c"))
    for i in range(6):
        c.ell(x - 26 * s + i * 9 * s, y - 3 * s, 7 * s, 4 * s, hx("f2d964"), hx("b8872e"))

def el_pilha_ouro(c, x, y, s=1.0):
    ouro = hx("e6c33d")
    c.poly([(x - 46 * s, y), (x - 18 * s, y - 30 * s), (x + 16 * s, y - 34 * s),
            (x + 46 * s, y)], ouro, hx("a88724"))
    c.poly([(x + 16 * s, y - 34 * s), (x + 46 * s, y), (x + 8 * s, y)], shade(ouro, .85),
           hx("a88724"))
    rng = c.rng
    for _ in range(24):
        px = x + rng.randrange(-42, 43) * s
        py = y - rng.randrange(2, 30) * s * (1 - abs(px - x) / (52 * s))
        c.ell(px, py, 7 * s, 4 * s, mix(ouro, hx("fff2a8"), rng.random()), hx("a88724"))
    for cor in ("c93d4d", "2e7da8", "3d9e57"):
        px = x + rng.randrange(-30, 31) * s
        c.poly([(px, y - 22 * s), (px + 5 * s, y - 14 * s), (px - 5 * s, y - 14 * s)],
               hx(cor), shade(hx(cor), .6))
    c.ell(x - 8 * s, y - 46 * s, 16 * s, 10 * s, hx("f2c94d"), hx("b8872e"))  # taca
    c.rect(x - 2 * s, y - 38 * s, 4 * s, 9 * s, hx("f2c94d"), hx("b8872e"))

def el_mesa(c, x, y, s=1.0, longa=False):
    madeira, esc = hx("7a5636"), hx("4a3520")
    larg = 190 if longa else 84
    c.rect(x - larg / 2 * s, y - 30 * s, larg * s, 8 * s, madeira, esc)
    c.rect(x - larg / 2 * s, y - 22 * s, larg * s, 5 * s, shade(madeira, .8), esc)
    for dx in (-larg / 2 + 8, larg / 2 - 14):
        c.rect(x + dx * s, y - 22 * s, 7 * s, 22 * s, esc, esc)
    if longa:  # bancos + pratos + velas
        c.rect(x - larg / 2 * s + 6, y - 12 * s, (larg - 12) * s, 6 * s, madeira, esc)
        for i in range(6):
            px = x - larg / 2 * s + 20 * s + i * 30 * s
            c.ell(px - 8 * s, y - 36 * s, 16 * s, 6 * s, hx("e8e2d2"), hx("a89e88"))
            if i % 2 == 0:
                el_vela(c, px + 12 * s, y - 30 * s, .55 * s)
    else:
        el_vela(c, x - 24 * s, y - 30 * s, .7 * s)
        c.ell(x + 6 * s, y - 38 * s, 22 * s, 9 * s, hx("e8e2d2"), hx("a89e88"))

def el_vela(c, x, y, s=1.0):
    c.rect(x - 3 * s, y - 16 * s, 6 * s, 16 * s, hx("f7ecd2"), hx("c9b088"))
    c.glow(x, y - 21 * s, 15 * s, hx("ffd98a"), 80)
    c.poly([(x - 3.5 * s, y - 16 * s), (x, y - 27 * s), (x + 3.5 * s, y - 16 * s)],
           hx("ffb35c"), hx("e67a2e"))

def el_candelabro(c, x, y, s=1.0):
    ouro = hx("c9a83d")
    c.rect(x - 3 * s, y - 58 * s, 6 * s, 58 * s, ouro, hx("8e7524"))
    c.ell(x - 14 * s, y - 5 * s, 28 * s, 7 * s, ouro, hx("8e7524"))
    for dx, dy in ((-22, -46), (0, -62), (22, -46)):
        c.line([(x, y - 44 * s), (x + dx * s, y + dy * s + 12 * s)], ouro, 3)
        el_vela(c, x + dx * s, y + dy * s + 12 * s, .8 * s)

# ---------- herois de tema ----------
def hero_estacao(c, x, y, s):
    el_casa(c, x - 40, y, 1.25, "d9b088", "5e4a6e")
    # marquise da plataforma + relogio + banco + placa em branco
    c.poly([(x - 120, y - 96), (x + 130, y - 96), (x + 112, y - 78), (x - 104, y - 78)],
           hx("7a3d4d"), hx("4d2433"))
    for dx in (-104, -30, 44, 112):
        c.rect(x + dx, y - 80, 6, 80, hx("4a3524"), hx("2c1f14"))
    c.ell(x + 62, y - 92, 30, 30, hx("f7ecd2"), hx("8e6e35"))
    c.line([(x + 77, y - 77), (x + 77, y - 87)], hx("33302c"), 3)
    c.line([(x + 77, y - 77), (x + 84, y - 73)], hx("33302c"), 3)
    c.rect(x + 30, y - 26, 74, 7, hx("8a6a45"), hx("5e4630"))
    c.rect(x + 36, y - 19, 6, 19, hx("5e4630"), hx("3d2c1c"))
    c.rect(x + 92, y - 19, 6, 19, hx("5e4630"), hx("3d2c1c"))
    c.rect(x - 132, y - 74, 46, 26, hx("33507e"), hx("1c2c4a"))  # placa sem texto
    c.rect(x - 127, y - 68, 36, 5, hx("f2d964"), hx("f2d964"))
    c.rect(x - 127, y - 59, 26, 5, hx("e8e2d2"), hx("e8e2d2"))

def hero_trem(c, x, y, s):
    rng = c.rng
    for i in range(5):  # fumaca
        c.ell(x - 96 + i * 16, y - 118 - i * 13, 30 + i * 9, 20 + i * 5,
              (245, 246, 248, 165), (205, 212, 220, 110))
    corpo, esc = hx("8e2e3d"), hx("571c28")
    # vagao atras
    c.rect(x + 62, y - 78, 118, 58, hx("2e5e6e"), hx("1a3d47"))
    c.poly([(x + 56, y - 78), (x + 186, y - 78), (x + 172, y - 94), (x + 70, y - 94)],
           hx("33302c"), hx("1c1a17"))
    for i in range(4):
        c.janela_luz(x + 74 + i * 27, y - 68, 17, 22)
    # locomotiva
    c.rect(x - 128, y - 66, 104, 40, corpo, esc)
    c.ell(x - 142, y - 70, 30, 48, shade(corpo, .8), esc)
    c.ell(x - 136, y - 62, 18, 32, hx("33302c"), hx("14120f"))
    c.glow(x - 128, y - 46, 20, hx("ffe98a"), 90)
    c.ell(x - 136, y - 54, 14, 14, hx("ffe98a"), hx("c9a83d"))
    c.poly([(x - 148, y - 20), (x - 118, y - 20), (x - 132, y - 2)], hx("c9a83d"), hx("8e7524"))
    c.rect(x - 116, y - 96, 20, 32, hx("33302c"), hx("14120f"))       # chamine
    c.poly([(x - 122, y - 96), (x - 90, y - 96), (x - 98, y - 84), (x - 114, y - 84)],
           hx("4a453f"), hx("2c2824"))
    c.ell(x - 82, y - 82, 26, 20, hx("c9a83d"), hx("8e7524"))          # domo
    c.rect(x - 34, y - 104, 62, 84, corpo, esc)                          # cabine
    c.poly([(x - 42, y - 104), (x + 36, y - 104), (x + 28, y - 118), (x - 34, y - 118)],
           hx("33302c"), hx("1c1a17"))
    c.janela_luz(x - 24, y - 96, 20, 26)
    c.janela_luz(x + 4, y - 96, 16, 26)
    c.rect(x - 140, y - 26, 322, 10, hx("33302c"), hx("14120f"))
    for dx, r in ((-104, 17), (-58, 24), (-6, 24), (92, 17), (150, 17)):
        c.ell(x + dx - r, y - 16 - r, r * 2, r * 2, hx("2c2824"), hx("100e0c"))
        c.ell(x + dx - r // 2, y - 16 - r // 2, r, r, hx("8e2e3d"), hx("571c28"))
        for ang in range(0, 360, 60):
            c.line([(x + dx, y - 16),
                    (x + dx + (r - 3) * math.cos(math.radians(ang)),
                     y - 16 + (r - 3) * math.sin(math.radians(ang)))], hx("c9c2b8"), 2)
    c.line([(x - 58, y - 16), (x - 6, y - 16)], hx("d9d2c2"), 4)

def hero_carro_voador(c, x, y, s):
    cx, cy = x + 10, 92
    for i in range(4):  # rastro de fumaca
        c.ell(cx - 118 - i * 22, cy + 6 + i * 4, 22 + i * 6, 13 + i * 3,
              (245, 246, 248, 140), (205, 212, 220, 90))
    corpo, esc = hx("57a8c9"), hx("2e6e8e")
    c.poly([(cx - 74, cy + 16), (cx - 70, cy - 8), (cx - 30, cy - 14), (cx + 34, cy - 12),
            (cx + 72, cy + 2), (cx + 76, cy + 16)], corpo, esc)
    c.poly([(cx - 38, cy - 12), (cx - 24, cy - 38), (cx + 22, cy - 38), (cx + 40, cy - 12)],
           shade(corpo, 1.1), esc)
    c.poly([(cx - 30, cy - 15), (cx - 19, cy - 34), (cx - 2, cy - 34), (cx - 2, cy - 15)],
           hx("cfeef7"), hx("7ab8cc"))
    c.poly([(cx + 3, cy - 15), (cx + 3, cy - 34), (cx + 19, cy - 34), (cx + 32, cy - 15)],
           hx("cfeef7"), hx("7ab8cc"))
    c.glow(cx + 74, cy + 6, 16, hx("ffe98a"), 80)
    c.ell(cx + 66, cy, 13, 13, hx("ffe98a"), hx("c9a83d"))
    c.rect(cx - 78, cy + 12, 158, 7, hx("d9e4ee"), hx("8ea4b5"))
    for dx in (-46, 44):
        c.ell(cx + dx - 15, cy + 12, 30, 30, hx("24262c"), hx("0e0f12"))
        c.ell(cx + dx - 7, cy + 20, 14, 14, hx("c9d4de"), hx("7d8e9e"))
    el_dragao_longe(c, 96, 58, .55, "4a3d5e")

def hero_ponte_bandeiras(c, x, y, s):
    el_ponte(c, x, y - 6, 1.0, "a89e8e", 3)
    for dx, cor in ((-120, "c93d4d"), (-40, "2e7da8"), (40, "c93d4d"), (120, "2e7da8")):
        el_bandeira(c, x + dx, y - 44, .72, cor)

def hero_ponte_dragoes(c, x, y, s):
    el_ponte(c, x, y - 2, 1.05, "8e8a96", 3)
    for dx in (-132, 132):  # estatuas de dragao nos pilares
        cor = hx("4d5e6e")
        c.rect(x + dx - 13, y - 58, 26, 58, cor, shade(cor, .55))
        c.poly([(x + dx - 16, y - 58), (x + dx - 4, y - 96), (x + dx + 16, y - 84),
                (x + dx + 10, y - 58)], cor, shade(cor, .55))
        c.poly([(x + dx - 4, y - 96), (x + dx + 22, y - 104), (x + dx + 14, y - 88)],
               cor, shade(cor, .55))
        c.poly([(x + dx - 8, y - 78), (x + dx - 34, y - 104), (x + dx - 16, y - 66)],
               shade(cor, 1.2), shade(cor, .55))
        c.ell(x + dx + 6, y - 96, 5, 5, hx("ffd94d"), hx("ffd94d"))
    el_dragao_longe(c, 130, 62, .8)
    el_dragao_longe(c, 352, 44, .6, "4a3d5e")

def hero_ponte_gigantes(c, x, y, s):
    # vale com nuvens embaixo + ponte colossal segurada por estatuas
    for i in range(6):
        c.ell(20 + i * 78, y + 34 + (i % 2) * 12, 96, 30, (240, 246, 250, 200),
              (200, 218, 232, 160))
    el_ponte(c, x, y - 26, 1.12, "b0a696", 2)
    for dx in (-118, 118):
        cor = hx("7d7466")
        c.ell(x + dx - 17, y - 128, 34, 38, cor, shade(cor, .55))       # cabeca
        c.poly([(x + dx - 24, y - 96), (x + dx + 24, y - 96), (x + dx + 18, y - 6),
                (x + dx - 18, y - 6)], cor, shade(cor, .55))             # torso
        c.line([(x + dx - 20, y - 88), (x + dx - 44, y - 58)], cor, 13)  # bracos
        c.line([(x + dx + 20, y - 88), (x + dx + 44, y - 58)], cor, 13)
        c.ell(x + dx - 10, y - 116, 6, 6, shade(cor, .5), shade(cor, .5))
        c.ell(x + dx + 5, y - 116, 6, 6, shade(cor, .5), shade(cor, .5))
        c.line([(x + dx - 8, y - 102), (x + dx + 8, y - 102)], shade(cor, .5), 3)
        for i in range(4):
            c.ell(x + dx - 20 + i * 11, y - 138, 13, 12, hx("4d8e4d"), hx("2e5e2e"))

def hero_cachoeira_ponte(c, x, y, s):
    el_cachoeira(c, x - 96, y - 8, .92, 54)
    el_cachoeira(c, x + 104, y - 16, .78, 44)
    el_ponte(c, x, y + 16, .92, "a89e8e", 2)

def hero_cachoeira_alvos(c, x, y, s):
    el_cachoeira(c, x + 30, y - 6, 1.0, 66)
    el_torre(c, x - 128, y + 6, .62, "a89e8e", "6e5636")
    for dx in (-64, 128):
        el_alvo(c, x + dx, y + 14, .9)

def el_alvo(c, x, y, s=1.0):
    c.line([(x, y), (x - 12 * s, y - 34 * s)], hx("6e4630"), 4)
    c.line([(x, y), (x + 12 * s, y - 34 * s)], hx("6e4630"), 4)
    for r, cor in ((24, "f2ead2"), (18, "2c2c38"), (12, "f2ead2"), (7, "c93d4d")):
        c.ell(x - r * s, y - 58 * s - r * s, r * 2 * s, r * 2 * s, hx(cor), hx("8e887a"))
    c.line([(x + 3, y - 58 * s), (x + 26 * s, y - 74 * s)], hx("8a6a45"), 2)
    c.poly([(x + 26 * s, y - 74 * s), (x + 34 * s, y - 80 * s), (x + 33 * s, y - 70 * s)],
           hx("c93d4d"), hx("8e2433"))

def hero_aros_voo(c, x, y, s):
    for dx, alt, r in ((-96, 108, 17), (0, 138, 21), (96, 108, 17)):
        c.rect(x + dx - 3, y - alt, 6, alt, hx("8e887a"), hx("5d594f"))
        c.d.ellipse([x + dx - r, y - alt - r * 2, x + dx + r, y - alt],
                    outline=hx("f2c94d"), width=5)
        c.d.ellipse([x + dx - r, y - alt - r * 2, x + dx + r, y - alt],
                    outline=hx("fff2a8"), width=2)
        el_bandeira(c, x + dx + 26, y, .55, "2e7da8" if dx else "c93d4d")

def hero_loja_doces(c, x, y, s):
    el_casa(c, x, y, 1.3, "f7d9e6", "b84d7a")
    for i in range(7):  # toldo listrado
        cor = hx("e65e8e") if i % 2 == 0 else hx("fff2f7")
        c.poly([(x - 56 + i * 16, y - 58), (x - 40 + i * 16, y - 58),
                (x - 36 + i * 16, y - 40), (x - 52 + i * 16, y - 40)], cor, shade(cor, .7))
        c.ell(x - 52 + i * 16, y - 44, 16, 9, cor, shade(cor, .7))
    c.rect(x - 48, y - 38, 96, 34, hx("fff2d9"), hx("b8875e"))  # vitrine
    rng = c.rng
    for i in range(6):  # potes de doces
        cor = hx(rng.choice(["e65e8e", "57c9e6", "f2a83d", "7dc95e", "b87ae6"]))
        px = x - 42 + i * 15
        c.rect(px, y - 30, 12, 24, mix(cor, hx("ffffff"), .35), shade(cor, .6))
        for j in range(4):
            c.ell(px + 2 + (j % 2) * 5, y - 26 + j * 5, 5, 5, cor, shade(cor, .65))
        c.ell(px, y - 35, 12, 7, hx("c9a83d"), hx("8e7524"))
    for dx, cor in ((-84, "e65e8e"), (84, "57c9e6")):  # pirulitos gigantes
        c.line([(x + dx, y), (x + dx, y - 62)], hx("ffffff"), 5)
        for r, cc in ((24, cor), (17, "ffffff"), (11, cor), (5, "ffffff")):
            c.ell(x + dx - r, y - 62 - r, r * 2, r * 2, hx(cc), shade(hx(cor), .65))

def hero_cabana(c, x, y, s):
    el_casa(c, x, y, 1.2, "a87d5e", "5e4630")
    el_teia(c, x - 62, y - 30, .62)
    el_teia(c, x + 66, y - 58, .5, aranha=True)
    el_lampiao(c, x + 58, y, .8)

def hero_casa_assombrada(c, x, y, s):
    el_casa(c, x, y, 1.35, "6e7086", "2c2c44", torta=True)
    el_torre(c, x + 74, y, .78, "5d6076", "24243d")
    for dx, dy in ((-30, -78), (18, -64)):  # janelas tortas acesas
        c.poly([(x + dx, y + dy), (x + dx + 15, y + dy + 4), (x + dx + 13, y + dy + 22),
                (x + dx - 2, y + dy + 18)], hx("a8ffb0"), hx("4d8e57"))
    el_teia(c, x - 76, y - 66, .5)

def hero_casas_chamas(c, x, y, s):
    el_casa(c, x - 86, y, 1.05, "a87d5e", "6e4630", chamas=True)
    el_casa(c, x + 30, y, 1.25, "c9a87a", "7a4a2a", chamas=True)
    el_casa(c, x + 128, y, .9, "8a6a4d", "5e3d24", chamas=True)

def hero_casas_nevada(c, x, y, s):
    el_casa(c, x - 92, y, 1.0, "e6d3ae", "a84d35", neve=True)
    el_casa(c, x + 6, y, 1.22, "d9e4ee", "4a5f9e", neve=True)
    el_casa(c, x + 104, y, .92, "f2d9c2", "8e3d4d", neve=True)

def hero_casas_chuva(c, x, y, s):
    el_casa(c, x - 94, y, 1.0, "c9b8a0", "5d6e80")
    el_casa(c, x + 2, y, 1.24, "d9c9ae", "7a4a3d")
    el_casa(c, x + 102, y, .94, "b8c4cc", "4a5f6e")
    for dx in (-60, 30, 110):  # pocacas com reflexo
        c.ell(x + dx - 30, y + 16, 60, 11, hx("7ab8d9"), hx("4d8eb5"))
        c.line([(x + dx - 16, y + 20), (x + dx + 14, y + 20)], hx("d9f2ff"), 2)

def hero_arvore_viva(c, x, y, s, velha=False):
    tronco, esc = hx("6e4f33"), hx("452f1c")
    c.poly([(x - 30, y), (x - 18, y - 92), (x + 18, y - 92), (x + 32, y)], tronco, esc)
    for dx in (-44, -20, 24, 48):  # raizes
        c.poly([(x + dx * .4, y - 14), (x + dx, y), (x + dx * .4 + 12, y)], tronco, esc)
    for dx, dy in ((-70, -138), (72, -142), (-34, -160), (38, -164)):
        c.line([(x, y - 88), (x + dx, y + dy)], tronco, 11)
        c.line([(x + dx, y + dy), (x + dx * 1.35, y + dy - 22)], tronco, 6)
    folha = hx("4d8e35") if not velha else hx("5d7a45")
    for dx, dy, r in ((-78, -148, 40), (80, -152, 42), (0, -176, 48), (-38, -128, 34),
                      (42, -130, 34)):
        c.ell(x + dx - r, y + dy - r, r * 2, r * 2, folha, shade(folha, .6))
    rng = c.rng
    for _ in range(30):
        dx, dy = rng.randrange(-105, 106), rng.randrange(-205, -105)
        c.ell(x + dx, y + dy, 9, 6, tint(folha, .3) if rng.random() < .6 else shade(folha, .7),
              shade(folha, .6))
    if velha:
        for dx in (-52, 30, 66):  # musgo pendurado
            c.line([(x + dx, y - 132), (x + dx + 4, y - 96)], hx("7a9e5e"), 4)
        return
    # rosto de nos no tronco (arvore viva)
    for dx in (-11, 11):
        c.ell(x + dx - 6, y - 76, 12, 9, hx("2c1f12"), hx("180f08"))
        c.ell(x + dx - 2, y - 74, 4, 4, hx("ffd94d"), hx("ffd94d"))
    c.poly([(x - 13, y - 44), (x + 13, y - 44), (x + 6, y - 30), (x - 6, y - 30)],
           hx("2c1f12"), hx("180f08"))
    c.line([(x - 16, y - 84), (x - 4, y - 80)], esc, 4)
    c.line([(x + 16, y - 84), (x + 4, y - 80)], esc, 4)

def hero_tuneis(c, x, y, s):
    for dx, sc in ((-104, .95), (0, 1.25), (104, .95)):
        el_arvore(c, x + dx, y, sc * 1.15, "2e7a3d")
        # boca do tunel no tronco
        c.poly([(x + dx - 13 * sc, y), (x + dx - 13 * sc, y - 34 * sc),
                (x + dx, y - 48 * sc), (x + dx + 13 * sc, y - 34 * sc),
                (x + dx + 13 * sc, y)], hx("1c140c"), hx("0e0a06"))
        c.glow(x + dx, y - 24 * sc, 14 * sc, hx("a8ffb0"), 40)
        c.ell(x + dx - 3, y - 28 * sc, 6, 6, hx("d9ffb0"), hx("8ee68e"))

def hero_portao_gargulas(c, x, y, s):
    pedra = hx("7d7a8e")
    for dx in (-86, 86):
        c.rect(x + dx - 17, y - 118, 34, 118, pedra, shade(pedra, .55))
        c.rect(x + dx - 22, y - 128, 44, 12, shade(pedra, 1.12), shade(pedra, .55))
        # gargula agachada
        g = hx("5d5a6e")
        c.ell(x + dx - 13, y - 152, 26, 26, g, shade(g, .55))
        c.poly([(x + dx - 12, y - 148), (x + dx - 34, y - 166), (x + dx - 24, y - 134)],
               shade(g, 1.15), shade(g, .55))
        c.poly([(x + dx + 12, y - 148), (x + dx + 34, y - 166), (x + dx + 24, y - 134)],
               shade(g, 1.15), shade(g, .55))
        for hx_ in (-8, 6):
            c.poly([(x + dx + hx_, y - 150), (x + dx + hx_ + 3, y - 162),
                    (x + dx + hx_ + 6, y - 150)], g, shade(g, .55))
        c.ell(x + dx - 7, y - 144, 4, 4, hx("ff6e4d"), hx("ff6e4d"))
        c.ell(x + dx + 3, y - 144, 4, 4, hx("ff6e4d"), hx("ff6e4d"))
        el_lampiao(c, x + dx, y, .72)
    # portao de ferro entreaberto
    for lado in (-1, 1):
        gx = x + lado * 8
        for i in range(6):
            px = gx + lado * i * 11
            c.rect(px - 2, y - 104 + i * 2, 4, 104 - i * 2, hx("2c2c38"), hx("14141c"))
            c.poly([(px - 3, y - 104 + i * 2), (px, y - 116 + i * 2), (px + 3, y - 104 + i * 2)],
                   hx("2c2c38"), hx("14141c"))
        c.rect(min(gx, gx + lado * 60), y - 84, 62, 6, hx("3d3d4d"), hx("1c1c28"))
        c.rect(min(gx, gx + lado * 60), y - 34, 62, 6, hx("3d3d4d"), hx("1c1c28"))
    c.poly([(x - 86, y - 118), (x, y - 146), (x + 86, y - 118), (x + 86, y - 106),
            (x, y - 132), (x - 86, y - 106)], pedra, shade(pedra, .55))

def hero_portao_negro(c, x, y, s, demonio=False):
    pedra = hx("3d3a44") if not demonio else hx("5e3d33")
    c.rect(x - 170, y - 96, 340, 96, pedra, shade(pedra, .5))
    for dx in range(-170, 171, 24):
        c.poly([(x + dx, y - 96), (x + dx + 8, y - 122), (x + dx + 16, y - 96)],
               pedra, shade(pedra, .5))
    el_arco_porta(c, x, y, 1.55, 84, 118, "2c2833", "120e18")
    for dx in (-30, 30):  # portas de ferro com rebites
        c.rect(x + dx - 26, y - 96, 52, 96, hx("24222c"), hx("100e14"))
        for ry in range(int(y - 84), int(y - 8), 18):
            for rx in (-16, 0, 16):
                c.ell(x + dx + rx - 3, ry, 6, 6, hx("6e6a7a"), hx("3d3a44"))
    c.glow(x, y - 118, 30, hx("ff6e3d"), 55)
    c.ell(x - 11, y - 129, 22, 22, hx("ff8a3d"), hx("c94d1a"))  # olho de fogo do portao
    c.ell(x - 4, y - 122, 8, 8, hx("2c1008"), hx("2c1008"))
    if demonio:
        g = hx("7a3524")
        for lado in (-1, 1):  # chifres + asas da estatua
            c.poly([(x + lado * 34, y - 128), (x + lado * 78, y - 168),
                    (x + lado * 52, y - 116)], g, shade(g, .55))
            c.poly([(x + lado * 40, y - 104), (x + lado * 118, y - 142),
                    (x + lado * 96, y - 92), (x + lado * 128, y - 84),
                    (x + lado * 48, y - 66)], shade(g, .8), shade(g, .5))
        c.ell(x - 20, y - 148, 40, 36, g, shade(g, .55))
        c.ell(x - 12, y - 136, 6, 6, hx("ffd94d"), hx("ffd94d"))
        c.ell(x + 7, y - 136, 6, 6, hx("ffd94d"), hx("ffd94d"))

def hero_muralha(c, x, y, s):
    pedra = hx("8e94a0")
    c.rect(x - 190, y - 104, 380, 104, pedra, shade(pedra, .55))
    c.rect(x - 190, y - 104, 380, 14, tint(pedra, .16), shade(pedra, .55))
    for dx in range(-186, 187, 28):
        c.rect(x + dx, y - 122, 16, 19, pedra, shade(pedra, .55))
    rng = c.rng
    for lin in range(4):
        yy = y - 78 + lin * 22
        c.line([(x - 190, yy), (x + 190, yy)], shade(pedra, .78), 2)
        for col in range(9):
            px = x - 170 + col * 42 + (lin % 2) * 20
            c.line([(px, yy), (px, yy + 22)], shade(pedra, .78), 2)
    el_arco_porta(c, x, y, 1.1, 66, 92, "6e7480", "1c1a24")
    for dx in (-120, 120):
        el_bandeira(c, x + dx, y - 104, .8, "2e5e8e")
        c.janela_luz(x + dx - 30, y - 66, 9, 13)

def hero_arena(c, x, y, s):
    # circulo de duelo de pedra + obeliscos + cristais
    c.ell(x - 132, y + 2, 264, 52, hx("6e6478"), hx("453d52"))
    c.ell(x - 108, y + 8, 216, 40, hx("857a94"), hx("554a66"))
    c.ell(x - 62, y + 15, 124, 26, hx("9a8eb0"), hx("65587a"))
    for ang in range(0, 360, 30):
        px = x + 118 * math.cos(math.radians(ang))
        py = y + 27 + 21 * math.sin(math.radians(ang))
        c.ell(px - 5, py - 4, 10, 8, hx("c9b8e6"), hx("7a68a8"))
        c.glow(px, py, 10, hx("b87ae6"), 42)
    for dx in (-148, 148):
        c.poly([(x + dx - 13, y), (x + dx - 8, y - 104), (x + dx, y - 124),
                (x + dx + 8, y - 104), (x + dx + 13, y)], hx("4d445e"), hx("2c2638"))
        c.glow(x + dx, y - 88, 18, hx("b87ae6"), 60)
        c.ell(x + dx - 5, y - 94, 10, 12, hx("d9b8ff"), hx("8e5ec9"))
    el_bandeira(c, x - 104, y - 6, .9, "5e2e8e")
    el_bandeira(c, x + 104, y - 6, .9, "5e2e8e")

def hero_vulcao(c, x, y, s):
    rocha = hx("5e4038")
    c.poly([(x - 168, y + 8), (x - 44, y - 138), (x + 44, y - 138), (x + 168, y + 8)],
           rocha, shade(rocha, .55))
    c.poly([(x, y - 138), (x + 44, y - 138), (x + 168, y + 8), (x + 30, y + 8)],
           shade(rocha, .78), shade(rocha, .5))
    c.ell(x - 48, y - 150, 96, 24, hx("3d2620"), hx("241512"))
    c.ell(x - 38, y - 146, 76, 17, hx("ff7a26"), hx("c94d1a"))
    c.ell(x - 24, y - 143, 48, 11, hx("ffd94d"), hx("f2a83d"))
    c.glow(x, y - 140, 62, hx("ff8a3d"), 65)
    rng = c.rng
    for dx in (-30, -8, 18, 36):  # rios de lava descendo
        pts = [(x + dx, y - 136)]
        px, py = x + dx, y - 136
        for i in range(5):
            px += rng.randrange(-9, 14) + (6 if dx > 0 else -6); py += 27
            pts.append((px, py))
        c.line(pts, hx("e65e1a"), 7); c.line(pts, hx("ffb35c"), 3)
    for i in range(4):  # fumaca/cinza
        c.ell(x - 30 + i * 22, y - 176 - i * 12, 52 + i * 16, 24 + i * 6,
              (90, 78, 84, 175), (60, 50, 58, 130))
    for _ in range(16):
        px, py = x + rng.randrange(-52, 53), y - rng.randrange(150, 196)
        c.ell(px, py, 5, 5, hx("ffb35c"), hx("e65e1a"))

def hero_escadaria(c, x, y, s, infinita=False):
    pedra, esc = hx("c9bda6"), hx("8e7d63")
    if infinita:
        # escadas em varias direcoes entre arcos
        for (x0, y0, dx, dy, n) in ((-150, -8, 13, -11, 9), (150, -8, -13, -11, 9),
                                    (-40, -118, 13, -9, 7), (120, -150, -12, 8, 6)):
            for i in range(n):
                px, py = x + x0 + dx * i, y + y0 + dy * i
                c.rect(px - 16, py, 32, 8, pedra, esc)
                c.rect(px - 16, py + 8, 32, 4, shade(pedra, .8), esc)
        el_arco_porta(c, x, y, .9, 56, 92, "8e7ab8", "241a3d")
        el_candelabro(c, x - 86, y, .8); el_candelabro(c, x + 86, y, .8)
        return
    # escadaria bifurcada classica
    for lado in (-1, 1):
        for i in range(9):
            px = x + lado * (26 + i * 15)
            py = y - 8 - i * 11
            c.rect(min(px, px + lado * 17), py, 17, 9, pedra, esc)
            if y - py - 9 > 0:
                c.rect(min(px, px + lado * 17), py + 9, 17, y - py - 9,
                       shade(pedra, .82), esc)
        c.line([(x + lado * 22, y - 34), (x + lado * 158, y - 128)], hx("6e4630"), 6)
        for i in range(5):
            px = x + lado * (36 + i * 30); py = y - 42 - i * 22
            c.rect(px - 3, py, 6, 26, hx("8a6a45"), hx("5e4630"))
            c.ell(px - 5, py - 8, 10, 10, hx("f2c94d"), hx("b8872e"))
    c.rect(x - 168, y - 112, 336, 12, pedra, esc)      # patamar
    c.rect(x - 30, y - 62, 60, 62, hx("8e2e3d"), hx("5e1c28"))  # tapete central
    el_quadro(c, x, y - 152, 1.05)
    el_candelabro(c, x - 52, y, .85); el_candelabro(c, x + 52, y, .85)

def hero_biblioteca(c, x, y, s):
    el_estante(c, x - 104, y, 1.18, 104, 132)
    el_estante(c, x + 104, y, 1.18, 104, 132)
    el_estante(c, x, y, 1.3, 96, 146)
    el_mesa(c, x, y + 16, .95)
    el_vela(c, x - 30, y - 14, .8); el_vela(c, x + 30, y - 14, .8)

def hero_sala_espelho(c, x, y, s):
    ouro = hx("c9a83d")
    c.poly([(x - 52, y), (x - 52, y - 96), (x, y - 138), (x + 52, y - 96), (x + 52, y)],
           ouro, hx("8e7524"))
    c.poly([(x - 42, y - 4), (x - 42, y - 92), (x, y - 126), (x + 42, y - 92), (x + 42, y - 4)],
           hx("b8d9e6"), hx("6e9eb5"))
    c.poly([(x - 42, y - 4), (x - 12, y - 110), (x + 8, y - 118), (x - 16, y - 4)],
           (255, 255, 255, 105), (255, 255, 255, 0))
    c.glow(x, y - 70, 56, hx("cfeaff"), 42)
    c.ell(x - 16, y - 92, 32, 32, (255, 244, 200, 90), (255, 244, 200, 40))
    for dx in (-52, 52):
        c.ell(x + dx - 7, y - 104, 14, 14, ouro, hx("8e7524"))
    c.rect(x - 62, y - 8, 124, 9, ouro, hx("8e7524"))

def hero_chaves(c, x, y, s):
    el_arco_porta(c, x, y, 1.25, 76, 122, "7d7466", "33241a")
    c.rect(x - 30, y - 92, 60, 92, hx("5e4630"), hx("3d2c1c"))
    for i in range(4):
        c.line([(x - 30 + i * 20, y - 92), (x - 30 + i * 20, y)], hx("452f1c"), 3)
    c.ell(x + 14, y - 50, 11, 11, hx("f2c94d"), hx("b8872e"))
    rng = c.rng
    for i in range(11):  # chaves voadoras com asinhas
        px = x + rng.randrange(-150, 151); py = y - rng.randrange(96, 168)
        if abs(px - x) < 44 and py > y - 130:
            px += 80
        cor = hx("f2c94d") if i % 3 else hx("c9d4de")
        c.ell(px - 6, py - 6, 12, 12, cor, shade(cor, .6))
        c.ell(px - 3, py - 3, 6, 6, hx("4a4038"), hx("4a4038"))
        c.line([(px + 5, py + 3), (px + 20, py + 12)], cor, 4)
        c.line([(px + 16, py + 9), (px + 16, py + 17)], cor, 3)
        c.line([(px + 20, py + 12), (px + 20, py + 19)], cor, 3)
        c.poly([(px - 4, py - 6), (px - 18, py - 16), (px - 8, py - 2)],
               (255, 255, 255, 190), (200, 220, 235, 160))
        c.poly([(px + 2, py - 7), (px + 4, py - 20), (px + 10, py - 6)],
               (255, 255, 255, 190), (200, 220, 235, 160))

def hero_xadrez(c, x, y, s):
    def peca(px, py, sc, cor, tipo):
        base, esc = hx(cor), shade(hx(cor), .55)
        c.poly([(px - 20 * sc, py), (px - 13 * sc, py - 12 * sc), (px + 13 * sc, py - 12 * sc),
                (px + 20 * sc, py)], base, esc)
        if tipo == "torre":
            c.rect(px - 13 * sc, py - 62 * sc, 26 * sc, 50 * sc, base, esc)
            for i in range(3):
                c.rect(px - 15 * sc + i * 11 * sc, py - 76 * sc, 9 * sc, 15 * sc, base, esc)
            c.rect(px - 15 * sc, py - 64 * sc, 30 * sc, 7 * sc, shade(base, .85), esc)
        elif tipo == "cavalo":
            c.poly([(px - 13 * sc, py - 12 * sc), (px - 10 * sc, py - 52 * sc),
                    (px + 2 * sc, py - 74 * sc), (px + 8 * sc, py - 62 * sc),
                    (px + 24 * sc, py - 50 * sc), (px + 20 * sc, py - 38 * sc),
                    (px + 6 * sc, py - 40 * sc), (px + 12 * sc, py - 12 * sc)], base, esc)
            c.ell(px + 2 * sc, py - 60 * sc, 5 * sc, 5 * sc, esc, esc)
            for i in range(4):
                c.poly([(px - 10 * sc, py - (52 - i * 9) * sc),
                        (px - 20 * sc, py - (46 - i * 9) * sc),
                        (px - 9 * sc, py - (42 - i * 9) * sc)], shade(base, .8), esc)
        elif tipo == "rei":
            c.poly([(px - 14 * sc, py - 12 * sc), (px - 9 * sc, py - 58 * sc),
                    (px + 9 * sc, py - 58 * sc), (px + 14 * sc, py - 12 * sc)], base, esc)
            c.ell(px - 11 * sc, py - 76 * sc, 22 * sc, 20 * sc, base, esc)
            c.rect(px - 2.5 * sc, py - 94 * sc, 5 * sc, 18 * sc, hx("f2c94d"), hx("b8872e"))
            c.rect(px - 8 * sc, py - 89 * sc, 16 * sc, 5 * sc, hx("f2c94d"), hx("b8872e"))
        else:  # peao
            c.poly([(px - 11 * sc, py - 12 * sc), (px - 7 * sc, py - 36 * sc),
                    (px + 7 * sc, py - 36 * sc), (px + 11 * sc, py - 12 * sc)], base, esc)
            c.ell(px - 10 * sc, py - 56 * sc, 20 * sc, 20 * sc, base, esc)
    peca(x - 128, y + 8, 1.05, "3d3a44", "torre")
    peca(x + 128, y + 8, 1.05, "e8e2d2", "torre")
    peca(x - 58, y + 20, 1.2, "e8e2d2", "cavalo")
    peca(x + 58, y + 20, 1.2, "3d3a44", "rei")
    peca(x, y - 6, .8, "e8e2d2", "peao")
    peca(x - 168, y - 16, .62, "e8e2d2", "peao")
    peca(x + 168, y - 16, .62, "3d3a44", "peao")

def hero_basilisco(c, x, y, s):
    # camara com serpente gigante enrolada (estatua viva de cenario)
    corpo, esc, barriga = hx("3d7a4d"), hx("244d30"), hx("c9d9a8")
    for i, (larg, alt, dy) in enumerate(((190, 44, 0), (150, 40, -30), (104, 36, -56))):
        c.ell(x - larg / 2, y - alt + dy, larg, alt, corpo if i % 2 == 0 else shade(corpo, 1.1), esc)
        for j in range(7):
            px = x - larg / 2 + 16 + j * (larg - 32) / 6
            c.line([(px, y + dy - 6), (px + 8, y - alt + dy + 8)], esc, 3)
    # pescoco erguido + cabeca
    pts = [(x + 34, y - 66), (x + 58, y - 104), (x + 52, y - 138)]
    c.line(pts, corpo, 34); c.line(pts, shade(corpo, 1.12), 20)
    for i in range(5):
        py = y - 78 - i * 15
        c.line([(x + 40 + i * 3, py), (x + 62 + i * 2, py - 6)], barriga, 4)
    c.poly([(x + 30, y - 152), (x + 66, y - 162), (x + 92, y - 146), (x + 84, y - 132),
            (x + 44, y - 130)], corpo, esc)
    c.poly([(x + 44, y - 130), (x + 84, y - 132), (x + 72, y - 122), (x + 48, y - 121)],
           shade(corpo, .8), esc)
    for dx in (62, 74):  # presas
        c.poly([(x + dx, y - 132), (x + dx + 4, y - 132), (x + dx + 2, y - 120)],
               hx("ffffff"), hx("c9c2b8"))
    c.line([(x + 88, y - 138), (x + 108, y - 136)], hx("c93d4d"), 3)
    c.line([(x + 108, y - 136), (x + 116, y - 142)], hx("c93d4d"), 2)
    c.line([(x + 108, y - 136), (x + 116, y - 130)], hx("c93d4d"), 2)
    c.glow(x + 58, y - 148, 16, hx("ffd94d"), 80)
    c.ell(x + 52, y - 154, 11, 11, hx("ffd94d"), hx("b8872e"))
    c.line([(x + 57, y - 154), (x + 57, y - 143)], hx("241a08"), 3)
    for dx in (34, 46):  # crista
        c.poly([(x + dx, y - 156), (x + dx + 4, y - 172), (x + dx + 10, y - 157)],
               hx("c93d4d"), hx("8e2433"))
    # cauda enrolada na frente
    c.line([(x - 84, y - 12), (x - 122, y - 26), (x - 118, y - 52)], corpo, 16)
    c.poly([(x - 118, y - 52), (x - 106, y - 70), (x - 104, y - 46)], corpo, esc)

def hero_cao(c, x, y, s):
    el_arco_porta(c, x, y, 1.7, 110, 138, "6e6258", "18121e")
    cor = hx("3d3350")  # silhueta no fundo do arco, olhos brilhando
    c.ell(x - 52, y - 78, 104, 56, cor, cor)
    for dx in (-26, 26):
        c.rect(x + dx - 9, y - 44, 17, 44, cor, cor)
        c.ell(x + dx - 13, y - 9, 27, 11, cor, cor)
    c.line([(x - 48, y - 66), (x - 82, y - 96)], cor, 11)
    for dx, dy, incl in ((-40, -104, -14), (0, -122, 0), (40, -104, 14)):
        c.line([(x + dx * .55, y - 70), (x + dx, y + dy + 16)], cor, 24)
        c.ell(x + dx - 17, y + dy - 14, 34, 30, cor, cor)
        c.poly([(x + dx + incl, y + dy + 2), (x + dx + incl * 2.1, y + dy + 10),
                (x + dx + incl, y + dy + 16)], cor, cor)  # focinho
        for ex in (-12, 8):
            c.poly([(x + dx + ex, y + dy - 10), (x + dx + ex + 4, y + dy - 26),
                    (x + dx + ex + 9, y + dy - 9)], cor, cor)
        c.glow(x + dx + incl * .5, y + dy, 11, hx("ff4d3d"), 70)
        c.ell(x + dx + incl * .5 - 8, y + dy - 3, 5, 5, hx("ff6e4d"), hx("ff6e4d"))
        c.ell(x + dx + incl * .5 + 3, y + dy - 3, 5, 5, hx("ff6e4d"), hx("ff6e4d"))
    el_tocha(c, x - 96, y, .95); el_tocha(c, x + 96, y, .95)

def hero_dragao_cofre(c, x, y, s):
    el_pilha_ouro(c, x - 66, y, 1.25)
    el_pilha_ouro(c, x + 78, y, 1.05)
    el_pilha_ouro(c, x, y + 8, 1.45)
    cor = hx("6e2e35")  # dragao dormindo sobre o ouro (silhueta de cenario)
    c.ell(x - 78, y - 62, 156, 52, cor, shade(cor, .55))
    c.poly([(x - 20, y - 58), (x - 66, y - 118), (x - 30, y - 96), (x + 6, y - 122),
            (x + 22, y - 62)], shade(cor, 1.18), shade(cor, .55))  # asa dobrada
    for i in range(6):  # espinhos do dorso
        px = x - 62 + i * 24
        c.poly([(px, y - 60), (px + 7, y - 78), (px + 14, y - 59)], hx("e6d3ae"),
               hx("b8a078"))
    c.line([(x + 66, y - 52), (x + 104, y - 66)], cor, 30)          # pescoco
    c.poly([(x + 92, y - 88), (x + 140, y - 80), (x + 148, y - 62), (x + 104, y - 50)],
           cor, shade(cor, .55))
    c.poly([(x + 100, y - 86), (x + 88, y - 108), (x + 114, y - 90)], hx("e6d3ae"),
           hx("b8a078"))
    c.line([(x + 116, y - 74), (x + 130, y - 72)], hx("ffd94d"), 3)  # olho entreaberto
    c.glow(x + 152, y - 58, 14, hx("ff9a3d"), 60)                     # fumaca da narina
    c.ell(x + 146, y - 66, 16, 12, (220, 220, 225, 130), (190, 190, 198, 90))
    c.line([(x - 74, y - 34), (x - 128, y - 14), (x - 112, y + 2)], cor, 18)  # cauda
    c.poly([(x - 112, y + 2), (x - 132, y - 8), (x - 104, y - 14)], cor, shade(cor, .55))

def hero_elefante(c, x, y, s):
    cor = hx("7d7468")
    c.ell(x - 72, y - 104, 138, 82, cor, shade(cor, .6))
    for dx in (-52, -24, 34, 58):
        c.rect(x + dx - 11, y - 52, 22, 52, shade(cor, .92), shade(cor, .55))
        c.ell(x + dx - 13, y - 9, 26, 10, shade(cor, .85), shade(cor, .55))
    c.ell(x + 48, y - 118, 62, 66, cor, shade(cor, .6))               # cabeca
    c.ell(x + 40, y - 112, 40, 48, shade(cor, .82), shade(cor, .55))  # orelha
    pts = [(x + 102, y - 92), (x + 118, y - 58), (x + 106, y - 26), (x + 90, y - 16)]
    c.line(pts, cor, 17); c.line(pts, shade(cor, 1.08), 9)           # tromba
    c.poly([(x + 96, y - 72), (x + 128, y - 56), (x + 98, y - 58)], hx("f2ead2"),
           hx("c9bda6"))                                              # presa
    c.ell(x + 82, y - 100, 6, 6, hx("241f1a"), hx("241f1a"))
    c.line([(x - 70, y - 88), (x - 84, y - 44)], cor, 7)             # rabo
    # torre de batalha nas costas + bandeira
    c.rect(x - 44, y - 148, 76, 48, hx("8a5f3d"), hx("5e3f26"))
    for i in range(4):
        c.rect(x - 44 + i * 20, y - 160, 12, 13, hx("a87d4d"), hx("6e4f2c"))
    c.rect(x - 44, y - 124, 76, 9, hx("c93d4d"), hx("8e2433"))
    el_bandeira(c, x - 6, y - 148, .62, "c93d4d")
    c.poly([(x - 58, y - 104), (x + 52, y - 104), (x + 40, y - 66), (x - 46, y - 66)],
           hx("8e2e3d"), hx("5e1c28"))                                # manto

def hero_aranha_gigante(c, x, y, s):
    el_teia(c, x, y - 26, 1.55)
    el_aranha(c, x, y - 78, 1.9)
    c.line([(x, y - 104), (x, 6)], (235, 240, 245, 180), 2)

def hero_portao_polvo(c, x, y, s):
    el_arco_porta(c, x, y - 6, 1.5, 96, 126, "6e7d72", "14202a")
    # lago na frente com tentaculos
    c.ell(x - 150, y + 8, 300, 42, hx("2e6e7d"), hx("1a4a57"))
    for dx, alt, incl in ((-96, 62, -26), (-40, 84, 18), (44, 74, -16), (102, 54, 24)):
        pts = []
        for i in range(7):
            t = i / 6
            pts.append((x + dx + incl * t * t + 12 * math.sin(t * 5), y + 22 - alt * t))
        c.line(pts, hx("4d7a6e"), 15)
        c.line(pts, hx("6ea88e"), 8)
        for px, py in pts[1::2]:
            c.ell(px - 4, py - 4, 8, 8, hx("d9e6c9"), hx("9eb58e"))
    c.glow(x - 24, y - 66, 13, hx("ffd94d"), 60)
    c.glow(x + 24, y - 66, 13, hx("ffd94d"), 60)
    c.ell(x - 29, y - 71, 10, 10, hx("ffd94d"), hx("b8872e"))
    c.ell(x + 19, y - 71, 10, 10, hx("ffd94d"), hx("b8872e"))

def hero_ponte_demonio(c, x, y, s):
    # ponte de pedra sobre rio de lava + portal com estatua
    c.ell(x - 190, y + 16, 380, 46, hx("e65e1a"), hx("a83d0e"))
    c.ell(x - 150, y + 24, 300, 30, hx("ffb35c"), hx("e67a2e"))
    el_ponte(c, x, y + 2, 1.08, "6e5548", 2, cor_vao="c94d1a")
    hero_portao_negro(c, x, y - 38, s, demonio=True)

def hero_fornalha(c, x, y, s):
    pedra = hx("6e4a3d")
    c.rect(x - 72, y - 118, 144, 118, pedra, shade(pedra, .55))
    c.poly([(x - 82, y - 118), (x, y - 152), (x + 82, y - 118)], shade(pedra, .85),
           shade(pedra, .5))
    c.rect(x + 38, y - 176, 26, 52, shade(pedra, .9), shade(pedra, .55))  # chamine
    for i in range(3):
        c.ell(x + 40 + i * 10, y - 192 - i * 12, 26 + i * 8, 16 + i * 4,
              (120, 110, 112, 160), (90, 82, 86, 110))
    el_arco_porta(c, x, y, 1.15, 76, 104, "8e5e4d", "2c1008")
    c.glow(x, y - 44, 52, hx("ff8a3d"), 85)
    for i in range(7):  # chamas da fornalha
        fx = x - 30 + i * 10
        alt = 34 + (i % 3) * 14
        c.poly([(fx - 8, y - 4), (fx, y - alt - 18), (fx + 8, y - 4)], hx("f27a26"),
               hx("c94d1a"))
        c.poly([(fx - 4, y - 4), (fx, y - alt * .7 - 12), (fx + 4, y - 4)], hx("ffd94d"),
               hx("f2a83d"))
    for i in range(5):
        c.ell(x - 34 + i * 15, y - 12, 16, 10, hx("3d2620"), hx("241512"))
    # canal de lava saindo da fornalha
    c.d.rectangle([0, y + 14, W, y + 34], fill=hx("e65e1a"))
    c.d.rectangle([0, y + 20, W, y + 28], fill=hx("ffb35c"))

def hero_lareiras(c, x, y, s):
    for dx in (-104, 0, 104):
        pedra = hx("7a5548")
        c.rect(x + dx - 42, y - 108, 84, 108, pedra, shade(pedra, .55))
        c.rect(x + dx - 48, y - 118, 96, 12, shade(pedra, 1.15), shade(pedra, .55))
        el_arco_porta(c, x + dx, y, .82, 56, 78, "8e6a58", "2c1408")
        c.glow(x + dx, y - 32, 38, hx("ff9a3d"), 80)
        for i in range(5):
            fx = x + dx - 20 + i * 10
            alt = 26 + (i % 3) * 12
            c.poly([(fx - 7, y - 4), (fx, y - alt - 14), (fx + 7, y - 4)], hx("f27a26"),
                   hx("c94d1a"))
            c.poly([(fx - 3.5, y - 4), (fx, y - alt * .7 - 10), (fx + 3.5, y - 4)],
                   hx("ffd94d"), hx("f2a83d"))
        for i in range(3):
            c.rect(x + dx - 22 + i * 15, y - 11, 20, 7, hx("4a2c18"), hx("2c1a0e"))
        el_vela(c, x + dx - 32, y - 118, .7); el_vela(c, x + dx + 32, y - 118, .7)

def hero_fogao(c, x, y, s):
    pedra = hx("a87d63")
    c.rect(x - 78, y - 96, 156, 96, pedra, shade(pedra, .6))
    c.rect(x - 86, y - 106, 172, 12, shade(pedra, 1.12), shade(pedra, .6))
    el_arco_porta(c, x - 30, y, .95, 62, 84, "b8916e", "2c1408")
    c.glow(x - 30, y - 34, 40, hx("ff9a3d"), 80)
    for i in range(5):
        fx = x - 50 + i * 10
        alt = 24 + (i % 3) * 11
        c.poly([(fx - 7, y - 4), (fx, y - alt - 12), (fx + 7, y - 4)], hx("f27a26"),
               hx("c94d1a"))
        c.poly([(fx - 3.5, y - 4), (fx, y - alt * .7 - 8), (fx + 3.5, y - 4)],
               hx("ffd94d"), hx("f2a83d"))
    # caldeirao pendurado + forno de pao
    c.line([(x - 30, y - 82), (x - 30, y - 58)], hx("33302c"), 3)
    c.ell(x - 52, y - 60, 44, 34, hx("2c2c33"), hx("141418"))
    c.ell(x - 46, y - 62, 32, 10, hx("7dc95e"), hx("4d8e35"))
    c.rect(x + 22, y - 62, 46, 40, hx("8e6a4d"), hx("5e4630"))
    c.poly([(x + 28, y - 22), (x + 28, y - 44), (x + 45, y - 54), (x + 62, y - 44),
            (x + 62, y - 22)], hx("ffb35c"), hx("c9742e"))
    for i in range(3):  # paes na prateleira
        c.ell(x + 16 + i * 22, y - 86, 19, 11, hx("e6b877"), hx("b8874d"))
    c.rect(x + 10, y - 76, 62, 5, hx("6e4630"), hx("452a1c"))

def hero_caldeirao(c, x, y, s):
    el_estante(c, x - 118, y, 1.05, 82, 118, frascos=True)
    el_estante(c, x + 118, y, 1.05, 82, 118, frascos=True)
    # quadro de giz com desenhos (sem texto)
    c.rect(x - 52, y - 168, 104, 62, hx("2e4d42"), hx("6e4630"))
    c.d.ellipse([x - 38, y - 156, x - 8, y - 126], outline=hx("d9f2e6"), width=2)
    c.d.ellipse([x + 8, y - 150, x + 38, y - 120], outline=hx("ffd98a"), width=2)
    c.line([(x - 40, y - 118), (x + 40, y - 118)], hx("d9f2e6"), 2)
    # caldeirao borbulhando
    c.glow(x, y - 52, 46, hx("57e68e"), 55)
    c.ell(x - 44, y - 66, 88, 58, hx("2c2c33"), hx("141418"))
    c.ell(x - 40, y - 72, 80, 18, hx("57e68e"), hx("2e9e57"))
    rng = c.rng
    for i in range(8):
        px = x + rng.randrange(-32, 33); py = y - 66 - rng.randrange(0, 26)
        r = rng.randrange(3, 8)
        c.ell(px - r, py - r, r * 2, r * 2, (168, 255, 176, 170), (87, 230, 142, 200))
    for dx in (-30, 30):
        c.line([(x + dx, y - 16), (x + dx * 1.25, y)], hx("1c1c22"), 7)
    for i in range(5):
        fx = x - 24 + i * 12
        c.poly([(fx - 7, y), (fx, y - 22 - (i % 3) * 8), (fx + 7, y)], hx("57a8e6"),
               hx("2e6ea8"))

def hero_casa_colina(c, x, y, s):
    # colina com porta redonda, janelas e chamine
    c.ell(x - 128, y - 96, 256, 110, hx("57a83f"), hx("35702a"))
    c.ell(x - 100, y - 88, 200, 92, hx("6eb84d"), hx("458535"))
    rng = c.rng
    for _ in range(26):
        px, py = x + rng.randrange(-105, 106), y - rng.randrange(8, 78)
        c.ell(px, py, 8, 5, hx("86d964") if rng.random() < .6 else hx("458535"), hx("35702a"))
    for dx, dy in ((-64, -52), (58, -58)):
        c.ell(x + dx - 15, y + dy - 15, 30, 30, hx("f7ecd2"), hx("8e6e35"))
        c.janela_luz(x + dx - 8, y + dy - 8, 16, 16)
    c.ell(x - 27, y - 74, 54, 74, hx("2e7a45"), hx("1c4d2c"))     # porta redonda
    c.ell(x - 21, y - 68, 42, 62, hx("3d9e57"), hx("1c4d2c"))
    c.ell(x - 4, y - 40, 8, 8, hx("f2c94d"), hx("b8872e"))
    c.rect(x + 66, y - 118, 16, 34, hx("a89e8e"), hx("6e6656"))
    for i in range(3):
        c.ell(x + 66 + i * 9, y - 132 - i * 12, 20 + i * 7, 13 + i * 4,
              (245, 246, 248, 150), (205, 212, 220, 100))
    el_arvore(c, x - 118, y - 30, .95)
    for i in range(7):  # pedras espalhadas no chao lateral
        c.ell(x - 120 + i * 38, y + 12 + (i % 2) * 14, 20, 8, hx("c9bda6"), hx("8e7d63"))

def hero_barco(c, x, y, s):
    # lago em primeiro plano + barco com vela
    c.ell(x - 190, y + 4, 380, 52, hx("3d9ec9"), hx("2e7da8"))
    for i in range(12):
        px = x - 170 + i * 30 + c.rng.randrange(-6, 7)
        c.line([(px, y + 16 + (i % 3) * 11), (px + 18, y + 16 + (i % 3) * 11)],
               hx("bfeaff"), 2)
    casco = hx("8a5f3d")
    c.poly([(x - 66, y + 8), (x + 66, y + 8), (x + 46, y + 30), (x - 46, y + 30)],
           casco, shade(casco, .55))
    c.rect(x - 70, y, 140, 10, shade(casco, 1.15), shade(casco, .55))
    c.rect(x - 3, y - 104, 6, 106, hx("5e4630"), hx("3d2c1c"))
    c.poly([(x + 5, y - 100), (x + 5, y - 14), (x + 58, y - 14)], hx("f7ecd2"), hx("c9b088"))
    c.poly([(x - 5, y - 92), (x - 5, y - 14), (x - 46, y - 14)], hx("e65e6e"), hx("a83d4d"))
    c.poly([(x, y - 104), (x + 24, y - 98), (x, y - 91)], hx("2e7da8"), hx("1a5578"))
    el_lampiao(c, x + 58, y + 2, .55)

def hero_mandragoras(c, x, y, s, plantas=False):
    rng = c.rng
    # mesa de plantio comprida
    c.rect(x - 150, y - 34, 300, 10, hx("8a6a45"), hx("5e4630"))
    for dx in (-138, -46, 46, 130):
        c.rect(x + dx, y - 24, 9, 24, hx("6e4f2c"), hx("452f1c"))
    for i in range(6):
        px = x - 122 + i * 49
        el_vaso(c, px, y - 34, 1.0, mandragora=not plantas, grande=plantas)
    if plantas:
        for dx in (-148, 148):
            el_planta_grande(c, x + dx, y, 1.15)

def el_vaso(c, x, y, s=1.0, mandragora=False, grande=False):
    vaso = hx("b8643d")
    c.poly([(x - 17 * s, y - 26 * s), (x + 17 * s, y - 26 * s), (x + 12 * s, y),
            (x - 12 * s, y)], vaso, shade(vaso, .55))
    c.rect(x - 19 * s, y - 32 * s, 38 * s, 8 * s, shade(vaso, 1.12), shade(vaso, .55))
    c.ell(x - 15 * s, y - 36 * s, 30 * s, 8 * s, hx("4a3524"), hx("2c1f14"))
    folha = hx("3d9e45")
    rng = c.rng
    n = 9 if grande else 6
    for i in range(n):
        ang = -90 + (i - n / 2) * 17
        alt = (44 if grande else 30) * s * rng.uniform(.8, 1.2)
        px = x + alt * math.cos(math.radians(ang)); py = y - 34 * s + alt * math.sin(math.radians(ang))
        c.line([(x, y - 34 * s), (px, py)], shade(folha, .8), 3)
        c.ell(px - 8 * s, py - 5 * s, 16 * s, 10 * s, folha, shade(folha, .6))
    if mandragora:  # folhinhas + rostinho de raiz espiando (planta, nao personagem)
        c.ell(x - 8 * s, y - 44 * s, 16 * s, 13 * s, hx("d9b877"), hx("a8874d"))
        c.ell(x - 4 * s, y - 40 * s, 3, 3, hx("4a3524"), hx("4a3524"))
        c.ell(x + 2 * s, y - 40 * s, 3, 3, hx("4a3524"), hx("4a3524"))

def el_planta_grande(c, x, y, s=1.0):
    el_vaso(c, x, y, s * 1.25, grande=True)
    # flor gigante colorida
    rng = c.rng
    cor = hx(rng.choice(["e65e8e", "b87ae6", "f2a83d"]))
    for ang in range(0, 360, 45):
        px = x + 17 * s * math.cos(math.radians(ang))
        py = y - 108 * s + 17 * s * math.sin(math.radians(ang))
        c.ell(px - 11 * s, py - 11 * s, 22 * s, 22 * s, cor, shade(cor, .6))
    c.ell(x - 11 * s, y - 119 * s, 22 * s, 22 * s, hx("ffd94d"), hx("c9a83d"))

def hero_bola_cristal(c, x, y, s):
    # janela redonda estrelada atras (base desenha), mesa + bola + cortinas
    el_mesa(c, x, y + 14, 1.15)
    c.glow(x, y - 62, 52, hx("b87ae6"), 60)
    c.ell(x - 34, y - 96, 68, 68, (150, 110, 230, 150), hx("7a4da8"))
    c.ell(x - 24, y - 88, 26, 20, (255, 255, 255, 130), (255, 255, 255, 0))
    for dx, dy in ((-12, -66), (10, -78), (2, -52)):
        c.ell(x + dx, y + dy, 5, 5, hx("ffffff"), hx("ffffff"))
    c.poly([(x - 24, y - 30), (x + 24, y - 30), (x + 14, y - 16), (x - 14, y - 16)],
           hx("c9a83d"), hx("8e7524"))
    for i in range(4):  # fumaca roxa subindo
        c.ell(x - 14 + i * 9, y - 112 - i * 14, 24 + i * 6, 14 + i * 3,
              (168, 130, 230, 105), (130, 95, 200, 70))

def hero_telescopio(c, x, y, s):
    tubo = hx("c9a83d")
    c.poly([(x - 76, y - 52), (x + 44, y - 128), (x + 62, y - 108), (x - 58, y - 32)],
           tubo, hx("8e7524"))
    c.poly([(x + 44, y - 128), (x + 78, y - 146), (x + 92, y - 128), (x + 62, y - 108)],
           shade(tubo, 1.15), hx("8e7524"))
    c.ell(x + 78, y - 148, 22, 22, hx("b8e6f7"), hx("6ea8c2"))
    c.poly([(x - 84, y - 44), (x - 62, y - 58), (x - 54, y - 42), (x - 74, y - 28)],
           hx("8e6e35"), hx("5e4a24"))
    for dx in (-38, 0, 38):
        c.line([(x - 8, y - 66), (x + dx, y)], hx("6e4630"), 7)
    c.ell(x - 14, y - 74, 13, 13, hx("8e6e35"), hx("5e4a24"))
    el_globo(c, x - 112, y, .95)
    el_estante(c, x + 122, y, .8, 66, 92)

def el_globo(c, x, y, s=1.0):
    c.rect(x - 16 * s, y - 8 * s, 32 * s, 8 * s, hx("6e4630"), hx("452a1c"))
    c.line([(x, y - 8 * s), (x, y - 22 * s)], hx("8e6e35"), 5)
    c.ell(x - 27 * s, y - 78 * s, 54 * s, 54 * s, hx("57a8c9"), hx("2e6e8e"))
    for dx, dy, w, h in ((-20, -66, 24, 16), (2, -52, 20, 14), (-14, -42, 18, 12), (8, -72, 14, 10)):
        c.ell(x + dx * s, y + dy * s, w * s, h * s, hx("7dc95e"), hx("4d8e35"))
    c.d.arc([x - 30 * s, y - 82 * s, x + 30 * s, y - 20 * s], 300, 130,
            fill=hx("c9a83d"), width=3)

def hero_pilha_objetos(c, x, y, s):
    el_estante(c, x - 128, y, .95, 76, 112)
    el_bau(c, x - 52, y, 1.05)
    el_bau(c, x - 46, y - 44, .8)
    el_espelho(c, x + 34, y, .95)
    # cadeiras empilhadas + lamparinas + livros
    for i in range(3):
        py = y - i * 30
        c.rect(x + 84, py - 52, 8, 52, hx("8a6a45"), hx("5e4630"))
        c.rect(x + 84, py - 26, 40, 7, hx("a87d4d"), hx("6e4f2c"))
        c.rect(x + 116, py - 26, 7, 26, hx("8a6a45"), hx("5e4630"))
    rng = c.rng
    for i in range(7):
        cor = hx(rng.choice(["c93d4d", "2e7da8", "3d9e57", "f2a83d"]))
        c.rect(x - 8 + rng.randrange(-4, 5), y - 12 - i * 11, 42, 10, cor, shade(cor, .55))
    el_vela(c, x + 66, y - 62, .8)

def el_espelho(c, x, y, s=1.0):
    c.poly([(x - 24 * s, y), (x - 24 * s, y - 72 * s), (x, y - 96 * s),
            (x + 24 * s, y - 72 * s), (x + 24 * s, y)], hx("c9a83d"), hx("8e7524"))
    c.poly([(x - 17 * s, y - 5 * s), (x - 17 * s, y - 68 * s), (x, y - 87 * s),
            (x + 17 * s, y - 68 * s), (x + 17 * s, y - 5 * s)], hx("b8d9e6"), hx("6e9eb5"))
    c.poly([(x - 14 * s, y - 8 * s), (x + 2 * s, y - 80 * s), (x + 10 * s, y - 74 * s),
            (x - 4 * s, y - 8 * s)], (255, 255, 255, 100), (255, 255, 255, 0))

def hero_mesas_salao(c, x, y, s):
    for dy, sc in ((-34, .78), (16, 1.0)):
        el_mesa(c, x - 58, y + dy, sc, longa=True)
        el_mesa(c, x + 96, y + dy, sc * .82, longa=True)
    # velas flutuantes
    rng = c.rng
    for i in range(12):
        px = x + rng.randrange(-168, 169); py = y - rng.randrange(96, 172)
        el_vela(c, px, py, .62)

def hero_ruina(c, x, y, s, arco=False):
    pedra = hx("a89e8e")
    for dx, alt in ((-118, 92), (-58, 128), (58, 108), (118, 74)):
        el_coluna(c, x + dx, y, .95, alt, "b8ae9a")
        c.ell(x + dx - 20, y - 6, 40, 12, shade(pedra, .9), shade(pedra, .6))
    if arco:
        c.poly([(x - 74, y - 124), (x, y - 156), (x + 74, y - 124), (x + 74, y - 108),
                (x, y - 138), (x - 74, y - 108)], pedra, shade(pedra, .55))
        c.poly([(x - 30, y - 140), (x - 8, y - 150), (x - 14, y - 126), (x - 34, y - 124)],
               hx("8e8474"), shade(pedra, .55))  # pedaco faltando
    else:
        c.rect(x - 136, y - 140, 150, 15, pedra, shade(pedra, .55))
        c.poly([(x + 44, y - 140), (x + 136, y - 118), (x + 136, y - 104), (x + 44, y - 126)],
               shade(pedra, .92), shade(pedra, .55))
    for dx in (-88, 22, 92):  # hera + pedras caidas
        c.line([(x + dx, y - 96), (x + dx + 7, y - 40)], hx("4d8e45"), 5)
        for i in range(4):
            c.ell(x + dx - 4 + (i % 2) * 9, y - 92 + i * 15, 11, 8, hx("5da34d"), hx("35702a"))
    el_rochas(c, x, y + 8, .9, "a89e8e")

def hero_tumbas(c, x, y, s):
    for dx, sc in ((-108, .85), (0, 1.15), (108, .85)):
        c.ell(x + dx - 62 * sc, y - 62 * sc, 124 * sc, 72 * sc, hx("4d8e45"), hx("2e5e2e"))
        pedra = hx("8e887a")
        c.poly([(x + dx - 24 * sc, y), (x + dx - 24 * sc, y - 40 * sc),
                (x + dx, y - 56 * sc), (x + dx + 24 * sc, y - 40 * sc),
                (x + dx + 24 * sc, y)], pedra, shade(pedra, .55))
        c.poly([(x + dx - 16 * sc, y), (x + dx - 16 * sc, y - 36 * sc),
                (x + dx, y - 48 * sc), (x + dx + 16 * sc, y - 36 * sc),
                (x + dx + 16 * sc, y)], hx("241f2e"), hx("100d18"))
        c.glow(x + dx, y - 24 * sc, 12 * sc, hx("a8ffb0"), 36)
    for dx in (-160, -58, 58, 160):
        el_lapide(c, x + dx, y + 10, .8)

def el_lapide(c, x, y, s=1.0):
    pedra = hx("9a958c")
    c.poly([(x - 13 * s, y), (x - 13 * s, y - 30 * s), (x, y - 40 * s),
            (x + 13 * s, y - 30 * s), (x + 13 * s, y)], pedra, shade(pedra, .55))
    c.line([(x - 7 * s, y - 28 * s), (x + 7 * s, y - 28 * s)], shade(pedra, .65), 2)
    c.line([(x - 7 * s, y - 20 * s), (x + 4 * s, y - 20 * s)], shade(pedra, .65), 2)
    c.ell(x - 16 * s, y - 5 * s, 32 * s, 8 * s, hx("4d8e45"), hx("2e5e2e"))

def hero_entrada_mina(c, x, y, s, trilho=True):
    rocha = hx("7d6e5e")
    c.poly([(x - 130, y + 6), (x - 92, y - 122), (x + 92, y - 122), (x + 130, y + 6)],
           rocha, shade(rocha, .55))
    c.poly([(x, y - 122), (x + 92, y - 122), (x + 130, y + 6), (x + 40, y + 6)],
           shade(rocha, .82), shade(rocha, .5))
    el_arco_porta(c, x, y, 1.3, 84, 112, "6e5636", "140f0a")
    madeira = hx("8a6a45")
    for dx in (-46, 38):
        c.rect(x + dx, y - 104, 10, 104, madeira, shade(madeira, .55))
    c.rect(x - 58, y - 116, 116, 12, madeira, shade(madeira, .55))
    c.line([(x - 46, y - 104), (x - 12, y - 70)], madeira, 7)
    c.line([(x + 48, y - 104), (x + 14, y - 70)], madeira, 7)
    el_lampiao(c, x + 66, y - 60, .62)
    if trilho:
        for i in range(10):
            c.rect(16 + i * 46, y + 22, 30, 7, hx("5e4630"), hx("3d2c1c"))
        for dy in (14, 36):
            c.line([(0, y + dy), (W, y + dy)], hx("b8c2cc"), 3)

def hero_vagonete(c, x, y, s):
    # trilho na caverna + vagonete com minerio + pilares
    for dx in (-150, 150):
        c.rect(x + dx - 8, y - 138, 16, 138, hx("6e4f2c"), hx("452f1c"))
        c.line([(x + dx, y - 138), (x + dx + (34 if dx < 0 else -34), y - 104)],
               hx("8a6a45"), 8)
    c.rect(x - 168, y - 150, 336, 13, hx("8a6a45"), hx("5e4630"))
    for dx in (-30, 30):
        c.line([(x + dx, y + 26), (x + dx * 3.4, y + 26)], hx("b8c2cc"), 3)
    for i in range(8):
        c.rect(x - 96 + i * 26, y + 20, 16, 7, hx("5e4630"), hx("3d2c1c"))
    corpo = hx("7a5636")
    c.poly([(x - 58, y - 52), (x + 58, y - 52), (x + 44, y - 8), (x - 44, y - 8)],
           corpo, shade(corpo, .55))
    for i in range(4):
        c.line([(x - 54 + i * 4, y - 42 + i * 10), (x + 54 - i * 4, y - 42 + i * 10)],
               shade(corpo, .7), 3)
    rng = c.rng
    for i in range(9):  # minerio/cristais no vagao
        px = x - 44 + i * 11
        cor = hx(rng.choice(["57c9e6", "f2c94d", "b87ae6", "8e887a"]))
        c.poly([(px, y - 50), (px + 7, y - 68 - rng.randrange(0, 10)), (px + 14, y - 50)],
               cor, shade(cor, .55))
    for dx in (-34, 34):
        c.ell(x + dx - 14, y - 14, 28, 28, hx("2c2824"), hx("100e0c"))
        c.ell(x + dx - 5, y - 5, 10, 10, hx("8e887a"), hx("5d594f"))

def hero_canal(c, x, y, s):
    # tunel de esgoto: canal verde em faixa lateral + passarelas + arcos
    el_arco_porta(c, x - 150, y - 34, 1.15, 92, 118, "5d6e5a", "12241a")
    el_arco_porta(c, x, y - 34, 1.3, 104, 132, "66755f", "0e2016")
    el_arco_porta(c, x + 150, y - 34, 1.15, 92, 118, "5d6e5a", "12241a")
    c.glow(x, y - 84, 36, hx("57e68e"), 45)
    c.d.rectangle([0, y - 30, W, y - 22], fill=hx("6e7a6a"))       # passarela
    c.d.rectangle([0, y - 22, W, y + 52], fill=hx("1f5c38"))       # canal
    c.d.rectangle([0, y - 22, W, y - 16], fill=hx("2e7a4d"))
    for i in range(12):
        px = 14 + i * 40 + c.rng.randrange(-6, 7)
        py = y - 8 + (i % 3) * 16
        c.line([(px, py), (px + 24, py)], hx("8ee6a8"), 3)
        if i % 2 == 0:
            c.ell(px + 6, py - 12, 9, 9, (168, 255, 176, 150), (87, 230, 142, 180))

def hero_grades(c, x, y, s):
    for dx in (-104, 0, 104):
        el_arco_porta(c, x + dx, y, 1.05, 78, 112, "5d6e5e", "14241a")
        for i in range(5):
            px = x + dx - 26 + i * 13
            c.rect(px - 2, y - 92, 5, 92, hx("2c3430"), hx("141a17"))
        c.rect(x + dx - 32, y - 66, 64, 6, hx("3d4a42"), hx("1c2620"))
        c.rect(x + dx - 32, y - 28, 64, 6, hx("3d4a42"), hx("1c2620"))
        c.glow(x + dx, y - 52, 17, hx("a8ffb0"), 42)
        c.ell(x + dx - 8, y - 57, 5, 5, hx("d9ffb0"), hx("d9ffb0"))
        c.ell(x + dx + 4, y - 57, 5, 5, hx("d9ffb0"), hx("d9ffb0"))
    # correntes do teto
    for dx in (-150, -52, 52, 150):
        for i in range(7):
            c.ell(x + dx - 4, 8 + i * 13, 9, 11, (0, 0, 0, 0), hx("8e9a92"))
        c.poly([(x + dx - 7, 98), (x + dx + 7, 98), (x + dx, 116)], hx("6e7a72"), hx("45503f"))

def hero_submerso_ruinas(c, x, y, s, casas=False):
    pedra = hx("5e8a94")
    if casas:
        for dx, sc, parede in ((-104, .95, "7aa8a0"), (6, 1.2, "8eb8ac"), (112, .85, "6e989e")):
            el_casa(c, x + dx, y, sc, parede, "3d6e72")
            for i in range(4):
                px = x + dx - 30 * sc + i * 19 * sc
                c.line([(px, y - 70 * sc), (px + 5, y - 104 * sc)], hx("2e8e6e"), 4)
    else:
        for dx, alt in ((-122, 104), (-62, 138), (62, 122), (122, 86)):
            el_coluna(c, x + dx, y, 1.0, alt, "7aa8b0")
        c.rect(x - 140, y - 146, 176, 14, pedra, shade(pedra, .6))
        el_arco_porta(c, x, y, 1.0, 70, 104, "6e9aa4", "0d3d52")
    # peixes silhueta + algas
    rng = c.rng
    for i in range(7):
        px, py = x + rng.randrange(-170, 171), y - rng.randrange(120, 196)
        cor = hx("1a5570")
        c.ell(px - 13, py - 5, 26, 11, cor, cor)
        c.poly([(px - 12, py), (px - 22, py - 8), (px - 22, py + 8)], cor, cor)
        c.ell(px + 6, py - 2, 3, 3, hx("bfeaff"), hx("bfeaff"))

def el_algas(c, x, y, s=1.0):
    rng = c.rng
    for i in range(6):
        px = x - 26 * s + i * 11 * s
        alt = rng.randrange(52, 104) * s
        pts = [(px + 7 * s * math.sin(t * 4 + i), y - alt * t) for t in
               (0, .25, .5, .75, 1.0)]
        c.line(pts, hx("2e9e6e") if i % 2 else hx("57c98e"), max(3, int(5 * s)))
        c.ell(pts[-1][0] - 6 * s, pts[-1][1] - 8 * s, 12 * s, 9 * s, hx("57c98e"),
              hx("2e7a4d"))
    c.ell(x - 18 * s, y - 12 * s, 36 * s, 14 * s, hx("c96e4d"), hx("8e4526"))  # coral
    c.ell(x + 4 * s, y - 20 * s, 24 * s, 12 * s, hx("e68eb8"), hx("a85e84"))

def hero_torre_inundada(c, x, y, s):
    c.ell(x - 200, y + 2, 400, 56, hx("2e6e96"), hx("1a4a66"))
    for i in range(11):
        px = x - 180 + i * 36
        c.line([(px, y + 14 + (i % 3) * 12), (px + 22, y + 14 + (i % 3) * 12)],
               hx("a8d8f2"), 3)
    # torre inclinada saindo da agua
    pedra = hx("8e94a0")
    c.poly([(x - 34, y + 18), (x - 52, y - 128), (x + 6, y - 142), (x + 30, y + 18)],
           pedra, shade(pedra, .55))
    c.poly([(x - 58, y - 128), (x - 22, y - 182), (x + 14, y - 140)], hx("4a5f7a"),
           hx("2c3d52"))
    for i, (dx, dy) in enumerate(((-30, -112), (-18, -78), (-8, -44))):
        c.janela_luz(x + dx, y + dy, 12, 16)
    for i in range(5):  # musgo/linha d'agua
        c.ell(x - 40 + i * 17, y + 6 - (i % 2) * 5, 22, 10, hx("4d8e6e"), hx("2e5e45"))
    el_rochas(c, x - 128, y + 16, .85, "6e7d8a")
    el_rochas(c, x + 132, y + 18, .7, "6e7d8a")

def hero_passagem_neve(c, x, y, s):
    # garganta entre picos com corda de bandeirinhas
    for lado in (-1, 1):
        c.poly([(x + lado * 44, y + 8), (x + lado * 96, y - 168), (x + lado * 196, y + 8)],
               hx("8eb8d4"), hx("5d84a8"))
        c.poly([(x + lado * 96, y - 168), (x + lado * 122, y - 118), (x + lado * 96, y - 128),
                (x + lado * 74, y - 112)], hx("f7fbff"), hx("c2d5e6"))
    pts = [(x - 96 + i * 24, y - 104 + 18 * math.sin(math.pi * i / 8)) for i in range(9)]
    c.line(pts, hx("5e4630"), 2)
    cores = ["c93d4d", "f2a83d", "2e7da8", "3d9e57", "f2d964"]
    for i, (px, py) in enumerate(pts[:-1]):
        cor = hx(cores[i % len(cores)])
        c.poly([(px, py), (px + 22, py + 3), (px + 11, py + 20)], cor, shade(cor, .65))
    for dx in (-30, 30):
        el_pinheiro(c, x + dx, y + 6, .8, neve=True)

def hero_picos(c, x, y, s):
    longe_montanhas(c, neve=True, cor=hx("a9c8de"))
    for dx, sc in ((-118, 1.0), (118, .9)):
        el_pinheiro(c, x + dx, y + 8, sc, neve=True)
    c.ell(x - 74, y + 14, 148, 30, hx("b8e0f2"), hx("7ab8d9"))  # lago congelado
    c.line([(x - 50, y + 26), (x - 8, y + 20), (x + 30, y + 30)], hx("eaf8ff"), 3)

def hero_torres_fantasma(c, x, y, s):
    for dx, sc in ((-118, .9), (0, 1.18), (118, .95)):
        el_torre(c, x + dx, y, sc, "57a88e", "1e5e4d")
    c.glow(x, y - 96, 70, hx("57e6b8"), 40)

def hero_bandeiras_campo(c, x, y, s):
    for dx, cor, sc in ((-138, "c93d4d", .95), (-52, "2e5e8e", 1.15), (40, "c93d4d", 1.05),
                        (128, "f2a83d", .9)):
        el_bandeira(c, x + dx, y + 6, sc, cor)
    el_tenda(c, x - 92, y + 14, .85, "7a6a4d")
    el_tenda(c, x + 92, y + 14, .8, "6e5a6e")
    for dx in (-160, 160):  # escudos fincados
        c.poly([(x + dx - 15, y - 34), (x + dx + 15, y - 34), (x + dx + 15, y - 8),
                (x + dx, y + 6), (x + dx - 15, y - 8)], hx("8e2e3d"), hx("5e1c28"))
        c.ell(x + dx - 6, y - 28, 12, 12, hx("f2c94d"), hx("b8872e"))

# ---------- despacho de elementos (heroi centro / laterais) ----------
def _caixas(c, x, y, s):
    for dx, dy, larg in ((-24, -30, 44), (16, -26, 38), (-8, -58, 40)):
        c.rect(x + dx * s, y + dy * s, larg * s, 30 * s, hx("a87d4d"), hx("6e4f2c"))
        c.line([(x + dx * s, y + dy * s), (x + (dx + larg) * s, y + (dy + 30) * s)],
               hx("6e4f2c"), 2)
        c.line([(x + (dx + larg) * s, y + dy * s), (x + dx * s, y + (dy + 30) * s)],
               hx("6e4f2c"), 2)
    el_bau(c, x + 6 * s, y + 4 * s, .62 * s)

def _cogumelos(c, x, y, s):
    rng = c.rng
    for dx, sc in ((-30, .8), (0, 1.15), (30, .7), (14, .5)):
        px = x + dx * s
        c.rect(px - 5 * sc * s, y - 22 * sc * s, 10 * sc * s, 22 * sc * s,
               hx("f2ead2"), hx("c9bda6"))
        cor = hx(rng.choice(["c93d4d", "7a4da8", "2e8e9e"]))
        c.poly([(px - 20 * sc * s, y - 20 * sc * s), (px, y - 42 * sc * s),
                (px + 20 * sc * s, y - 20 * sc * s)], cor, shade(cor, .6))
        for j in range(3):
            c.ell(px - 10 * sc * s + j * 8 * sc * s, y - 30 * sc * s, 5 * sc * s, 4 * sc * s,
                  hx("ffffff"), hx("ffffff"))
        c.glow(px, y - 26 * sc * s, 13 * sc * s, cor, 34)

def _junco(c, x, y, s):
    rng = c.rng
    for i in range(9):
        px = x - 34 * s + i * 9 * s
        alt = rng.randrange(44, 78) * s
        c.line([(px, y + 8 * s), (px + rng.randrange(-6, 7), y - alt)], hx("3d8e57"), 3)
        if i % 3 == 0:
            c.ell(px - 4, y - alt - 12 * s, 8, 15 * s, hx("7a4a2a"), hx("4a2c18"))
    c.ell(x - 40 * s, y + 2 * s, 80 * s, 13 * s, hx("57b8d9"), hx("2e7da8"))

def _aboboras(c, x, y, s):
    for dx, sc in ((-26, .85), (4, 1.1), (32, .7)):
        px = x + dx * s
        c.ell(px - 20 * sc * s, y - 30 * sc * s, 40 * sc * s, 30 * sc * s,
              hx("e67a26"), hx("a8541a"))
        for j in (-10, 0, 10):
            c.d.arc([px + (j - 9) * sc * s, y - 30 * sc * s, px + (j + 9) * sc * s, y],
                    90, 270, fill=hx("c9641e"), width=2)
        c.rect(px - 3 * sc * s, y - 38 * sc * s, 6 * sc * s, 9 * sc * s,
               hx("3d7a35"), hx("2a5524"))
        c.glow(px, y - 16 * sc * s, 14 * sc * s, hx("ffb35c"), 46)
        for ex in (-9, 5):
            c.poly([(px + ex * sc * s, y - 20 * sc * s), (px + (ex + 7) * sc * s, y - 20 * sc * s),
                    (px + (ex + 3) * sc * s, y - 13 * sc * s)], hx("ffd94d"), hx("f2a83d"))

def _panelas(c, x, y, s):
    c.rect(x - 46 * s, y - 118 * s, 92 * s, 6 * s, hx("5e4630"), hx("3d2c1c"))
    for i, (dx, r) in enumerate(((-34, 15), (-8, 19), (20, 14), (40, 11))):
        px = x + dx * s
        c.line([(px, y - 112 * s), (px, y - 96 * s)], hx("33302c"), 2)
        c.ell(px - r * s, y - 96 * s, r * 2 * s, r * 1.7 * s,
              hx("b8c4cc") if i % 2 else hx("8a5f3d"), hx("5d6e7a"))
        c.ell(px - r * .5 * s, y - 92 * s, r * .7 * s, r * .5 * s, hx("e8f0f4"), hx("e8f0f4"))
    el_estante(c, x, y, .62 * s, 80, 74)

def _estatua_cavaleiro(c, x, y, s):
    pedra = hx("9a958c")
    c.rect(x - 24 * s, y - 22 * s, 48 * s, 22 * s, pedra, shade(pedra, .55))
    c.rect(x - 18 * s, y - 34 * s, 36 * s, 13 * s, shade(pedra, 1.1), shade(pedra, .55))
    el_armadura(c, x, y - 34 * s, .92 * s)

def _estatua_quebrada(c, x, y, s):
    _estatua_cavaleiro(c, x, y, s)
    c.poly([(x - 30 * s, y - 128 * s), (x + 6 * s, y - 140 * s), (x + 2 * s, y - 108 * s),
            (x - 26 * s, y - 104 * s)], hx("4d8e45"), hx("2e5e2e"))  # hera sobre o elmo
    el_rochas(c, x + 34 * s, y + 4 * s, .55 * s, "9a958c")

def _colunata(c, x, y, s):
    for dx in (-36, 0, 36):
        el_coluna(c, x + dx * s, y, .72 * s, 118, "c9bda6")
    c.rect(x - 56 * s, y - 96 * s, 112 * s, 11 * s, hx("b8ae9a"), hx("7d7466"))
    c.poly([(x - 56 * s, y - 96 * s), (x, y - 122 * s), (x + 56 * s, y - 96 * s)],
           hx("a89e8e"), hx("6e6656"))

def _fonte(c, x, y, s):
    pedra = hx("9db2bc")
    c.ell(x - 46 * s, y - 20 * s, 92 * s, 26 * s, pedra, shade(pedra, .55))
    c.ell(x - 38 * s, y - 18 * s, 76 * s, 18 * s, hx("57b8e6"), hx("2e7da8"))
    c.rect(x - 7 * s, y - 62 * s, 14 * s, 46 * s, pedra, shade(pedra, .55))
    c.ell(x - 24 * s, y - 72 * s, 48 * s, 15 * s, pedra, shade(pedra, .55))
    c.ell(x - 18 * s, y - 70 * s, 36 * s, 10 * s, hx("57b8e6"), hx("2e7da8"))
    for lado in (-1, 1):
        pts = [(x + lado * 4 * s, y - 76 * s), (x + lado * 26 * s, y - 88 * s),
               (x + lado * 38 * s, y - 40 * s)]
        c.line(pts, hx("bfeaff"), 3)
    c.glow(x, y - 84 * s, 15 * s, hx("bfeaff"), 55)
    c.ell(x - 5 * s, y - 92 * s, 10 * s, 12 * s, hx("eaf8ff"), hx("a8d8ee"))

def _cortina(c, x, y, s):
    cor = hx("7a2e5e")
    c.rect(x - 42 * s, y - 150 * s, 84 * s, 7 * s, hx("c9a83d"), hx("8e7524"))
    for lado in (-1, 1):
        c.poly([(x + lado * 8 * s, y - 144 * s), (x + lado * 42 * s, y - 144 * s),
                (x + lado * 30 * s, y - 30 * s), (x + lado * 12 * s, y - 8 * s),
                (x + lado * 6 * s, y - 60 * s)], cor, shade(cor, .55))
        for i in range(3):
            c.line([(x + lado * (16 + i * 9) * s, y - 140 * s),
                    (x + lado * (14 + i * 7) * s, y - 24 * s)], shade(cor, .72), 3)
    el_mesa(c, x, y, .72 * s)

def _planetas(c, x, y, s):
    c.line([(x - 44 * s, 4), (x + 44 * s, 4)], hx("8e6e35"), 3)
    for dx, dy, r, cor in ((-32, -118, 15, "e6a857"), (2, -96, 19, "57a8c9"),
                           (34, -126, 12, "c96e8e")):
        c.line([(x + dx * s, 4), (x + dx * s, y + (dy - r) * s)], hx("c9bda6"), 1)
        c.ell(x + (dx - r) * s, y + (dy - r) * s, r * 2 * s, r * 2 * s, hx(cor),
              shade(hx(cor), .6))
        c.ell(x + (dx - r * .5) * s, y + (dy - r * .6) * s, r * .8 * s, r * .5 * s,
              tint(hx(cor), .4), tint(hx(cor), .4))
    c.d.ellipse([x - 26 * s, y - 104 * s, x + 30 * s, y - 88 * s],
                outline=hx("f2d964"), width=3)  # anel
    el_estante(c, x, y, .6 * s, 74, 70)

def _velas_flutuantes(c, x, y, s):
    rng = c.rng
    for i in range(6):
        px = x + rng.randrange(-40, 41) * s
        py = y - rng.randrange(70, 150) * s
        el_vela(c, px, py, .7 * s)

def _sacos_ovos(c, x, y, s):
    for dx, sc in ((-24, .9), (8, 1.1), (34, .75)):
        px = x + dx * s
        c.line([(px, y - 96 * s), (px, y - 44 * sc * s)], (235, 240, 245, 170), 1)
        c.ell(px - 17 * sc * s, y - 46 * sc * s, 34 * sc * s, 46 * sc * s,
              hx("e6e0d2"), hx("a89e88"))
        for j in range(3):
            c.d.arc([px - 15 * sc * s, y - (42 - j * 12) * sc * s,
                     px + 15 * sc * s, y - (24 - j * 12) * sc * s],
                    0, 180, fill=hx("c9c2ae"), width=2)

def _ossos(c, x, y, s):
    for dx, dy, ang in ((-26, -6, -18), (4, -3, 12), (28, -8, 30)):
        px, py = x + dx * s, y + dy * s
        ex = px + 34 * s * math.cos(math.radians(ang))
        ey = py + 34 * s * math.sin(math.radians(ang))
        c.line([(px, py), (ex, ey)], hx("e8e2d2"), max(3, int(6 * s)))
        for bx, by in ((px, py), (ex, ey)):
            c.ell(bx - 6 * s, by - 6 * s, 11 * s, 11 * s, hx("f2ead2"), hx("c9bda6"))
    c.ell(x - 14 * s, y - 30 * s, 28 * s, 24 * s, hx("f2ead2"), hx("c9bda6"))  # cranio
    c.ell(x - 9 * s, y - 21 * s, 7 * s, 8 * s, hx("33291c"), hx("33291c"))
    c.ell(x + 3 * s, y - 21 * s, 7 * s, 8 * s, hx("33291c"), hx("33291c"))
    c.rect(x - 8 * s, y - 10 * s, 16 * s, 7 * s, hx("e8e2d2"), hx("c9bda6"))

def _minerios(c, x, y, s):
    el_rochas(c, x, y, s, "6e6258")
    rng = c.rng
    for i in range(8):
        px = x + rng.randrange(-40, 41) * s; py = y - rng.randrange(4, 26) * s
        cor = hx(rng.choice(["f2c94d", "57c9e6", "e68e57"]))
        c.poly([(px, py - 9 * s), (px + 6 * s, py), (px - 6 * s, py)], cor, shade(cor, .6))
    el_bau(c, x + 30 * s, y + 4 * s, .55 * s)

def _bigorna(c, x, y, s):
    c.rect(x - 26 * s, y - 18 * s, 52 * s, 18 * s, hx("6e4630"), hx("452a1c"))
    aco = hx("8e9aa8")
    c.poly([(x - 34 * s, y - 44 * s), (x + 22 * s, y - 44 * s), (x + 40 * s, y - 34 * s),
            (x + 20 * s, y - 30 * s), (x + 14 * s, y - 18 * s), (x - 16 * s, y - 18 * s),
            (x - 22 * s, y - 30 * s), (x - 34 * s, y - 34 * s)], aco, shade(aco, .55))
    c.rect(x - 20 * s, y - 50 * s, 34 * s, 7 * s, hx("ffb35c"), hx("c9742e"))  # metal quente
    c.glow(x - 3 * s, y - 50 * s, 20 * s, hx("ffb35c"), 60)
    c.line([(x + 26 * s, y - 66 * s), (x + 8 * s, y - 46 * s)], hx("8a6a45"), 6)
    c.rect(x + 18 * s, y - 76 * s, 22 * s, 13 * s, hx("5d6e7a"), hx("38444e"))

def _ferramentas(c, x, y, s):
    c.rect(x - 44 * s, y - 124 * s, 88 * s, 66 * s, hx("6e4f2c"), hx("452f1c"))
    for i in range(4):
        px = x - 32 * s + i * 21 * s
        c.line([(px, y - 112 * s), (px, y - 72 * s)], hx("c9d4de"), 4)   # espada/lamina
        c.line([(px - 7 * s, y - 80 * s), (px + 7 * s, y - 80 * s)], hx("c9a83d"), 3)
        c.ell(px - 4 * s, y - 116 * s, 8 * s, 8 * s, hx("c9a83d"), hx("8e7524"))
    el_bau(c, x, y, .7 * s)

def _boneco_neve(c, x, y, s):
    c.ell(x - 24 * s, y - 38 * s, 48 * s, 38 * s, hx("ffffff"), hx("c2d5e6"))
    c.ell(x - 17 * s, y - 68 * s, 34 * s, 32 * s, hx("ffffff"), hx("c2d5e6"))
    c.ell(x - 12 * s, y - 92 * s, 24 * s, 24 * s, hx("ffffff"), hx("c2d5e6"))
    c.rect(x - 13 * s, y - 96 * s, 26 * s, 5 * s, hx("2c2c38"), hx("14141c"))
    c.rect(x - 9 * s, y - 112 * s, 18 * s, 17 * s, hx("2c2c38"), hx("14141c"))
    c.poly([(x, y - 82 * s), (x + 17 * s, y - 79 * s), (x, y - 76 * s)], hx("f27a26"),
           hx("c94d1a"))
    c.ell(x - 7 * s, y - 86 * s, 4, 4, hx("241f1a"), hx("241f1a"))
    c.rect(x - 14 * s, y - 70 * s, 28 * s, 8 * s, hx("c93d4d"), hx("8e2433"))
    c.line([(x - 16 * s, y - 58 * s), (x - 38 * s, y - 76 * s)], hx("6e4630"), 4)
    c.line([(x + 16 * s, y - 58 * s), (x + 38 * s, y - 72 * s)], hx("6e4630"), 4)

def _pinheiro_luzes(c, x, y, s):
    el_pinheiro(c, x, y, 1.35 * s, neve=True)
    rng = c.rng
    for i in range(16):
        py = y - 26 * s - i * 7 * s
        larg = (46 - i * 2.2) * s
        px = x + rng.randrange(int(-larg), int(larg) + 1)
        cor = hx(rng.choice(["ffd94d", "ff6e6e", "57c9e6", "7dc95e", "ff9ad9"]))
        c.glow(px, py, 8 * s, cor, 70)
        c.ell(px - 3, py - 3, 6, 6, cor, shade(cor, .65))
    c.poly([(x, y - 152 * s), (x + 5 * s, y - 140 * s), (x + 16 * s, y - 140 * s),
            (x + 7 * s, y - 132 * s), (x + 10 * s, y - 120 * s), (x, y - 127 * s),
            (x - 10 * s, y - 120 * s), (x - 7 * s, y - 132 * s), (x - 16 * s, y - 140 * s),
            (x - 5 * s, y - 140 * s)], hx("ffd94d"), hx("c9a83d"))

ELEMENTOS = {
 # herois
 "estacao": hero_estacao, "trem": hero_trem, "carro_voador": hero_carro_voador,
 "casa_colina": hero_casa_colina, "barco": hero_barco,
 "cachoeira_ponte": hero_cachoeira_ponte, "cachoeira_alvos": hero_cachoeira_alvos,
 "tuneis": hero_tuneis, "placa": lambda c, x, y, s: (
     c.rect(x - 4, y - 62, 8, 62, hx("6e4630"), hx("452a1c")),
     c.poly([(x - 44, y - 88), (x + 30, y - 88), (x + 48, y - 74), (x + 30, y - 60),
             (x - 44, y - 60)], hx("a87d4d"), hx("6e4f2c")),
     c.poly([(x - 36, y - 52), (x + 22, y - 52), (x + 22, y - 34), (x - 52, y - 34),
             (x - 52, y - 52)], hx("8a6a45"), hx("5e4630")),
     el_lampiao(c, x + 62, y, .85)),
 "mandragoras": lambda c, x, y, s: hero_mandragoras(c, x, y, s),
 "plantas_grandes": lambda c, x, y, s: hero_mandragoras(c, x, y, s, plantas=True),
 "aros_voo": hero_aros_voo, "arvore_viva": lambda c, x, y, s: hero_arvore_viva(c, x, y, s),
 "arvore_velha": lambda c, x, y, s: hero_arvore_viva(c, x, y, s, velha=True),
 "arvore_morta_grande": lambda c, x, y, s: (
     el_arvore(c, x, y, 1.7, morta=True), el_coruja(c, x - 52, y - 118, 1.0),
     el_coruja(c, x + 58, y - 104, .8)),
 "teia_aranha": lambda c, x, y, s: (
     el_arvore(c, x - 118, y, 1.25, morta=True), el_arvore(c, x + 118, y, 1.25, morta=True),
     el_teia(c, x, y - 34, 1.6, aranha=True)),
 "cabana": hero_cabana, "loja_doces": hero_loja_doces,
 "libelulas": lambda c, x, y, s: (
     el_arvore(c, x - 96, y, 1.1, morta=True),
     [ (lambda px, py, cor: (
         c.ell(px - 16, py - 10, 15, 7, (200, 240, 255, 150), (160, 210, 240, 120)),
         c.ell(px + 2, py - 10, 15, 7, (200, 240, 255, 150), (160, 210, 240, 120)),
         c.line([(px - 14, py + 6), (px + 16, py - 2)], hx(cor), 5),
         c.ell(px + 13, py - 7, 9, 9, hx(cor), shade(hx(cor), .6))))(
         x + dx, y + dy, cor)
       for dx, dy, cor in ((-40, -118, "57c9e6"), (46, -142, "b87ae6"),
                           (104, -96, "57e6a8"), (-118, -84, "f2a83d")) ]),
 "ponte_bandeiras": hero_ponte_bandeiras, "ponte_dragoes": hero_ponte_dragoes,
 "ponte_gigantes": hero_ponte_gigantes, "ponte_corda": lambda c, x, y, s: (
     el_ponte(c, x, y - 34, 1.05, corda=True),
     c.ell(x - 120, y + 26, 240, 34, hx("3d9ec9"), hx("2e7da8"))),
 "fogao": hero_fogao, "casas_chuva": hero_casas_chuva, "casas_chamas": hero_casas_chamas,
 "casas_nevada": hero_casas_nevada, "casa_assombrada": hero_casa_assombrada,
 "torre_corujas": lambda c, x, y, s: el_torre(c, x, y, 1.28, "7d7466", "4a3d5e",
                                              corujas=True),
 "torre_relogio": lambda c, x, y, s: el_torre(c, x, y, 1.3, "b8a888", "5e4a6e",
                                              relogio=True),
 "torre_negra": lambda c, x, y, s: el_torre(c, x, y, 1.42, "3d3a4a", "1c1a28",
                                            espinhos=True),
 "torres_fantasma": hero_torres_fantasma,
 "portao_gargulas": hero_portao_gargulas,
 "portao_negro": lambda c, x, y, s: hero_portao_negro(c, x, y, s),
 "ponte_demonio": hero_ponte_demonio, "muralha": hero_muralha,
 "arena_duelo": hero_arena, "vulcao": hero_vulcao, "fornalha": hero_fornalha,
 "lareiras": hero_lareiras, "caldeirao": hero_caldeirao,
 "cao_tres_cabecas": hero_cao, "dragao_cofre": hero_dragao_cofre,
 "elefante": hero_elefante, "aranha_gigante": hero_aranha_gigante,
 "portao_polvo": hero_portao_polvo, "basilisco": hero_basilisco,
 "catapulta": lambda c, x, y, s: (el_catapulta(c, x - 30, y + 6, 1.25),
                                  el_tenda(c, x + 104, y + 10, .9, "7a6a4d"),
                                  el_bandeira(c, x + 52, y + 4, .95, "c93d4d")),
 "armaduras": lambda c, x, y, s: [el_armadura(c, x + dx, y, 1.18)
                                   for dx in (-104, 0, 104)],
 "biblioteca": hero_biblioteca, "bola_cristal": hero_bola_cristal,
 "escadaria": lambda c, x, y, s: hero_escadaria(c, x, y, s),
 "escadas_infinitas": lambda c, x, y, s: hero_escadaria(c, x, y, s, infinita=True),
 "retratos": lambda c, x, y, s: [el_quadro(c, x + dx, y - 96, 1.22)
                                  for dx in (-112, 0, 112)],
 "telescopio": hero_telescopio, "pilha_objetos": hero_pilha_objetos,
 "chaves_voadoras": hero_chaves, "espelho_grande": hero_sala_espelho,
 "mesas_salao": hero_mesas_salao, "pecas_xadrez": hero_xadrez,
 "ruina_colunas": lambda c, x, y, s: hero_ruina(c, x, y, s),
 "ruina_arco": lambda c, x, y, s: hero_ruina(c, x, y, s, arco=True),
 "grades": hero_grades, "canal_esgoto": hero_canal, "vagonete": hero_vagonete,
 "colunas_sub": lambda c, x, y, s: hero_submerso_ruinas(c, x, y, s),
 "casas_sub": lambda c, x, y, s: hero_submerso_ruinas(c, x, y, s, casas=True),
 "torre_inundada": hero_torre_inundada, "tumbas": hero_tumbas,
 "porta_tumba": lambda c, x, y, s: (
     el_arco_porta(c, x, y, 1.45, 96, 128, "7d7466", "1c1610"),
     c.rect(x - 34, y - 102, 68, 102, hx("5d5648"), hx("3d382e")),
     c.ell(x - 17, y - 92, 34, 34, hx("c9a83d"), hx("8e7524")),
     c.ell(x - 9, y - 84, 18, 18, hx("f2d964"), hx("b8872e")),
     el_tocha(c, x - 86, y, .95), el_tocha(c, x + 86, y, .95)),
 "passagem_neve": hero_passagem_neve, "picos_brancos": hero_picos,
 "entrada_mina": lambda c, x, y, s: hero_entrada_mina(c, x, y, s),
 "cristais_grandes": lambda c, x, y, s: (
     el_cristais(c, x - 84, y, 1.5, "57c9e6"), el_cristais(c, x + 10, y, 1.95, "b87ae6"),
     el_cristais(c, x + 104, y, 1.35, "57e6a8")),
 "bandeiras_campo": hero_bandeiras_campo,
 # laterais / pequenos
 "lampiao": lambda c, x, y, s: el_lampiao(c, x, y, s),
 "lampiao_verde": lambda c, x, y, s: el_lampiao(c, x, y, s, "a8ffb0"),
 "caixas": _caixas, "cerca": lambda c, x, y, s: el_cerca(c, x, y, s),
 "cerca_ferro": lambda c, x, y, s: el_cerca(c, x, y, s, ferro=True),
 "arvore": lambda c, x, y, s: el_arvore(c, x, y, s * 1.05),
 "arvore_morta": lambda c, x, y, s: el_arvore(c, x, y, s * 1.05, morta=True),
 "arvore_savana": lambda c, x, y, s: (
     c.poly([(x - 5 * s, y), (x - 2 * s, y - 46 * s), (x + 3 * s, y - 46 * s),
             (x + 6 * s, y)], hx("6e4f33"), hx("452f1c")),
     c.line([(x, y - 40 * s), (x - 30 * s, y - 62 * s)], hx("6e4f33"), 6),
     c.line([(x, y - 42 * s), (x + 32 * s, y - 64 * s)], hx("6e4f33"), 6),
     c.ell(x - 56 * s, y - 84 * s, 112 * s, 30 * s, hx("7a9e3d"), hx("52702a")),
     c.ell(x - 40 * s, y - 92 * s, 80 * s, 24 * s, hx("8eb84d"), hx("5d8033"))),
 "pinheiro": lambda c, x, y, s: el_pinheiro(c, x, y, s * 1.15),
 "pinheiro_neve": lambda c, x, y, s: el_pinheiro(c, x, y, s * 1.15, neve=True),
 "pinheiro_luzes": _pinheiro_luzes, "boneco_neve": _boneco_neve,
 "rochas": lambda c, x, y, s: el_rochas(c, x, y, s),
 "rochas_sub": lambda c, x, y, s: el_rochas(c, x, y, s, "5e8a94"),
 "rocha_lava": lambda c, x, y, s: (
     el_rochas(c, x, y, s, "4a2e2a"),
     c.line([(x - 24 * s, y - 8 * s), (x - 4 * s, y - 20 * s), (x + 18 * s, y - 12 * s)],
            hx("ff7a26"), 3)),
 "cogumelos": _cogumelos, "junco": _junco, "aboboras": _aboboras,
 "flores": lambda c, x, y, s: [(
     c.line([(x + dx * s, y), (x + dx * s, y - 20 * s)], hx("3d8e45"), 2),
     c.ell(x + (dx - 6) * s, y - 30 * s, 12 * s, 11 * s,
           hx(cor), shade(hx(cor), .65)),
     c.ell(x + (dx - 2.5) * s, y - 26 * s, 5 * s, 5 * s, hx("ffd94d"), hx("c9a83d")))
     for dx, cor in ((-34, "e65e8e"), (-12, "f2a83d"), (12, "b87ae6"), (34, "e65e6e"))],
 "vasos": lambda c, x, y, s: (el_vaso(c, x - 22 * s, y, .95 * s),
                              el_vaso(c, x + 24 * s, y, .8 * s, grande=True)),
 "torre_bandeira": lambda c, x, y, s: (
     c.rect(x - 20 * s, y - 92 * s, 40 * s, 92 * s, hx("b8a888"), hx("7d7466")),
     c.poly([(x - 27 * s, y - 92 * s), (x, y - 124 * s), (x + 27 * s, y - 92 * s)],
            hx("8e3d4d"), hx("5e2433")),
     el_bandeira(c, x, y - 118 * s, .6 * s, "f2c94d"),
     c.janela_luz(x - 6 * s, y - 72 * s, 12 * s, 16 * s)),
 "teia": lambda c, x, y, s: el_teia(c, x, y - 8 * s, .95 * s, aranha=True),
 "casa": lambda c, x, y, s: el_casa(c, x, y, s * .95),
 "casa_chamas": lambda c, x, y, s: el_casa(c, x, y, s, chamas=True),
 "ruina_casa": lambda c, x, y, s: (
     c.rect(x - 38 * s, y - 62 * s, 76 * s, 62 * s, hx("57a88e"), hx("356e5a")),
     c.poly([(x - 44 * s, y - 62 * s), (x - 8 * s, y - 94 * s), (x + 20 * s, y - 70 * s),
             (x + 44 * s, y - 62 * s)], hx("2e6e5a"), hx("1c4a3c")),
     c.janela_luz(x - 24 * s, y - 48 * s, 14 * s, 18 * s, hx("a8ffb0")),
     el_rochas(c, x + 30 * s, y + 4 * s, .6 * s, "57a88e")),
 "pedras_runa": lambda c, x, y, s: [(
     c.poly([(x + (dx - 13) * s, y), (x + (dx - 9) * s, y - alt * s),
             (x + (dx + 10) * s, y - alt * s), (x + (dx + 14) * s, y)],
            hx("8e968e"), hx("5d665c")),
     c.glow(x + dx * s, y - alt * .6 * s, 11 * s, hx("57e6c9"), 55),
     c.line([(x + dx * s, y - alt * .78 * s), (x + dx * s, y - alt * .42 * s)],
            hx("a8ffe6"), 3),
     c.line([(x + (dx - 6) * s, y - alt * .62 * s), (x + (dx + 6) * s, y - alt * .62 * s)],
            hx("a8ffe6"), 3))
     for dx, alt in ((-30, 58), (2, 76), (32, 50))],
 "estatua_cavaleiro": _estatua_cavaleiro, "estatua_quebrada": _estatua_quebrada,
 "coluna_quebrada": lambda c, x, y, s: (
     el_coluna(c, x - 14 * s, y, .9 * s, 62, "b8ae9a"),
     c.rect(x + 2 * s, y - 16 * s, 52 * s, 17 * s, hx("b8ae9a"), hx("7d7466")),
     c.ell(x + 44 * s, y - 18 * s, 18 * s, 20 * s, hx("c9bda6"), hx("7d7466"))),
 "panelas": _panelas, "mesa": lambda c, x, y, s: el_mesa(c, x, y, s),
 "muro": lambda c, x, y, s: (
     c.rect(x - 52 * s, y - 74 * s, 104 * s, 74 * s, hx("7d7a8e"), hx("4d4a5e")),
     [c.rect(x - 50 * s + i * 21 * s, y - 88 * s, 13 * s, 15 * s, hx("7d7a8e"),
             hx("4d4a5e")) for i in range(5)],
     c.janela_luz(x - 6 * s, y - 56 * s, 12 * s, 16 * s)),
 "ossos": _ossos, "tocha": lambda c, x, y, s: el_tocha(c, x, y, s),
 "tocha_verde": lambda c, x, y, s: el_tocha(c, x, y, s, "a8ffb0"),
 "tocha_int": lambda c, x, y, s: el_tocha(c, x, y, s),
 "tenda": lambda c, x, y, s: el_tenda(c, x, y, s),
 "bandeiras": lambda c, x, y, s: (el_bandeira(c, x - 24 * s, y, .95 * s, "c93d4d"),
                                  el_bandeira(c, x + 26 * s, y, .85 * s, "2e5e8e")),
 "armadura": lambda c, x, y, s: el_armadura(c, x, y, s),
 "escada_biblio": lambda c, x, y, s: (
     c.line([(x - 26 * s, y), (x + 22 * s, y - 118 * s)], hx("8a6a45"), 6),
     c.line([(x - 8 * s, y), (x + 40 * s, y - 118 * s)], hx("8a6a45"), 6),
     [c.line([(x - 22 * s + i * 8 * s, y - 16 * s - i * 17 * s),
              (x - 4 * s + i * 8 * s, y - 16 * s - i * 17 * s)], hx("a87d4d"), 5)
      for i in range(6)]),
 "globo": lambda c, x, y, s: el_globo(c, x, y, s),
 "cortina": _cortina,
 "prateleira_xicaras": lambda c, x, y, s: (
     el_estante(c, x, y, .72 * s, 78, 96),
     [c.ell(x - 30 * s + i * 20 * s, y - 104 * s, 15 * s, 11 * s, hx("f2ead2"),
            hx("c9bda6")) for i in range(4)]),
 "frascos": lambda c, x, y, s: el_estante(c, x, y, .85 * s, 76, 104, frascos=True),
 "candelabro": lambda c, x, y, s: el_candelabro(c, x, y, s),
 "quadro": lambda c, x, y, s: (el_quadro(c, x, y - 92 * s, .95 * s),
                               el_candelabro(c, x + 40 * s, y, .7 * s)),
 "planetas": _planetas, "bau": lambda c, x, y, s: el_bau(c, x, y, s),
 "espelho_pequeno": lambda c, x, y, s: el_espelho(c, x, y, s),
 "colunata": _colunata, "fonte": _fonte,
 "porta_grande": lambda c, x, y, s: el_arco_porta(c, x, y, 1.0 * s, 66, 104,
                                                  "8e7d63", "33241a"),
 "velas": lambda c, x, y, s: [el_vela(c, x + dx * s, y, .95 * s)
                               for dx in (-26, 0, 26)],
 "velas_flutuantes": _velas_flutuantes,
 "correntes": lambda c, x, y, s: [(
     [c.ell(x + dx * s - 4, 6 + i * 13, 9, 11, (0, 0, 0, 0), hx("9aa4ae"))
      for i in range(8)],
     c.poly([(x + (dx - 8) * s, 112), (x + (dx + 8) * s, 112), (x + dx * s, 132)],
            hx("7d8894"), hx("4d5866"))) for dx in (-22, 22)],
 "algas": lambda c, x, y, s: el_algas(c, x, y, s),
 "canos": lambda c, x, y, s: (
     c.rect(x - 14 * s, 0, 28 * s, y - 60 * s, hx("5d7a72"), hx("384d47")),
     c.rect(x - 20 * s, y - 96 * s, 40 * s, 14 * s, hx("6e8e84"), hx("42594f")),
     c.ell(x - 24 * s, y - 66 * s, 48 * s, 20 * s, hx("47665c"), hx("2c423c")),
     c.ell(x - 15 * s, y - 62 * s, 30 * s, 13 * s, hx("12241a"), hx("0a1810")),
     [c.ell(x - 8 * s + i * 9 * s, y - 52 * s + i * 13 * s, 7, 9,
            (168, 255, 176, 150), (87, 230, 142, 180)) for i in range(3)]),
 "cristais": lambda c, x, y, s: el_cristais(c, x, y, s),
 "lanterna_mina": lambda c, x, y, s: (
     c.rect(x - 4 * s, y - 66 * s, 8 * s, 66 * s, hx("6e4f2c"), hx("452f1c")),
     el_lampiao(c, x + 16 * s, y - 34 * s, .66 * s)),
 "lapide": lambda c, x, y, s: el_lapide(c, x, y, s * 1.1),
 "tesouro": lambda c, x, y, s: (el_pilha_ouro(c, x, y, .95 * s),
                                el_bau(c, x + 8 * s, y - 30 * s, .62 * s)),
 "vagonete_pequeno": lambda c, x, y, s: hero_vagonete(c, x, y - 8 * s, s * .62),
 "minerios": _minerios,
 "lago_caverna": lambda c, x, y, s: (
     c.ell(x - 52 * s, y - 14 * s, 104 * s, 26 * s, hx("2e6e96"), hx("1a4a66")),
     c.line([(x - 34 * s, y - 4 * s), (x + 30 * s, y - 4 * s)], hx("a8e6ff"), 3),
     el_cristais(c, x + 34 * s, y - 8 * s, .55 * s, "57c9e6")),
 "lago_gelo": lambda c, x, y, s: (
     c.ell(x - 54 * s, y - 12 * s, 108 * s, 24 * s, hx("b8e0f2"), hx("7ab8d9")),
     c.line([(x - 36 * s, y - 2 * s), (x + 28 * s, y - 6 * s)], hx("ffffff"), 3)),
 "torre": lambda c, x, y, s: el_torre(c, x, y, .92 * s),
 "torre_vigia": lambda c, x, y, s: (
     [c.line([(x + dx * s, y), (x + dx * .45 * s, y - 86 * s)], hx("6e4f2c"), 7)
      for dx in (-30, 30)],
     c.rect(x - 36 * s, y - 104 * s, 72 * s, 26 * s, hx("8a6a45"), hx("5e4630")),
     c.poly([(x - 44 * s, y - 104 * s), (x, y - 132 * s), (x + 44 * s, y - 104 * s)],
            hx("a84d35"), hx("70331f")),
     el_bandeira(c, x, y - 126 * s, .5 * s, "2e7da8")),
 "alvo": lambda c, x, y, s: el_alvo(c, x, y, s),
 "ponte_escura": lambda c, x, y, s: el_ponte(c, x, y - 6 * s, .72 * s, "4d4456", 2, cor_vao="241a33"),
 "pilha_ouro": lambda c, x, y, s: el_pilha_ouro(c, x, y, s),
 "torre_espinhos": lambda c, x, y, s: el_torre(c, x, y, .98 * s, "3d3a44", "1c1a24",
                                               espinhos=True),
 "bigorna": _bigorna, "ferramentas": _ferramentas,
 "catapulta_pequena": lambda c, x, y, s: el_catapulta(c, x, y, .82 * s),
 "sacos_ovos": _sacos_ovos,
}

# ---------- bases de cena ----------
def _scatter_exterior(c, base):
    """Elementos de meio/perto que dao profundidade (longe das bordas)."""
    rng = c.rng
    if base == "floresta":
        for x, s in ((58, 1.15), (422, 1.2)):
            el_arvore(c, x, 232, s, "2e6e35")
        for x in (128, 352):
            el_pinheiro(c, x, 214, .8)
    elif base == "campo":
        for x, s in ((62, .95), (418, 1.0)):
            el_arvore(c, x, 228, s)
    elif base == "montanha":
        for x, s in ((60, 1.0), (420, 1.05)):
            el_pinheiro(c, x, 230, s, neve=(c.mood.startswith("neve")))
        el_rochas(c, 130, 236, .7); el_rochas(c, 350, 236, .65)
    elif base == "fortaleza":
        el_rochas(c, 58, 240, .6); el_rochas(c, 422, 240, .6)
    elif base == "agua":
        el_rochas(c, 62, 240, .65, "7d8a8e"); el_rochas(c, 418, 240, .6, "7d8a8e")
    elif base == "pantano":
        el_arvore(c, 60, 230, 1.05, morta=True); el_arvore(c, 420, 230, 1.1, morta=True)
        _junco(c, 132, 238, .8); _junco(c, 348, 238, .8)
    elif base == "lava":
        el_rochas(c, 62, 234, .85, "4a2e2a"); el_rochas(c, 418, 234, .9, "4a2e2a")

def base_exterior(c, spec):
    _, _, base, mood, longe, chao_tipo, tempo, heroi, laterais = spec
    ceu(c)
    if longe == "montanhas":
        longe_montanhas(c, neve=mood.startswith("neve"))
    elif longe == "colinas":
        longe_colinas(c)
    elif longe == "floresta":
        longe_floresta(c)
    elif longe == "castelo":
        longe_castelo(c)
    elif longe == "cidade_branca":
        longe_castelo(c, branco=True)
    elif longe == "cidade_fantasma":
        longe_castelo(c, fantasma=True)
    chao(c, chao_tipo)
    # chao lateral continuo (side-scroller): sem caminho em perspectiva
    y_base = HORIZONTE + 14
    for sx, larg in ((92, 120), (388, 120), (240, 220)):
        c.ell(sx - larg // 2, y_base + 2, larg, 16, (8, 10, 20, 66), (8, 10, 20, 0))
    ELEMENTOS[laterais[0]](c, 92, y_base + 6, .82)
    ELEMENTOS[laterais[1]](c, 388, y_base + 6, .82)
    ELEMENTOS[heroi](c, 240, y_base, 1.0)
    _scatter_exterior(c, base)

def base_interior(c, spec):
    _, _, base, mood, longe, chao_tipo, tempo, heroi, laterais = spec
    parede, esc, trim, janela = (hx(v) for v in MOODS[mood])
    rng = c.rng
    for i in range(10):  # parede em faixas com textura de pedra/madeira
        cor = mix(tint(parede, .14), esc, i / 9)
        c.d.rectangle([0, i * 19, W, i * 19 + 18], fill=cor)
    for lin in range(9):
        yy = 14 + lin * 21
        c.line([(0, yy), (W, yy)], shade(parede, .9), 1)
        for col in range(7):
            px = col * 72 + (lin % 2) * 36
            c.line([(px, yy), (px, yy + 21)], shade(parede, .92), 1)
    # teto com vigas + lustre
    c.d.rectangle([0, 0, W, 20], fill=hx("4a3524"))
    for i in range(6):
        c.rect(18 + i * 84, 0, 13, 26, hx("6e4f2c"), hx("3d2c1c"))
    c.line([(240, 18), (240, 42)], hx("8e6e35"), 3)
    c.d.ellipse([208, 40, 272, 54], outline=hx("c9a83d"), width=4)
    for dx in (-28, -10, 10, 28):
        el_vela(c, 240 + dx, 44, .62)
    # fundo conforme o tema
    if longe in ("janelas", "janelas_altas"):
        alt = 118 if longe == "janelas_altas" else 88
        for cx in (86, 240, 394):
            c.poly([(cx - 27, 168), (cx - 27, 168 - alt), (cx, 150 - alt),
                    (cx + 27, 168 - alt), (cx + 27, 168)], trim, shade(trim, .6))
            cor_j = janela if mood != "quente" or cx != 240 else hx("ffd98a")
            c.poly([(cx - 20, 164), (cx - 20, 168 - alt + 6), (cx, 156 - alt),
                    (cx + 20, 168 - alt + 6), (cx + 20, 164)], cor_j, shade(cor_j, .65))
            if mood in ("noite_int", "frio"):
                for _ in range(7):
                    px, py = cx + rng.randrange(-16, 17), rng.randrange(168 - alt, 150)
                    c.ell(px, py, 3, 3, hx("ffffff"), hx("ffffff"))
                c.ell(cx + 4, 168 - alt + 8, 15, 15, hx("f2ead2"), hx("c9bda6"))
            c.line([(cx, 156 - alt), (cx, 164)], shade(trim, .7), 3)
            c.line([(cx - 20, 168 - alt // 2), (cx + 20, 168 - alt // 2)], shade(trim, .7), 3)
    elif longe == "janela_redonda":
        c.ell(168, 18, 144, 144, trim, shade(trim, .6))
        c.ell(178, 28, 124, 124, hx("1c2c5e"), hx("101c3d"))
        for _ in range(24):
            px, py = rng.randrange(192, 289), rng.randrange(40, 140)
            if (px - 240) ** 2 + (py - 90) ** 2 < 56 ** 2:
                c.ell(px, py, 3, 3, hx("ffffff"), hx("ffffff"))
        c.ell(252, 44, 30, 30, hx("f2ead2"), hx("c9bda6"))
        c.line([(240, 28), (240, 152)], shade(trim, .7), 4)
        c.line([(178, 90), (302, 90)], shade(trim, .7), 4)
    elif longe == "cupula":
        c.poly([(70, 92), (140, 22), (340, 22), (410, 92)], hx("141c3d"), hx("0a1024"))
        for _ in range(60):
            px, py = rng.randrange(96, 385), rng.randrange(26, 88)
            c.ell(px, py, 3, 3, hx("ffffff"), hx("ffffff"))
        c.ell(322, 34, 26, 26, hx("f2ead2"), hx("c9bda6"))
        for i in range(5):
            c.line([(110 + i * 65, 88), (150 + i * 45, 24)], trim, 4)
        c.rect(62, 88, 356, 10, trim, shade(trim, .6))
    elif longe in ("estantes", "quadros", "colunas", "arcos_int"):
        for cx in (64, 416):
            if longe == "estantes":
                el_estante(c, cx, 196, .92, 84, 128)
            elif longe == "quadros":
                el_quadro(c, cx, 92, 1.0)
            elif longe == "colunas":
                el_coluna(c, cx, 202, 1.05, 158, "c9bda6")
            else:
                el_arco_porta(c, cx, 198, .95, 72, 122, "8e887a", "241f2e")
    # rodape + piso
    c.d.rectangle([0, 182, W, 192], fill=trim)
    c.d.rectangle([0, 182, W, 185], fill=tint(trim, .3))
    chao(c, chao_tipo)
    y_base = 206
    if longe not in ("estantes", "quadros", "colunas", "arcos_int"):
        ELEMENTOS[laterais[0]](c, 84, y_base, .88)
        ELEMENTOS[laterais[1]](c, 396, y_base, .88)
    else:
        ELEMENTOS[laterais[0]](c, 140, y_base + 8, .78)
        ELEMENTOS[laterais[1]](c, 340, y_base + 8, .78)
    ELEMENTOS[heroi](c, 240, y_base, 1.0)
    # colunas de perto nas bordas internas (profundidade, sem cortar no ladrilho)
    el_coluna(c, 26, 246, .9, 196, "b8ae9a")
    el_coluna(c, 454, 246, .9, 196, "b8ae9a")

def base_estufa(c, spec):
    _, _, base, mood, longe, chao_tipo, tempo, heroi, laterais = spec
    ceu(c)
    longe_colinas(c, hx("7ab87a"))
    # estrutura de vidro: arco + caixilhos
    c.poly([(36, 200), (36, 92), (140, 26), (340, 26), (444, 92), (444, 200)],
           (190, 235, 245, 26), (220, 245, 250, 160))
    for i in range(7):
        px = 36 + i * 68
        topo = 92 - int(62 * math.sin(math.pi * i / 6))
        c.line([(px, 200), (px, topo)], hx("3d6e57"), 4)
    for yy in (66, 112, 156):
        c.line([(36, yy + 26), (444, yy + 26)], (61, 110, 87, 170), 3)
    c.line([(36, 92), (140, 26), (340, 26), (444, 92)], hx("2e5e47"), 6)
    c.poly([(90, 190), (210, 44), (258, 44), (150, 190)], (255, 255, 255, 46),
           (255, 255, 255, 0))
    chao(c, chao_tipo)
    ELEMENTOS[laterais[0]](c, 84, 212, .9)
    ELEMENTOS[laterais[1]](c, 396, 212, .9)
    ELEMENTOS[heroi](c, 240, 208, 1.0)
    el_planta_grande(c, 44, 240, .95)
    el_planta_grande(c, 436, 240, .95)

def base_masmorra(c, spec):
    _, _, base, mood, longe, chao_tipo, tempo, heroi, laterais = spec
    parede, esc, trim, janela = (hx(v) for v in MOODS[mood])
    rng = c.rng
    for i in range(11):
        cor = mix(tint(parede, .1), shade(esc, .85), i / 10)
        c.d.rectangle([0, i * 19, W, i * 19 + 18], fill=cor)
    for lin in range(10):  # blocos de pedra
        yy = 10 + lin * 20
        c.line([(0, yy), (W, yy)], shade(parede, .82), 2)
        for col in range(6):
            px = col * 84 + (lin % 2) * 42 + rng.randrange(-4, 5)
            c.line([(px, yy), (px, yy + 20)], shade(parede, .86), 2)
    # arcos de fundo
    if longe in ("arcos", "tunel", "colunas", "colunas_serpente"):
        for cx in (78, 240, 402):
            if longe.startswith("colunas"):
                el_coluna(c, cx, 204, 1.0, 150,
                          "6e9e7d" if longe == "colunas_serpente" else "9a958c")
                if longe == "colunas_serpente":
                    c.ell(cx - 12, 44, 24, 18, hx("3d7a4d"), hx("244d30"))
                    c.ell(cx - 6, 49, 4, 4, hx("ffd94d"), hx("ffd94d"))
                    c.ell(cx + 3, 49, 4, 4, hx("ffd94d"), hx("ffd94d"))
            else:
                el_arco_porta(c, cx, 200, 1.02, 82, 128,
                              "#" [0:0] + "%02x%02x%02x" % shade(parede, 1.18),
                              "%02x%02x%02x" % shade(esc, .55))
    # teto de caverna com estalactites
    pts = [(0, 0), (W, 0)]
    x = W
    while x > 0:
        larg = rng.randrange(26, 52); alt = rng.randrange(18, 52)
        pts += [(x - larg // 2, alt), (x - larg, rng.randrange(4, 16))]
        x -= larg
    c.poly(pts, shade(esc, .78), shade(esc, .5))
    for _ in range(10):
        px = rng.randrange(20, W - 20)
        c.ell(px, rng.randrange(6, 30), 4, 4, hx("a8e6ff"), hx("a8e6ff"))
    chao(c, chao_tipo)
    y_base = 208
    ELEMENTOS[laterais[0]](c, 82, y_base + 4, .88)
    ELEMENTOS[laterais[1]](c, 398, y_base + 4, .88)
    ELEMENTOS[heroi](c, 240, y_base, 1.0)
    # rochas de perto
    el_rochas(c, 48, 248, .8, "%02x%02x%02x" % shade(parede, .9))
    el_rochas(c, 432, 248, .85, "%02x%02x%02x" % shade(parede, .9))

def base_submerso(c, spec):
    _, _, base, mood, longe, chao_tipo, tempo, heroi, laterais = spec
    rng = c.rng
    for i in range(14):
        cor = mix(hx("2e9ec2"), hx("0a3d5e"), i / 13)
        c.d.rectangle([0, i * 20, W, i * 20 + 19], fill=cor)
    # superficie + raios de luz
    for i in range(14):
        px = i * 36 + rng.randrange(-6, 7)
        c.ell(px, -6, 44, 16, (190, 240, 255, 150), (150, 220, 245, 100))
    for i in range(5):
        px = 52 + i * 96 + rng.randrange(-14, 15)
        c.poly([(px, 0), (px + 30, 0), (px + 74, 230), (px + 16, 230)],
               (190, 240, 255, 42), (190, 240, 255, 0))
    # silhuetas longe
    longe_montanhas(c, cor=hx("1a6e8a"))
    chao(c, chao_tipo, y0=216)
    ELEMENTOS[laterais[0]](c, 80, 232, .95)
    ELEMENTOS[laterais[1]](c, 400, 232, .95)
    ELEMENTOS[heroi](c, 240, 226, 1.0)
    el_algas(c, 42, 254, 1.05)
    el_algas(c, 438, 254, 1.05)
    for i in range(26):  # bolhas
        px, py = rng.randrange(14, W - 14), rng.randrange(24, 238)
        r = rng.randrange(2, 6)
        c.ell(px - r, py - r, r * 2, r * 2, (200, 242, 255, 60), (220, 250, 255, 190))
        c.ell(px - r // 2, py - r // 2, 2, 2, (255, 255, 255, 220), (255, 255, 255, 220))

def base_lava(c, spec):
    _, _, base, mood, longe, chao_tipo, tempo, heroi, laterais = spec
    ceu(c)
    longe_montanhas(c, cor=hx("57222e"))
    chao(c, chao_tipo)
    ELEMENTOS[laterais[0]](c, 88, 212, .9)
    ELEMENTOS[laterais[1]](c, 392, 212, .9)
    ELEMENTOS[heroi](c, 240, 206, 1.0)
    el_rochas(c, 52, 242, .85, "3d2622")
    el_rochas(c, 428, 242, .9, "3d2622")

BASES = {
 "campo": base_exterior, "floresta": base_exterior, "vila": base_exterior,
 "montanha": base_exterior, "fortaleza": base_exterior, "agua": base_exterior,
 "pantano": base_exterior, "interior": base_interior, "estufa": base_estufa,
 "masmorra": base_masmorra, "submerso": base_submerso, "lava": base_lava,
}

# ---------- clima por cima ----------
def clima(c, tempo):
    rng = c.rng
    if tempo == "chuva":
        for _ in range(78):
            x, y = rng.randrange(W), rng.randrange(H - 18)
            c.line([(x, y), (x - 4, y + 13)], (190, 220, 245, 165), 1)
        if rng.random() < 0.85:  # relampago
            px = rng.choice([118, 348])
            pts = [(px, 8)]
            for i in range(5):
                px += rng.randrange(-16, 17)
                pts.append((px, 8 + (i + 1) * 24))
            c.glow(pts[2][0], pts[2][1], 46, hx("fff2a8"), 55)
            c.line(pts, hx("fff7c2"), 4)
            c.line(pts, hx("ffffff"), 2)
    elif tempo == "neve":
        for _ in range(66):
            x, y = rng.randrange(W), rng.randrange(H)
            r = rng.choice([2, 2, 3])
            c.ell(x, y, r, r, (255, 255, 255, rng.randrange(150, 255)),
                  (255, 255, 255, 120))
    elif tempo == "brasas":
        for _ in range(38):
            x, y = rng.randrange(W), rng.randrange(40, H)
            cor = hx(rng.choice(["ffb35c", "ff7a26", "ffd94d"]))
            c.ell(x, y, 3, 3, cor + (rng.randrange(140, 255),), cor)
    elif tempo == "nevoa":
        for i in range(4):
            yy = 142 + i * 24
            for j in range(2):
                px = (j * 252 + rng.randrange(-30, 31)) % W
                c.ell(px - 84, yy, 168, 20, (232, 240, 244, 52), (232, 240, 244, 0))
    elif tempo == "vagalumes":
        for _ in range(24):
            x, y = rng.randrange(16, W - 16), rng.randrange(70, 238)
            c.glow(x, y, 7, hx("d9ffb0"), 70)
            c.ell(x - 1, y - 1, 3, 3, hx("f2ffd9"), hx("d9ffb0"))
    elif tempo == "fumaca":
        for i in range(5):
            px = 70 + i * 88 + rng.randrange(-16, 17)
            for j in range(3):
                c.ell(px - 22 + j * 13, 66 - j * 17, 46 + j * 14, 24 + j * 6,
                      (96, 90, 96, 120), (70, 64, 72, 80))
    elif tempo == "bolhas":
        pass  # ja na base submersa

def render(spec):
    fase, nome, base, mood = spec[0], spec[1], spec[2], spec[3]
    c = Ctx(fase, nome, mood)
    BASES[base](c, spec)
    clima(c, spec[6])
    # textura pixel: speckle escuro/claro (mais no chao e estruturas)
    rng = c.rng
    for _ in range(450):
        px = rng.randrange(W)
        py = rng.randrange(46, H) if rng.random() < .82 else rng.randrange(H)
        tam = 2 if rng.random() < .72 else 3
        if rng.random() < .58:
            cor = (10, 10, 22, rng.randrange(32, 80))
        else:
            cor = (255, 246, 220, rng.randrange(26, 66))
        c.d.rectangle([px, py, px + tam - 1, py + tam - 2], fill=cor)
    # vinheta sutil simetrica (combina no ladrilho espelhado)
    for i in range(4):
        alfa = 34 - i * 8
        c.d.rectangle([i * 8, 0, i * 8 + 7, H], fill=(6, 6, 20, alfa))
        c.d.rectangle([W - i * 8 - 8, 0, W - i * 8 - 1, H], fill=(6, 6, 20, alfa))
        c.d.rectangle([0, i * 6, W, i * 6 + 5], fill=(6, 6, 20, alfa * 2 // 3))
        c.d.rectangle([0, H - i * 7 - 7, W, H - i * 7 - 1], fill=(6, 6, 20, alfa))
    img = ImageEnhance.Brightness(c.img).enhance(0.92)
    img = ImageEnhance.Color(img).enhance(1.10)
    img = ImageEnhance.Contrast(img).enhance(1.06)
    return img.resize((W * ESCALA, H * ESCALA), Image.NEAREST)

def main():
    assert len(SPECS) == 76, len(SPECS)
    fases = [s[0] for s in SPECS]
    assert sorted(fases) == list(range(76)), "fases devem ser 0..75 sem repetir"
    faltando = [s[7] for s in SPECS if s[7] not in ELEMENTOS] + \
               [e for s in SPECS for e in s[8] if e not in ELEMENTOS]
    assert not faltando, "elementos sem desenho: %s" % sorted(set(faltando))
    itens, imagens = [], {}
    for spec in sorted(SPECS):
        img = render(spec)
        imagens[spec[0]] = img
        buf = io.BytesIO()
        img.save(buf, "JPEG", quality=QUALIDADE, optimize=True, subsampling=2)
        b64 = base64.b64encode(buf.getvalue()).decode()
        itens.append((spec[1], spec[0], b64))
        print("fase %2d %-26s %6d bytes jpeg" % (spec[0] + 1, spec[1], len(buf.getvalue())))
    # folha de contato 4x19 com rotulo de fase (so conferencia, nao vai pro jogo)
    folha = Image.new("RGB", (4 * 384, 19 * 216), (18, 18, 30))
    d = ImageDraw.Draw(folha)
    for n, spec in enumerate(sorted(SPECS)):
        mini = imagens[spec[0]].resize((384, 216), Image.NEAREST)
        px, py = (n % 4) * 384, (n // 4) * 216
        folha.paste(mini, (px, py))
        d.rectangle([px, py, px + 118, py + 15], fill=(0, 0, 0))
        d.text((px + 4, py + 3), "%d %s" % (spec[0] + 1, spec[1]), fill=(255, 240, 180))
    folha.save("/tmp/fundos-sheet.jpg", quality=90)
    os.makedirs("/tmp/fundos-amostras", exist_ok=True)
    for fase in (0, 4, 8, 12, 19, 25, 36, 40, 45, 57, 61, 63, 66, 72, 75):
        imagens[fase].save("/tmp/fundos-amostras/fase-%02d.jpg" % (fase + 1), quality=92)
    total = sum(len(b) for _, _, b in itens)
    linhas = []
    for nome, fase, b64 in itens:
        chunks = [b64[i:i + 6000] for i in range(0, len(b64), 6000)]
        linhas.append('\t{"nome": "%s", "fase": %d, "b64":\n%s},' % (
            nome, fase, " +\n".join('\t\t"%s"' % ch for ch in chunks)))
    codigo = (
        "extends RefCounted\n"
        "## Fundos de fase DESENHADOS em codigo (pixel art via PIL, sem\n"
        "## recortar poster/foto): os posters do Hiago sao so referencia\n"
        "## de tema. Cenario em camadas (ceu/longe/tema/perto/chao),\n"
        "## 480x270, JPEG q%d em base64\n"
        "## (o connector do GitHub so envia texto). Gerado por\n"
        "## tools/gerar_fundos_fase.py; para trocar tema/paleta de uma\n"
        "## fase, edite SPECS la e rode o script.\n"
        "## Nomes sao originais do Arcane War. %d fases com fundo proprio.\n"
        "## Total embutido: %d KB de base64.\n\n"
        "const DADOS := [\n%s\n]\n"
    ) % (QUALIDADE, len(itens), total // 1024, "\n".join(linhas))
    with open(os.path.join(RAIZ, "scripts/fundos_fase.gd"), "w") as f:
        f.write(codigo)
    print("%d fundos; resolucao %dx%d; total base64 %d bytes (%.2f MB)"
          % (len(itens), W * ESCALA, H * ESCALA, total, total / 1048576))

if __name__ == "__main__":
    main()
