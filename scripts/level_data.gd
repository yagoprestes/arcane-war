extends RefCounted
## Dados das fases do Arcane War (v4): 76 fases em 6 mundos.
##
## COMO A GERACAO CURADA FUNCIONA (deterministica, igual para todo jogador):
## - 10 TEMPLATES de desenho feitos a mao (TEMPLATES abaixo): cada um define
##   comprimento, segmentos de chao/buracos, plataformas (alturas), pontos de
##   inimigos, ondas roteirizadas por gatilho de posicao, segredo, alavanca,
##   checkpoints e arena do chefao. Nenhum buraco passa de 165px sem ponte
##   (pulo alcanca ~330px com folga) e nenhum degrau de plataforma passa de
##   150px de subida (pulo sobe ~230px): o teste valida fase a fase.
## - Cada fase combina: template (rotacao que nunca repete vizinho) +
##   parametros do mundo (cenario do Hiago, cores do solo, elemento) +
##   variacao em codigo (tinta do fundo, clima, horario) + mistura de
##   inimigos rodada + escala de vida/velocidade crescente e justa +
##   chefe proprio (nome da lista do mundo, sprite existente com tinta,
##   acessorio desenhado em codigo, escala e padrao de ataques composto do
##   repertorio). Semente fixa por fase so embaralha cristais decorativos.
## - A ULTIMA fase de cada mundo e a fase-marco: as 6 missoes originais,
##   com seus chefes principais (Aranha Demoníaca ... Nyxaroth) e o poder
##   que cada uma libera ao vencer (ver powers.gd, campo "desbloqueio" =
##   indice do mundo/marco).
## - Segredo: cristal grande visivel desde o inicio atras de uma grade no
##   comeco da fase; a alavanca fica depois do meio da fase e abre a grade
##   (um portal de retorno aparece junto da alavanca). Registrado no save.
## - Respiro pre-chefao: checkpoint com fogueira + cura antes da arena,
##   sem inimigos nem ondas na zona.
##
## Para trocar o cenario de um mundo, mude "fundo" em MUNDOS (nome do PNG
## em assets/backgrounds/, sem .png). "boss_sprite" idem em assets/sprites/.

const TOTAL_FASES := 76

# Os 6 mundos = os 6 cenarios da imagem do Hiago. "fases" = quantas fases o
# mundo tem (12+12+13+13+13+13 = 76). "elemento" = mecanica do mundo:
# teia (floresta desacelera), telhado (vila, plataformas), runa (academia,
# trampolim arcano), espinhos (ruinas), gelo (montanhas, escorrega+vento),
# lava (fortaleza). "chefes" = nomes dos chefes das fases nao-marco, em
# ordem; o chefe da fase-marco e o "boss" classico. "epitetos" = nome de
# cada fase do mundo.
const MUNDOS := [
	{"nome":"Floresta dos Sussurros", "fundo":"floresta", "fases":12,
		"elemento":"teia", "criaturas":["lobo_musgo", "coruja_eclipse", "bruxa_voadora"], "boss":"Aranha Demoníaca", "boss_sprite":"boss_spider",
		"inimigos":["spider","bat","ghost","spider","knight","bat"],
		"solo_topo":Color(0.32, 0.62, 0.42), "solo_corpo":Color(0.16, 0.24, 0.30),
		"solo_linha":Color(0.10, 0.16, 0.22),
		"epitetos":["Trilha dos Cogumelos","Clareira Sussurrante","Rio das Névoas",
			"Teias do Amanhecer","Bosque dos Vagalumes","Raízes Antigas",
			"Penhasco Verde","Brejo dos Sapos","Copa do Mundo","Tronco Oco",
			"Ninho das Mariposas","Covil da Aranha"],
		"chefes":["Lobo de Musgo","Coruja do Eclipse Menor","Javali de Espinhos",
			"Serpente da Névoa","Golem de Raízes","Rainha das Mariposas",
			"Urso de Pedra Verde","Sapo Rei do Brejo","Raposa de Brasas",
			"Árvore Vingativa","Morcego Ancião"]},
	{"nome":"Vila de Eldoria", "fundo":"vila", "fases":12,
		"elemento":"telhado", "criaturas":["bruxa_mercado", "espantalho", "bruxa_voadora"], "boss":"Cavaleiro das Trevas", "boss_sprite":"boss_knight",
		"inimigos":["knight","bat","spider","knight","ghost","bat"],
		"solo_topo":Color(0.78, 0.62, 0.45), "solo_corpo":Color(0.38, 0.30, 0.34),
		"solo_linha":Color(0.26, 0.20, 0.26),
		"epitetos":["Portão da Vila","Mercado Sombrio","Telhados de Eldoria",
			"Praça das Marionetes","Poço dos Desejos","Forja Possuída",
			"Beco das Sombras","Torre do Sino","Jardim da Bruxa",
			"Muralha Leste","Casarão Assombrado","Pátio do Cavaleiro"],
		"chefes":["Capitão da Guarda Sombria","Bruxa do Mercado","Gárgula do Telhado",
			"Mestre das Marionetes","Duende do Poço","Ferreiro Possuído",
			"Ladrão de Sombras","Carrasco da Praça","Alquimista Louco",
			"Cavaleiro Enferrujado","Cão de Três Cabeças"]},
	{"nome":"Academia Arcana", "fundo":"academia", "fases":13,
		"elemento":"runa", "criaturas":["livro_voador", "armadura_oca", "basilisco"], "boss":"Guardião da Academia", "boss_sprite":"boss_guardian",
		"inimigos":["ghost","knight","bat","ghost","spider","knight"],
		"solo_topo":Color(0.55, 0.62, 0.78), "solo_corpo":Color(0.24, 0.27, 0.42),
		"solo_linha":Color(0.16, 0.18, 0.32),
		"epitetos":["Saguão dos Selos","Biblioteca Infinita","Sala de Ilusões",
			"Laboratório Proibido","Escadaria Viva","Arquivo dos Espelhos",
			"Observatório","Dormitório Assombrado","Sala do Relógio",
			"Jardim de Cristais","Torre do Diretor","Câmara dos Selos",
			"Salão do Guardião"],
		"chefes":["Mestre dos Selos","Bibliotecário Eterno","Professora de Ilusões",
			"Quimera do Laboratório","Golem de Pergaminhos","Espelho Vivo",
			"Coruja Professora","Aluno Proibido","Relógio Guardião",
			"Serpente de Tinta","Diretor Fantasma","Armadura Encantada"]},
	{"nome":"Ruínas Antigas", "fundo":"ruinas", "fases":13,
		"elemento":"espinhos", "criaturas":["esqueleto", "escorpiao_ouro", "basilisco"], "boss":"Feiticeiro das Trevas", "boss_sprite":"boss_sorcerer",
		"inimigos":["ghost","spider","ghost","bat","knight","ghost"],
		"solo_topo":Color(0.62, 0.52, 0.80), "solo_corpo":Color(0.30, 0.24, 0.44),
		"solo_linha":Color(0.20, 0.15, 0.34),
		"epitetos":["Areias do Eclipse","Templo Rachado","Cripta dos Reis",
			"Salão das Esfinges","Poço Sem Fundo","Altar Esquecido",
			"Corredor das Armadilhas","Tumba da Rainha","Obelisco Caído",
			"Câmara do Oráculo","Ponte de Ossos","Santuário Roxo",
			"Trono do Feiticeiro"],
		"chefes":["Sacerdote do Eclipse","Escorpião de Ouro","Múmia Real",
			"Esfinge Menor","Guardião da Cripta","Cultista Supremo",
			"Golem de Obsidiana","Rainha Esquecida","Basilisco",
			"Oráculo Cego","Cavaleiro Sem Cabeça","Colosso Rachado"]},
	{"nome":"Montanhas de Drakmor", "fundo":"montanhas", "fases":13,
		"elemento":"gelo", "criaturas":["yeti", "aguia_gelo", "dragao"], "boss":"Serpente do Gelo", "boss_sprite":"boss_serpent",
		"inimigos":["bat","ghost","bat","spider","knight","bat"],
		"solo_topo":Color(0.92, 0.96, 1.0), "solo_corpo":Color(0.30, 0.38, 0.58),
		"solo_linha":Color(0.20, 0.26, 0.46),
		"epitetos":["Pé da Montanha","Trilha do Vento","Lago Congelado",
			"Caverna de Cristal","Desfiladeiro Branco","Pico das Águias",
			"Neve Eterna","Ponte de Gelo","Vale da Avalanche",
			"Fortim Congelado","Cume do Norte","Olho da Tempestade",
			"Lago da Serpente"],
		"chefes":["Lobo Branco Alfa","Raposa do Vento Norte","Yeti das Geleiras",
			"Golem de Avalanche","Águia de Gelo","Cabra Demoníaca",
			"Troll da Neve","Espírito da Tempestade","Urso Polar Corrompido",
			"Cavaleiro Congelado","Rainha da Nevasca","Dragão Jovem de Gelo"]},
	{"nome":"Fortaleza do Eclipse", "fundo":"fortaleza", "fases":13,
		"elemento":"lava", "criaturas":["cultista", "golem_lava", "cao_tres_cabecas", "bruxa_voadora", "dragao"], "boss":"Nyxaroth, a Entidade Ancestral", "boss_sprite":"boss_nyxaroth",
		"inimigos":["knight","ghost","spider","knight","ghost","bat"],
		"solo_topo":Color(0.72, 0.34, 0.30), "solo_corpo":Color(0.26, 0.18, 0.30),
		"solo_linha":Color(0.17, 0.11, 0.22),
		"epitetos":["Muralha Negra","Fosso de Lava","Salão das Correntes",
			"Torre do Arauto","Prisão das Almas","Forja do Abismo",
			"Jardim de Espinhos Negros","Câmara do Juiz","Ponte das Cinzas",
			"Trono Vazio","Portal do Eclipse","Coração da Fortaleza",
			"Arena de Nyxaroth"],
		"chefes":["General do Eclipse","Arauto do Eclipse","Lorde das Correntes",
			"Inquisidor Sombrio","Cavaleiro do Abismo","Golem de Lava",
			"Rainha dos Espinhos Negros","Juiz Infernal","Dragão de Cinzas",
			"Sombra do Trono","Guardião do Portal","Príncipe Caído"]},
]

# Compatibilidade: as 6 missoes-marco originais (nome/fundo/chefao).
const MISSIONS := [
	{"nome":"Missão 1 - Floresta dos Sussurros", "fundo":"floresta",
		"boss":"Aranha Demoníaca", "boss_sprite":"boss_spider", "boss_hp":260.0},
	{"nome":"Missão 2 - Vila de Eldoria", "fundo":"vila",
		"boss":"Cavaleiro das Trevas", "boss_sprite":"boss_knight", "boss_hp":330.0},
	{"nome":"Missão 3 - Academia Arcana", "fundo":"academia",
		"boss":"Guardião da Academia", "boss_sprite":"boss_guardian", "boss_hp":400.0},
	{"nome":"Missão 4 - Ruínas Antigas", "fundo":"ruinas",
		"boss":"Feiticeiro das Trevas", "boss_sprite":"boss_sorcerer", "boss_hp":470.0},
	{"nome":"Missão 5 - Montanhas de Drakmor", "fundo":"montanhas",
		"boss":"Serpente do Gelo", "boss_sprite":"boss_serpent", "boss_hp":540.0},
	{"nome":"Missão Final - Fortaleza do Eclipse", "fundo":"fortaleza",
		"boss":"Nyxaroth, a Entidade Ancestral", "boss_sprite":"boss_nyxaroth",
		"boss_hp":680.0},
]

# Repertorio de movimentos de chefao. Cada chefe compoe 3-4 destes (ordem
# propria); todos tem telegrafo justo, janela ABERTO e furia que acelera
# sem trocar o padrao.
# Estrutura de encontro da fase (v4.4.0): quebra o loop repetitivo.
# Cada fase gira uma estrutura diferente; o main.gd monta encontros,
# mini-chefe, defesa opcional, trecho de voo etc. a partir dela.
const ESTRUTURAS := ["emboscada", "plataformas", "mini_chefe", "defesa",
	"subida", "ponte", "ondas_opcional", "cacada"]
const ESTRUTURA_TEXTO := {
	"emboscada":"Emboscadas dos dois lados",
	"plataformas":"Atiradores nas plataformas",
	"mini_chefe":"Mini-chefe no meio da fase",
	"defesa":"Círculo de defesa opcional (recompensa)",
	"subida":"Subida com voadores",
	"ponte":"Ponte estreita sob fogo",
	"ondas_opcional":"Sala de ondas opcional (recompensa)",
	"cacada":"Caçada: elites à solta",
}

const REPERTORIO := ["salto", "investida", "cuspe", "reforcos",
	"teleporte", "onda", "chuva", "rajada"]

const ACESSORIOS := ["chifres", "coroa", "asas", "aura",
	"cristais", "armadura", "olhos", "cauda"]

const CLIMAS := ["limpo", "folhas", "nevoa", "chuva", "brasas", "estrelas", "neve"]
const HORARIOS := ["dia", "entardecer", "noite", "amanhecer"]

# Tintas do fundo por variacao (identidade sem binario novo).
const TINTAS := [
	Color(1, 1, 1), Color(1.05, 0.92, 0.85), Color(0.82, 0.88, 1.08),
	Color(0.9, 1.05, 0.92), Color(1.08, 0.88, 1.0), Color(0.85, 0.95, 1.05),
]

# Tintas dos chefes nao-marco (sprite existente + tinta + acessorio).
const TINTAS_CHEFE := [
	Color(1, 1, 1), Color(1.15, 0.85, 0.8), Color(0.8, 0.95, 1.2),
	Color(0.85, 1.15, 0.9), Color(1.1, 0.9, 1.25), Color(1.2, 1.05, 0.7),
	Color(0.75, 0.85, 1.1), Color(1.05, 0.8, 1.05),
]

const SPRITES_CHEFE := ["boss_spider", "boss_knight", "boss_guardian",
	"boss_sorcerer", "boss_serpent", "boss_nyxaroth"]

# ---------------------------------------------------------------------------
# TEMPLATES desenhados a mao. Coordenadas absolutas da fase (chao y=540).
# "chaos": [x, largura] dos segmentos (buraco = vao entre segmentos).
# "plats": [x, y, largura]; y=534 e ponte sobre buraco (nao quebra),
# as demais sao plataformas altas (quebram apos ~1,1s em cima).
# "inimigos": x dos inimigos iniciais (tipo vem da mistura do mundo).
# "ondas": [gatilho_x, quantidade, dx] - ao cruzar o gatilho, surgem
# inimigos a dx px a frente (com aviso); nunca travam o avanco.
# "segredo": [x, y] do cristal grande atras da grade (perto do inicio,
# visivel); "alavanca": x da alavanca que abre a grade (portal de retorno
# aparece ao lado). "checkpoints": xs. Arena do chefao comeca em
# largura-820; respiro (fogueira+cura) em largura-980.
# ---------------------------------------------------------------------------
const TEMPLATES := [
	{"nome":"classica", "largura":4400.0,
		"chaos":[[-100,1250],[1240,980],[2310,1050],[3450,1100]],
		"plats":[[1130,534,130],[2200,534,130],[3340,534,130],
			[520,430,190],[820,350,170],[1500,420,190],[1820,335,170],
			[2560,415,190],[2900,330,180],[3680,420,180],[4050,420,180]],
		"inimigos":[700,1050,1400,1700,1980,2450,2750,3050],
		"ondas":[[1150,2,520],[2350,2,520],[2950,3,480]],
		"segredo":[430,470], "alavanca":2720.0, "checkpoints":[1500,3000]},
	{"nome":"escadaria", "largura":4000.0,
		"chaos":[[-100,900],[890,760],[1740,820],[2650,700],[3440,760]],
		"plats":[[800,534,120],[1650,534,120],[2560,534,120],[3350,534,120],
			[380,445,170],[640,360,160],[1080,445,170],[1330,350,160],
			[1980,440,170],[2260,345,160],[2880,435,170],[3160,340,160]],
		"inimigos":[620,1180,1520,2050,2400,2950],
		"ondas":[[950,2,500],[2000,3,500],[2650,2,460]],
		"segredo":[300,465], "alavanca":2380.0, "checkpoints":[1400,2750]},
	{"nome":"buracos", "largura":4700.0,
		"chaos":[[-100,800],[830,620],[1580,560],[2270,640],[3040,580],[3680,1150]],
		"plats":[[1450,534,150],[2910,534,150],
			[420,440,180],[1020,430,180],[1760,420,180],[2050,335,160],
			[2500,425,180],[3220,420,180],[3520,335,160],[3980,425,180]],
		"inimigos":[560,1080,1830,2520,3260,3580],
		"ondas":[[900,2,560],[2150,3,540],[3350,3,500]],
		"segredo":[380,465], "alavanca":2980.0, "checkpoints":[1700,3150]},
	{"nome":"torres", "largura":4200.0,
		"chaos":[[-100,1500],[1490,1200],[2780,1600]],
		"plats":[[1400,534,120],[2690,534,120],
			[460,450,160],[720,360,150],[960,275,150],[1220,360,150],
			[1720,450,160],[1980,355,150],[2240,270,150],[2500,360,150],
			[3060,445,170],[3380,350,160]],
		"inimigos":[760,1120,1850,2320,2900,3250],
		"ondas":[[1250,2,520],[2450,3,520]],
		"segredo":[1020,215], "alavanca":2620.0, "checkpoints":[1650,2950]},
	{"nome":"vale", "largura":5200.0,
		"chaos":[[-100,1300],[1290,1100],[2480,1150],[3720,1700]],
		"plats":[[1200,534,120],[2390,534,120],[3630,534,120],
			[560,435,200],[860,350,180],[1620,430,200],[1920,340,180],
			[2820,425,200],[3120,335,180],[4020,430,190],[4320,350,180]],
		"inimigos":[720,1080,1560,1900,2280,2720,3100,3480,3920],
		"ondas":[[1350,3,560],[2650,3,560],[3850,3,520]],
		"segredo":[460,465], "alavanca":3320.0, "checkpoints":[1750,3400]},
	{"nome":"zigzag", "largura":4600.0,
		"chaos":[[-100,1000],[990,850],[1930,850],[2870,850],[3810,950]],
		"plats":[[900,534,120],[1840,534,120],[2780,534,120],[3720,534,120],
			[400,350,170],[700,445,170],[1250,345,170],[1550,440,170],
			[2200,340,170],[2500,435,170],[3140,345,170],[3440,440,170]],
		"inimigos":[640,1200,1620,2140,2560,3080,3500],
		"ondas":[[1100,2,520],[2300,3,520],[3150,2,480]],
		"segredo":[460,290], "alavanca":2890.0, "checkpoints":[1600,3100]},
	{"nome":"ponte_longa", "largura":5000.0,
		"chaos":[[-100,1100],[1650,900],[3200,900],[4750,500]],
		"plats":[[1000,534,660],[2550,534,660],[4100,534,660],
			[480,430,190],[820,345,170],[1900,425,190],[2240,335,170],
			[3450,425,190],[3790,340,170],[4400,430,180]],
		"inimigos":[700,1350,2050,2400,2900,3600,3950,4400],
		"ondas":[[1500,2,620],[3050,3,620],[3550,2,420]],
		"segredo":[400,465], "alavanca":3680.0, "checkpoints":[1900,3450]},
	{"nome":"arena_aberta", "largura":3800.0,
		"chaos":[[-100,1400],[1390,1100],[2580,1400]],
		"plats":[[1300,534,120],[2490,534,120],
			[520,440,220],[870,355,190],[1620,435,220],[1950,350,190],
			[2820,440,200],[3120,355,180]],
		"inimigos":[680,1040,1500,1900,2280,2720],
		"ondas":[[900,3,560],[2100,3,560]],
		"segredo":[380,465], "alavanca":2320.0, "checkpoints":[1500,2650]},
	{"nome":"subida", "largura":4400.0,
		"chaos":[[-100,950],[940,800],[1830,800],[2720,800],[3610,950]],
		"plats":[[850,534,120],[1740,534,120],[2630,534,120],[3520,534,120],
			[420,455,170],[680,375,160],[1180,440,170],[1460,350,160],
			[2080,430,170],[2360,340,160],[2980,420,170],[3260,330,160],
			[3860,435,180]],
		"inimigos":[600,1250,1680,2150,2580,3050,3420],
		"ondas":[[1050,2,540],[2250,3,540],[2950,2,460]],
		"segredo":[300,470], "alavanca":2760.0, "checkpoints":[1550,3000]},
	{"nome":"fortaleza_longa", "largura":5600.0,
		"chaos":[[-100,1150],[1140,950],[2180,950],[3220,950],[4260,1500]],
		"plats":[[1050,534,120],[2090,534,120],[3130,534,120],[4170,534,120],
			[500,435,190],[830,345,170],[1480,430,190],[1810,340,170],
			[2520,425,190],[2850,335,170],[3560,425,190],[3890,340,170],
			[4520,430,190],[4840,360,180]],
		"inimigos":[700,1080,1600,1980,2620,3000,3660,4020,4580],
		"ondas":[[1300,3,560],[2700,3,560],[4050,3,540]],
		"segredo":[420,465], "alavanca":3720.0, "checkpoints":[1800,3600]},
]

# Desafio opcional de cada fase (roda em ciclo; registrado no save).
const DESAFIOS := ["sem_morrer", "combo20", "segredo", "rapido", "sem_cura"]
const DESAFIO_TEXTO := {
	"sem_morrer":"Desafio: vença sem morrer",
	"combo20":"Desafio: combo x20",
	"segredo":"Desafio: ache o segredo",
	"rapido":"Desafio: vença rápido (tempo par)",
	"sem_cura":"Desafio: vença sem pegar cura",
}

static var _cache: Array = []

## Indice global da fase-marco (ultima) de cada mundo.
static func marco_do_mundo(mundo: int) -> int:
	var acc := 0
	for m in mundo + 1:
		acc += int(MUNDOS[m]["fases"])
	return acc - 1

## Primeira fase de cada mundo.
static func inicio_do_mundo(mundo: int) -> int:
	var acc := 0
	for m in mundo:
		acc += int(MUNDOS[m]["fases"])
	return acc

## As 76 fases, geradas uma vez (deterministico).
static func fases() -> Array:
	if not _cache.is_empty():
		return _cache
	var lista: Array = []
	var idx := 0
	for mundo in MUNDOS.size():
		var md: Dictionary = MUNDOS[mundo]
		var quantas: int = md["fases"]
		for pos in quantas:
			lista.append(_gerar_fase(idx, mundo, pos, quantas))
			idx += 1
	_cache = lista
	return lista

static func _gerar_fase(idx: int, mundo: int, pos: int, quantas: int) -> Dictionary:
	var md: Dictionary = MUNDOS[mundo]
	var marco: bool = pos == quantas - 1
	# template: rotacao com passo coprimo -> vizinhos nunca repetem e o
	# marco de cada mundo cai num desenho diferente
	var tpl: Dictionary = TEMPLATES[(idx * 3 + mundo) % TEMPLATES.size()]
	if marco and mundo == 5:
		tpl = TEMPLATES[9] # a final e a mais longa
	var largura: float = tpl["largura"]
	var progresso: float = float(idx) / float(TOTAL_FASES - 1)
	# chefe proprio
	var chefe_nome: String
	var chefe_sprite: String
	var chefe_tinta: Color
	var chefe_escala: float
	if marco:
		chefe_nome = md["boss"]
		chefe_sprite = md["boss_sprite"]
		chefe_tinta = Color(1, 1, 1)
		chefe_escala = 1.12
	else:
		chefe_nome = md["chefes"][pos]
		chefe_sprite = SPRITES_CHEFE[(idx + mundo * 2) % SPRITES_CHEFE.size()]
		chefe_tinta = TINTAS_CHEFE[idx % TINTAS_CHEFE.size()]
		chefe_escala = 0.88 + 0.07 * float(idx % 4)
	var acessorio: String = ACESSORIOS[idx % ACESSORIOS.size()]
	# chefe de escudo: sprite de cavaleiro (escudo visivel) ou acessorio
	# de armadura (escudo desenhado em codigo na frente dele). Bloqueia
	# tiro frontal enquanto persegue (BLOQUEIO); HP 10% menor para nao
	# virar esponja, ja que parte dos tiros de frente nao entra.
	var boss_escudo: bool = chefe_sprite == "boss_knight" or acessorio == "armadura"
	# v4.4.0: chefao com presenca (antes: Fase 1 caia em ~10s realistas).
	# A luta dura porque ele ataca mais, se defende e pune erro -- o HP
	# maior vem junto de ritmo/defesa no main.gd, nao e so barra grande.
	var boss_hp: float = 430.0 + float(idx) * 8.0 + (180.0 if marco else 0.0)
	if boss_escudo:
		boss_hp *= 0.92
	# padrao proprio: 3-4 movimentos do repertorio, ordem por formula
	var padrao: Array = []
	var n_mov := 4 if marco or idx % 2 == 0 else 3
	var passo := 3 # coprimo com 8: visita movimentos distintos
	var ini := (idx * 5 + mundo) % REPERTORIO.size()
	for k in n_mov:
		padrao.append(REPERTORIO[(ini + k * passo) % REPERTORIO.size()])
	if marco and "reforcos" not in padrao:
		padrao[padrao.size() - 1] = "reforcos"
	# mistura de inimigos rodada pela posicao na fase; as 2 criaturas
	# novas do mundo entram aos poucos (1a a partir da 2a fase, 2a a
	# partir da 5a) para o jogador encontrar bicho novo ao avancar
	var mix: Array = []
	var base_mix: Array = md["inimigos"]
	for k in base_mix.size():
		mix.append(base_mix[(k + pos) % base_mix.size()])
	var criaturas: Array = md.get("criaturas", [])
	# criaturas do mundo entram aos poucos: bicho novo ao avancar
	var limiares := [1, 4, 7, 9, 10]
	for ci in criaturas.size():
		if pos >= limiares[mini(ci, limiares.size() - 1)]:
			mix.append(criaturas[ci])
			mix.append(criaturas[ci])
	if marco:
		for c in criaturas:
			mix.append(c)
	# ESTREIA de cada criatura (v4.5.1, pedido do Hiago: bicho forte/
	# tardio nao aparece na primeira fase). Quem nao estreou e trocado
	# pelo basico do mundo; fase 1 = so aranha e morcego, ensinando.
	var estreia := {"spider": 0, "bat": 0, "lobo_musgo": 1, "ghost": 3,
		"coruja_eclipse": 4, "bruxa_voadora": 7, "knight": 8,
		"bruxa_mercado": 13, "espantalho": 16, "livro_voador": 25,
		"armadura_oca": 28, "basilisco": 31, "esqueleto": 38,
		"escorpiao_ouro": 41, "yeti": 51, "aguia_gelo": 54,
		"dragao": 57, "cultista": 64, "golem_lava": 67,
		"cao_tres_cabecas": 70, "peixe_menor": 40, "homem_peixe": 40,
		"polvo": 38, "demonio_fogo": 64}
	var basico: String = "spider" if idx < 24 else "bat"
	for k in mix.size():
		if idx < int(estreia.get(str(mix[k]), 0)):
			mix[k] = basico if k % 2 == 0 else "bat"
	if idx == 0:
		mix = ["spider", "bat", "spider"]
	elif idx == 1:
		mix = ["spider", "bat", "lobo_musgo", "spider"]
	# chefe dragao de verdade: baforada entra no padrao dele
	if "Dragão" in chefe_nome and "baforada" not in padrao:
		padrao[0] = "baforada"
	# fases DEBAIXO D'AGUA (posteres do Hiago): 41 lago submerso e
	# 42 vila submersa, com o HOMEM-PEIXE GIGANTE de chefao
	var submersa: bool = idx in [40, 41]
	var boss_especial := ""
	if idx == 40:
		chefe_nome = "Príncipe do Lago Negro"
		boss_especial = "homem_peixe"
		chefe_escala = 0.92
		boss_escudo = false
		padrao = ["investida_agua", "jato_bolhas", "cauda_onda"]
	elif idx == 41:
		chefe_nome = "Rei do Lago Negro"
		boss_especial = "homem_peixe"
		chefe_escala = 1.18
		boss_escudo = false
		boss_hp *= 1.18
		padrao = ["investida_agua", "redemoinho", "jato_bolhas",
			"cauda_onda", "reforcos"]
	# HIPOGRIFO montavel em fases coerentes (floresta/campo de voo/
	# montanhas): recompensa de trecho de voo, nao em toda fase
	var veiculo_fase := ""
	if idx in [2, 8, 50, 57]:
		veiculo_fase = "hipogrifo"
	# chefes dos cenarios novos: polvo gigante e demonio de fogo
	if idx == 38:
		chefe_nome = "Polvo do Lago Profundo"
		boss_especial = "polvo"
		chefe_escala = 1.05
		boss_escudo = false
		padrao = ["jato_bolhas", "cauda_onda", "reforcos", "investida_agua"]
	elif idx == 64:
		chefe_nome = "Demônio da Ponte de Lava"
		boss_especial = "demonio_fogo"
		chefe_escala = 1.10
		boss_escudo = false
		boss_hp *= 1.12
		padrao = ["baforada", "onda", "investida", "chuva"]
	# FASES MAIS LONGAS (pedido do Hiago): marcos, voo/montaria,
	# submersas e finais bem mais longas; uma parte das comuns tambem.
	# O template inteiro e escalado em x (chao, plataformas, inimigos,
	# ondas, segredo, alavanca, checkpoints) e o main.gd poe encontros,
	# itens e checkpoint extras no trecho a mais -- nao e chao vazio.
	var fator_longa := 1.0
	if marco:
		fator_longa = 1.55
	elif submersa or veiculo_fase == "hipogrifo":
		fator_longa = 1.45
	elif idx % 4 == 3:
		fator_longa = 1.35
	elif idx % 3 == 2:
		fator_longa = 1.20
	if fator_longa > 1.0:
		# insere um TRECHO NOVO inteiro antes do respiro (chao, pontes,
		# plataformas altas, inimigos, onda, checkpoint) em vez de
		# esticar a geometria -- pulo/plataforma continuam alcancaveis
		tpl = tpl.duplicate(true)
		var extra: float = roundf(largura * (fator_longa - 1.0) / 100.0) * 100.0
		# ponto de insercao num inicio de segmento de chao (nao corta
		# segmento no meio), perto de largura-1500
		var x_ins: float = largura - 1500.0
		var melhor_dist := 1e9
		for g in tpl["chaos"]:
			var gx: float = float(g[0])
			if gx > largura * 0.40 and gx < largura - 1100.0 \
					and absf(gx - (largura - 1500.0)) < melhor_dist:
				melhor_dist = absf(gx - (largura - 1500.0))
				x_ins = gx
		for g in tpl["chaos"]:
			if float(g[0]) >= x_ins:
				g[0] = float(g[0]) + extra
		for pl in tpl["plats"]:
			if float(pl[0]) > x_ins:
				pl[0] = float(pl[0]) + extra
		for i in tpl["inimigos"].size():
			if float(tpl["inimigos"][i]) >= x_ins:
				tpl["inimigos"][i] = float(tpl["inimigos"][i]) + extra
		for o in tpl["ondas"]:
			if float(o[0]) > x_ins:
				o[0] = float(o[0]) + extra
		if float(tpl["alavanca"]) > x_ins:
			tpl["alavanca"] = float(tpl["alavanca"]) + extra
		for i in tpl["checkpoints"].size():
			if float(tpl["checkpoints"][i]) > x_ins:
				tpl["checkpoints"][i] = float(tpl["checkpoints"][i]) + extra
		# o trecho novo: chao com dois buracos ponteados, plataformas
		# altas em escada, inimigos e onda proprios, checkpoint no meio
		tpl["chaos"].append([x_ins + 120.0, extra - 240.0])
		var prev_fim := 0.0
		for g in tpl["chaos"]:
			var gf: float = float(g[0]) + float(g[1])
			if gf <= x_ins + 1.0 and gf > prev_fim:
				prev_fim = gf
		tpl["plats"].append([prev_fim - 10.0, 534,
			(x_ins + 140.0) - (prev_fim - 10.0)])
		tpl["plats"].append([x_ins + extra - 170.0, 534, 180])
		var n_plats := maxi(3, int(extra / 480.0))
		for k in n_plats:
			var px: float = x_ins + 260.0 + float(k) * 480.0
			if px > x_ins + extra - 320.0:
				break
			tpl["plats"].append([px, 430, 180])
			if k % 2 == 0 and px + 400.0 < x_ins + extra - 160.0:
				tpl["plats"].append([px + 240.0, 340, 160])
		var n_inim := maxi(3, int(extra / 420.0))
		for k in n_inim:
			tpl["inimigos"].append(x_ins + 320.0 + float(k) * (extra - 640.0) / float(maxi(1, n_inim - 1)))
		tpl["ondas"].append([x_ins + extra * 0.45, 3, 520])
		tpl["checkpoints"].append(x_ins + extra * 0.5)
		tpl["chaos"].sort_custom(func(a, b): return float(a[0]) < float(b[0]))
		tpl["plats"].sort_custom(func(a, b): return float(a[0]) < float(b[0]))
		tpl["inimigos"].sort()
		tpl["checkpoints"].sort()
		largura += extra
	var estrutura: String = ESTRUTURAS[(idx + mundo * 3) % ESTRUTURAS.size()]
	# vassoura NAO e garantida: recompensa em ~1/4 das fases, com trecho
	# de voo desenhado (aneis/obstaculos/voadores), nunca colada no chefao
	var tem_vassoura: bool = idx % 4 == 2 or estrutura == "subida" \
		or veiculo_fase == "hipogrifo"
	return {
		"idx": idx, "mundo": mundo, "pos": pos, "marco": marco,
		"nome": md["nome"] + " — " + md["epitetos"][pos],
		"nome_curto": md["epitetos"][pos],
		"mundo_nome": md["nome"], "fundo": md["fundo"],
		"elemento": md["elemento"],
		"template": tpl["nome"], "tpl": tpl, "largura": largura,
		"arena_x": largura - 820.0, "respiro_x": largura - 980.0,
		"boss": chefe_nome, "boss_sprite": chefe_sprite,
		"boss_tinta": chefe_tinta, "boss_escala": chefe_escala,
		"boss_hp": boss_hp, "padrao": padrao,
		"acessorio": acessorio, "boss_escudo": boss_escudo,
		"submersa": submersa, "boss_especial": boss_especial,
		"inimigos": mix,
		"criaturas": criaturas,
		"estrutura": estrutura,
		"tem_vassoura": tem_vassoura,
		"tem_moto": tem_vassoura and idx % 8 == 6 and veiculo_fase == "",
		"veiculo_fase": veiculo_fase, "fator_longa": fator_longa,
		"pressao": (0.55 if idx == 0 else 0.72 if idx == 1 else 0.88 if idx == 2 else 1.0 + float(mundo) * 0.16 + float(pos) * 0.035),
		"escala_hp": 1.05 + progresso * 0.95,
		"escala_vel": 1.08 + progresso * 0.42,
		"escala_dano": 1.0 + progresso * 0.85,
		"tempo_par": largura / 42.0 + 55.0,
		"tinta": TINTAS[(idx + mundo) % TINTAS.size()],
		"clima": _clima_do_mundo(mundo, idx),
		"horario": HORARIOS[(idx + mundo * 3) % HORARIOS.size()],
		"solo_topo": md["solo_topo"], "solo_corpo": md["solo_corpo"],
		"solo_linha": md["solo_linha"],
		"desafio": DESAFIOS[idx % DESAFIOS.size()],
		"semente": 1234 + idx * 777,
	}

## Clima coerente com o mundo (neve so nas montanhas, brasas na fortaleza).
static func _clima_do_mundo(mundo: int, idx: int) -> String:
	var opcoes: Array = [
		["folhas", "limpo", "nevoa", "chuva"],
		["limpo", "chuva", "entardecer_folhas", "nevoa"],
		["estrelas", "limpo", "nevoa"],
		["nevoa", "estrelas", "limpo"],
		["neve", "neve", "limpo", "nevoa"],
		["brasas", "brasas", "nevoa", "limpo"],
	][mundo]
	var c: String = opcoes[idx % opcoes.size()]
	return "folhas" if c == "entardecer_folhas" else c
