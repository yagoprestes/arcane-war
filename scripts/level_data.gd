extends RefCounted
## Missoes do Arcane War. Os 6 cenarios vieram da imagem de referencia do
## Hiago (recortada em assets/backgrounds/). A progressao e linear: so a
## Missão 1 comeca liberada e vencer uma missao desbloqueia a proxima
## (o progresso fica salvo; ver scripts/main.gd). Cada missao muda cenario,
## mistura/ritmo de inimigos, cores do solo, altura das plataformas,
## posicao do segredo e o chefao (nome, sprite proprio e vida).
## Para trocar o cenario de uma missao, mude o campo "fundo" para o nome do
## PNG em assets/backgrounds/ (sem a extensao .png). "boss_sprite" e o nome
## do PNG do chefao em assets/sprites/ (sem .png). "solo_topo", "solo_corpo"
## e "solo_linha" sao as cores do chao/plataformas, combinando com o cenario.
## "segredo" = posicao do cristal grande escondido (fora do caminho).
## "plat_dy" = deslocamento vertical das 8 plataformas altas da fase.
## "tempo_par" = segundos para a estrela de velocidade.

const MISSIONS := [
	{"nome":"Missão 1 - Floresta dos Sussurros", "fundo":"floresta",
		"boss":"Aranha Demoníaca", "boss_sprite":"boss_spider", "boss_hp":260.0,
		"inimigos":["spider","bat","ghost","spider","knight","bat"],
		"escala_hp":1.0, "escala_vel":1.0, "tempo_par":95.0,
		"segredo":Vector2(905, 300), "plat_dy":[0, 0, 0, 0, 0, 0, 0, 0],
		"solo_topo":Color(0.32, 0.62, 0.42), "solo_corpo":Color(0.16, 0.24, 0.30),
		"solo_linha":Color(0.10, 0.16, 0.22)},
	{"nome":"Missão 2 - Vila de Eldoria", "fundo":"vila",
		"boss":"Cavaleiro das Trevas", "boss_sprite":"boss_knight", "boss_hp":330.0,
		"inimigos":["knight","bat","spider","knight","ghost","bat"],
		"escala_hp":1.15, "escala_vel":1.06, "tempo_par":100.0,
		"segredo":Vector2(1905, 285), "plat_dy":[-24, 18, -14, 22, -20, 14, -10, 10],
		"solo_topo":Color(0.78, 0.62, 0.45), "solo_corpo":Color(0.38, 0.30, 0.34),
		"solo_linha":Color(0.26, 0.20, 0.26)},
	{"nome":"Missão 3 - Academia Arcana", "fundo":"academia",
		"boss":"Guardião da Academia", "boss_sprite":"boss_guardian", "boss_hp":400.0,
		"inimigos":["ghost","knight","bat","ghost","spider","knight"],
		"escala_hp":1.3, "escala_vel":1.12, "tempo_par":105.0,
		"segredo":Vector2(2985, 280), "plat_dy":[20, -26, 16, -18, 24, -22, 12, -8],
		"solo_topo":Color(0.55, 0.62, 0.78), "solo_corpo":Color(0.24, 0.27, 0.42),
		"solo_linha":Color(0.16, 0.18, 0.32)},
	{"nome":"Missão 4 - Ruínas Antigas", "fundo":"ruinas",
		"boss":"Feiticeiro das Trevas", "boss_sprite":"boss_sorcerer", "boss_hp":470.0,
		"inimigos":["ghost","spider","ghost","bat","knight","ghost"],
		"escala_hp":1.45, "escala_vel":1.18, "tempo_par":110.0,
		"segredo":Vector2(605, 380), "plat_dy":[-16, 24, -22, 12, -12, 20, -16, 14],
		"solo_topo":Color(0.62, 0.52, 0.80), "solo_corpo":Color(0.30, 0.24, 0.44),
		"solo_linha":Color(0.20, 0.15, 0.34)},
	{"nome":"Missão 5 - Montanhas de Drakmor", "fundo":"montanhas",
		"boss":"Serpente do Gelo", "boss_sprite":"boss_serpent", "boss_hp":540.0,
		"inimigos":["bat","ghost","bat","spider","knight","bat"],
		"escala_hp":1.6, "escala_vel":1.24, "tempo_par":115.0,
		"segredo":Vector2(2650, 320), "plat_dy":[14, -18, 22, -24, 16, -14, 8, -12],
		"solo_topo":Color(0.92, 0.96, 1.0), "solo_corpo":Color(0.30, 0.38, 0.58),
		"solo_linha":Color(0.20, 0.26, 0.46)},
	{"nome":"Missão Final - Fortaleza do Eclipse", "fundo":"fortaleza",
		"boss":"Nyxaroth, a Entidade Ancestral", "boss_sprite":"boss_nyxaroth",
		"boss_hp":680.0,
		"inimigos":["knight","ghost","spider","knight","ghost","bat"],
		"escala_hp":1.8, "escala_vel":1.32, "tempo_par":125.0,
		"segredo":Vector2(4135, 370), "plat_dy":[-22, 16, -12, 20, -18, 12, -8, 8],
		"solo_topo":Color(0.72, 0.34, 0.30), "solo_corpo":Color(0.26, 0.18, 0.30),
		"solo_linha":Color(0.17, 0.11, 0.22)},
]
