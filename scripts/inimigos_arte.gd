extends RefCounted
## Arte redesenhada de TODOS os inimigos (v4.6): 24 criaturas desenhadas em
## codigo sobre Image 256x256 RGBA, perfil virado para a DIREITA, base perto
## da parte de baixo (margem ~6px). Sem arquivos externos, sem nomes
## protegidos. gerar_imagens() roda UMA vez no carregamento; os helpers usam
## spans (fill_rect por linha) em vez de set_pixel por pixel, entao o custo
## total fica bem abaixo de 1s (medido em tools/capturas_inimigos.gd).
##
## Uso (integracao no main.gd):
##   var arte = preload("res://scripts/inimigos_arte.gd")
##   for tipo in arte.gerar_imagens(): tex[tipo] = ImageTexture.create_from_image(...)

const TAM := 256
const CONT := Color8(16, 12, 26) # contorno escuro comum a todas

const TIPOS := ["spider", "bat", "ghost", "knight", "lobo_musgo", "coruja_eclipse",
	"bruxa_mercado", "espantalho", "livro_voador", "armadura_oca", "esqueleto",
	"escorpiao_ouro", "yeti", "aguia_gelo", "cultista", "cao_tres_cabecas",
	"basilisco", "dragao", "bruxa_voadora", "homem_peixe", "polvo",
	"demonio_fogo", "peixe_menor", "golem_lava"]

## Retangulo larg x alt em que cada textura e desenhada esticada no jogo
## (CRIATURAS em main.gd). A arte ja conta com essa deformacao: criaturas de
## retangulo largo sao desenhadas mais altas/estreitas no canvas quadrado
## (ex.: peixe, morcego, bruxa voadora) e as de retangulo alto, mais largas
## (ex.: cavaleiro, golem); _compensar() ainda aplica meia compensacao
## anisotropica (raiz quadrada da razao) ancorada na base, para a criatura
## nao achatar/alongar demais sem deixar de preencher o retangulo.
const RETANGULOS := {
	"spider": Vector2(142, 96), "bat": Vector2(124, 74), "ghost": Vector2(110, 134),
	"knight": Vector2(132, 168), "lobo_musgo": Vector2(150, 92),
	"coruja_eclipse": Vector2(132, 96), "bruxa_mercado": Vector2(116, 150),
	"espantalho": Vector2(124, 168), "livro_voador": Vector2(128, 92),
	"armadura_oca": Vector2(140, 172), "esqueleto": Vector2(112, 156),
	"escorpiao_ouro": Vector2(156, 92), "yeti": Vector2(150, 176),
	"aguia_gelo": Vector2(156, 92), "cultista": Vector2(116, 156),
	"cao_tres_cabecas": Vector2(190, 150), "basilisco": Vector2(196, 150),
	"dragao": Vector2(220, 170), "bruxa_voadora": Vector2(170, 110),
	"homem_peixe": Vector2(230, 210), "polvo": Vector2(260, 210),
	"demonio_fogo": Vector2(240, 240), "peixe_menor": Vector2(110, 64),
	"golem_lava": Vector2(156, 180),
}

## Meia compensacao da deformacao larg x alt: encolhe o desenho no eixo que
## o jogo estica (so downscale, ancorado na base e centrado na horizontal).
static func _compensar(img: Image, tipo: String) -> Image:
	var ret: Vector2 = RETANGULOS.get(tipo, Vector2(TAM, TAM))
	if absf(ret.x - ret.y) < 1.0:
		return img
	var w := TAM
	var h := TAM
	if ret.x > ret.y:
		w = int(round(TAM * sqrt(ret.y / ret.x)))
	else:
		h = int(round(TAM * sqrt(ret.x / ret.y)))
	var copia := img.duplicate() as Image
	copia.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var out := Image.create(TAM, TAM, false, Image.FORMAT_RGBA8)
	out.blend_rect(copia, Rect2i(0, 0, w, h), Vector2i((TAM - w) / 2, TAM - h))
	return out

static func gerar_imagens() -> Dictionary:
	var out := {}
	for tipo in TIPOS:
		var img := Image.create(TAM, TAM, false, Image.FORMAT_RGBA8)
		match tipo:
			"spider": _spider(img)
			"bat": _bat(img)
			"ghost": _ghost(img)
			"knight": _knight(img)
			"lobo_musgo": _lobo(img)
			"coruja_eclipse": _coruja(img)
			"bruxa_mercado": _bruxa_mercado(img)
			"espantalho": _espantalho(img)
			"livro_voador": _livro(img)
			"armadura_oca": _armadura(img)
			"esqueleto": _esqueleto(img)
			"escorpiao_ouro": _escorpiao(img)
			"yeti": _yeti(img)
			"aguia_gelo": _aguia(img)
			"cultista": _cultista(img)
			"cao_tres_cabecas": _cao(img)
			"basilisco": _basilisco(img)
			"dragao": _dragao(img)
			"bruxa_voadora": _bruxa_voadora(img)
			"homem_peixe": _homem_peixe(img)
			"polvo": _polvo(img)
			"demonio_fogo": _demonio(img)
			"peixe_menor": _peixe(img)
			"golem_lava": _golem(img)
		out[tipo] = _compensar(img, tipo)
	return out

# ---------------------------------------------------------------- helpers
static func c(r: int, g: int, b: int, a: int = 255) -> Color:
	return Color8(r, g, b, a)

static func v(x: float, y: float) -> Vector2:
	return Vector2(x, y)

static func r(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), col)

## Elipse por spans horizontais (rapida).
static func e(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var y0 := maxi(0, int(cy - ry))
	var y1 := mini(TAM - 1, int(cy + ry))
	for yy in range(y0, y1 + 1):
		var dy := (float(yy) + 0.5 - cy) / ry
		if absf(dy) >= 1.0:
			continue
		var dx := rx * sqrt(1.0 - dy * dy)
		var x0 := maxi(0, int(cx - dx))
		var x1 := mini(TAM - 1, int(cx + dx))
		if x1 >= x0:
			img.fill_rect(Rect2i(x0, yy, x1 - x0 + 1, 1), col)

## Elipse com contorno.
static func eo(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, exp: float = 3.0) -> void:
	e(img, cx, cy, rx + exp, ry + exp, CONT)
	e(img, cx, cy, rx, ry, col)

## Elipse rotacionada (vira poligono de 28 lados).
static func er(img: Image, cx: float, cy: float, rx: float, ry: float, ang: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var t := TAU * float(i) / 28.0
		pts.append(Vector2(cx, cy) + Vector2(cos(t) * rx, sin(t) * ry).rotated(ang))
	p(img, pts, col)

static func ero(img: Image, cx: float, cy: float, rx: float, ry: float, ang: float, col: Color, exp: float = 3.0) -> void:
	er(img, cx, cy, rx + exp, ry + exp, ang, CONT)
	er(img, cx, cy, rx, ry, ang, col)

## Poligono preenchido por scanline (spans).
static func p(img: Image, pts: PackedVector2Array, col: Color) -> void:
	var n := pts.size()
	if n < 3:
		return
	var miny := TAM
	var maxy := 0
	for q in pts:
		miny = mini(miny, int(q.y))
		maxy = maxi(maxy, int(q.y))
	miny = maxi(0, miny)
	maxy = mini(TAM - 1, maxy)
	for yy in range(miny, maxy + 1):
		var fy := float(yy) + 0.5
		var xs: Array[float] = []
		for i in n:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
				xs.append(a.x + (fy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		var k := 0
		while k + 1 < xs.size():
			var x0 := maxi(0, int(xs[k]))
			var x1 := mini(TAM - 1, int(xs[k + 1]))
			if x1 >= x0:
				img.fill_rect(Rect2i(x0, yy, x1 - x0 + 1, 1), col)
			k += 2

## Poligono com contorno (expande cada vertice a partir do centroide).
static func po(img: Image, pts: PackedVector2Array, col: Color, exp: float = 3.0) -> void:
	var cen := Vector2.ZERO
	for q in pts:
		cen += q
	cen /= float(pts.size())
	var fora := PackedVector2Array()
	for q in pts:
		var d := q - cen
		fora.append(q + d.normalized() * exp if d.length() > 0.01 else q)
	p(img, fora, CONT)
	p(img, pts, col)

## Linha grossa com pontas redondas.
static func l(img: Image, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var dist := a.distance_to(b)
	var passos := maxi(1, int(dist / maxf(2.0, w * 0.35)))
	for i in passos + 1:
		var q := a.lerp(b, float(i) / float(passos))
		e(img, q.x, q.y, w * 0.5, w * 0.5, col)

## Linha grossa com contorno.
static func lo(img: Image, a: Vector2, b: Vector2, w: float, col: Color, exp: float = 2.5) -> void:
	l(img, a, b, w + exp * 2.0, CONT)
	l(img, a, b, w, col)

## Curva quadratica com espessura afunilando de w0 para w1.
static func curva(img: Image, a: Vector2, ctrl: Vector2, b: Vector2, w0: float, w1: float, col: Color) -> void:
	var passos := clampi(int((a.distance_to(ctrl) + ctrl.distance_to(b)) / 3.0), 26, 90)
	for i in passos + 1:
		var t := float(i) / float(passos)
		var q := a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)
		var w := lerpf(w0, w1, t)
		e(img, q.x, q.y, w * 0.5, w * 0.5, col)

static func curva_o(img: Image, a: Vector2, ctrl: Vector2, b: Vector2, w0: float, w1: float, col: Color, exp: float = 2.5) -> void:
	curva(img, a, ctrl, b, w0 + exp * 2.0, w1 + exp * 2.0, CONT)
	curva(img, a, ctrl, b, w0, w1, col)

## Arco (parte de elipse) com espessura.
static func arco(img: Image, cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, w: float, col: Color) -> void:
	var passos := 30
	var prev := Vector2(cx + cos(a0) * rx, cy + sin(a0) * ry)
	for i in range(1, passos + 1):
		var t := lerpf(a0, a1, float(i) / float(passos))
		var q := Vector2(cx + cos(t) * rx, cy + sin(t) * ry)
		l(img, prev, q, w, col)
		prev = q

## Olho completo: branco, iris, pupila, brilho e sobrancelha opcional.
static func olho(img: Image, cx: float, cy: float, rad: float, iris: Color, brava: float = 0.0) -> void:
	e(img, cx, cy, rad + 1.5, rad * 1.1 + 1.5, CONT)
	e(img, cx, cy, rad, rad * 1.1, c(245, 244, 238))
	e(img, cx + rad * 0.25, cy, rad * 0.55, rad * 0.62, iris)
	e(img, cx + rad * 0.3, cy, rad * 0.28, rad * 0.34, CONT)
	e(img, cx + rad * 0.45, cy - rad * 0.3, rad * 0.16, rad * 0.16, c(255, 255, 255))
	if brava != 0.0:
		l(img, v(cx - rad, cy - rad * 1.25), v(cx + rad * 1.1, cy - rad * 1.25 + brava * rad), 4.0, CONT)

## Fileira de dentes triangulares (para baixo se dir=1, para cima se -1).
static func dentes(img: Image, x0: float, y: float, n: int, dx: float, tam: float, dir: float = 1.0, col: Color = Color8(246, 242, 228)) -> void:
	for i in n:
		var x := x0 + float(i) * dx
		p(img, PackedVector2Array([v(x, y), v(x + dx * 0.8, y), v(x + dx * 0.4, y + tam * dir)]), col)

## Escamas: arcos em fileiras alternadas dentro de uma caixa (manual).
static func escamas(img: Image, x0: float, y0: float, cols: int, rows: int, dx: float, dy: float, col: Color, w: float = 2.5) -> void:
	for j in rows:
		for i in cols:
			var cx := x0 + float(i) * dx + (dx * 0.5 if j % 2 == 1 else 0.0)
			var cy := y0 + float(j) * dy
			arco(img, cx, cy, dx * 0.52, dy * 0.85, 0.15 * PI, 0.85 * PI, w, col)

## Espinhos/pelo ao longo de um segmento, apontando para `dir`.
static func espinhos(img: Image, a: Vector2, b: Vector2, n: int, tam: float, dir: Vector2, col: Color) -> void:
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var base := a.lerp(b, t)
		var tip := base + dir * tam * (0.7 + 0.3 * sin(t * PI))
		var perp := dir.orthogonal() * 5.0
		p(img, PackedVector2Array([base - perp, base + perp, tip]), col)

## Brilho especular suave (elipse clara translucida).
static func brilho(img: Image, cx: float, cy: float, rx: float, ry: float, a: int = 70) -> void:
	er(img, cx, cy, rx, ry, -0.5, c(255, 255, 255, a))

# ---------------------------------------------------------------- aranha
static func _spider(img: Image) -> void:
	var corpo := c(56, 42, 80)
	var corpo2 := c(86, 64, 116)
	var roxo := c(122, 62, 168)
	# pernas do fundo (mais escuras)
	var fundo := [[v(96, 128), v(46, 78), v(14, 196)], [v(104, 140), v(62, 96), v(40, 224)],
		[v(150, 140), v(196, 96), v(228, 210)], [v(142, 128), v(182, 74), v(240, 150)]]
	for perna in fundo:
		curva_o(img, perna[0], perna[1], perna[2], 17, 7, c(40, 30, 62), 2.0)
	# abdomen grande a esquerda, com marca roxa
	ero(img, 88, 138, 62, 52, -0.25, corpo, 3.5)
	er(img, 80, 122, 46, 34, -0.25, corpo2)
	er(img, 84, 128, 26, 30, -0.2, roxo) # marca
	er(img, 84, 128, 15, 20, -0.2, c(168, 96, 214))
	e(img, 84, 116, 5, 7, c(240, 225, 255)) # "olhos" da marca (caveira)
	e(img, 84, 140, 4, 6, c(240, 225, 255))
	espinhos(img, v(40, 104), v(96, 84), 7, 14, v(-0.3, -1).normalized(), corpo)
	brilho(img, 66, 108, 26, 12, 55)
	# fiandeira + fio
	p(img, PackedVector2Array([v(30, 158), v(12, 172), v(34, 178)]), corpo)
	l(img, v(14, 172), v(6, 226), 2.5, c(220, 220, 235, 160))
	# cefalotorax
	ero(img, 158, 142, 40, 34, 0.1, corpo2, 3.5)
	er(img, 150, 128, 28, 20, 0.1, c(76, 56, 104))
	espinhos(img, v(128, 114), v(172, 106), 6, 12, v(0, -1), corpo)
	# pernas da frente (segmentadas, com joelho alto)
	var frente := [[v(132, 152), v(84, 108), v(30, 242)], [v(146, 162), v(112, 118), v(84, 248)],
		[v(172, 162), v(206, 116), v(222, 246)], [v(186, 148), v(232, 104), v(248, 196)]]
	for perna in frente:
		curva_o(img, perna[0], perna[1], perna[2], 20, 8, corpo, 2.5)
		eo(img, perna[1].x, perna[1].y, 10, 10, corpo2, 2.0) # joelho
		l(img, perna[1], perna[1].lerp(perna[2], 0.45), 4.0, roxo) # faixa roxa
	# cabeca / olhos / queliceras
	eo(img, 196, 138, 26, 24, corpo, 3.0)
	olho(img, 206, 128, 8, c(220, 40, 50))
	olho(img, 192, 120, 6, c(220, 40, 50))
	e(img, 216, 140, 4, 4, c(255, 90, 80))
	e(img, 188, 136, 3.5, 3.5, c(255, 90, 80))
	# pedipalpos e presas pingando veneno
	curva_o(img, v(208, 156), v(228, 168), v(224, 192), 9, 5, corpo2, 2.0)
	curva_o(img, v(196, 162), v(208, 182), v(200, 204), 9, 5, corpo2, 2.0)
	p(img, PackedVector2Array([v(204, 158), v(218, 160), v(212, 186)]), c(235, 230, 215))
	p(img, PackedVector2Array([v(220, 156), v(232, 158), v(228, 182)]), c(235, 230, 215))
	e(img, 228, 192, 4, 6, c(120, 230, 90))
	e(img, 228, 206, 3, 4, c(120, 230, 90, 170))

# ---------------------------------------------------------------- morcego
static func _bat(img: Image) -> void:
	var asa := c(102, 68, 132)
	var asa2 := c(138, 98, 168)
	var pelo := c(66, 46, 62)
	# asa de tras (esquerda, escura)
	po(img, PackedVector2Array([v(112, 108), v(40, 30), v(16, 44), v(34, 96), v(14, 118),
		v(44, 140), v(30, 176), v(72, 168), v(96, 196), v(112, 150)]), c(52, 34, 72), 3.0)
	# asa da frente (direita, aberta para cima)
	po(img, PackedVector2Array([v(146, 104), v(214, 18), v(242, 26), v(226, 84), v(248, 98),
		v(214, 132), v(232, 168), v(186, 158), v(172, 196), v(148, 146)]), asa, 3.0)
	po(img, PackedVector2Array([v(150, 108), v(208, 38), v(228, 44), v(214, 86), v(232, 98),
		v(206, 126), v(216, 152), v(184, 144), v(170, 176), v(152, 140)]), asa2, 0.5)
	# dedos da asa
	for ponta in [v(240, 28), v(246, 98), v(230, 166), v(174, 194)]:
		l(img, v(150, 106), ponta, 4.5, c(40, 26, 54))
	eo(img, 238, 24, 7, 9, pelo, 2.0) # garra do polegar
	p(img, PackedVector2Array([v(240, 16), v(252, 8), v(248, 24)]), c(235, 228, 210))
	# membrana da cauda + pes
	po(img, PackedVector2Array([v(104, 186), v(128, 232), v(150, 190), v(138, 176), v(116, 176)]), asa, 2.5)
	for px in [112.0, 142.0]:
		l(img, v(px, 196), v(px - 2, 226), 9, pelo)
		for k in 3:
			curva(img, v(px - 2, 226), v(px - 8 + k * 7, 238), v(px - 10 + k * 8, 248), 4.5, 2, c(235, 228, 210))
	# corpo peludo
	ero(img, 128, 146, 40, 52, 0.12, pelo, 3.5)
	er(img, 132, 158, 22, 34, 0.12, c(96, 70, 84))
	espinhos(img, v(100, 116), v(98, 176), 8, 13, v(-1, 0.25).normalized(), pelo)
	espinhos(img, v(156, 120), v(158, 172), 7, 12, v(1, 0.25).normalized(), pelo)
	# bracinho agarrando
	curva_o(img, v(150, 140), v(172, 152), v(178, 176), 11, 7, pelo, 2.0)
	# cabeca virada para a direita
	eo(img, 140, 92, 34, 30, pelo, 3.5)
	# orelhas grandes
	po(img, PackedVector2Array([v(118, 74), v(104, 26), v(136, 56)]), pelo, 3.0)
	po(img, PackedVector2Array([v(120, 68), v(112, 38), v(132, 58)]), c(196, 128, 150), 0.5)
	po(img, PackedVector2Array([v(150, 68), v(156, 18), v(176, 58)]), pelo, 3.0)
	po(img, PackedVector2Array([v(154, 62), v(158, 32), v(170, 58)]), c(196, 128, 150), 0.5)
	espinhos(img, v(122, 70), v(158, 64), 6, 12, v(0.2, -1).normalized(), pelo)
	# focinho, nariz-folha, boca com presas
	er(img, 162, 104, 17, 13, 0.2, c(122, 92, 104))
	po(img, PackedVector2Array([v(168, 88), v(182, 78), v(184, 96), v(172, 100)]), c(196, 128, 150), 2.0)
	e(img, 176, 100, 3.5, 3, CONT)
	arco(img, 164, 108, 13, 9, 0.1 * PI, 0.75 * PI, 3.5, CONT)
	dentes(img, 158, 114, 3, 8, 11, 1.0)
	olho(img, 150, 90, 8, c(255, 170, 40), 0.7)
	e(img, 128, 94, 4, 5, c(255, 170, 40)) # outro olho espiando
	brilho(img, 120, 78, 14, 7, 45)

# ---------------------------------------------------------------- fantasma
static func _ghost(img: Image) -> void:
	var pele := c(226, 238, 255, 225)
	var sombra := c(160, 190, 235, 200)
	var fundo := c(120, 155, 215, 150)
	# aura / rastro
	e(img, 118, 140, 88, 104, c(150, 200, 255, 42))
	e(img, 118, 140, 66, 84, c(170, 215, 255, 42))
	# cauda ondulada atras
	po(img, PackedVector2Array([v(70, 150), v(26, 196), v(52, 208), v(30, 238), v(76, 226),
		v(92, 248), v(104, 204), v(96, 160)]), fundo, 2.0)
	# corpo principal (lençol com barra rasgada em pontas)
	po(img, PackedVector2Array([v(128, 26), v(172, 44), v(192, 96), v(190, 160), v(202, 206),
		v(176, 192), v(168, 232), v(146, 202), v(128, 242), v(110, 204), v(88, 236),
		v(80, 196), v(58, 214), v(64, 150), v(70, 88), v(92, 44)]), pele, 3.0)
	# sombreamento lateral + dobras
	er(img, 88, 130, 20, 74, 0.08, sombra)
	er(img, 176, 128, 14, 58, -0.06, c(196, 220, 250, 190))
	for fx in [104.0, 128.0, 152.0]:
		curva(img, v(fx, 96), v(fx - 6, 150), v(fx - 2, 196), 4.0, 3.0, c(150, 185, 230, 160))
	brilho(img, 112, 62, 30, 18, 80)
	# braco esquerdo flutuando + mao com dedos
	curva_o(img, v(76, 128), v(44, 118), v(30, 140), 20, 13, pele, 2.5)
	for k in 3:
		curva(img, v(30, 140), v(18, 146 + k * 6), v(16, 160 + k * 7), 5.0, 2.5, pele)
	# braco direito avancando (garra)
	curva_o(img, v(182, 122), v(214, 112), v(228, 132), 20, 13, pele, 2.5)
	for k in 3:
		curva(img, v(228, 132), v(242, 132 + k * 8), v(246, 148 + k * 8), 5.0, 2.0, pele)
	# rosto assustador virado p/ direita: olhos fundos, boca aberta
	er(img, 142, 86, 13, 19, 0.15, c(22, 30, 62))
	er(img, 104, 82, 10, 15, -0.1, c(22, 30, 62))
	e(img, 146, 92, 4, 6, c(140, 230, 255)) # pupilas espectrais
	e(img, 107, 88, 3, 5, c(140, 230, 255))
	l(img, v(126, 62), v(156, 72), 5.0, c(90, 120, 180)) # sobrancelhas
	l(img, v(92, 60), v(114, 68), 5.0, c(90, 120, 180))
	er(img, 128, 128, 17, 24, 0.1, c(22, 30, 62)) # boca aberta
	er(img, 128, 140, 11, 12, 0.1, c(90, 40, 90))
	dentes(img, 114, 108, 4, 8, 12, 1.0, c(240, 248, 255))
	# remendo costurado + corrente quebrada
	r(img, 84, 168, 26, 22, c(150, 185, 230, 190))
	for k in 4:
		l(img, v(86 + k * 7, 166), v(86 + k * 7, 174), 2.5, c(70, 100, 160))
		l(img, v(86 + k * 7, 188), v(86 + k * 7, 196), 2.5, c(70, 100, 160))
	for k in 4:
		arco(img, 168 + k * 13, 196 + (k % 2) * 7, 8, 6, 0, TAU, 3.5, c(90, 100, 125))
	# orbes de alma ao redor
	for q in [v(44, 70), v(216, 66), v(206, 212)]:
		e(img, q.x, q.y, 9, 11, c(160, 225, 255, 90))
		e(img, q.x, q.y, 4.5, 6, c(220, 248, 255, 200))

# ---------------------------------------------------------------- cavaleiro
static func _knight(img: Image) -> void:
	var aco := c(168, 178, 198)
	var aco2 := c(122, 134, 158)
	var aco3 := c(84, 94, 118)
	var vermelho := c(178, 34, 48)
	# capa esvoacando a esquerda
	po(img, PackedVector2Array([v(104, 84), v(38, 108), v(20, 196), v(52, 188), v(44, 232),
		v(88, 214), v(104, 238), v(112, 150)]), c(128, 24, 38), 3.0)
	po(img, PackedVector2Array([v(100, 96), v(56, 118), v(44, 186), v(70, 178), v(66, 214),
		v(96, 198), v(104, 150)]), vermelho, 0.5)
	# perna de tras
	lo(img, v(112, 168), v(96, 206), 24, aco3, 3.0)
	lo(img, v(96, 206), v(92, 240), 20, aco2, 3.0)
	po(img, PackedVector2Array([v(80, 238), v(116, 238), v(122, 250), v(80, 250)]), aco3, 2.5) # sabatão
	# perna da frente (avancando)
	lo(img, v(134, 168), v(156, 202), 26, aco2, 3.0)
	lo(img, v(156, 202), v(160, 238), 21, aco, 3.0)
	eo(img, 156, 202, 14, 13, aco, 2.5) # joelheira
	e(img, 156, 202, 5, 5, c(220, 228, 242))
	po(img, PackedVector2Array([v(146, 236), v(188, 236), v(196, 250), v(146, 250)]), aco2, 2.5)
	for k in 3:
		l(img, v(154 + k * 12, 238), v(156 + k * 12, 248), 3.0, aco3)
	# saia de malha + tabardo
	po(img, PackedVector2Array([v(96, 150), v(152, 150), v(160, 188), v(142, 182), v(132, 196),
		v(118, 182), v(104, 194), v(92, 178)]), aco3, 3.0)
	for k in 5:
		l(img, v(102 + k * 12, 158), v(104 + k * 12, 182), 3.0, c(56, 64, 84))
	# torso: peitoral + tabardo vermelho com emblema
	po(img, PackedVector2Array([v(96, 82), v(150, 78), v(162, 118), v(154, 156), v(100, 156), v(90, 116)]), aco, 3.5)
	po(img, PackedVector2Array([v(112, 80), v(140, 79), v(146, 118), v(140, 172), v(126, 182),
		v(114, 170), v(108, 116)]), vermelho, 2.0)
	e(img, 127, 112, 11, 13, c(240, 196, 80)) # emblema sol
	for k in 8:
		var ang := TAU * float(k) / 8.0
		l(img, v(127 + cos(ang) * 12, 112 + sin(ang) * 14), v(127 + cos(ang) * 17, 112 + sin(ang) * 20), 3.5, c(240, 196, 80))
	r(img, 94, 146, 62, 11, c(96, 62, 34)) # cinto
	r(img, 120, 145, 15, 13, c(240, 196, 80))
	r(img, 124, 148, 7, 7, c(96, 62, 34))
	brilho(img, 104, 96, 12, 22, 60)
	# ombreira em camadas (braco da espada, atras)
	for k in 3:
		er(img, 96 - k * 3, 86 + k * 11, 22 - k * 2, 11, 0.35, aco if k % 2 == 0 else aco2)
	arco(img, 94, 88, 21, 12, PI * 0.9, PI * 1.9, 3.0, aco3)
	# braco erguendo a espada
	lo(img, v(92, 104), v(66, 74), 19, aco2, 3.0)
	eo(img, 64, 72, 11, 11, aco, 2.5) # manopla
	lo(img, v(64, 72), v(30, 18), 9, c(226, 234, 248), 2.0) # lamina
	l(img, v(62, 70), v(34, 24), 3.0, c(150, 165, 190))
	p(img, PackedVector2Array([v(24, 26), v(34, 10), v(40, 24)]), c(226, 234, 248))
	l(img, v(48, 84), v(80, 58), 7.0, c(240, 196, 80)) # guarda
	eo(img, 58, 84, 6, 6, c(178, 34, 48), 2.0) # pomo com rubi
	# elmo com pluma e viseira
	po(img, PackedVector2Array([v(106, 78), v(104, 40), v(122, 22), v(148, 24), v(160, 44),
		v(158, 78), v(140, 88), v(118, 86)]), aco, 3.5)
	po(img, PackedVector2Array([v(112, 74), v(112, 44), v(124, 30), v(132, 32), v(130, 80)]), c(196, 206, 224), 0.5)
	r(img, 128, 46, 30, 7, CONT) # viseira
	for k in 4:
		r(img, 134 + k * 7, 56, 3.5, 12, aco3) # furos de respiro
	l(img, v(106, 76), v(158, 76), 5.0, c(240, 196, 80)) # friso dourado
	# pluma vermelha esvoacando
	curva(img, v(128, 24), v(92, 2), v(48, 14), 15, 5, vermelho)
	curva(img, v(130, 28), v(98, 12), v(62, 26), 11, 4, c(214, 62, 74))
	curva(img, v(126, 22), v(96, 8), v(70, 6), 8, 3, c(150, 28, 42))
	eo(img, 130, 26, 7, 7, c(240, 196, 80), 2.0)
	# escudo grande na frente (direita) com emblema
	po(img, PackedVector2Array([v(168, 84), v(224, 84), v(226, 150), v(204, 196), v(182, 214),
		v(168, 176)]), aco2, 3.5)
	po(img, PackedVector2Array([v(176, 92), v(216, 92), v(217, 146), v(200, 184), v(186, 198),
		v(176, 168)]), vermelho, 2.0)
	po(img, PackedVector2Array([v(188, 100), v(205, 100), v(205, 140), v(196, 158), v(188, 140)]), c(240, 196, 80), 1.5)
	e(img, 196, 122, 6, 8, c(178, 34, 48))
	for q in [v(176, 92), v(216, 92), v(218, 146), v(178, 168)]:
		e(img, q.x, q.y, 3.5, 3.5, c(226, 234, 248)) # rebites
	brilho(img, 186, 112, 9, 26, 55)

# ---------------------------------------------------------------- lobo
static func _lobo(img: Image) -> void:
	var pelo := c(126, 110, 96) # cinza-marrom (nada de verde)
	var pelo2 := c(132, 118, 104)
	var escuro := c(70, 60, 54)
	var musgo := c(86, 128, 66)
	# cauda espessa
	curva_o(img, v(58, 128), v(14, 112), v(10, 172), 44, 20, escuro, 3.0)
	curva(img, v(56, 126), v(26, 120), v(20, 158), 20, 9, pelo)
	espinhos(img, v(30, 128), v(16, 158), 5, 15, v(-1, 0.3).normalized(), escuro)
	# pernas do fundo
	for lx in [74.0, 168.0]:
		lo(img, v(lx, 168), v(lx - 4, 214), 20, escuro, 2.5)
		lo(img, v(lx - 4, 214), v(lx - 2, 242), 15, escuro, 2.5)
		po(img, PackedVector2Array([v(lx - 12, 240), v(lx + 14, 240), v(lx + 18, 250), v(lx - 12, 250)]), escuro, 2.0)
	# corpo
	ero(img, 122, 140, 72, 42, -0.04, pelo, 3.5)
	er(img, 118, 126, 58, 30, -0.04, pelo2)
	er(img, 126, 162, 52, 22, 0.0, c(168, 152, 132)) # barriga clara
	espinhos(img, v(60, 116), v(168, 102), 11, 15, v(-0.25, -1).normalized(), pelo)
	espinhos(img, v(70, 172), v(170, 168), 9, 12, v(-0.2, 1).normalized(), pelo)
	ero(img, 82, 158, 32, 38, 0.15, pelo2, 3.0) # quarto traseiro
	ero(img, 178, 156, 29, 35, -0.1, pelo2, 3.0) # ombro
	# musgo DISCRETO so no lombo + cogumelinhos
	er(img, 96, 104, 30, 10, -0.08, musgo)
	er(img, 128, 100, 20, 8, -0.05, c(104, 148, 80))
	er(img, 76, 110, 14, 7, 0.1, musgo)
	for q in [v(92, 94), v(118, 90)]:
		r(img, int(q.x) - 2, int(q.y), 5, 8, c(232, 220, 196))
		er(img, q.x, q.y, 9, 6, 0.0, c(196, 74, 58))
		e(img, q.x - 3, q.y - 2, 2, 1.6, c(255, 240, 220))
	# pernas da frente
	for lx in [92.0, 186.0]:
		lo(img, v(lx, 166), v(lx + 2, 210), 23, pelo, 3.0)
		lo(img, v(lx + 2, 210), v(lx + 4, 242), 17, pelo2, 2.5)
		po(img, PackedVector2Array([v(lx - 6, 240), v(lx + 22, 240), v(lx + 27, 250), v(lx - 6, 250)]), pelo2, 2.5)
		for k in 3:
			p(img, PackedVector2Array([v(lx + 14 + k * 5, 246), v(lx + 19 + k * 5, 246), v(lx + 21 + k * 5, 252)]), c(40, 34, 30))
	# pescoco peludo + cabeca
	espinhos(img, v(176, 104), v(196, 150), 7, 18, v(0.7, -0.5).normalized(), pelo)
	ero(img, 198, 118, 34, 30, 0.15, pelo2, 3.5)
	er(img, 190, 104, 24, 18, 0.1, c(152, 138, 120))
	# orelhas
	po(img, PackedVector2Array([v(178, 96), v(172, 60), v(198, 84)]), escuro, 3.0)
	po(img, PackedVector2Array([v(182, 90), v(179, 70), v(193, 84)]), c(196, 150, 138), 0.5)
	po(img, PackedVector2Array([v(202, 88), v(210, 52), v(226, 84)]), pelo, 3.0)
	po(img, PackedVector2Array([v(206, 82), v(211, 62), v(220, 82)]), c(196, 150, 138), 0.5)
	# focinho, nariz, boca rosnando
	po(img, PackedVector2Array([v(214, 118), v(248, 126), v(250, 142), v(222, 152), v(206, 140)]), c(152, 138, 120), 3.0)
	eo(img, 246, 130, 8, 7, c(30, 26, 28), 2.0)
	e(img, 243, 127, 2.5, 2, c(200, 200, 205))
	po(img, PackedVector2Array([v(214, 146), v(246, 144), v(240, 162), v(218, 162)]), c(96, 40, 44), 2.0)
	dentes(img, 218, 146, 4, 7, 11, 1.0)
	dentes(img, 222, 161, 3, 7, 8, -1.0)
	curva(img, v(232, 162), v(240, 172), v(234, 180), 7, 4, c(214, 110, 124)) # lingua
	olho(img, 206, 108, 8, c(255, 176, 40), 0.9)
	l(img, v(222, 122), v(240, 120), 3.0, escuro) # rugas do focinho
	l(img, v(224, 130), v(240, 130), 3.0, escuro)
	brilho(img, 110, 116, 34, 12, 35)

# ---------------------------------------------------------------- coruja
static func _coruja(img: Image) -> void:
	var pena := c(92, 66, 122)
	var pena2 := c(120, 90, 152)
	var marrom := c(110, 80, 62)
	# galho
	curva_o(img, v(18, 238), v(120, 224), v(238, 240), 17, 12, c(84, 58, 38), 3.0)
	curva(img, v(30, 234), v(120, 222), v(226, 236), 6, 4, c(120, 86, 54))
	curva_o(img, v(196, 232), v(220, 214), v(240, 216), 8, 4, c(84, 58, 38), 2.0)
	for q in [v(232, 206), v(244, 220), v(36, 222)]:
		er(img, q.x, q.y, 12, 6, -0.6, c(86, 140, 74))
		l(img, v(q.x - 8, q.y + 4), v(q.x + 9, q.y - 5), 2.5, c(58, 102, 50))
	# cauda em leque atras
	for k in 5:
		var ang := -0.5 + float(k) * 0.24
		po(img, PackedVector2Array([v(96, 176), v(96 + sin(ang) * 66 - 13, 176 + cos(ang) * 58),
			v(96 + sin(ang) * 72, 182 + cos(ang) * 58), v(112, 184)]), pena if k % 2 == 0 else marrom, 2.0)
	# corpo
	ero(img, 128, 140, 54, 72, 0.06, pena, 3.5)
	er(img, 140, 156, 38, 54, 0.05, c(196, 176, 220)) # peito claro
	escamas(img, 116, 122, 4, 6, 17, 15, c(150, 126, 186), 3.0) # penas do peito
	# asa dobrada em camadas de penas
	for k in 5:
		er(img, 96 - k * 2, 118 + k * 17, 30 - k * 2, 15, 0.55, pena2 if k % 2 == 0 else pena)
		arco(img, 96 - k * 2, 118 + k * 17, 29 - k * 2, 14, 0.2 * PI, 0.95 * PI, 3.0, c(62, 42, 88))
	for k in 4:
		l(img, v(78 + k * 9, 168), v(66 + k * 10, 206), 5.0, c(62, 42, 88)) # pontas das penas
	# marca de eclipse no peito
	e(img, 152, 108, 13, 13, c(46, 30, 70))
	e(img, 158, 104, 11, 11, c(196, 176, 220))
	arco(img, 152, 108, 15, 15, -0.4 * PI, 0.7 * PI, 3.0, c(240, 196, 80))
	# cabeca grande virada p/ direita, disco facial
	eo(img, 140, 66, 48, 42, pena2, 3.5)
	er(img, 152, 68, 34, 32, 0.1, c(226, 214, 240))
	er(img, 118, 64, 20, 26, -0.15, c(206, 192, 228))
	# tufos ("orelhas")
	po(img, PackedVector2Array([v(104, 38), v(88, 2), v(126, 24)]), pena, 3.0)
	po(img, PackedVector2Array([v(162, 30), v(178, 0), v(186, 40)]), pena, 3.0)
	espinhos(img, v(112, 30), v(168, 24), 7, 13, v(0.1, -1).normalized(), pena2)
	# olhos enormes
	olho(img, 158, 64, 15, c(255, 170, 40), 0.45)
	olho(img, 118, 62, 12, c(255, 170, 40), -0.3)
	arco(img, 158, 64, 19, 19, 0, TAU, 3.5, c(62, 42, 88))
	arco(img, 118, 62, 16, 16, 0, TAU, 3.0, c(62, 42, 88))
	# bico curvo
	po(img, PackedVector2Array([v(136, 78), v(158, 80), v(150, 102), v(138, 94)]), c(240, 166, 60), 2.5)
	l(img, v(140, 84), v(152, 86), 3.0, c(180, 116, 36))
	# pes com garras no galho
	for px in [116.0, 152.0]:
		l(img, v(px, 202), v(px, 224), 11, c(240, 186, 90))
		for k in 3:
			curva(img, v(px, 224), v(px - 10 + k * 10, 234), v(px - 12 + k * 11, 244), 6.0, 2.5, c(240, 186, 90))
			p(img, PackedVector2Array([v(px - 14 + k * 11, 242), v(px - 8 + k * 11, 242), v(px - 13 + k * 11, 252)]), c(50, 40, 34))

# ---------------------------------------------------------------- bruxa do mercado
static func _bruxa_mercado(img: Image) -> void:
	var vestido := c(96, 48, 132)
	var vestido2 := c(126, 70, 164)
	var pele := c(238, 206, 182) # palida, nao verde
	var cabelo := c(52, 38, 66)
	# vestido longo em camadas, barra rasgada
	po(img, PackedVector2Array([v(116, 104), v(150, 104), v(176, 196), v(188, 242), v(168, 234),
		v(156, 250), v(138, 236), v(122, 250), v(104, 234), v(88, 246), v(96, 190)]), vestido, 3.5)
	po(img, PackedVector2Array([v(120, 112), v(146, 112), v(162, 192), v(168, 230), v(150, 222),
		v(140, 238), v(126, 222), v(112, 234), v(112, 180)]), vestido2, 0.5)
	# avental remendado
	po(img, PackedVector2Array([v(122, 140), v(152, 140), v(162, 206), v(118, 206)]), c(214, 196, 168), 2.5)
	r(img, 128, 168, 20, 18, c(178, 90, 96))
	for k in 3:
		l(img, v(128, 171 + k * 6), v(148, 171 + k * 6), 2.0, c(120, 60, 66))
		l(img, v(132 + k * 6, 168), v(132 + k * 6, 186), 2.0, c(120, 60, 66))
	r(img, 130, 146, 22, 16, c(196, 176, 146)) # bolso
	# cinto com saquinhos e chave
	r(img, 112, 128, 48, 11, c(96, 62, 34))
	r(img, 132, 127, 14, 13, c(240, 196, 80))
	for q in [v(112, 152), v(164, 150)]:
		eo(img, q.x, q.y, 11, 13, c(150, 104, 62), 2.5)
		l(img, v(q.x - 8, q.y - 8), v(q.x + 8, q.y - 8), 4.0, c(96, 62, 34))
	arco(img, 176, 146, 6, 6, 0, TAU, 3.0, c(240, 196, 80)) # chave
	l(img, v(176, 152), v(176, 168), 4.0, c(240, 196, 80))
	l(img, v(176, 162), v(184, 162), 4.0, c(240, 196, 80))
	# torso, xale, colar de dentes
	po(img, PackedVector2Array([v(112, 78), v(152, 78), v(158, 132), v(108, 132)]), vestido2, 3.0)
	po(img, PackedVector2Array([v(106, 76), v(158, 76), v(150, 104), v(132, 118), v(114, 102)]), c(64, 120, 110), 2.5)
	for k in 5:
		p(img, PackedVector2Array([v(118 + k * 8, 96 + (2 - abs(k - 2)) * 3), v(124 + k * 8, 96 + (2 - abs(k - 2)) * 3),
			v(121 + k * 8, 108 + (2 - abs(k - 2)) * 3)]), c(246, 242, 228))
	# braco de tras segurando cesta de cogumelos
	curva_o(img, v(114, 96), v(88, 124), v(80, 152), 17, 12, vestido, 2.5)
	eo(img, 78, 156, 9, 9, pele, 2.0)
	po(img, PackedVector2Array([v(48, 168), v(108, 168), v(98, 208), v(58, 208)]), c(150, 104, 62), 3.0)
	for k in 4:
		l(img, v(56 + k * 14, 170), v(60 + k * 12, 206), 3.5, c(110, 74, 42))
	l(img, v(50, 184), v(106, 184), 4.0, c(110, 74, 42))
	arco(img, 78, 168, 28, 24, PI, TAU, 5.0, c(110, 74, 42))
	for q in [v(62, 162), v(80, 156), v(96, 162)]:
		er(img, q.x, q.y, 12, 8, 0.0, c(196, 74, 58))
		e(img, q.x - 4, q.y - 3, 2.5, 2, c(255, 240, 220))
		e(img, q.x + 4, q.y - 1, 2, 1.6, c(255, 240, 220))
	# braco da frente oferecendo pocao
	curva_o(img, v(150, 96), v(182, 108), v(198, 92), 17, 12, vestido2, 2.5)
	eo(img, 200, 90, 10, 10, pele, 2.0)
	for k in 3:
		l(img, v(204, 84 + k * 6), v(216, 80 + k * 7), 4.5, pele)
	# frasco de pocao verde borbulhante
	eo(img, 222, 66, 20, 22, c(84, 220, 110), 3.0)
	e(img, 222, 74, 15, 14, c(52, 190, 84))
	for q in [v(214, 62), v(228, 54), v(222, 76), v(234, 70)]:
		e(img, q.x, q.y, 4, 4, c(190, 255, 205, 200))
	r(img, 215, 38, 14, 14, c(190, 240, 200, 200))
	r(img, 213, 30, 18, 10, c(150, 104, 62))
	brilho(img, 212, 56, 7, 12, 90)
	for q in [v(208, 26), v(226, 18), v(240, 34)]:
		e(img, q.x, q.y, 4, 4, c(140, 240, 160, 160))
	# cabelo comprido + coque
	curva_o(img, v(118, 44), v(96, 90), v(100, 142), 26, 14, cabelo, 2.5)
	eo(img, 104, 30, 15, 14, cabelo, 2.5)
	l(img, v(94, 24), v(114, 38), 4.0, c(240, 196, 80)) # grampo
	e(img, 116, 40, 4, 4, c(220, 60, 90))
	# rosto de perfil: nariz pontudo, queixo, verruga, sorriso
	po(img, PackedVector2Array([v(118, 34), v(148, 32), v(156, 52), v(172, 64), v(158, 70),
		v(160, 80), v(150, 92), v(156, 100), v(138, 108), v(120, 96), v(114, 62)]), pele, 3.0)
	e(img, 164, 62, 3.5, 3.5, c(190, 140, 120)) # verruga no nariz
	olho(img, 144, 54, 7, c(90, 180, 90), 0.8)
	arco(img, 148, 84, 10, 7, 0.05 * PI, 0.7 * PI, 3.5, c(150, 70, 80))
	dentes(img, 146, 88, 2, 7, 8, 1.0)
	e(img, 132, 74, 7, 5, c(240, 160, 150, 140)) # bochecha
	# chapeu pontudo torto com fivela
	po(img, PackedVector2Array([v(108, 40), v(128, 2), v(142, 10), v(140, 26), v(162, 40)]), c(64, 36, 92), 3.0)
	po(img, PackedVector2Array([v(116, 36), v(130, 12), v(138, 18), v(136, 30), v(150, 38)]), c(88, 54, 120), 0.5)
	er(img, 132, 42, 40, 9, -0.06, c(52, 28, 78))
	r(img, 116, 30, 34, 9, c(150, 40, 60))
	r(img, 128, 29, 13, 11, c(240, 196, 80))
	r(img, 132, 32, 5, 5, c(64, 36, 92))
	# sapatinhos pontudos
	po(img, PackedVector2Array([v(112, 244), v(142, 244), v(156, 252), v(112, 252)]), c(52, 34, 66), 2.5)
	po(img, PackedVector2Array([v(148, 244), v(178, 244), v(194, 252), v(148, 252)]), c(52, 34, 66), 2.5)

# ---------------------------------------------------------------- espantalho
static func _espantalho(img: Image) -> void:
	var palha := c(232, 196, 104)
	var palha2 := c(200, 162, 76)
	var casaco := c(150, 84, 52)
	# poste e travessao
	lo(img, v(126, 120), v(122, 250), 15, c(104, 74, 44), 2.5)
	lo(img, v(34, 96), v(222, 78), 13, c(104, 74, 44), 2.5)
	l(img, v(40, 92), v(214, 75), 4.0, c(140, 102, 62))
	# calca remendada pendurada
	po(img, PackedVector2Array([v(102, 168), v(126, 168), v(124, 224), v(104, 224)]), c(84, 96, 128), 3.0)
	po(img, PackedVector2Array([v(130, 168), v(154, 168), v(160, 220), v(136, 222)]), c(96, 108, 140), 3.0)
	r(img, 106, 192, 16, 16, c(178, 90, 96))
	for k in 3:
		l(img, v(106, 195 + k * 6), v(122, 195 + k * 6), 2.0, c(120, 60, 66))
	for k in 6: # palha saindo das barras
		l(img, v(106 + k * 4, 222), v(100 + k * 5, 240), 4.0, palha)
		l(img, v(138 + k * 4, 220), v(134 + k * 5, 238), 4.0, palha2)
	# casaco aberto com remendos e botoes
	po(img, PackedVector2Array([v(96, 84), v(160, 82), v(170, 150), v(162, 182), v(146, 170),
		v(134, 186), v(120, 170), v(104, 184), v(90, 150)]), casaco, 3.5)
	po(img, PackedVector2Array([v(118, 86), v(140, 86), v(142, 168), v(128, 178), v(116, 166)]), c(214, 196, 168), 2.0)
	r(img, 96, 118, 20, 18, c(96, 140, 110))
	r(img, 146, 132, 18, 16, c(150, 90, 140))
	for k in 3:
		e(img, 128, 104 + k * 20, 4.5, 4.5, c(60, 44, 34))
		l(img, v(125, 104 + k * 20), v(131, 104 + k * 20), 2.0, palha)
	r(img, 98, 152, 60, 10, palha2) # corda na cintura
	arco(img, 128, 162, 9, 8, 0, PI, 4.0, palha2)
	# mangas ao longo do travessao + maos de palha
	lo(img, v(100, 96), v(46, 104), 26, casaco, 3.0)
	lo(img, v(156, 92), v(210, 84), 26, casaco, 3.0)
	r(img, 62, 92, 16, 14, c(96, 140, 110))
	for q in [v(38, 102), v(218, 82)]:
		for k in 6:
			var ang := -0.9 + float(k) * 0.36
			l(img, q, q + Vector2(cos(ang), sin(ang)) * 26.0 * (1.0 if q.x > 128 else -1.0), 4.5, palha if k % 2 == 0 else palha2)
	# palha no pescoco
	for k in 9:
		l(img, v(108 + k * 5, 88), v(100 + k * 7, 66 + (k % 3) * 5), 4.5, palha if k % 2 == 0 else palha2)
	# cabeca de saco com costuras
	eo(img, 130, 56, 34, 36, c(206, 178, 134), 3.5)
	er(img, 118, 42, 22, 20, -0.3, c(226, 200, 156))
	for k in 7: # costura vertical
		l(img, v(104 + k * 9, 28), v(104 + k * 9, 36), 2.5, c(140, 112, 78))
	# olhos de botao (um X, um botao)
	eo(img, 146, 50, 8, 8, c(44, 36, 40), 2.0)
	e(img, 143, 47, 2, 2, c(220, 220, 225))
	l(img, v(112, 42), v(126, 56), 5.0, c(44, 36, 40))
	l(img, v(126, 42), v(112, 56), 5.0, c(44, 36, 40))
	# nariz de cenoura / remendo triangular
	po(img, PackedVector2Array([v(132, 58), v(152, 64), v(132, 72)]), c(226, 122, 52), 2.0)
	# sorriso costurado
	arco(img, 132, 72, 20, 13, 0.12 * PI, 0.88 * PI, 4.0, c(70, 50, 40))
	for k in 5:
		var ang := lerpf(0.2 * PI, 0.8 * PI, float(k) / 4.0)
		var q := v(132 + cos(ang) * 20, 72 + sin(ang) * 13)
		l(img, q + v(0, -6), q + v(0, 6), 3.5, c(70, 50, 40))
	e(img, 108, 70, 7, 5, c(226, 150, 130, 150))
	# chapeu de palha rasgado
	po(img, PackedVector2Array([v(102, 34), v(116, 6), v(144, 4), v(158, 32)]), palha2, 3.0)
	po(img, PackedVector2Array([v(110, 30), v(120, 12), v(140, 11), v(150, 30)]), palha, 0.5)
	er(img, 130, 36, 52, 10, -0.05, palha)
	er(img, 130, 34, 52, 9, -0.05, c(240, 210, 124))
	r(img, 108, 24, 46, 8, c(178, 52, 60))
	p(img, PackedVector2Array([v(150, 8), v(166, 0), v(158, 18)]), palha) # aba rasgada p/ cima
	# corvo pousado no braco direito
	ero(img, 206, 56, 20, 15, -0.35, c(34, 32, 48), 2.5)
	eo(img, 224, 44, 11, 10, c(44, 42, 62), 2.5)
	po(img, PackedVector2Array([v(232, 42), v(250, 48), v(232, 54)]), c(60, 56, 70), 2.0)
	e(img, 226, 42, 3, 3, c(255, 190, 60))
	er(img, 202, 54, 14, 9, -0.4, c(64, 60, 88)) # asa
	po(img, PackedVector2Array([v(190, 62), v(164, 82), v(186, 76)]), c(34, 32, 48), 2.0)
	l(img, v(208, 70), v(210, 82), 4.0, c(60, 56, 70))
	l(img, v(216, 68), v(220, 80), 4.0, c(60, 56, 70))

# ---------------------------------------------------------------- livro voador
static func _livro(img: Image) -> void:
	var capa := c(150, 36, 52)
	var capa2 := c(188, 56, 72)
	var pagina := c(244, 232, 200)
	# paginas-asas (esquerda atras, direita na frente)
	po(img, PackedVector2Array([v(112, 108), v(30, 40), v(12, 52), v(30, 108), v(14, 128),
		v(48, 150), v(40, 186), v(84, 172), v(108, 196)]), c(226, 208, 170), 3.0)
	po(img, PackedVector2Array([v(146, 104), v(226, 30), v(246, 44), v(226, 102), v(244, 122),
		v(208, 146), v(218, 184), v(172, 168), v(150, 194)]), pagina, 3.0)
	# linhas de texto/runas nas paginas
	for k in 5:
		l(img, v(44, 74 + k * 16), v(100, 104 + k * 12), 3.5, c(150, 128, 96))
		l(img, v(212, 68 + k * 16), v(158, 100 + k * 12), 3.5, c(150, 128, 96))
	for q in [v(58, 62), v(198, 56), v(70, 150), v(190, 144)]:
		arco(img, q.x, q.y, 8, 8, 0, TAU, 3.0, c(150, 60, 90)) # runas
		l(img, v(q.x, q.y - 6), v(q.x, q.y + 6), 3.0, c(150, 60, 90))
	# folhas soltas voando
	for q in [v(36, 196), v(220, 204), v(64, 226)]:
		po(img, PackedVector2Array([q, q + v(26, -8), q + v(30, 14), q + v(4, 20)]), pagina, 2.0)
		l(img, q + v(6, 4), q + v(24, -2), 2.5, c(150, 128, 96))
		l(img, q + v(7, 11), q + v(25, 6), 2.5, c(150, 128, 96))
	# corpo: capa do livro inclinada p/ direita
	po(img, PackedVector2Array([v(96, 74), v(160, 66), v(168, 176), v(104, 188)]), capa, 3.5)
	po(img, PackedVector2Array([v(104, 82), v(152, 76), v(158, 168), v(110, 178)]), capa2, 0.5)
	# lombada dourada + cantos
	l(img, v(100, 76), v(108, 186), 9.0, c(120, 26, 42))
	for q in [v(160, 70), v(166, 172), v(106, 184)]:
		po(img, PackedVector2Array([q, q + v(-16, 2), q + v(-2, 16)]), c(240, 196, 80), 1.5)
	arco(img, 132, 128, 34, 40, 0, TAU, 3.5, c(240, 196, 80)) # moldura dourada
	# olho unico na capa
	eo(img, 132, 116, 24, 20, c(245, 244, 238), 3.0)
	e(img, 138, 116, 12, 13, c(190, 40, 70))
	e(img, 140, 116, 6, 8, CONT)
	e(img, 144, 110, 3.5, 3.5, c(255, 255, 255))
	l(img, v(108, 92), v(156, 98), 6.0, capa) # sobrancelha brava
	# boca dentada na parte de baixo da capa
	po(img, PackedVector2Array([v(106, 150), v(160, 144), v(156, 172), v(112, 178)]), c(70, 16, 30), 2.5)
	dentes(img, 110, 150, 6, 8, 13, 1.0)
	dentes(img, 114, 174, 5, 8, 9, -1.0)
	# lingua-marcador de fita
	curva_o(img, v(138, 172), v(150, 206), v(138, 238), 13, 9, c(64, 150, 190), 2.0)
	p(img, PackedVector2Array([v(130, 234), v(146, 234), v(138, 224)]), c(64, 150, 190))
	# bracinhos de papel com garras
	curva_o(img, v(102, 140), v(76, 156), v(66, 182), 11, 7, pagina, 2.0)
	curva_o(img, v(164, 136), v(190, 148), v(198, 172), 11, 7, pagina, 2.0)
	for q in [v(66, 182), v(198, 172)]:
		for k in 3:
			l(img, q, q + v(-8 + k * 8, 14), 4.0, pagina)
	brilho(img, 116, 92, 12, 20, 45)

# ---------------------------------------------------------------- armadura oca
static func _armadura(img: Image) -> void:
	var aco := c(96, 106, 132) # aco escuro
	var aco2 := c(132, 144, 172)
	var aco3 := c(62, 70, 94)
	var brilho_olho := c(110, 235, 255)
	# capa rasgada escura
	po(img, PackedVector2Array([v(102, 84), v(44, 104), v(30, 196), v(58, 186), v(52, 232),
		v(86, 212), v(100, 236), v(108, 150)]), c(40, 36, 62), 3.0)
	# pernas pesadas
	lo(img, v(110, 172), v(98, 210), 28, aco3, 3.0)
	lo(img, v(98, 210), v(96, 240), 24, aco, 3.0)
	po(img, PackedVector2Array([v(82, 238), v(120, 238), v(126, 250), v(82, 250)]), aco3, 2.5)
	lo(img, v(142, 172), v(162, 206), 30, aco, 3.0)
	lo(img, v(162, 206), v(166, 240), 25, aco2, 3.0)
	eo(img, 162, 206, 16, 15, aco2, 2.5)
	p(img, PackedVector2Array([v(162, 188), v(170, 204), v(162, 220), v(154, 204)]), aco3)
	po(img, PackedVector2Array([v(150, 238), v(196, 238), v(204, 250), v(150, 250)]), aco, 2.5)
	for k in 3:
		l(img, v(160 + k * 13, 240), v(162 + k * 13, 248), 3.0, aco3)
	# saia de placas
	for k in 4:
		po(img, PackedVector2Array([v(94 + k * 18, 152), v(112 + k * 18, 152), v(110 + k * 18, 184),
			v(102 + k * 18, 192), v(95 + k * 18, 182)]), aco if k % 2 == 0 else aco3, 2.0)
	# torso largo com nucleo brilhante
	po(img, PackedVector2Array([v(88, 80), v(164, 78), v(176, 122), v(166, 158), v(94, 158), v(82, 118)]), aco, 3.5)
	po(img, PackedVector2Array([v(98, 86), v(128, 84), v(128, 152), v(100, 150), v(92, 116)]), aco2, 0.5)
	l(img, v(128, 84), v(128, 154), 4.0, aco3)
	arco(img, 128, 118, 17, 17, 0, TAU, 4.0, aco3)
	e(img, 128, 118, 13, 13, c(30, 60, 90))
	e(img, 128, 118, 9, 9, brilho_olho)
	e(img, 128, 118, 4.5, 4.5, c(235, 255, 255))
	for k in 6: # runas ao redor do nucleo
		var ang := TAU * float(k) / 6.0
		l(img, v(128 + cos(ang) * 21, 118 + sin(ang) * 21), v(128 + cos(ang) * 26, 118 + sin(ang) * 26), 3.5, brilho_olho)
	# arranhoes e rebites
	l(img, v(102, 96), v(118, 112), 3.0, c(200, 212, 232))
	l(img, v(108, 94), v(122, 108), 3.0, c(200, 212, 232))
	for q in [v(96, 88), v(160, 86), v(98, 148), v(160, 148)]:
		e(img, q.x, q.y, 3.5, 3.5, c(200, 212, 232))
	# ombreiras enormes em camadas com espinho
	for lado in [0, 1]:
		var cx := 84.0 if lado == 0 else 172.0
		for k in 3:
			er(img, cx, 84 + k * 13, 27 - k * 3, 13, 0.3 if lado == 0 else -0.3, aco2 if k % 2 == 0 else aco)
		arco(img, cx, 84, 26, 13, PI * 0.95, PI * 1.95, 3.5, aco3)
		p(img, PackedVector2Array([v(cx - 6, 74), v(cx + 2, 48), v(cx + 10, 74)]), aco2)
	# braco esquerdo com espadao fincado p/ baixo
	lo(img, v(82, 112), v(60, 150), 24, aco, 3.0)
	eo(img, 58, 154, 13, 13, aco2, 2.5)
	lo(img, v(58, 154), v(40, 232), 13, c(206, 218, 238), 2.5)
	l(img, v(56, 160), v(42, 224), 3.5, aco3)
	p(img, PackedVector2Array([v(32, 230), v(48, 230), v(40, 248)]), c(206, 218, 238))
	l(img, v(40, 142), v(76, 164), 8.0, c(150, 116, 60))
	# braco direito avancando (garra de manopla)
	lo(img, v(174, 112), v(206, 138), 25, aco, 3.0)
	eo(img, 212, 142, 15, 14, aco2, 2.5)
	for k in 4:
		curva(img, v(222, 132 + k * 7), v(238, 132 + k * 8), v(242, 146 + k * 8), 7.0, 3.5, aco2)
	# elmo fechado: viseira com olhos brilhando no escuro
	po(img, PackedVector2Array([v(102, 80), v(100, 38), v(118, 20), v(146, 20), v(162, 40),
		v(160, 80), v(142, 90), v(116, 88)]), aco, 3.5)
	po(img, PackedVector2Array([v(108, 74), v(108, 42), v(120, 28), v(130, 28), v(128, 82)]), aco2, 0.5)
	r(img, 112, 44, 46, 13, c(8, 10, 20)) # viseira escura
	e(img, 126, 50, 7.5, 5, brilho_olho)
	e(img, 146, 50, 7.5, 5, brilho_olho)
	e(img, 126, 50, 10, 7, c(110, 235, 255, 60))
	e(img, 146, 50, 10, 7, c(110, 235, 255, 60))
	for k in 5:
		r(img, 118 + k * 9, 62, 4, 14, aco3) # grades da boca
	l(img, v(104, 80), v(158, 80), 5.0, c(150, 116, 60))
	# chifres curvos do elmo
	curva_o(img, v(106, 36), v(78, 26), v(70, 2), 13, 4, c(214, 204, 182), 2.5)
	curva_o(img, v(156, 36), v(184, 26), v(192, 2), 13, 4, c(214, 204, 182), 2.5)
	brilho(img, 112, 96, 12, 24, 50)

# ---------------------------------------------------------------- esqueleto
static func _esqueleto(img: Image) -> void:
	var osso := c(238, 232, 212)
	var osso2 := c(206, 196, 168)
	# perna de tras
	lo(img, v(116, 176), v(96, 210), 15, osso2, 2.5)
	eo(img, 96, 210, 10, 10, osso2, 2.0)
	lo(img, v(96, 210), v(90, 242), 12, osso2, 2.5)
	po(img, PackedVector2Array([v(82, 240), v(112, 240), v(118, 250), v(82, 250)]), osso2, 2.0)
	# perna da frente
	lo(img, v(138, 176), v(158, 208), 16, osso, 2.5)
	eo(img, 158, 208, 11, 11, osso, 2.0)
	lo(img, v(158, 208), v(164, 242), 13, osso, 2.5)
	po(img, PackedVector2Array([v(154, 240), v(190, 240), v(198, 250), v(154, 250)]), osso, 2.0)
	for k in 3:
		l(img, v(172 + k * 8, 242), v(176 + k * 8, 249), 3.0, c(150, 140, 116))
	# pelvis + pano rasgado
	po(img, PackedVector2Array([v(102, 158), v(154, 158), v(150, 186), v(134, 178), v(126, 190),
		v(114, 178), v(104, 184)]), c(110, 74, 52), 2.5)
	eo(img, 112, 164, 14, 12, osso, 2.0)
	eo(img, 146, 164, 14, 12, osso, 2.0)
	# coluna
	for k in 5:
		r(img, 122, 104 + k * 12, 14, 9, osso if k % 2 == 0 else osso2)
	# costelas em arco
	for k in 5:
		var y := 96.0 + float(k) * 13.0
		var larg := 40.0 - float(k) * 3.0
		arco(img, 128, y, larg, 15, 0.05 * PI, 0.95 * PI, 7.0, osso if k % 2 == 0 else osso2)
		e(img, 128 - larg, y + 4, 5, 5, osso2)
		e(img, 128 + larg, y + 4, 5, 5, osso2)
	r(img, 123, 88, 11, 66, osso) # esterno
	# braco esquerdo caido
	lo(img, v(96, 102), v(72, 136), 13, osso2, 2.5)
	eo(img, 72, 136, 9, 9, osso2, 2.0)
	lo(img, v(72, 136), v(64, 172), 11, osso2, 2.5)
	for k in 4: # dedos
		curva(img, v(64, 172), v(54 + k * 7, 186), v(52 + k * 8, 198), 5.0, 2.5, osso2)
	# braco direito erguendo cimitarra enferrujada
	lo(img, v(158, 100), v(188, 76), 14, osso, 2.5)
	eo(img, 188, 76, 10, 10, osso, 2.0)
	lo(img, v(188, 76), v(206, 46), 12, osso, 2.5)
	for k in 3:
		l(img, v(202, 42 + k * 6), v(214, 40 + k * 7), 4.5, osso)
	curva_o(img, v(208, 46), v(238, 34), v(250, 4), 11, 3, c(196, 206, 222), 2.0) # lamina curva
	curva(img, v(212, 48), v(238, 38), v(246, 14), 3.5, 2, c(150, 110, 80)) # ferrugem
	l(img, v(196, 58), v(220, 38), 7.0, c(150, 116, 60))
	# cranio de perfil p/ direita
	eo(img, 132, 52, 36, 34, osso, 3.5)
	er(img, 120, 38, 24, 18, -0.3, c(250, 246, 232))
	po(img, PackedVector2Array([v(146, 62), v(172, 66), v(170, 84), v(148, 86)]), osso, 2.5) # maxilar
	po(img, PackedVector2Array([v(140, 86), v(166, 86), v(162, 100), v(144, 100)]), osso2, 2.5) # mandibula
	dentes(img, 148, 84, 4, 6, 9, 1.0, osso)
	dentes(img, 146, 99, 4, 6, 7, -1.0, osso2)
	# orbitas com brilho, nariz, rachadura
	e(img, 148, 52, 11, 13, c(24, 20, 30))
	e(img, 118, 50, 9, 11, c(24, 20, 30))
	e(img, 150, 54, 4.5, 5.5, c(120, 235, 255))
	e(img, 119, 52, 3.5, 4.5, c(120, 235, 255))
	p(img, PackedVector2Array([v(164, 62), v(156, 76), v(170, 76)]), c(24, 20, 30))
	l(img, v(112, 22), v(122, 38), 3.0, c(150, 140, 116))
	l(img, v(122, 38), v(114, 48), 3.0, c(150, 140, 116))
	# bandana pirata rasgada
	po(img, PackedVector2Array([v(98, 40), v(104, 16), v(140, 10), v(164, 28), v(166, 42),
		v(132, 34), v(106, 44)]), c(150, 40, 52), 2.5)
	curva_o(img, v(102, 36), v(78, 44), v(70, 72), 11, 6, c(150, 40, 52), 2.0)
	e(img, 132, 24, 7, 7, c(246, 242, 228))
	l(img, v(124, 32), v(140, 32), 4.0, c(246, 242, 228))

# ---------------------------------------------------------------- escorpiao
static func _escorpiao(img: Image) -> void:
	var ouro := c(222, 164, 52)
	var ouro2 := c(248, 196, 84)
	var marrom := c(146, 98, 36)
	# cauda segmentada curvando por cima (de tras p/ frente)
	var seg := [v(52, 168), v(34, 132), v(34, 94), v(52, 60), v(84, 40), v(118, 38)]
	for i in seg.size() - 1:
		lo(img, seg[i], seg[i + 1], 30.0 - float(i) * 2.5, ouro if i % 2 == 0 else marrom, 3.0)
	for i in seg.size():
		eo(img, seg[i].x, seg[i].y, 16 - i, 14 - i, ouro2 if i % 2 == 0 else ouro, 2.5)
		arco(img, seg[i].x, seg[i].y, 13 - i, 11 - i, PI * 1.05, PI * 1.8, 3.5, marrom)
	# ferrao com gota de veneno
	po(img, PackedVector2Array([v(118, 30), v(152, 44), v(126, 58), v(110, 46)]), c(120, 70, 30), 3.0)
	po(img, PackedVector2Array([v(140, 42), v(162, 52), v(142, 56)]), c(90, 220, 110), 2.0)
	e(img, 162, 66, 4.5, 7, c(90, 220, 110))
	e(img, 162, 82, 3, 4.5, c(90, 220, 110, 170))
	# pernas articuladas
	for i in 4:
		var bx := 76.0 + float(i) * 30.0
		lo(img, v(bx, 196), v(bx - 18, 222), 13, marrom, 2.5)
		lo(img, v(bx - 18, 222), v(bx - 26, 248), 9, ouro, 2.0)
		p(img, PackedVector2Array([v(bx - 32, 244), v(bx - 18, 244), v(bx - 30, 254)]), marrom)
	for i in 3:
		var bx := 96.0 + float(i) * 30.0
		lo(img, v(bx, 202), v(bx + 16, 228), 11, c(120, 80, 30), 2.0)
		lo(img, v(bx + 16, 228), v(bx + 10, 250), 8, marrom, 2.0)
	# corpo segmentado (placas)
	ero(img, 118, 178, 70, 38, -0.05, ouro, 3.5)
	er(img, 112, 164, 56, 26, -0.05, ouro2)
	for k in 5:
		arco(img, 72 + k * 24, 178, 15, 34, PI * 1.15, PI * 1.85, 4.5, marrom)
		l(img, v(72 + k * 24, 148), v(70 + k * 24, 206), 3.5, marrom)
	espinhos(img, v(66, 150), v(160, 140), 8, 13, v(-0.2, -1).normalized(), marrom)
	brilho(img, 104, 158, 34, 11, 70)
	# cabeca + olhos
	ero(img, 184, 172, 30, 26, 0.1, ouro2, 3.0)
	e(img, 196, 158, 5, 5, c(220, 40, 40))
	e(img, 182, 152, 4, 4, c(220, 40, 40))
	e(img, 208, 166, 3.5, 3.5, c(220, 40, 40))
	# queliceras pequenas
	curva_o(img, v(206, 184), v(226, 188), v(232, 202), 10, 5, marrom, 2.0)
	# garra de tras (menor, erguida)
	lo(img, v(176, 150), v(204, 112), 20, marrom, 3.0)
	ero(img, 214, 96, 22, 17, -0.7, ouro, 3.0)
	po(img, PackedVector2Array([v(226, 84), v(248, 62), v(240, 94)]), ouro2, 2.5)
	po(img, PackedVector2Array([v(214, 80), v(224, 52), v(234, 82)]), ouro, 2.5)
	# garra da frente (enorme, aberta)
	lo(img, v(188, 190), v(216, 206), 24, ouro, 3.0)
	ero(img, 224, 196, 26, 30, 0.25, ouro2, 3.5)
	er(img, 218, 184, 16, 20, 0.25, c(255, 220, 130))
	po(img, PackedVector2Array([v(238, 172), v(254, 132), v(250, 182)]), ouro2, 3.0) # dedo movel
	po(img, PackedVector2Array([v(226, 220), v(252, 232), v(232, 240)]), ouro, 2.5)
	dentes(img, 240, 176, 3, 4, 9, 1.0, marrom)
	arco(img, 224, 196, 20, 24, PI * 1.1, PI * 1.8, 4.0, marrom)

# ---------------------------------------------------------------- yeti
static func _yeti(img: Image) -> void:
	var pelo := c(232, 240, 250)
	var pelo2 := c(196, 214, 236)
	var sombra := c(158, 182, 214)
	# bracos enormes (tras e frente)
	curva_o(img, v(88, 110), v(48, 150), v(44, 206), 42, 30, pelo2, 3.5)
	curva_o(img, v(176, 112), v(214, 146), v(220, 200), 44, 32, pelo, 3.5)
	for q in [v(44, 212), v(220, 206)]:
		eo(img, q.x, q.y, 20, 18, c(120, 150, 190), 2.5) # maos azuladas
		for k in 4:
			p(img, PackedVector2Array([v(q.x - 14 + k * 9, q.y + 12), v(q.x - 6 + k * 9, q.y + 12),
				v(q.x - 11 + k * 9, q.y + 30)]), c(190, 228, 255))
	# corpo massivo peludo
	ero(img, 130, 152, 62, 76, 0.05, pelo, 3.5)
	er(img, 138, 172, 42, 52, 0.05, c(246, 250, 255)) # barriga
	espinhos(img, v(76, 104), v(72, 200), 10, 20, v(-1, 0.3).normalized(), pelo2)
	espinhos(img, v(186, 104), v(190, 196), 10, 20, v(1, 0.3).normalized(), pelo)
	espinhos(img, v(92, 216), v(172, 220), 8, 16, v(0, 1), pelo2)
	for k in 6: # mechas do peito
		curva(img, v(104 + k * 11, 128), v(100 + k * 11, 152), v(106 + k * 11, 172), 5.0, 2.5, sombra)
	# pes grandes
	for px in [96.0, 158.0]:
		po(img, PackedVector2Array([v(px - 22, 236), v(px + 26, 236), v(px + 32, 250), v(px - 22, 250)]), pelo2, 3.0)
		for k in 3:
			p(img, PackedVector2Array([v(px + 14 + k * 7, 244), v(px + 20 + k * 7, 244), v(px + 22 + k * 7, 253)]), c(190, 228, 255))
	# cristais de gelo nas costas/ombros
	for q in [v(78, 84), v(96, 66), v(186, 78)]:
		po(img, PackedVector2Array([q + v(-11, 22), q, q + v(12, 22), q + v(2, 30)]), c(150, 216, 255), 2.5)
		l(img, q + v(1, 4), q + v(2, 26), 3.0, c(230, 248, 255))
	# cabeca afundada nos ombros, rosto azulado
	eo(img, 136, 76, 42, 38, pelo, 3.5)
	espinhos(img, v(102, 52), v(172, 48), 8, 16, v(0.1, -1).normalized(), pelo)
	er(img, 146, 82, 34, 30, 0.1, c(122, 156, 198))
	er(img, 156, 96, 20, 14, 0.15, c(146, 178, 216)) # focinho
	# sobrancelha pesada + olhos fundos brilhantes
	po(img, PackedVector2Array([v(118, 62), v(176, 58), v(178, 74), v(120, 78)]), pelo2, 2.5)
	e(img, 140, 80, 7, 6, c(16, 24, 44))
	e(img, 166, 78, 7, 6, c(16, 24, 44))
	e(img, 142, 80, 3, 3, c(140, 230, 255))
	e(img, 168, 78, 3, 3, c(140, 230, 255))
	eo(img, 172, 92, 8, 6, c(84, 116, 160), 2.0) # nariz
	# boca rugindo com presas
	po(img, PackedVector2Array([v(136, 104), v(178, 102), v(172, 122), v(142, 124)]), c(80, 36, 48), 2.5)
	dentes(img, 140, 104, 5, 8, 11, 1.0)
	p(img, PackedVector2Array([v(142, 122), v(150, 122), v(146, 106)]), c(250, 250, 246)) # presa grande
	p(img, PackedVector2Array([v(164, 122), v(172, 122), v(168, 108)]), c(250, 250, 246))
	# bafo gelado
	for q in [v(196, 104), v(216, 96), v(232, 108)]:
		e(img, q.x, q.y, 14, 10, c(225, 248, 255, 150))
	# neve nos ombros
	er(img, 92, 96, 24, 11, -0.3, c(255, 255, 255))
	er(img, 178, 94, 22, 10, 0.3, c(255, 255, 255))

# ---------------------------------------------------------------- aguia de gelo
static func _aguia(img: Image) -> void:
	var pena := c(214, 234, 252)
	var pena2 := c(150, 196, 240)
	var gelo := c(110, 200, 250)
	# asa de tras
	po(img, PackedVector2Array([v(118, 118), v(44, 52), v(24, 66), v(58, 112), v(36, 128),
		v(80, 150), v(104, 176)]), pena2, 3.0)
	# cauda em leque
	for k in 5:
		var ang := -0.55 + float(k) * 0.26
		po(img, PackedVector2Array([v(92, 168), v(92 - cos(ang) * 62, 168 + sin(ang) * 52 + 26),
			v(92 - cos(ang) * 56, 178 + sin(ang) * 52 + 34), v(104, 184)]), pena if k % 2 == 0 else pena2, 2.0)
	# corpo
	ero(img, 132, 148, 52, 42, 0.35, pena, 3.5)
	er(img, 142, 158, 36, 28, 0.35, c(240, 248, 255))
	escamas(img, 116, 140, 4, 4, 17, 14, c(170, 208, 242), 3.0)
	# asa da frente erguida, penas em camadas
	po(img, PackedVector2Array([v(128, 128), v(96, 34), v(116, 16), v(152, 62), v(188, 30),
		v(192, 78), v(224, 66), v(206, 116), v(170, 140)]), pena2, 3.5)
	for k in 6: # penas primarias
		var bx := 108.0 + float(k) * 17.0
		po(img, PackedVector2Array([v(bx, 118), v(bx - 34 + k * 7, 40 + abs(k - 3) * 10),
			v(bx - 16 + k * 6, 34 + abs(k - 3) * 10), v(bx + 14, 116)]), pena if k % 2 == 0 else c(186, 220, 250), 2.0)
		l(img, v(bx + 2, 112), v(bx - 2 + k * 3, 50 + abs(k - 3) * 9), 3.0, c(120, 172, 224))
	for k in 4: # coberturas
		er(img, 122 + k * 20, 116 - k * 4, 17, 12, 0.5, c(232, 244, 255) if k % 2 == 0 else pena)
	# cristais de gelo na asa
	for q in [v(112, 30), v(184, 44), v(216, 78)]:
		po(img, PackedVector2Array([q + v(-8, 16), q, q + v(9, 16)]), gelo, 2.0)
	# cabeca de perfil com crista de gelo
	eo(img, 188, 104, 30, 27, c(246, 250, 255), 3.5)
	espinhos(img, v(168, 84), v(196, 76), 6, 17, v(-0.3, -1).normalized(), pena)
	for q in [v(172, 62), v(190, 56)]:
		po(img, PackedVector2Array([q + v(-8, 20), q, q + v(9, 20)]), gelo, 2.0)
	# bico curvo dourado
	po(img, PackedVector2Array([v(208, 92), v(244, 102), v(236, 122), v(224, 114), v(210, 120)]), c(240, 166, 60), 3.0)
	po(img, PackedVector2Array([v(210, 118), v(230, 120), v(218, 132)]), c(214, 134, 44), 2.0)
	l(img, v(212, 104), v(238, 106), 3.5, c(180, 116, 36))
	olho(img, 196, 100, 8, c(40, 140, 220), 0.9)
	# garras avancando
	for px in [138.0, 170.0]:
		lo(img, v(px, 182), v(px + 8, 208), 15, c(240, 186, 90), 2.5)
		for k in 3:
			curva(img, v(px + 8, 208), v(px + 2 + k * 12, 224), v(px - 2 + k * 13, 240), 7.0, 3.0, c(240, 186, 90))
			p(img, PackedVector2Array([v(px - 6 + k * 13, 236), v(px + 2 + k * 13, 236), v(px - 4 + k * 13, 252)]), c(60, 70, 92))
	# flocos ao redor
	for q in [v(40, 180), v(228, 160), v(70, 96), v(240, 210)]:
		for k in 3:
			var ang := PI * float(k) / 3.0
			l(img, q - Vector2(cos(ang), sin(ang)) * 8.0, q + Vector2(cos(ang), sin(ang)) * 8.0, 3.0, c(220, 244, 255, 200))

# ---------------------------------------------------------------- cultista
static func _cultista(img: Image) -> void:
	var manto := c(62, 38, 96)
	var manto2 := c(88, 56, 128)
	var vermelho := c(196, 44, 60)
	# cajado com orbe do eclipse (atras, a direita)
	lo(img, v(214, 250), v(222, 84), 11, c(84, 58, 38), 2.5)
	l(img, v(218, 240), v(224, 96), 3.5, c(120, 86, 54))
	for k in 3:
		curva(img, v(222, 84), v(206 + k * 14, 62), v(204 + k * 16, 44), 7.0, 3.5, c(84, 58, 38))
	e(img, 220, 52, 24, 24, c(150, 80, 230, 70))
	eo(img, 220, 52, 17, 17, c(30, 18, 52), 2.5) # eclipse: disco escuro
	arco(img, 220, 52, 19, 19, -0.45 * PI, 0.75 * PI, 5.0, c(255, 120, 90))
	arco(img, 220, 52, 23, 23, -0.3 * PI, 0.6 * PI, 3.0, c(190, 90, 240, 180))
	# manto longo rasgado
	po(img, PackedVector2Array([v(112, 88), v(152, 88), v(176, 190), v(186, 244), v(164, 234),
		v(152, 252), v(136, 236), v(120, 252), v(104, 234), v(88, 246), v(94, 186)]), manto, 3.5)
	po(img, PackedVector2Array([v(118, 96), v(146, 96), v(162, 186), v(168, 228), v(148, 218),
		v(138, 234), v(124, 216), v(110, 228), v(108, 176)]), manto2, 0.5)
	# faixa central com runas + emblema do eclipse
	po(img, PackedVector2Array([v(126, 104), v(142, 104), v(146, 220), v(134, 232), v(124, 218)]), c(44, 26, 72), 2.0)
	for k in 5:
		var y := 122.0 + float(k) * 20.0
		arco(img, 135, y, 6, 6, 0, TAU, 2.5, c(255, 150, 110))
		l(img, v(135, y - 4), v(135, y + 4), 2.5, c(255, 150, 110))
	e(img, 134, 150, 13, 13, c(20, 12, 36))
	arco(img, 134, 150, 15, 15, -0.45 * PI, 0.75 * PI, 4.0, vermelho)
	# corda na cintura + frasco
	r(img, 104, 140, 58, 9, c(178, 140, 92))
	arco(img, 132, 150, 8, 9, 0, PI, 4.0, c(178, 140, 92))
	eo(img, 104, 164, 10, 12, c(190, 60, 90), 2.5)
	r(img, 100, 148, 8, 7, c(150, 104, 62))
	# ombros/mangas largas
	po(img, PackedVector2Array([v(96, 92), v(168, 92), v(178, 122), v(150, 112), v(132, 124),
		v(112, 110), v(88, 120)]), manto2, 3.0)
	# braco esquerdo caido, mao palida com garras
	curva_o(img, v(102, 108), v(76, 140), v(72, 176), 24, 15, manto, 2.5)
	eo(img, 72, 182, 10, 11, c(232, 214, 196), 2.0)
	for k in 4:
		curva(img, v(66 + k * 5, 190), v(62 + k * 6, 202), v(60 + k * 7, 212), 4.5, 2.0, c(232, 214, 196))
	# braco direito segurando o cajado
	curva_o(img, v(158, 108), v(192, 118), v(214, 132), 23, 15, manto2, 2.5)
	eo(img, 216, 134, 11, 11, c(232, 214, 196), 2.0)
	for k in 3:
		l(img, v(210, 126 + k * 7), v(226, 128 + k * 7), 4.5, c(232, 214, 196))
	# capuz pontudo + mascara branca
	po(img, PackedVector2Array([v(132, 6), v(104, 44), v(98, 96), v(118, 108), v(150, 106),
		v(168, 92), v(160, 42)]), manto, 3.5)
	po(img, PackedVector2Array([v(132, 16), v(112, 48), v(108, 90), v(122, 98), v(146, 96),
		v(156, 86), v(150, 46)]), manto2, 0.5)
	er(img, 136, 66, 27, 34, 0.08, c(238, 234, 226)) # mascara
	er(img, 128, 52, 18, 22, -0.2, c(250, 248, 242))
	# olhos da mascara (fendas vermelhas) + boca costurada
	er(img, 148, 60, 8, 5, 0.35, c(30, 16, 30))
	er(img, 122, 58, 7, 4.5, -0.3, c(30, 16, 30))
	e(img, 149, 60, 3, 3, c(255, 60, 60))
	e(img, 122, 58, 2.5, 2.5, c(255, 60, 60))
	l(img, v(128, 88), v(152, 86), 4.0, c(90, 70, 70))
	for k in 4:
		l(img, v(132 + k * 6, 82), v(132 + k * 6, 92), 3.0, c(90, 70, 70))
	# lagrima de sangue pintada + lua na testa
	curva(img, v(150, 66), v(154, 78), v(150, 90), 5.0, 3.0, vermelho)
	e(img, 136, 36, 8, 8, c(20, 12, 36))
	arco(img, 136, 36, 9.5, 9.5, -0.45 * PI, 0.75 * PI, 3.0, vermelho)
	# botas sob o manto
	po(img, PackedVector2Array([v(106, 242), v(134, 242), v(146, 252), v(106, 252)]), c(44, 32, 52), 2.5)
	po(img, PackedVector2Array([v(146, 242), v(174, 242), v(188, 252), v(146, 252)]), c(44, 32, 52), 2.5)

# ---------------------------------------------------------------- cao de tres cabecas
static func _cao(img: Image) -> void:
	var pelo := c(38, 30, 30) # PRETO/marrom escuro (nada de verde)
	var pelo2 := c(66, 50, 44)
	var pelo3 := c(92, 70, 58)
	var fogo := c(255, 140, 40)
	# cauda de serpente com ponta de chama
	curva_o(img, v(52, 140), v(14, 120), v(16, 76), 20, 10, pelo, 3.0)
	po(img, PackedVector2Array([v(16, 80), v(4, 48), v(20, 58), v(24, 34), v(34, 62), v(30, 82)]), fogo, 2.5)
	po(img, PackedVector2Array([v(17, 74), v(12, 54), v(22, 62), v(25, 48), v(29, 68)]), c(255, 210, 90), 0.5)
	# pernas do fundo
	for lx in [76.0, 158.0]:
		lo(img, v(lx, 176), v(lx - 4, 218), 24, pelo, 3.0)
		po(img, PackedVector2Array([v(lx - 16, 238), v(lx + 16, 238), v(lx + 20, 250), v(lx - 16, 250)]), pelo, 2.5)
	# corpo musculoso
	ero(img, 116, 152, 68, 46, -0.03, pelo, 3.5)
	er(img, 110, 136, 52, 30, -0.03, pelo2)
	er(img, 150, 160, 34, 34, 0.1, pelo2) # ombro
	espinhos(img, v(56, 122), v(150, 106), 10, 17, v(-0.3, -1).normalized(), pelo)
	# rachaduras de brasa no flanco
	l(img, v(84, 148), v(104, 162), 4.0, fogo)
	l(img, v(104, 162), v(96, 178), 3.5, c(255, 90, 30))
	l(img, v(70, 132), v(88, 142), 3.5, c(255, 90, 30))
	# pernas da frente com garras
	for lx in [96.0, 178.0]:
		lo(img, v(lx, 178), v(lx + 4, 216), 27, pelo2, 3.0)
		lo(img, v(lx + 4, 216), v(lx + 6, 240), 21, pelo2, 2.5)
		po(img, PackedVector2Array([v(lx - 8, 238), v(lx + 26, 238), v(lx + 32, 250), v(lx - 8, 250)]), pelo2, 2.5)
		for k in 3:
			p(img, PackedVector2Array([v(lx + 18 + k * 6, 244), v(lx + 24 + k * 6, 244), v(lx + 27 + k * 6, 253)]), c(226, 218, 200))
	# tres pescocos
	curva_o(img, v(168, 130), v(188, 96), v(196, 62), 34, 26, pelo, 3.0) # cabeca alta
	curva_o(img, v(176, 148), v(206, 132), v(222, 108), 32, 24, pelo2, 3.0) # cabeca do meio
	curva_o(img, v(172, 168), v(196, 176), v(212, 162), 30, 22, pelo, 3.0) # cabeca baixa
	# coleiras de espinhos nos tres pescocos
	for q in [v(192, 84), v(210, 126), v(196, 172)]:
		l(img, q + v(-16, -8), q + v(14, 10), 11.0, c(120, 34, 40))
		for k in 4:
			var base: Vector2 = q + v(-12 + k * 8, -6 + k * 5)
			p(img, PackedVector2Array([base, base + v(7, 3), base + v(6, -11)]), c(210, 216, 228))
	# cabecas (funcao local via tres chamadas desenhadas a mao)
	_cabeca_cao(img, v(198, 46), 1.12, pelo2, pelo3, fogo, 0.25)
	_cabeca_cao(img, v(226, 102), 1.02, pelo, pelo2, fogo, 0.55)
	_cabeca_cao(img, v(216, 160), 0.95, pelo2, pelo3, fogo, -0.15)

static func _cabeca_cao(img: Image, cen: Vector2, esc: float, base: Color, claro: Color, fogo: Color, abertura: float) -> void:
	# orelhas pontudas
	po(img, PackedVector2Array([cen + v(-16, -12) * esc, cen + v(-22, -42) * esc, cen + v(0, -22) * esc]), base, 2.5)
	po(img, PackedVector2Array([cen + v(4, -20) * esc, cen + v(12, -48) * esc, cen + v(20, -18) * esc]), base, 2.5)
	po(img, PackedVector2Array([cen + v(7, -24) * esc, cen + v(12, -40) * esc, cen + v(16, -22) * esc]), c(150, 84, 84), 0.5)
	# cranio
	ero(img, cen.x, cen.y, 26 * esc, 23 * esc, 0.12, base, 3.0)
	er(img, cen.x - 4 * esc, cen.y - 8 * esc, 18 * esc, 13 * esc, 0.1, claro)
	espinhos(img, cen + v(-22, -6) * esc, cen + v(-14, 14) * esc, 5, 13 * esc, v(-1, 0.2).normalized(), base)
	# focinho
	po(img, PackedVector2Array([cen + v(12, -4) * esc, cen + v(42, 2) * esc, cen + v(44, 14) * esc,
		cen + v(16, 18) * esc]), claro, 2.5)
	eo(img, cen.x + 41 * esc, cen.y + 7 * esc, 7 * esc, 6 * esc, c(18, 14, 16), 2.0)
	e(img, cen.x + 38 * esc, cen.y + 4 * esc, 2.2 * esc, 1.8 * esc, c(190, 180, 180))
	# boca aberta com presas e baba de fogo
	var abre := 10.0 + abertura * 16.0
	po(img, PackedVector2Array([cen + v(14, 16) * esc, cen + v(42, 14) * esc,
		cen + v(36, 16 + abre) * esc, cen + v(16, 18 + abre) * esc]), c(96, 32, 36), 2.0)
	dentes(img, cen.x + 16 * esc, cen.y + 16 * esc, 3, 8 * esc, 11 * esc, 1.0)
	p(img, PackedVector2Array([cen + v(36, 14) * esc, cen + v(43, 14) * esc, cen + v(39, 32) * esc]), c(250, 246, 234))
	dentes(img, cen.x + 20 * esc, cen.y + (17 + abre) * esc, 3, 7 * esc, 8 * esc, -1.0)
	curva(img, cen + v(30, 18 + abre) * esc, cen + v(36, 30 + abre) * esc, cen + v(30, 40 + abre) * esc, 6 * esc, 3 * esc, fogo)
	# olho de fogo + sobrancelha
	e(img, cen.x + 12 * esc, cen.y - 6 * esc, 9 * esc, 8 * esc, c(255, 120, 30, 90))
	e(img, cen.x + 12 * esc, cen.y - 6 * esc, 5.5 * esc, 5 * esc, fogo)
	e(img, cen.x + 13 * esc, cen.y - 6 * esc, 2.4 * esc, 3.4 * esc, c(40, 10, 6))
	l(img, cen + v(2, -16) * esc, cen + v(20, -11) * esc, 5.0 * esc, c(20, 16, 16))

# ---------------------------------------------------------------- basilisco
static func _basilisco(img: Image) -> void:
	var escama := c(52, 96, 58) # verde-escuro
	var escama2 := c(76, 132, 76)
	var barriga := c(196, 200, 140)
	# corpo enrolado em espiral na base
	curva_o(img, v(56, 214), v(120, 246), v(196, 224), 44, 36, escama, 3.5)
	curva_o(img, v(70, 196), v(128, 224), v(188, 202), 38, 32, escama2, 3.0)
	curva(img, v(76, 192), v(130, 216), v(182, 196), 16, 12, barriga)
	escamas(img, 76, 200, 6, 2, 19, 15, c(36, 70, 42), 3.0)
	# cauda com ferrão / chocalho de espinhos
	curva_o(img, v(58, 208), v(24, 190), v(22, 146), 26, 12, escama, 3.0)
	for k in 4:
		p(img, PackedVector2Array([v(16 + k * 3, 150 - k * 12), v(30 + k * 3, 146 - k * 12),
			v(14 + k * 2, 128 - k * 12)]), c(220, 204, 150))
	# pescoço erguido em S
	curva_o(img, v(178, 204), v(150, 150), v(176, 96), 46, 34, escama, 3.5)
	curva(img, v(190, 198), v(166, 148), v(188, 100), 20, 14, barriga)
	for k in 6: # placas da barriga
		l(img, v(176 - k * 2, 188 - k * 15), v(198 - k * 2, 184 - k * 15), 4.0, c(150, 154, 104))
	escamas(img, 152, 116, 2, 5, 17, 16, c(36, 70, 42), 3.0)
	# espinhos dorsais
	espinhos(img, v(156, 176), v(158, 104), 7, 20, v(-1, -0.25).normalized(), c(36, 70, 42))
	# asinha de morcego no meio do corpo
	po(img, PackedVector2Array([v(128, 168), v(76, 118), v(62, 132), v(92, 156), v(74, 176),
		v(112, 186)]), c(66, 108, 66), 3.0)
	l(img, v(126, 166), v(78, 126), 4.5, c(64, 46, 40))
	l(img, v(126, 166), v(94, 156), 4.0, c(64, 46, 40))
	# perninhas de galinha com garras
	for px in [104.0, 158.0]:
		lo(img, v(px, 222), v(px + 4, 240), 11, c(220, 176, 92), 2.5)
		for k in 3:
			l(img, v(px + 4, 240), v(px - 6 + k * 10, 250), 5.0, c(220, 176, 92))
			p(img, PackedVector2Array([v(px - 9 + k * 10, 248), v(px - 3 + k * 10, 248), v(px - 8 + k * 10, 255)]), c(70, 56, 40))
	# cabeca: crista de galo, barbela, bico-serpente
	ero(img, 192, 78, 34, 27, 0.15, escama2, 3.5)
	er(img, 184, 66, 22, 16, 0.1, c(104, 160, 96))
	for k in 4: # crista vermelha
		eo(img, 168 + k * 14, 46 - (3 - abs(k * 2 - 3)) * 4, 11, 14, c(196, 44, 52), 2.5)
	eo(img, 206, 106, 10, 16, c(196, 44, 52), 2.5) # barbela
	eo(img, 188, 108, 8, 13, c(214, 64, 70), 2.0)
	# focinho com presas e lingua bifida
	po(img, PackedVector2Array([v(208, 70), v(248, 80), v(246, 96), v(212, 98)]), escama2, 3.0)
	po(img, PackedVector2Array([v(212, 98), v(242, 98), v(234, 112), v(214, 110)]), barriga, 2.5)
	dentes(img, 216, 96, 4, 7, 10, 1.0)
	p(img, PackedVector2Array([v(238, 94), v(246, 94), v(243, 112)]), c(250, 246, 234))
	curva(img, v(240, 106), v(252, 112), v(250, 124), 5.0, 3.0, c(214, 60, 90))
	curva(img, v(240, 106), v(248, 118), v(240, 128), 5.0, 3.0, c(214, 60, 90))
	e(img, 240, 82, 3.5, 3, c(30, 50, 34)) # narina
	# olho petrificante brilhando + raios
	e(img, 200, 72, 15, 15, c(255, 220, 90, 80))
	olho(img, 200, 72, 10, c(255, 190, 40), 0.8)
	for k in 5:
		var ang := -0.7 + float(k) * 0.35
		l(img, v(200 + cos(ang) * 17, 72 + sin(ang) * 17), v(200 + cos(ang) * 25, 72 + sin(ang) * 25), 3.5, c(255, 220, 90, 190))
	brilho(img, 176, 60, 16, 8, 55)

# ---------------------------------------------------------------- dragao
static func _dragao(img: Image) -> void:
	var pele := c(156, 44, 44) # vermelho escuro
	var pele2 := c(190, 66, 56)
	var barriga := c(240, 206, 150)
	var membrana := c(148, 56, 78)
	# cauda longa com ponta de lanca
	curva_o(img, v(64, 176), v(20, 196), v(14, 238), 34, 14, pele, 3.5)
	po(img, PackedVector2Array([v(14, 232), v(2, 254), v(28, 252), v(24, 230)]), c(220, 204, 170), 2.5)
	espinhos(img, v(56, 158), v(24, 196), 5, 16, v(-0.5, -1).normalized(), c(90, 26, 34))
	# asa de tras
	po(img, PackedVector2Array([v(108, 118), v(52, 36), v(34, 48), v(62, 96), v(40, 112),
		v(82, 132), v(96, 162)]), c(116, 40, 58), 3.0)
	# pernas do fundo
	lo(img, v(84, 190), v(76, 228), 26, c(120, 34, 38), 3.0)
	po(img, PackedVector2Array([v(62, 238), v(98, 238), v(104, 250), v(62, 250)]), c(120, 34, 38), 2.5)
	# corpo
	ero(img, 124, 166, 66, 46, -0.05, pele, 3.5)
	er(img, 118, 150, 50, 30, -0.05, pele2)
	er(img, 132, 186, 48, 26, 0.0, barriga)
	for k in 6:
		arco(img, 96 + k * 15, 190, 9, 20, PI * 1.1, PI * 1.9, 3.5, c(200, 164, 110))
	escamas(img, 84, 142, 5, 3, 19, 15, c(110, 30, 36), 3.0)
	espinhos(img, v(66, 136), v(164, 122), 9, 19, v(-0.25, -1).normalized(), c(90, 26, 34))
	# pernas da frente musculosas
	for lx in [104.0, 172.0]:
		ero(img, lx, 196, 22, 30, 0.15, pele2, 3.0)
		lo(img, v(lx + 4, 216), v(lx + 8, 240), 20, pele, 2.5)
		po(img, PackedVector2Array([v(lx - 6, 238), v(lx + 28, 238), v(lx + 34, 250), v(lx - 6, 250)]), pele, 2.5)
		for k in 3:
			p(img, PackedVector2Array([v(lx + 20 + k * 6, 244), v(lx + 26 + k * 6, 244), v(lx + 29 + k * 6, 253)]), c(240, 232, 210))
	# asa da frente enorme, membrana com dedos
	po(img, PackedVector2Array([v(124, 132), v(84, 22), v(104, 10), v(140, 58), v(182, 20),
		v(188, 72), v(222, 60), v(198, 116), v(158, 140)]), membrana, 3.5)
	po(img, PackedVector2Array([v(126, 126), v(96, 38), v(110, 30), v(140, 68), v(174, 38),
		v(178, 76), v(206, 68), v(188, 108), v(156, 128)]), c(182, 82, 100), 0.5)
	for ponta in [v(102, 14), v(184, 24), v(220, 62), v(196, 114)]:
		l(img, v(128, 128), ponta, 5.0, c(90, 26, 40))
	eo(img, 100, 14, 8, 10, pele, 2.5)
	p(img, PackedVector2Array([v(100, 6), v(112, 0), v(108, 16)]), c(240, 232, 210))
	# pescoco + cabeca
	curva_o(img, v(172, 146), v(196, 112), v(204, 80), 40, 30, pele, 3.5)
	curva(img, v(186, 142), v(206, 112), v(214, 84), 17, 12, barriga)
	for k in 4:
		l(img, v(192 + k * 5, 132 - k * 16), v(210 + k * 4, 128 - k * 16), 3.5, c(200, 164, 110))
	espinhos(img, v(168, 128), v(188, 76), 6, 17, v(-0.8, -0.4).normalized(), c(90, 26, 34))
	ero(img, 214, 66, 30, 24, 0.2, pele2, 3.5)
	# chifres curvados para tras + orelha
	curva_o(img, v(198, 48), v(172, 30), v(150, 34), 13, 4, c(236, 226, 200), 2.5)
	curva_o(img, v(210, 44), v(190, 20), v(170, 16), 11, 3.5, c(220, 208, 182), 2.5)
	po(img, PackedVector2Array([v(196, 62), v(176, 58), v(190, 78)]), membrana, 2.5)
	# focinho, narina fumegando, mandibula
	po(img, PackedVector2Array([v(228, 58), v(254, 68), v(252, 84), v(226, 86)]), pele2, 3.0)
	po(img, PackedVector2Array([v(226, 86), v(248, 86), v(240, 100), v(224, 98)]), barriga, 2.5)
	dentes(img, 228, 84, 3, 7, 10, 1.0)
	p(img, PackedVector2Array([v(244, 82), v(252, 82), v(249, 98)]), c(250, 246, 234))
	dentes(img, 230, 99, 3, 6, 7, -1.0)
	e(img, 246, 70, 4, 3.5, c(70, 20, 24))
	e(img, 252, 56, 6, 5, c(120, 116, 124, 150)) # fumaca
	e(img, 246, 44, 8, 6, c(140, 136, 144, 110))
	curva(img, v(238, 98), v(246, 108), v(240, 116), 6.0, 3.0, c(255, 140, 40)) # baba de fogo
	olho(img, 220, 60, 9, c(255, 190, 40), 0.9)
	l(img, v(206, 48), v(230, 54), 6.0, c(90, 26, 34)) # crista sobre o olho
	brilho(img, 110, 140, 30, 12, 45)

# ---------------------------------------------------------------- bruxa voadora (caprichada)
static func _bruxa_voadora(img: Image) -> void:
	var vestido := c(74, 34, 104)
	var vestido2 := c(138, 80, 178)
	var pele := c(240, 208, 180)
	var cabelo := c(30, 24, 44)
	var madeira := c(122, 84, 48)
	# cabelo comprido esvoacando para tras (atras de tudo)
	curva_o(img, v(150, 62), v(96, 52), v(44, 84), 30, 10, cabelo, 3.0)
	curva_o(img, v(148, 76), v(92, 84), v(40, 122), 24, 8, c(62, 48, 80), 2.5)
	curva(img, v(146, 54), v(104, 34), v(58, 46), 14, 5, cabelo)
	curva(img, v(144, 88), v(100, 108), v(58, 148), 12, 4, cabelo)
	# vestido rasgado esvoacando
	po(img, PackedVector2Array([v(138, 108), v(168, 112), v(176, 150), v(150, 168), v(112, 176),
		v(66, 196), v(84, 172), v(52, 178), v(76, 152), v(58, 140), v(100, 128), v(122, 112)]), vestido, 3.5)
	po(img, PackedVector2Array([v(140, 116), v(162, 120), v(166, 146), v(144, 158), v(114, 164),
		v(84, 178), v(96, 158), v(76, 160), v(98, 140), v(120, 122)]), vestido2, 0.5)
	# remendo + cinto
	r(img, 108, 140, 18, 16, c(178, 90, 96))
	for k in 3:
		l(img, v(108, 143 + k * 6), v(126, 143 + k * 6), 2.0, c(120, 60, 66))
	r(img, 132, 124, 34, 10, c(96, 62, 34))
	r(img, 144, 123, 13, 12, c(240, 196, 80))
	r(img, 148, 126, 5, 5, c(96, 62, 34))
	# perna de tras dobrada: meia listrada + bota pontuda
	curva_o(img, v(150, 162), v(178, 184), v(172, 214), 17, 13, pele, 2.5)
	for k in 4:
		var q := v(160 + k * 4, 176 + k * 9)
		l(img, q + v(-8, 2), q + v(9, -3), 6.0, c(196, 52, 72) if k % 2 == 0 else c(240, 236, 228))
	po(img, PackedVector2Array([v(160, 208), v(186, 212), v(202, 228), v(186, 232), v(162, 226)]), c(40, 30, 54), 2.5)
	r(img, 160, 204, 24, 9, c(64, 48, 84)) # cano da bota
	# perna da frente esticada para tras (meia listrada + bota)
	curva_o(img, v(138, 166), v(112, 192), v(88, 204), 17, 13, pele, 2.5)
	for k in 4:
		var q := v(124 - k * 11, 180 + k * 7)
		l(img, q + v(-3, -8), q + v(4, 8), 6.0, c(196, 52, 72) if k % 2 == 0 else c(240, 236, 228))
	po(img, PackedVector2Array([v(92, 196), v(70, 206), v(48, 204), v(62, 220), v(88, 218)]), c(40, 30, 54), 2.5)
	r(img, 84, 192, 22, 10, c(64, 48, 84))
	# vassoura: cabo diagonal + cerdas detalhadas atras
	lo(img, v(238, 150), v(78, 196), 13, madeira, 3.0)
	l(img, v(232, 146), v(86, 190), 4.0, c(160, 116, 70))
	for k in 9: # nos do cabo
		var q := v(238, 150).lerp(v(78, 196), float(k) / 8.0)
		e(img, q.x, q.y - 3, 3, 2.2, c(92, 62, 34))
	# feixe de cerdas
	po(img, PackedVector2Array([v(84, 184), v(30, 168), v(8, 186), v(26, 200), v(6, 220),
		v(34, 226), v(24, 246), v(58, 232), v(84, 214)]), c(196, 158, 80), 3.0)
	for k in 10:
		var y0 := 176.0 + float(k) * 5.0
		curva(img, v(82, 198), v(46, y0), v(12 + (k % 3) * 8, y0 + 14), 4.5, 2.0,
			c(226, 190, 104) if k % 2 == 0 else c(168, 130, 62))
	r(img, 74, 186, 16, 26, c(150, 52, 60)) # amarracao
	l(img, v(74, 194), v(90, 194), 3.5, c(110, 36, 44))
	l(img, v(74, 204), v(90, 204), 3.5, c(110, 36, 44))
	# gato preto na garupa (atras dela, sobre o cabo)
	ero(img, 104, 172, 24, 16, -0.25, c(30, 28, 40), 2.5)
	eo(img, 124, 158, 13, 12, c(36, 34, 48), 2.5)
	po(img, PackedVector2Array([v(114, 150), v(110, 134), v(124, 146)]), c(30, 28, 40), 2.0)
	po(img, PackedVector2Array([v(126, 148), v(130, 132), v(138, 148)]), c(30, 28, 40), 2.0)
	e(img, 128, 156, 3.5, 4.5, c(140, 240, 120))
	e(img, 128, 156, 1.4, 3.2, CONT)
	curva_o(img, v(84, 166), v(62, 150), v(66, 124), 9, 5, c(30, 28, 40), 2.0) # rabo erguido
	l(img, v(112, 184), v(110, 196), 7.0, c(30, 28, 40))
	l(img, v(122, 182), v(124, 194), 7.0, c(30, 28, 40))
	# torso inclinado para a frente
	po(img, PackedVector2Array([v(132, 82), v(164, 88), v(172, 130), v(136, 134), v(126, 106)]), vestido2, 3.0)
	po(img, PackedVector2Array([v(138, 88), v(158, 92), v(162, 122), v(140, 124)]), c(128, 72, 164), 0.5)
	# xale + broche
	po(img, PackedVector2Array([v(128, 82), v(166, 86), v(156, 104), v(140, 112), v(130, 98)]), c(52, 110, 104), 2.5)
	eo(img, 148, 100, 7, 7, c(240, 196, 80), 2.0)
	e(img, 148, 100, 3.5, 3.5, c(196, 52, 72))
	# bracos esticados segurando o cabo (maos com dedos)
	curva_o(img, v(160, 100), v(196, 124), v(222, 146), 17, 12, vestido2, 2.5)
	eo(img, 226, 148, 11, 10, pele, 2.0)
	for k in 4:
		l(img, v(220 + k * 5, 142), v(222 + k * 5, 156), 4.5, pele)
	curva_o(img, v(146, 108), v(176, 140), v(198, 158), 16, 11, vestido, 2.5)
	eo(img, 202, 160, 10, 10, pele, 2.0)
	for k in 4:
		l(img, v(196 + k * 5, 154), v(198 + k * 5, 168), 4.5, pele)
	# rosto de perfil: nariz pontudo, queixo, risada ma
	po(img, PackedVector2Array([v(146, 40), v(176, 42), v(184, 60), v(204, 74), v(188, 80),
		v(190, 90), v(180, 98), v(188, 108), v(168, 116), v(150, 104), v(142, 70)]), pele, 3.0)
	e(img, 196, 72, 4, 4, c(190, 140, 120)) # verruga
	e(img, 162, 92, 8, 6, c(240, 160, 150, 150)) # bochecha
	olho(img, 172, 62, 8, c(120, 200, 90), 1.0) # olho verde maldoso
	# boca aberta rindo, com dente torto
	po(img, PackedVector2Array([v(168, 92), v(192, 92), v(186, 110), v(170, 108)]), c(110, 36, 48), 2.0)
	dentes(img, 172, 93, 3, 6, 8, 1.0)
	p(img, PackedVector2Array([v(178, 107), v(184, 107), v(180, 97)]), c(250, 246, 234))
	curva(img, v(184, 108), v(192, 118), v(186, 126), 6.0, 3.5, c(214, 110, 124)) # lingua
	# mecha de cabelo sobre o rosto
	curva(img, v(152, 44), v(142, 76), v(150, 108), 13, 7, cabelo)
	# chapeu pontudo torto com fivela dourada
	po(img, PackedVector2Array([v(140, 48), v(152, 4), v(166, 2), v(168, 22), v(184, 30),
		v(176, 44), v(196, 52)]), c(56, 32, 84), 3.0)
	po(img, PackedVector2Array([v(148, 44), v(157, 14), v(164, 14), v(165, 28), v(178, 36),
		v(172, 46), v(184, 50)]), c(80, 50, 112), 0.5)
	er(img, 166, 52, 44, 10, -0.08, c(44, 24, 68)) # aba
	r(img, 146, 38, 38, 10, c(150, 52, 60))
	r(img, 160, 37, 15, 12, c(240, 196, 80)) # fivela
	r(img, 164, 40, 7, 6, c(56, 32, 84))
	e(img, 168, 4, 5, 5, c(240, 196, 80)) # sino na ponta torta
	# rastro magico
	for q in [v(30, 130), v(56, 106), v(20, 96), v(84, 84)]:
		e(img, q.x, q.y, 5, 5, c(190, 140, 255, 150))
		l(img, q + v(-9, 0), q + v(9, 0), 3.0, c(210, 170, 255, 130))
		l(img, q + v(0, -9), q + v(0, 9), 3.0, c(210, 170, 255, 130))

# ---------------------------------------------------------------- homem-peixe
static func _homem_peixe(img: Image) -> void:
	var escama := c(52, 140, 140)
	var escama2 := c(84, 180, 168)
	var barriga := c(196, 232, 210)
	var nadadeira := c(64, 170, 190, 220)
	# cauda de peixe atras das pernas
	curva_o(img, v(104, 168), v(56, 196), v(44, 238), 30, 16, escama, 3.0)
	po(img, PackedVector2Array([v(46, 230), v(14, 252), v(40, 254), v(52, 240), v(66, 254),
		v(62, 228)]), nadadeira, 2.5)
	# perna de tras com pe palmado
	lo(img, v(116, 176), v(102, 216), 24, c(40, 116, 120), 3.0)
	po(img, PackedVector2Array([v(88, 234), v(124, 234), v(136, 250), v(118, 246), v(106, 252),
		v(96, 246), v(84, 250)]), nadadeira, 2.5)
	# corpo musculoso escamoso
	ero(img, 132, 132, 46, 58, 0.08, escama, 3.5)
	er(img, 142, 148, 30, 44, 0.08, barriga)
	escamas(img, 104, 100, 4, 6, 18, 16, c(36, 104, 108), 3.0)
	escamas(img, 126, 128, 3, 4, 17, 16, c(150, 200, 186), 2.5)
	# nadadeira dorsal nas costas
	for k in 4:
		po(img, PackedVector2Array([v(94 - k * 3, 92 + k * 22), v(58 - k * 4, 76 + k * 24),
			v(88 - k * 3, 116 + k * 22)]), nadadeira, 2.5)
	# cinto de algas + concha
	r(img, 100, 172, 64, 12, c(52, 120, 76))
	for k in 5:
		curva(img, v(106 + k * 13, 182), v(100 + k * 13, 198), v(108 + k * 13, 212), 6.0, 3.0, c(64, 150, 92))
	eo(img, 134, 178, 11, 9, c(248, 226, 200), 2.0)
	arco(img, 134, 178, 8, 6, PI, TAU, 2.5, c(214, 170, 140))
	# perna da frente
	lo(img, v(148, 180), v(164, 216), 26, escama2, 3.0)
	po(img, PackedVector2Array([v(150, 234), v(192, 234), v(206, 250), v(186, 246), v(174, 252),
		v(162, 246), v(148, 250)]), nadadeira, 2.5)
	# braco esquerdo com nadadeira
	curva_o(img, v(100, 112), v(68, 138), v(60, 172), 22, 15, escama, 3.0)
	po(img, PackedVector2Array([v(78, 124), v(44, 110), v(52, 146), v(72, 152)]), nadadeira, 2.5)
	eo(img, 60, 178, 12, 12, escama2, 2.5)
	for k in 4:
		curva(img, v(54 + k * 5, 188), v(50 + k * 7, 202), v(48 + k * 8, 212), 5.0, 2.0, escama2)
	# tridente dourado (atras da mao direita)
	lo(img, v(216, 250), v(224, 74), 11, c(214, 164, 52), 2.5)
	l(img, v(220, 240), v(226, 84), 3.5, c(248, 210, 110))
	for dx in [-20.0, 0.0, 20.0]:
		curva_o(img, v(224, 76), v(224 + dx, 58), v(224 + dx, 30), 8, 5, c(240, 196, 80), 2.0)
		p(img, PackedVector2Array([v(218 + dx, 34), v(230 + dx, 34), v(224 + dx, 12)]), c(248, 220, 130))
		p(img, PackedVector2Array([v(218 + dx, 52), v(210 + dx, 62), v(220 + dx, 64)]), c(214, 164, 52))
	eo(img, 224, 82, 10, 10, c(84, 200, 220), 2.5) # gema
	# braco direito segurando o tridente
	curva_o(img, v(166, 112), v(198, 126), v(216, 148), 23, 16, escama2, 3.0)
	po(img, PackedVector2Array([v(178, 104), v(196, 84), v(200, 118), v(184, 128)]), nadadeira, 2.5)
	eo(img, 218, 150, 13, 13, escama2, 2.5)
	for k in 3:
		l(img, v(210, 142 + k * 8), v(228, 144 + k * 8), 5.0, escama2)
	# cabeca: crista, guelras, dentes afiados
	ero(img, 146, 66, 36, 34, 0.12, escama2, 3.5)
	er(img, 138, 52, 24, 18, -0.2, c(120, 206, 192))
	for k in 4: # crista de nadadeira
		po(img, PackedVector2Array([v(118 + k * 13, 40 - k * 2), v(110 + k * 14, 8 + abs(k - 2) * 6),
			v(132 + k * 13, 36 - k * 2)]), nadadeira, 2.0)
	# orelha-nadadeira
	po(img, PackedVector2Array([v(118, 62), v(88, 48), v(92, 82), v(114, 84)]), nadadeira, 2.5)
	l(img, v(114, 66), v(94, 58), 3.0, c(40, 130, 150))
	l(img, v(114, 74), v(96, 76), 3.0, c(40, 130, 150))
	# guelras
	for k in 3:
		arco(img, 128 + k * 8, 76, 12, 18, PI * 0.6, PI * 1.45, 3.5, c(36, 104, 108))
	# focinho e boca cheia de dentes
	po(img, PackedVector2Array([v(164, 62), v(198, 72), v(196, 92), v(166, 96)]), escama2, 3.0)
	po(img, PackedVector2Array([v(166, 92), v(194, 92), v(186, 106), v(168, 104)]), barriga, 2.5)
	dentes(img, 168, 90, 4, 7, 12, 1.0)
	dentes(img, 170, 104, 3, 7, 9, -1.0)
	e(img, 190, 74, 3.5, 3, c(28, 80, 84))
	olho(img, 158, 58, 10, c(255, 200, 60), 0.9)
	# colar de perolas e dentes de tubarao
	for k in 6:
		var ang := lerpf(0.15 * PI, 0.85 * PI, float(k) / 5.0)
		e(img, 140 + cos(ang) * 26, 92 + sin(ang) * 16, 4.5, 4.5, c(248, 244, 232))
	p(img, PackedVector2Array([v(136, 108), v(146, 108), v(141, 124)]), c(250, 246, 234))
	# bolhas
	for q in [v(210, 116), v(228, 96), v(52, 84), v(38, 110)]:
		arco(img, q.x, q.y, 7, 7, 0, TAU, 2.5, c(190, 235, 250, 190))
		e(img, q.x - 2, q.y - 2, 2, 2, c(255, 255, 255, 200))

# ---------------------------------------------------------------- polvo
static func _polvo(img: Image) -> void:
	var pele := c(128, 76, 168)
	var pele2 := c(160, 106, 200)
	var sombra := c(94, 52, 130)
	# tentaculos de tras (enrolados, com ventosas)
	var tras := [[v(88, 168), v(40, 196), v(30, 240)], [v(112, 182), v(76, 222), v(88, 250)],
		[v(168, 182), v(204, 222), v(192, 250)], [v(192, 166), v(234, 192), v(240, 236)]]
	for t in tras:
		curva_o(img, t[0], t[1], t[2], 30, 13, sombra, 3.0)
	# manto/cabeca bulbosa
	po(img, PackedVector2Array([v(128, 18), v(176, 36), v(202, 92), v(198, 158), v(168, 192),
		v(96, 192), v(64, 156), v(62, 88), v(86, 38)]), pele, 3.5)
	er(img, 112, 84, 40, 58, -0.15, pele2)
	er(img, 176, 120, 20, 46, 0.1, sombra)
	brilho(img, 104, 52, 26, 16, 65)
	# manchas e verrugas
	for q in [v(92, 66), v(150, 40), v(182, 84), v(84, 118), v(164, 140), v(116, 34)]:
		e(img, q.x, q.y, 9, 7, c(196, 150, 226, 170))
		e(img, q.x - 2, q.y - 2, 3.5, 3, c(226, 196, 248, 190))
	# sifao
	curva_o(img, v(76, 142), v(48, 150), v(38, 168), 16, 10, sombra, 2.5)
	e(img, 38, 168, 6, 6, c(60, 34, 88))
	# olhos grandes virados p/ direita, pupila horizontal
	for q in [v(168, 104), v(120, 98)]:
		var rad := 17.0 if q.x > 140 else 13.0
		eo(img, q.x, q.y, rad, rad * 0.92, c(246, 242, 250), 3.0)
		e(img, q.x + 4, q.y, rad * 0.62, rad * 0.55, c(240, 170, 60))
		er(img, q.x + 5, q.y, rad * 0.52, rad * 0.2, 0.0, CONT)
		e(img, q.x + 8, q.y - 6, 3.5, 3.5, c(255, 255, 255))
		arco(img, q.x, q.y - 4, rad + 3, rad * 0.8, PI * 1.05, PI * 1.9, 6.0, sombra) # palpebra
	l(img, v(146, 76), v(186, 86), 7.0, sombra) # sobrancelha brava
	# boca pequena com bico escondido
	arco(img, 156, 148, 16, 11, 0.1 * PI, 0.8 * PI, 5.0, c(70, 40, 100))
	p(img, PackedVector2Array([v(150, 156), v(162, 156), v(156, 168)]), c(60, 44, 52))
	e(img, 108, 138, 11, 8, c(226, 140, 190, 130)) # bochecha
	# tentaculos da frente com ventosas visiveis
	var frente := [[v(96, 186), v(58, 224), v(74, 250)], [v(132, 194), v(122, 232), v(142, 250)],
		[v(166, 192), v(196, 226), v(222, 244)], [v(196, 172), v(238, 196), v(246, 226)]]
	for t in frente:
		curva_o(img, t[0], t[1], t[2], 34, 15, pele, 3.0)
		curva(img, t[0], t[1], t[2], 18, 8, pele2)
		for k in 4: # ventosas ao longo
			var tt := 0.3 + float(k) * 0.2
			var q: Vector2 = t[0].lerp(t[1], tt).lerp(t[1].lerp(t[2], tt), tt)
			e(img, q.x, q.y + 6, 6.5 - k, 5 - k * 0.7, c(240, 214, 244))
			e(img, q.x, q.y + 6, 3.2 - k * 0.5, 2.4 - k * 0.4, c(190, 140, 210))
	# tentaculo erguido agarrando uma ancora enferrujada
	curva_o(img, v(198, 150), v(236, 128), v(240, 92), 26, 15, pele, 3.0)
	for k in 3:
		e(img, 232 - k * 2, 122 - k * 13, 5.5 - k, 4.5 - k * 0.7, c(240, 214, 244))
	lo(img, v(240, 108), v(240, 48), 9, c(104, 96, 104), 2.5)
	arco(img, 240, 40, 9, 9, 0, TAU, 5.0, c(104, 96, 104))
	l(img, v(224, 62), v(254, 62), 7.0, c(104, 96, 104))
	arco(img, 240, 92, 20, 18, 0.05 * PI, 0.95 * PI, 8.0, c(104, 96, 104))
	p(img, PackedVector2Array([v(218, 84), v(230, 84), v(220, 100)]), c(104, 96, 104))
	p(img, PackedVector2Array([v(250, 84), v(262, 84), v(252, 100)]), c(104, 96, 104))
	# bolhas e tinta
	for q in [v(44, 60), v(64, 36), v(216, 40)]:
		arco(img, q.x, q.y, 8, 8, 0, TAU, 2.5, c(200, 225, 255, 180))
	e(img, 30, 196, 16, 12, c(40, 30, 70, 90))
	e(img, 46, 208, 12, 9, c(40, 30, 70, 70))

# ---------------------------------------------------------------- demonio de fogo
static func _demonio(img: Image) -> void:
	var pele := c(74, 38, 44)
	var pele2 := c(104, 54, 56)
	var lava := c(255, 110, 30)
	# asas de morcego enormes
	po(img, PackedVector2Array([v(104, 104), v(30, 30), v(14, 46), v(42, 92), v(20, 112),
		v(58, 130), v(46, 166), v(88, 150), v(100, 182)]), c(56, 28, 40), 3.5)
	po(img, PackedVector2Array([v(156, 100), v(224, 22), v(244, 38), v(214, 86), v(240, 104),
		v(200, 126), v(214, 162), v(172, 144), v(160, 178)]), c(66, 34, 46), 3.5)
	for ponta in [v(238, 34), v(238, 102), v(212, 160)]:
		l(img, v(158, 102), ponta, 5.0, c(40, 20, 30))
	for ponta in [v(18, 42), v(24, 110), v(48, 164)]:
		l(img, v(102, 104), ponta, 5.0, c(40, 20, 30))
	# cauda com ponta de seta em chamas
	curva_o(img, v(96, 196), v(48, 220), v(30, 186), 18, 9, pele, 3.0)
	po(img, PackedVector2Array([v(30, 190), v(12, 160), v(34, 168), v(36, 144), v(48, 172),
		v(42, 192)]), lava, 2.5)
	po(img, PackedVector2Array([v(31, 182), v(22, 164), v(35, 170), v(37, 156), v(43, 176)]), c(255, 210, 90), 0.5)
	# pernas musculosas com cascos
	lo(img, v(108, 192), v(96, 228), 30, pele, 3.0)
	po(img, PackedVector2Array([v(80, 236), v(112, 236), v(120, 252), v(96, 246), v(84, 252)]), c(36, 26, 30), 2.5)
	lo(img, v(152, 192), v(170, 226), 32, pele2, 3.0)
	po(img, PackedVector2Array([v(154, 234), v(192, 234), v(202, 252), v(176, 246), v(160, 252)]), c(36, 26, 30), 2.5)
	# torso largo com rachaduras de lava
	po(img, PackedVector2Array([v(88, 92), v(172, 92), v(184, 146), v(166, 202), v(98, 202),
		v(80, 144)]), pele, 3.5)
	po(img, PackedVector2Array([v(98, 100), v(130, 98), v(130, 196), v(104, 194), v(90, 142)]), pele2, 0.5)
	er(img, 112, 122, 20, 16, 0.3, c(124, 68, 66)) # peitoral
	er(img, 152, 122, 20, 16, -0.3, c(124, 68, 66))
	for k in 3:
		l(img, v(112, 152 + k * 16), v(152, 152 + k * 16), 4.0, c(52, 28, 34))
	# nucleo de lava no peito + rachaduras
	e(img, 132, 132, 15, 17, c(255, 80, 20, 90))
	po(img, PackedVector2Array([v(132, 114), v(146, 130), v(138, 150), v(124, 148), v(118, 128)]), lava, 2.0)
	e(img, 132, 132, 6, 8, c(255, 220, 120))
	l(img, v(124, 124), v(102, 108), 4.5, lava)
	l(img, v(140, 122), v(162, 104), 4.5, lava)
	l(img, v(128, 148), v(118, 176), 4.0, lava)
	l(img, v(138, 146), v(152, 170), 4.0, c(255, 140, 40))
	l(img, v(102, 108), v(96, 128), 3.5, c(255, 140, 40))
	# cinto de cranio
	r(img, 96, 190, 72, 13, c(52, 36, 30))
	eo(img, 132, 198, 12, 11, c(238, 232, 212), 2.0)
	e(img, 127, 197, 3.5, 4, CONT)
	e(img, 137, 197, 3.5, 4, CONT)
	dentes(img, 126, 206, 3, 5, 6, 1.0, c(238, 232, 212))
	# bracos enormes com garras em brasa
	curva_o(img, v(90, 108), v(56, 146), v(54, 190), 34, 24, pele, 3.0)
	eo(img, 54, 198, 17, 16, pele2, 2.5)
	for k in 4:
		curva(img, v(42 + k * 9, 210), v(38 + k * 10, 226), v(36 + k * 11, 240), 8.0, 3.0, c(226, 218, 200))
	curva_o(img, v(174, 108), v(210, 138), v(216, 182), 36, 25, pele2, 3.0)
	eo(img, 218, 190, 18, 17, pele2, 2.5)
	for k in 4:
		curva(img, v(206 + k * 9, 202), v(204 + k * 10, 220), v(202 + k * 11, 234), 8.0, 3.0, c(255, 170, 80))
	# ombreiras de osso com espinhos
	for cx in [88.0, 176.0]:
		er(img, cx, 96, 26, 18, 0.2 if cx < 128 else -0.2, c(226, 216, 192))
		arco(img, cx, 96, 25, 17, PI * 0.95, PI * 1.95, 3.5, c(170, 156, 128))
		p(img, PackedVector2Array([v(cx - 8, 84), v(cx, 56), v(cx + 9, 84)]), c(238, 232, 212))
		p(img, PackedVector2Array([v(cx - 20, 90), v(cx - 30, 66), v(cx - 6, 82)]), c(226, 216, 192))
	# cabeca: chifres grandes, olhos de fogo, presas
	curva_o(img, v(106, 52), v(74, 40), v(62, 8), 17, 5, c(226, 216, 192), 2.5)
	curva_o(img, v(158, 52), v(190, 40), v(202, 8), 17, 5, c(226, 216, 192), 2.5)
	for q in [v(84, 34), v(180, 34)]:
		l(img, q + v(-6, 6), q + v(8, -4), 4.0, c(170, 156, 128))
	eo(img, 132, 68, 38, 34, pele2, 3.5)
	er(img, 122, 54, 24, 18, -0.25, c(128, 72, 70))
	# orelhas pontudas
	po(img, PackedVector2Array([v(100, 62), v(74, 52), v(94, 82)]), pele, 2.5)
	po(img, PackedVector2Array([v(164, 62), v(190, 52), v(170, 82)]), pele, 2.5)
	# sobrancelha pesada + olhos
	po(img, PackedVector2Array([v(104, 54), v(162, 50), v(164, 64), v(106, 68)]), c(52, 28, 34), 2.0)
	e(img, 120, 70, 8, 6, c(255, 120, 30, 100))
	e(img, 148, 69, 8, 6, c(255, 120, 30, 100))
	e(img, 120, 70, 4.5, 4, lava)
	e(img, 148, 69, 4.5, 4, lava)
	e(img, 121, 70, 1.8, 2.6, c(40, 10, 6))
	e(img, 149, 69, 1.8, 2.6, c(40, 10, 6))
	# nariz achatado + boca rugindo
	eo(img, 140, 82, 10, 7, c(84, 44, 48), 2.0)
	e(img, 135, 83, 3, 3, CONT)
	e(img, 146, 83, 3, 3, CONT)
	po(img, PackedVector2Array([v(112, 92), v(158, 90), v(152, 112), v(118, 114)]), c(70, 24, 30), 2.5)
	dentes(img, 116, 92, 5, 8, 10, 1.0)
	p(img, PackedVector2Array([v(116, 112), v(124, 112), v(119, 94)]), c(250, 246, 234)) # presas p/ cima
	p(img, PackedVector2Array([v(144, 112), v(152, 112), v(149, 94)]), c(250, 246, 234))
	curva(img, v(134, 110), v(142, 120), v(136, 128), 7.0, 4.0, lava) # baba de lava
	# barba de chamas
	for k in 5:
		var x := 112.0 + float(k) * 11.0
		po(img, PackedVector2Array([v(x, 110), v(x + 6, 126 + (k % 2) * 7), v(x + 12, 110)]),
			lava if k % 2 == 0 else c(255, 170, 50), 1.5)
	# brasas ao redor
	for q in [v(36, 120), v(226, 130), v(60, 66), v(206, 70), v(120, 226)]:
		e(img, q.x, q.y, 4, 4, c(255, 150, 50, 200))
		e(img, q.x, q.y, 2, 2, c(255, 230, 160))

# ---------------------------------------------------------------- peixe menor
static func _peixe(img: Image) -> void:
	var escama := c(84, 150, 210)
	var escama2 := c(130, 196, 240)
	var prata := c(220, 236, 248)
	# cauda bifurcada (desenhada alta: achata no retangulo largo do jogo)
	po(img, PackedVector2Array([v(66, 128), v(16, 52), v(10, 84), v(34, 122), v(12, 128),
		v(34, 136), v(10, 176), v(18, 208), v(66, 136)]), c(64, 140, 200), 3.0)
	for k in 5:
		l(img, v(62, 128), v(20, 66 + k * 32), 4.0, c(44, 110, 170))
	# nadadeira dorsal
	po(img, PackedVector2Array([v(92, 84), v(118, 30), v(146, 66), v(172, 44), v(178, 88),
		v(130, 96)]), c(64, 170, 220, 230), 3.0)
	for k in 5:
		l(img, v(104 + k * 16, 88), v(116 + k * 14, 44 + (k % 2) * 14), 4.0, c(44, 130, 190))
	# nadadeira anal
	po(img, PackedVector2Array([v(100, 176), v(128, 226), v(158, 196), v(178, 214), v(176, 172)]),
		c(64, 170, 220, 230), 3.0)
	# corpo alto (compensa o achatamento 110x64)
	ero(img, 140, 130, 78, 62, -0.04, escama, 3.5)
	er(img, 132, 112, 60, 42, -0.04, escama2)
	er(img, 148, 156, 54, 34, 0.0, prata) # barriga prateada
	# listras verticais
	for k in 4:
		var x := 96.0 + float(k) * 30.0
		curva(img, v(x, 82 + abs(k - 1) * 6), v(x - 8, 130), v(x, 178 - abs(k - 1) * 6), 13, 13, c(44, 104, 176, 190))
	escamas(img, 92, 100, 5, 4, 20, 18, c(110, 178, 228), 3.0)
	# linha lateral
	curva(img, v(74, 128), v(140, 118), v(204, 126), 4.0, 4.0, c(240, 220, 130))
	# nadadeira peitoral
	po(img, PackedVector2Array([v(168, 146), v(128, 190), v(150, 202), v(184, 168)]), c(90, 190, 235, 235), 2.5)
	for k in 3:
		l(img, v(170, 150), v(140 + k * 12, 192), 3.5, c(50, 140, 200))
	# guelra
	arco(img, 184, 128, 26, 44, PI * 0.55, PI * 1.5, 6.0, c(44, 110, 170))
	arco(img, 190, 128, 22, 40, PI * 0.6, PI * 1.45, 3.5, c(160, 214, 248))
	# cabeca / olho grande / boca com dentinhos
	olho(img, 202, 108, 15, c(30, 90, 160), 0.35)
	e(img, 182, 140, 11, 8, c(250, 180, 190, 140)) # bochecha
	po(img, PackedVector2Array([v(208, 130), v(242, 138), v(238, 156), v(210, 154)]), c(70, 50, 80), 2.5)
	dentes(img, 214, 136, 3, 7, 9, 1.0)
	dentes(img, 216, 154, 3, 7, 7, -1.0)
	arco(img, 232, 124, 12, 8, PI * 1.05, PI * 1.85, 4.0, c(44, 110, 170)) # narina/linha
	brilho(img, 122, 94, 34, 14, 70)
	# bolhas
	for q in [v(238, 104), v(250, 78), v(226, 66)]:
		arco(img, q.x, q.y, 8, 8, 0, TAU, 2.5, c(200, 235, 255, 190))
		e(img, q.x - 3, q.y - 3, 2.2, 2.2, c(255, 255, 255, 210))

# ---------------------------------------------------------------- golem de lava
static func _golem(img: Image) -> void:
	var pedra := c(72, 62, 70)
	var pedra2 := c(102, 90, 98)
	var pedra3 := c(48, 42, 50)
	var lava := c(255, 110, 30)
	# pernas de pedra
	po(img, PackedVector2Array([v(84, 186), v(116, 186), v(112, 238), v(86, 238)]), pedra3, 3.0)
	po(img, PackedVector2Array([v(140, 186), v(174, 186), v(178, 238), v(146, 238)]), pedra, 3.0)
	po(img, PackedVector2Array([v(76, 236), v(120, 236), v(126, 250), v(76, 250)]), pedra3, 2.5)
	po(img, PackedVector2Array([v(138, 236), v(188, 236), v(196, 250), v(138, 250)]), pedra, 2.5)
	l(img, v(98, 196), v(102, 224), 5.0, lava)
	l(img, v(158, 194), v(152, 222), 5.0, c(255, 140, 40))
	# bracos enormes de pedra (punhos no chao)
	po(img, PackedVector2Array([v(70, 96), v(38, 120), v(30, 196), v(66, 204), v(80, 140)]), pedra, 3.5)
	po(img, PackedVector2Array([v(186, 96), v(220, 122), v(228, 198), v(192, 206), v(178, 140)]), pedra2, 3.5)
	po(img, PackedVector2Array([v(28, 196), v(70, 196), v(76, 238), v(60, 250), v(34, 248), v(24, 224)]), pedra2, 3.5)
	po(img, PackedVector2Array([v(188, 198), v(232, 198), v(238, 228), v(226, 250), v(196, 248), v(184, 226)]), pedra, 3.5)
	for k in 3: # dedos dos punhos
		l(img, v(38 + k * 13, 202), v(40 + k * 13, 238), 5.0, pedra3)
		l(img, v(198 + k * 13, 204), v(200 + k * 13, 238), 5.0, pedra3)
	l(img, v(48, 140), v(56, 176), 5.0, lava)
	l(img, v(206, 142), v(200, 178), 5.0, lava)
	l(img, v(56, 176), v(44, 192), 4.0, c(255, 140, 40))
	# torso de blocos de pedra
	po(img, PackedVector2Array([v(76, 84), v(182, 84), v(192, 140), v(178, 198), v(84, 198),
		v(68, 138)]), pedra, 3.5)
	po(img, PackedVector2Array([v(86, 92), v(128, 90), v(128, 190), v(92, 188), v(78, 136)]), pedra2, 0.5)
	# juntas entre blocos
	l(img, v(74, 122), v(188, 120), 5.0, pedra3)
	l(img, v(80, 160), v(184, 158), 5.0, pedra3)
	l(img, v(128, 88), v(128, 194), 5.0, pedra3)
	l(img, v(100, 90), v(102, 120), 4.0, pedra3)
	l(img, v(158, 120), v(156, 158), 4.0, pedra3)
	# nucleo de lava + rachaduras brilhantes
	e(img, 130, 140, 24, 26, c(255, 80, 20, 80))
	po(img, PackedVector2Array([v(130, 116), v(150, 134), v(142, 162), v(118, 160), v(110, 134)]), lava, 2.5)
	e(img, 130, 140, 10, 12, c(255, 200, 90))
	e(img, 130, 140, 5, 6, c(255, 245, 200))
	l(img, v(118, 128), v(92, 108), 5.0, lava)
	l(img, v(142, 126), v(168, 104), 5.0, lava)
	l(img, v(122, 158), v(104, 184), 4.5, c(255, 140, 40))
	l(img, v(140, 156), v(162, 180), 4.5, c(255, 140, 40))
	l(img, v(92, 108), v(86, 130), 4.0, c(255, 140, 40))
	l(img, v(168, 104), v(176, 128), 4.0, lava)
	# ombros com cristais de obsidiana/lava
	for cx in [74.0, 186.0]:
		er(img, cx, 92, 28, 20, 0.2 if cx < 128 else -0.2, pedra2)
		arco(img, cx, 92, 27, 19, PI * 0.95, PI * 1.95, 3.5, pedra3)
		po(img, PackedVector2Array([v(cx - 12, 80), v(cx - 4, 44), v(cx + 8, 80)]), c(60, 44, 78), 2.5)
		po(img, PackedVector2Array([v(cx + 4, 82), v(cx + 16, 54), v(cx + 22, 84)]), lava, 2.0)
		l(img, v(cx - 4, 50), v(cx - 2, 76), 3.0, c(190, 160, 230))
	# cabeca de pedra afundada, sobrancelha, mandibula
	po(img, PackedVector2Array([v(96, 88), v(96, 40), v(112, 24), v(150, 24), v(164, 42),
		v(162, 88), v(146, 96), v(110, 94)]), pedra2, 3.5)
	po(img, PackedVector2Array([v(104, 82), v(104, 46), v(116, 32), v(128, 32), v(126, 88)]), c(128, 114, 122), 0.5)
	po(img, PackedVector2Array([v(94, 44), v(166, 42), v(168, 58), v(96, 60)]), pedra3, 2.5) # sobrancelha
	e(img, 118, 68, 9, 6, c(255, 120, 30, 100))
	e(img, 146, 67, 9, 6, c(255, 120, 30, 100))
	e(img, 118, 68, 5.5, 4, lava)
	e(img, 146, 67, 5.5, 4, lava)
	e(img, 119, 68, 2, 2.6, c(40, 10, 6))
	e(img, 147, 67, 2, 2.6, c(40, 10, 6))
	# boca rachadura de lava com dentes de pedra
	po(img, PackedVector2Array([v(108, 80), v(154, 78), v(148, 94), v(114, 95)]), c(60, 24, 16), 2.0)
	l(img, v(110, 86), v(152, 84), 5.0, lava)
	dentes(img, 114, 79, 4, 10, 9, 1.0, pedra2)
	dentes(img, 118, 94, 3, 10, 7, -1.0, pedra)
	# rachadura na testa + musgo queimado / brasas
	l(img, v(140, 26), v(134, 40), 4.0, lava)
	l(img, v(134, 40), v(144, 48), 3.5, c(255, 140, 40))
	for q in [v(52, 96), v(212, 100), v(96, 220), v(176, 226), v(130, 210)]:
		e(img, q.x, q.y, 4, 4, c(255, 150, 50, 200))
		e(img, q.x, q.y, 2, 2, c(255, 230, 160))
	brilho(img, 104, 104, 16, 26, 35)
