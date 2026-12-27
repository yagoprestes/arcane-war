extends Node2D
## ARCANE WAR - A Guerra dos Magos (Godot 4) - v4
## Acao e plataforma 2D em pixel art: ande, pule, mire e atire.
## PC: mouse mira, botao esquerdo atira. Celular (link /mobile/ ou toque
## na tela): joystick esquerdo anda, joystick direito mira e atira.
## 76 fases em 6 mundos (ver scripts/level_data.gd): progressao sequencial
## bloqueada, cada fase com chefe proprio (nome, visual com tinta/acessorio
## em codigo e padrao de ataques proprio), segredo atras de grade com
## alavanca, ondas roteirizadas, respiro pre-chefao e desafio opcional.
## A ultima fase de cada mundo e a fase-marco das missoes originais e
## libera um poder novo + melhoria a escolher. Save compativel com v2/v3
## (migra e tambem grava o formato antigo). Sem trava de matar todos:
## avance livre; so o chefao fecha a arena.

const Powers = preload("res://scripts/powers.gd")
const Levels = preload("res://scripts/level_data.gd")
const SomScript = preload("res://scripts/som.gd")
const VassouraRender = preload("res://scripts/vassoura_render.gd")
const I18n = preload("res://scripts/i18n.gd")
const ModelosFoto = preload("res://scripts/modelos_foto.gd")
const FundosFase = preload("res://scripts/fundos_fase.gd")
const TituloFundo = preload("res://scripts/titulo_fundo.gd")

const VIEW_W := 1152.0
const VIEW_H := 648.0
const WORLD_W := 4400.0 # largura padrao; cada fase define a sua
const GROUND_Y := 540.0
const GRAVITY := 1900.0
const SAVE_PATH := "user://arcane_war_save.cfg"
const VERSAO := "v4.5.0"
# Paleta reservada (estudo de pixel art): vermelho = perigo, dourado =
# recompensa/selecao, ciano = interativo/cristal, verde = cura.
const COR_PERIGO := Color(1.0, 0.16, 0.24)
const COR_OURO := Color(1.0, 0.82, 0.30)
const COR_CIANO := Color(0.35, 0.90, 0.95)
const COR_CURA := Color(0.30, 0.95, 0.55)
const COR_PAINEL := Color(0.05, 0.06, 0.13, 0.82)
const COR_TEXTO := Color(0.96, 0.96, 1.0)
const COR_TEXTO_FRACO := Color(0.78, 0.82, 0.95)
# ---- v4.4.0: balanceamento serio + dificuldade + criaturas ----
const CURA_ITEM := 30.0
const CURA_CHECKPOINT := 8.0
const CURA_RESPIRO := 30.0
const VOO_DURACAO := 9.0
const DIFICULDADES := [
	{"nome":"FÁCIL", "hp_inimigo":0.72, "dano_inimigo":0.65, "vel_inimigo":0.88,
		"hp_chefe":0.75, "ritmo_chefe":1.25, "telegrafo":1.15, "densidade":0.75,
		"cura":1.5, "recompensa":0.8, "vida_jogador":120.0,
		"desc":"Para aprender, com mais cura."},
	{"nome":"MÉDIO", "hp_inimigo":1.0, "dano_inimigo":1.0, "vel_inimigo":1.0,
		"hp_chefe":1.0, "ritmo_chefe":1.0, "telegrafo":1.0, "densidade":1.0,
		"cura":1.0, "recompensa":1.0, "vida_jogador":100.0,
		"desc":"Erro custa caro."},
	{"nome":"DIFÍCIL", "hp_inimigo":1.35, "dano_inimigo":1.35, "vel_inimigo":1.12,
		"hp_chefe":1.35, "ritmo_chefe":0.80, "telegrafo":0.90, "densidade":1.30,
		"cura":0.65, "recompensa":1.6, "vida_jogador":100.0,
		"desc":"Brutal mas justo: pontos x1,6."},
]
# 12 criaturas novas (2 por mundo) + as 4 originais. "fraqueza" = poder
# que bate mais forte (contra-jogo); "resiste" = poder fraco contra ela.
const CRIATURAS := {
	"spider":{"nome":"Aranha","hp":55.0,"dano":16.0,"raio":46.0,"larg":142.0,"alt":96.0,"fraqueza":"luz","mult_fraqueza":1.5},
	"bat":{"nome":"Morcego","hp":38.0,"dano":15.0,"raio":42.0,"larg":124.0,"alt":74.0,"fraqueza":"raio","mult_fraqueza":1.4},
	"ghost":{"nome":"Fantasma","hp":52.0,"dano":18.0,"raio":44.0,"larg":110.0,"alt":134.0,"fraqueza":"luz","mult_fraqueza":1.6},
	"knight":{"nome":"Cavaleiro","hp":130.0,"dano":22.0,"raio":52.0,"larg":132.0,"alt":168.0,"fraqueza":"explosao","mult_fraqueza":1.4},
	"lobo_musgo":{"nome":"Lobo de Musgo","hp":62.0,"dano":18.0,"raio":48.0,"larg":150.0,"alt":92.0,"fraqueza":"fogo","mult_fraqueza":1.6},
	"coruja_eclipse":{"nome":"Coruja do Eclipse","hp":48.0,"dano":17.0,"raio":44.0,"larg":132.0,"alt":96.0,"fraqueza":"luz","mult_fraqueza":1.6},
	"bruxa_mercado":{"nome":"Bruxa do Mercado","hp":66.0,"dano":19.0,"raio":44.0,"larg":116.0,"alt":150.0,"fraqueza":"raio","mult_fraqueza":1.5},
	"espantalho":{"nome":"Espantalho","hp":78.0,"dano":20.0,"raio":46.0,"larg":124.0,"alt":168.0,"fraqueza":"fogo","mult_fraqueza":1.7},
	"livro_voador":{"nome":"Livro Voador","hp":50.0,"dano":17.0,"raio":44.0,"larg":128.0,"alt":92.0,"fraqueza":"fogo","mult_fraqueza":1.6},
	"armadura_oca":{"nome":"Armadura Oca","hp":150.0,"dano":24.0,"raio":54.0,"larg":140.0,"alt":172.0,"fraqueza":"explosao","mult_fraqueza":1.5,"resiste":"varinha"},
	"esqueleto":{"nome":"Esqueleto","hp":64.0,"dano":19.0,"raio":44.0,"larg":112.0,"alt":156.0,"fraqueza":"luz","mult_fraqueza":1.7},
	"escorpiao_ouro":{"nome":"Escorpião de Ouro","hp":84.0,"dano":23.0,"raio":50.0,"larg":156.0,"alt":92.0,"fraqueza":"explosao","mult_fraqueza":1.5},
	"yeti":{"nome":"Yeti","hp":140.0,"dano":24.0,"raio":56.0,"larg":150.0,"alt":176.0,"fraqueza":"fogo","mult_fraqueza":1.6},
	"aguia_gelo":{"nome":"Águia de Gelo","hp":56.0,"dano":19.0,"raio":46.0,"larg":156.0,"alt":92.0,"fraqueza":"raio","mult_fraqueza":1.6},
	"cultista":{"nome":"Cultista","hp":72.0,"dano":20.0,"raio":44.0,"larg":116.0,"alt":156.0,"fraqueza":"luz","mult_fraqueza":1.6},
	"cao_tres_cabecas":{"nome":"Cão de Três Cabeças","hp":190.0,"dano":26.0,"raio":58.0,"larg":190.0,"alt":150.0,"fraqueza":"luz","mult_fraqueza":1.5},
	"basilisco":{"nome":"Basilisco","hp":175.0,"dano":25.0,"raio":56.0,"larg":196.0,"alt":150.0,"fraqueza":"luz","mult_fraqueza":1.6},
	"dragao":{"nome":"Dragão","hp":230.0,"dano":28.0,"raio":62.0,"larg":220.0,"alt":170.0,"fraqueza":"gelo","mult_fraqueza":1.6,"resiste":"fogo"},
	"bruxa_voadora":{"nome":"Bruxa Voadora","hp":62.0,"dano":19.0,"raio":46.0,"larg":170.0,"alt":110.0,"fraqueza":"raio","mult_fraqueza":1.5},
	"homem_peixe":{"nome":"Homem-Peixe","hp":260.0,"dano":28.0,"raio":64.0,"larg":230.0,"alt":210.0,"fraqueza":"raio","mult_fraqueza":1.6},
	"polvo":{"nome":"Polvo Gigante","hp":300.0,"dano":27.0,"raio":66.0,"larg":260.0,"alt":210.0,"fraqueza":"raio","mult_fraqueza":1.6},
	"demonio_fogo":{"nome":"Demônio de Fogo","hp":340.0,"dano":30.0,"raio":62.0,"larg":240.0,"alt":240.0,"fraqueza":"gelo","mult_fraqueza":1.6,"resiste":"fogo"},
	"peixe_menor":{"nome":"Peixe do Lago","hp":42.0,"dano":15.0,"raio":40.0,"larg":110.0,"alt":64.0,"fraqueza":"raio","mult_fraqueza":1.6},
	"golem_lava":{"nome":"Golem de Lava","hp":170.0,"dano":26.0,"raio":58.0,"larg":156.0,"alt":180.0,"fraqueza":"gelo","mult_fraqueza":1.7,"resiste":"fogo"},
}
const CRIATURAS_NOVAS := ["lobo_musgo","coruja_eclipse","bruxa_mercado",
	"espantalho","livro_voador","armadura_oca","esqueleto","escorpiao_ouro",
	"yeti","aguia_gelo","cultista","golem_lava","cao_tres_cabecas",
	"basilisco","dragao","bruxa_voadora","homem_peixe","peixe_menor","polvo","demonio_fogo"]

var tex := {}
var font: Font
var som: Node
var state := "title" # title | select | play | pause | win | over | upgrade | opcoes | colecao
var mission_idx := 0
var time := 0.0
var camera_x := 0.0
var score := 0
var lives := 3
var checkpoint := Vector2(140, GROUND_Y)

# ---- progresso salvo ----
var fases: Array = [] # as 76 fases (level_data.gd)
var unlocked := 0 # maior indice de FASE liberada (0..75)
var stars: Array = [] # estrelas por fase (76)
var best_score: Array = [] # recorde de pontos por fase
var best_time: Array = [] # recorde de tempo por fase (0 = sem recorde)
var segredos: Array = [] # segredo achado por fase (bool)
var estrelas_dificuldade: Array = [] # maior dificuldade vencida por fase (-1 nenhuma)
var desafios_done: Array = [] # desafio opcional cumprido por fase (bool)
var upgrades := {} # id -> quantidade
var total_crystals := 0
var eclipse_liberado := false # Modo Eclipse (NG+) apos vencer a fase 76
var modo_eclipse := false
var modo_testador := false # sessao: todas as fases/poderes, sem falsificar save
var _teste_seq := ""
# opcoes salvas (compativeis: save antigo usa os padroes)
var opcoes := {"ui_escala": 1.0, "contraste": false, "reduzir_shake": false,
	"reduzir_flash": false, "touch_opacidade": 1.0, "touch_tamanho": 1.0,
	"touch_invertido": false, "volume_musica": -6.0, "volume_efeitos": 0.0,
	"qualidade": 0, "dificuldade": 1, "dificuldade_escolhida": false, "idioma": 0}
# 0 qualidade automatica, 1 alta, 2 leve; dificuldade 0 FACIL 1 MEDIO 2 DIFICIL
var som_mundo_atual := -1
# ---- performance (v4.3.0): caches e qualidade automatica ----
var tex_silhueta := {} # nome -> textura silhueta escura (contorno barato)
var tex_criatura := {} # criaturas novas desenhadas em codigo, cacheadas
var tex_criatura_sil := {}
var tex_vassoura: Texture2D # vassoura detalhada cacheada (1 desenho)
var tex_vassoura_sil: Texture2D # idem, silhueta do titulo
var _vassoura_gerando := false
var _vassoura_gema := -1 # cor da gema da textura atual
var tex_vinheta: Texture2D # gradiente de vinheta gerado uma vez
var _largura_cache := {} # "texto|tamanho" -> largura medida
var _ui_escala_cache := 1.0
var _contraste_cache := false
var qualidade_leve := false # true = efeitos leves (chuva continua, mais barata)
var _frame_ema := 16.0 # ms medio por frame (qualidade automatica)
var _qualidade_t := 0.0
# ---- relampago (chuva de tempestade) ----
var relampago_prox := 3.0 # segundos ate o proximo raio
var relampago_t := 0.0 # tempo restante do clarao
var relampago_pts := PackedVector2Array() # traco principal
var relampago_galhos: Array = [] # tracos secundarios
var trovao_t := -1.0 # atraso do trovao apos o clarão
var opcoes_volta := "title"
var select_mundo := 0 # pagina da selecao (um mundo por pagina)

# ---- jogador (pos = centro dos pes) ----
var p_pos := Vector2(140, GROUND_Y)
var p_vel := Vector2.ZERO
var p_hp := 100.0
var p_hp_max := 100.0
var p_facing := 1
var p_ground := true
var p_coyote := 0.0
var p_jump_buffer := 0.0
var p_invuln := 0.0
var p_shoot_cd := 0.0
var p_anim := 0.0
var p_crouch := false
var p_jumps := 0 # pulos usados no ar (pulo duplo)
var flying := 0.0
var vassoura_inclina := 0.0 # inclinacao suave da vassoura no voo
var _vass_silhueta := false # desenho da vassoura em silhueta (titulo)
var special_meter := 0.0 # NOVA conquistada, nao vem de graca
var veiculo := "vassoura" # vassoura | moto (trecho de voo)
var escudo_t := 0.0 # escudo temporario (item)
var petrificado_t := 0.0 # olhar do basilisco
var rastros_lava: Array = [] # golem de lava {pos, t}
var tex_moto: Texture2D
var tex_hipogrifo: Texture2D
var tex_roupa: Texture2D
var tex_chapeu_estilo: Texture2D
var p_kb := Vector2.ZERO
# ---- animacao do personagem-foto (v4.5.0): rosto, braco, pes ----
var run_phase := 0.0
var expr_t := 0.0
var expr_tipo := ""
var tiro_t := 0.0
var tiro_buffer_t := 0.0 # buffer de tiro (fluidez)
var recuo_t := 0.0
var pouso_t := 0.0
var _camadas_modelos := {}
var _tex_fundos_fase := {}

var power_idx := 0
var ammo: Array = []

# ---- missao atual ----
var mission_time := 0.0
var deaths := 0
var crystals_got := 0
var crystals_total := 0
var secret_got := false
var first_clear := false
var win_stars := 0
var unlocked_now := "" # texto do que a vitoria desbloqueou
var upgrade_choices: Array = []

# ---- combo e juice ----
var combo := 0
var combo_t := 0.0
var combo_best := 0
var shake_t := 0.0
var shake_mag := 0.0
var shake_off := Vector2.ZERO
var hitstop_until := 0

# ---- mundo ----
var platforms: Array = []
var grounds: Array = []
var enemies: Array = []
var shots: Array = []
var enemy_shots: Array = []
var particles: Array = []
var popups: Array = []
var pickups: Array = []
var crystals: Array = []
var beams: Array = []
var corpses: Array = []
var plat_state := {}
var world_w := WORLD_W
var arena_x := 3580.0
var respiro_x := 3420.0
var ondas: Array = [] # ondas roteirizadas pendentes {gatilho, quantos, dx}
var zonas: Array = [] # zonas do elemento do mundo {x, w, tipo}
var aneis_voo: Array = [] # aneis do trecho de voo {pos, pego}
var obstaculos_voo: Array = [] # esferas de espinhos no trecho de voo {pos}
var defesa := {} # circulo de defesa/ondas opcional (sem trava)
var mini_chefe_pos := Vector2.ZERO
var placas: Array = [] # placas de tutorial/sala-aula {x, texto}
var checkpoints_fase: Array = []
var checkpoint_idx := -1
var segredo_pos := Vector2.ZERO
var grade_aberta := false
var alavanca_pos := Vector2.ZERO
var alavanca_usada := false
var portal_pos := Vector2.ZERO
var portal_destino := Vector2.ZERO
var portal_ativo := false
var portal_cd := 0.0
var curou_na_fase := false
var desafio_ok := false
var recorde_tempo_novo := false
var boss := {}
var boss_active := false
var boss_defeated := false
var msg := ""
var msg_t := 0.0
var show_help := false
# ---- v3: leitura, feel e interface ----
var hp_ghost := 100.0
var hp_ghost_t := 0.0
var boss_ghost := 0.0
var boss_ghost_t := 0.0
var boss_bar_t := 0.0 # barra do chefao enchendo ao ativar a arena
var combo_pop := 0.0
var score_pulse := 0.0
var crystal_pulse := 0.0
var prev_score := 0
var toast_idx := -1
var toast_t := 0.0
var banner_t := 0.0
var banner_titulo := ""
var banner_sub := ""
var fade_t := 0.0
var prev_state := "title"
var trauma := 0.0
var cam_kick := Vector2.ZERO
var p_squash := 0.0
var p_squash_vel := 0.0
var afterimages: Array = []
var win_rapido := false
var win_coleta := false
var select_foco := 0
var select_confirm := false # carta clicada -> tela INICIAR
var _select_bg_de := -1 # fundo grande da selecao: fase anterior
var _select_bg_para := -1 # fase atual do fundo grande
var _select_bg_t := 1.0 # 0..1 transicao suave entre fundos
var _tex_cartao_cache := {} # miniaturas 196x118 das cartas (cache)

# ---- toque (celular) ----
var touch_mode := false
var touch_move := 0.0
var touch_aim := Vector2.RIGHT
var touch_firing := false
var touch_jump_held := false
var joy_id := -1
var aim_id := -1
var joy_knob := Vector2.ZERO
var aim_knob := Vector2.ZERO
var joy_center := Vector2(150, VIEW_H - 140)
var aim_center := Vector2(VIEW_W - 150, VIEW_H - 140)
var jump_btn := Vector2(VIEW_W - 315, VIEW_H - 105)
var dash_cd := 0.0 # esquiva curta (botao DASH / Shift), recarga 1,1s
var dash_t := 0.0
var touch_btn_t := {} # id -> tempo do estado apertado (visual)

const UPGRADE_POOL := [
	{"id":"vida", "nome":"Coração Arcano", "desc":"+30 de vida máxima", "cat":"defesa", "num":"+30"},
	{"id":"dano", "nome":"Varinha Afiada", "desc":"+18% de dano em tudo", "cat":"ofensiva", "num":"+18%"},
	{"id":"pulo_duplo", "nome":"Botas do Vento", "desc":"Pulo duplo no ar", "cat":"mobilidade", "num":"2x pulo"},
	{"id":"regen", "nome":"Sangue de Fênix", "desc":"Regenera vida aos poucos", "cat":"defesa", "num":"+vida/s"},
	{"id":"nova", "nome":"Nova Suprema", "desc":"NOVA +50% e medidor enche mais rápido", "cat":"ofensiva", "num":"+50%"},
	{"id":"velocidade", "nome":"Manto Leve", "desc":"+12% de velocidade", "cat":"mobilidade", "num":"+12%"},
	{"id":"critico", "nome":"Olho do Caçador", "desc":"15% de chance de dano crítico x2", "cat":"ofensiva", "num":"15% x2"},
]

# ---------------- personagem criado pelo jogador ----------------
# Cores por parte do corpo (indice 0 = visual original). Paletas pensadas
# para leitura: saturadas e nem claras nem escuras demais sobre qualquer
# fundo; a sombra de cada parte e derivada da cor escolhida.
const PERS_CORES := {
	"capa": [["Carmesim", Color(0.50, 0.11, 0.20)],
		["Roxo Real", Color(0.36, 0.16, 0.62)],
		["Azul Noite", Color(0.14, 0.34, 0.66)],
		["Verde Floresta", Color(0.12, 0.48, 0.29)],
		["Preto Eclipse", Color(0.16, 0.14, 0.22)],
		["Vinho", Color(0.36, 0.10, 0.20)],
		["Cinza Pedra", Color(0.29, 0.31, 0.38)],
		["Teal", Color(0.10, 0.33, 0.38)]],
	"chapeu": [["Roxo Arcano", Color(0.20, 0.15, 0.43)],
		["Vinho", Color(0.43, 0.12, 0.23)],
		["Verde Musgo", Color(0.18, 0.37, 0.23)],
		["Marrom Couro", Color(0.42, 0.26, 0.15)],
		["Preto", Color(0.14, 0.13, 0.18)],
		["Areia", Color(0.66, 0.54, 0.32)],
		["Azul do Mar", Color(0.12, 0.31, 0.47)],
		["Dourado Velho", Color(0.66, 0.50, 0.14)]],
	"pele": [["Clara", Color(0.95, 0.77, 0.60)],
		["Muito clara", Color(1.0, 0.85, 0.70)],
		["Morena clara", Color(0.91, 0.69, 0.53)],
		["Morena", Color(0.79, 0.54, 0.37)],
		["Morena escura", Color(0.65, 0.42, 0.26)],
		["Negra", Color(0.49, 0.29, 0.18)],
		["Negra escura", Color(0.35, 0.21, 0.13)],
		["Verde magia", Color(0.62, 0.84, 0.54)]],
	"cabelo": [["Castanho", Color(0.29, 0.17, 0.11)],
		["Preto", Color(0.11, 0.09, 0.07)],
		["Loiro", Color(0.91, 0.77, 0.42)],
		["Ruivo", Color(0.71, 0.31, 0.16)],
		["Branco", Color(0.91, 0.91, 0.94)],
		["Azul", Color(0.23, 0.42, 0.85)],
		["Rosa", Color(0.91, 0.48, 0.69)],
		["Verde", Color(0.23, 0.65, 0.33)],
		["Roxo", Color(0.45, 0.25, 0.75)]],
	"gema": [["Ciano", Color(0.47, 0.90, 1.0)],
		["Roxa", Color(0.61, 0.36, 1.0)],
		["Dourada", Color(1.0, 0.79, 0.23)],
		["Verde", Color(0.29, 0.87, 0.50)],
		["Vermelha", Color(1.0, 0.29, 0.35)],
		["Rosa", Color(1.0, 0.48, 0.76)],
		["Branca", Color(1.0, 1.0, 1.0)],
		["Laranja", Color(1.0, 0.54, 0.23)]],
}
const PERS_ACESSORIOS := ["Nenhum", "Cachecol", "Estrela no chapéu",
	"Cinto dourado", "Pena mágica"]
const PERS_NOMES := ["Kael", "Luna", "Théo", "Morgana", "Finn", "Aurora",
	"Ravi", "Serena", "Dante", "Iris", "Otto", "Vera", "Hugo", "Nina",
	"Elio", "Maya", "Gael", "Cora", "Ivo", "Lia"]
const PERS_ROUPAS := ["Manto Clássico", "Armadura Leve",
	"Túnica de Viajante", "Casaco Arcano", "Manto de Capuz",
	"Robe de Batalha"]
const PERS_CHAPEUS := ["Chapéu Pontudo", "Aba Larga", "Capuz",
	"Coroa Arcana", "Chapéu com Pena", "Elmo Leve", "Gorro de Viajante"]
const PERS_MODELOS := ["Modelo 1 · Mago Azul Clássico",
	"Modelo 2 · Mago Vermelho de Capuz", "Modelo 3 · Mago Roxo Arcano",
	"Modelo 4 · Mago de Armadura e Coroa",
	"Modelo 5 · Maga Azul Clássica", "Modelo 6 · Maga Vermelha de Capuz",
	"Modelo 7 · Maga Roxa Arcana", "Modelo 8 · Maga de Armadura e Coroa"]
# presets dos 4 modelos (referencias do Hiago, desenho em codigo):
# roupa, estilo_chapeu, capa, chapeu, pele, cabelo, gema, acessorio
const PERS_MODELO_PRESET := [
	[0, 0, 2, 6, 0, 2, 0, 3],
	[4, 2, 0, 1, 0, 1, 7, 0],
	[3, 1, 1, 0, 0, 1, 1, 4],
	[1, 3, 7, 7, 0, 0, 3, 3],
	[0, 0, 2, 6, 0, 0, 0, 3],
	[4, 2, 0, 1, 0, 1, 7, 0],
	[3, 1, 1, 0, 0, 8, 1, 4],
	[1, 3, 7, 7, 0, 2, 3, 3],
]
# coordenadas na foto (fracoes): olho, boca, ombro, mao, inicio da bota
const PERS_ANIM := [
	{"olho": Vector2(0.575, 0.215), "boca": Vector2(0.60, 0.255), "ombro": Vector2(0.47, 0.325), "mao": Vector2(0.72, 0.325), "bota": 0.76, "split": 0.50},
	{"olho": Vector2(0.535, 0.125), "boca": Vector2(0.555, 0.165), "ombro": Vector2(0.45, 0.235), "mao": Vector2(0.70, 0.27), "bota": 0.72, "split": 0.50},
	{"olho": Vector2(0.545, 0.19), "boca": Vector2(0.565, 0.235), "ombro": Vector2(0.43, 0.29), "mao": Vector2(0.68, 0.315), "bota": 0.78, "split": 0.49},
	{"olho": Vector2(0.545, 0.18), "boca": Vector2(0.565, 0.225), "ombro": Vector2(0.43, 0.285), "mao": Vector2(0.70, 0.365), "bota": 0.72, "split": 0.49},
	{"olho": Vector2(0.575, 0.215), "boca": Vector2(0.60, 0.255), "ombro": Vector2(0.50, 0.315), "mao": Vector2(0.76, 0.30), "bota": 0.78, "split": 0.52},
	{"olho": Vector2(0.545, 0.125), "boca": Vector2(0.565, 0.17), "ombro": Vector2(0.50, 0.235), "mao": Vector2(0.76, 0.25), "bota": 0.70, "split": 0.52},
	{"olho": Vector2(0.505, 0.20), "boca": Vector2(0.535, 0.245), "ombro": Vector2(0.45, 0.295), "mao": Vector2(0.72, 0.30), "bota": 0.76, "split": 0.49},
	{"olho": Vector2(0.515, 0.165), "boca": Vector2(0.545, 0.215), "ombro": Vector2(0.43, 0.27), "mao": Vector2(0.75, 0.30), "bota": 0.70, "split": 0.49},
]
const PERS_LINHAS := ["nome", "modelo", "gema"]
const PERS_ROTULOS := {"nome": "Nome", "modelo": "Modelo", "roupa": "Roupa",
	"estilo_chapeu": "Estilo de chapéu", "capa": "Manto",
	"chapeu": "Chapéu", "pele": "Pele",
	"cabelo": "Cabelo", "gema": "Gema",
	"acessorio": "Acessório"}

# padrao = Modelo 1 novo (o personagem antigo nao existe mais)
var personagem := {"nome": "", "modelo": 0, "capa": 2, "chapeu": 6,
	"pele": 0, "cabelo": 2, "gema": 0, "acessorio": 3, "roupa": 0,
	"estilo_chapeu": 0, "criado": false}
var _pers_backup := {}
var criar_foco := 0
var title_foco := 0
var nome_edit: LineEdit

func _ready() -> void:
	randomize()
	_detectar_testador_url()
	var lbl := Label.new()
	add_child(lbl)
	font = lbl.get_theme_default_font()
	lbl.queue_free()
	som = SomScript.new()
	add_child(som)
	# personagem antigo NAO existe mais: mago e desenhado em codigo
	var names := ["spider","boss_spider","boss_knight","boss_guardian","boss_sorcerer",
		"boss_serpent","boss_nyxaroth","ghost","bat1","bat2","knight","ground","platform"]
	# a vassoura nao e mais sprite: e desenhada em codigo (_draw_vassoura)
	for n in names:
		tex[n] = load("res://assets/sprites/" + n + ".png")
	tex["bg_far"] = load("res://assets/backgrounds/bg_far.png")
	tex["bg_near"] = load("res://assets/backgrounds/bg_near.png")
	for bg in ["academia", "vila", "floresta", "ruinas", "montanhas", "fortaleza"]:
		tex["bg_" + bg] = load("res://assets/backgrounds/" + bg + ".png")
	_gerar_caches_visuais()
	fases = Levels.fases()
	for i in Levels.TOTAL_FASES:
		stars.append(0)
		best_score.append(0)
		best_time.append(0.0)
		segredos.append(false)
		desafios_done.append(false)
		estrelas_dificuldade.append(-1)
	# campo de nome da criacao de personagem (so aparece nessa tela)
	nome_edit = LineEdit.new()
	nome_edit.position = Vector2(648, 88)
	nome_edit.size = Vector2(296, 42)
	nome_edit.max_length = 16
	nome_edit.placeholder_text = _tr("Digite o nome...")
	nome_edit.add_theme_font_size_override("font_size", 25)
	nome_edit.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	nome_edit.add_theme_color_override("font_placeholder_color",
		Color(0.65, 0.68, 0.85))
	var estilo_campo := StyleBoxFlat.new()
	estilo_campo.bg_color = Color(0.07, 0.07, 0.18, 0.97)
	estilo_campo.border_color = COR_OURO
	estilo_campo.set_border_width_all(2)
	estilo_campo.set_corner_radius_all(6)
	estilo_campo.content_margin_left = 12
	nome_edit.add_theme_stylebox_override("normal", estilo_campo)
	nome_edit.add_theme_stylebox_override("focus", estilo_campo)
	nome_edit.visible = false
	nome_edit.text_changed.connect(_on_nome_digitado)
	add_child(nome_edit)
	_gerar_texturas_criaturas()
	_gerar_textura_moto()
	_gerar_textura_hipogrifo()
	_load_save()
	nome_edit.placeholder_text = _tr("Digite o nome...")
	# primeira vez: apresenta a escolha de dificuldade antes de entrar
	if not bool(opcoes.get("dificuldade_escolhida", false)):
		state = "dificuldade"
	_atualizar_cache_opcoes()
	_aplicar_personagem()
	_aplicar_volumes()
	_detect_touch_mode()
	_aplicar_layout_touch()
	_apply_upgrades()
	for p in Powers.LIST:
		ammo.append(p["municao"])
	_build_level()
	_regenerar_vassoura_tex()

func _atualizar_cache_opcoes() -> void:
	_ui_escala_cache = clampf(float(opcoes.get("ui_escala", 1.0)), 0.85, 1.3)
	_contraste_cache = bool(opcoes.get("contraste", false))
	_largura_cache.clear()
	_atualizar_qualidade()

func _atualizar_qualidade() -> void:
	# opcao manual manda; automatica usa o EMA de frame (ver _process)
	var q := int(opcoes.get("qualidade", 0))
	if q == 1:
		qualidade_leve = false
	elif q == 2:
		qualidade_leve = true

# ---------------- criaturas novas: arte em codigo, cacheada ----------------
# Texturas geradas UMA vez no _ready (128x128, pixel art por retangulos/
# elipses/triangulos). Desenhar na fase custa 1 desenho por criatura,
# igual aos sprites originais: performance da v4.3.0 preservada.

func _px(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)

func _elipse(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for yy in range(int(cy - ry), int(cy + ry) + 1):
		for xx in range(int(cx - rx), int(cx + rx) + 1):
			var dx := (float(xx) - cx) / rx
			var dy := (float(yy) - cy) / ry
			if dx * dx + dy * dy <= 1.0 and xx >= 0 and xx < img.get_width() and yy >= 0 and yy < img.get_height():
				img.set_pixel(xx, yy, c)

func _tri(img: Image, a: Vector2, b: Vector2, cc: Vector2, c: Color) -> void:
	var minx := int(minf(a.x, minf(b.x, cc.x)))
	var maxx := int(maxf(a.x, maxf(b.x, cc.x)))
	var miny := int(minf(a.y, minf(b.y, cc.y)))
	var maxy := int(maxf(a.y, maxf(b.y, cc.y)))
	var den := (b.y - cc.y) * (a.x - cc.x) + (cc.x - b.x) * (a.y - cc.y)
	if absf(den) < 0.001:
		return
	for yy in range(miny, maxy + 1):
		for xx in range(minx, maxx + 1):
			var w1 := ((b.y - cc.y) * (xx - cc.x) + (cc.x - b.x) * (yy - cc.y)) / den
			var w2 := ((cc.y - a.y) * (xx - cc.x) + (a.x - cc.x) * (yy - cc.y)) / den
			var w3 := 1.0 - w1 - w2
			if w1 >= 0.0 and w2 >= 0.0 and w3 >= 0.0 and xx >= 0 and xx < img.get_width() and yy >= 0 and yy < img.get_height():
				img.set_pixel(xx, yy, c)

func _linha_px(img: Image, a: Vector2, b: Vector2, w: int, c: Color) -> void:
	var passos := int(a.distance_to(b)) + 1
	for k in passos + 1:
		var p: Vector2 = a.lerp(b, float(k) / float(maxi(passos, 1)))
		img.fill_rect(Rect2i(int(p.x) - w / 2, int(p.y) - w / 2, w, w), c)

func _gerar_texturas_criaturas() -> void:
	var cont := Color(0.05, 0.04, 0.10)
	for tipo in CRIATURAS_NOVAS:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		match tipo:
			"lobo_musgo":
				_tri(img, Vector2(18, 66), Vector2(2, 40), Vector2(34, 52), Color(0.16, 0.30, 0.18))
				_elipse(img, 58, 74, 42, 24, cont)
				_elipse(img, 58, 72, 40, 22, Color(0.30, 0.42, 0.30))
				_elipse(img, 46, 58, 24, 10, Color(0.38, 0.62, 0.30)) # musgo no lombo
				_elipse(img, 72, 56, 16, 8, Color(0.45, 0.72, 0.34))
				for lx in [34, 52, 74, 90]:
					_px(img, lx, 88, 9, 34, cont)
					_px(img, lx + 1, 88, 7, 32, Color(0.24, 0.34, 0.24))
					_px(img, lx, 118, 13, 6, cont)
				_elipse(img, 102, 58, 22, 18, cont)
				_elipse(img, 102, 57, 20, 16, Color(0.36, 0.48, 0.34))
				_tri(img, Vector2(88, 46), Vector2(92, 26), Vector2(102, 42), Color(0.24, 0.36, 0.24))
				_tri(img, Vector2(104, 42), Vector2(112, 24), Vector2(116, 44), Color(0.24, 0.36, 0.24))
				_px(img, 112, 62, 16, 10, Color(0.42, 0.52, 0.38)) # focinho
				_px(img, 124, 62, 5, 7, cont)
				_px(img, 114, 72, 4, 8, Color.WHITE) # presa
				_elipse(img, 104, 54, 4, 4, Color(1, 0.25, 0.2))
			"coruja_eclipse":
				_tri(img, Vector2(38, 62), Vector2(4, 34), Vector2(30, 92), cont)
				_tri(img, Vector2(36, 62), Vector2(10, 42), Vector2(30, 86), Color(0.30, 0.22, 0.48))
				_tri(img, Vector2(90, 62), Vector2(124, 34), Vector2(98, 92), cont)
				_tri(img, Vector2(92, 62), Vector2(118, 42), Vector2(98, 86), Color(0.30, 0.22, 0.48))
				_elipse(img, 64, 72, 34, 42, cont)
				_elipse(img, 64, 71, 32, 40, Color(0.38, 0.28, 0.58))
				_elipse(img, 64, 88, 20, 24, Color(0.72, 0.62, 0.86))
				_tri(img, Vector2(40, 40), Vector2(34, 14), Vector2(56, 32), Color(0.30, 0.22, 0.48))
				_tri(img, Vector2(88, 40), Vector2(94, 14), Vector2(72, 32), Color(0.30, 0.22, 0.48))
				_elipse(img, 50, 52, 13, 13, Color(0.92, 0.88, 1.0))
				_elipse(img, 78, 52, 13, 13, Color(0.92, 0.88, 1.0))
				_elipse(img, 50, 52, 6, 7, Color(0.10, 0.05, 0.16))
				_elipse(img, 78, 52, 6, 7, Color(0.10, 0.05, 0.16))
				_tri(img, Vector2(58, 62), Vector2(70, 62), Vector2(64, 74), Color(1, 0.72, 0.25))
				for fx in [48, 72]:
					_px(img, fx, 112, 5, 10, Color(1, 0.72, 0.25))
					_px(img, fx - 4, 120, 14, 4, Color(1, 0.72, 0.25))
			"bruxa_mercado":
				_tri(img, Vector2(64, 52), Vector2(30, 124), Vector2(98, 124), cont)
				_tri(img, Vector2(64, 54), Vector2(36, 122), Vector2(92, 122), Color(0.36, 0.16, 0.48))
				_tri(img, Vector2(64, 74), Vector2(46, 122), Vector2(82, 122), Color(0.46, 0.22, 0.58))
				_px(img, 42, 96, 44, 7, Color(1, 0.78, 0.30)) # cinto
				_elipse(img, 64, 46, 17, 18, Color(0.62, 0.78, 0.52)) # pele verde
				_px(img, 42, 38, 8, 34, Color(0.16, 0.12, 0.24)) # cabelo
				_px(img, 78, 38, 8, 34, Color(0.16, 0.12, 0.24))
				_tri(img, Vector2(64, 2), Vector2(40, 36), Vector2(88, 36), cont)
				_tri(img, Vector2(64, 6), Vector2(46, 34), Vector2(82, 34), Color(0.24, 0.14, 0.40))
				_elipse(img, 64, 37, 34, 7, Color(0.18, 0.10, 0.32)) # aba
				_px(img, 52, 30, 24, 6, Color(1, 0.78, 0.30))
				_elipse(img, 57, 46, 3, 4, Color(1, 0.3, 0.25))
				_elipse(img, 71, 46, 3, 4, Color(1, 0.3, 0.25))
				_linha_px(img, Vector2(82, 70), Vector2(104, 56), 8, Color(0.62, 0.78, 0.52))
				_elipse(img, 110, 52, 11, 13, cont)
				_elipse(img, 110, 54, 9, 11, Color(0.35, 0.95, 0.45)) # pocao
				_px(img, 106, 38, 8, 8, Color(0.55, 0.38, 0.20))
			"espantalho":
				_px(img, 60, 44, 8, 80, Color(0.36, 0.24, 0.14)) # poste
				_linha_px(img, Vector2(14, 62), Vector2(114, 50), 8, Color(0.36, 0.24, 0.14))
				_tri(img, Vector2(64, 52), Vector2(38, 104), Vector2(90, 104), cont)
				_tri(img, Vector2(64, 55), Vector2(43, 102), Vector2(85, 102), Color(0.62, 0.34, 0.20))
				_px(img, 48, 74, 32, 6, Color(0.85, 0.68, 0.30))
				for hx in [14, 104]:
					for k in 5:
						_linha_px(img, Vector2(hx + 5, 56), Vector2(hx - 4 + k * 5, 40 + (k % 2) * 8), 4, Color(0.92, 0.78, 0.38))
				_elipse(img, 64, 38, 20, 20, cont)
				_elipse(img, 64, 37, 18, 18, Color(0.82, 0.68, 0.46)) # saco
				_px(img, 52, 32, 7, 9, cont)
				_px(img, 70, 32, 7, 9, cont)
				_linha_px(img, Vector2(52, 50), Vector2(76, 50), 4, cont)
				for k in 4:
					_linha_px(img, Vector2(56 + k * 6, 45), Vector2(56 + k * 6, 55), 3, cont)
				_tri(img, Vector2(64, 4), Vector2(42, 26), Vector2(86, 26), Color(0.55, 0.40, 0.20))
				_elipse(img, 64, 27, 34, 6, Color(0.68, 0.50, 0.24))
				for k in 6:
					_linha_px(img, Vector2(44 + k * 8, 102), Vector2(40 + k * 9, 120), 4, Color(0.92, 0.78, 0.38))
			"livro_voador":
				_tri(img, Vector2(64, 66), Vector2(4, 30), Vector2(16, 92), cont)
				_tri(img, Vector2(64, 66), Vector2(124, 30), Vector2(112, 92), cont)
				_tri(img, Vector2(64, 64), Vector2(12, 38), Vector2(20, 88), Color(0.94, 0.88, 0.72))
				_tri(img, Vector2(64, 64), Vector2(116, 38), Vector2(108, 88), Color(0.94, 0.88, 0.72))
				for k in 4:
					_linha_px(img, Vector2(24, 52 + k * 9), Vector2(56, 62 + k * 7), 3, Color(0.45, 0.36, 0.28))
					_linha_px(img, Vector2(104, 52 + k * 9), Vector2(72, 62 + k * 7), 3, Color(0.45, 0.36, 0.28))
				_px(img, 48, 52, 32, 52, cont)
				_px(img, 51, 55, 26, 46, Color(0.48, 0.16, 0.28)) # capa
				_px(img, 51, 55, 26, 8, Color(1, 0.78, 0.30))
				_elipse(img, 64, 78, 10, 10, Color(0.95, 0.92, 1.0))
				_elipse(img, 64, 78, 5, 6, Color(0.75, 0.15, 0.35))
				for k in 4:
					_tri(img, Vector2(52 + k * 7, 104), Vector2(58 + k * 7, 104), Vector2(55 + k * 7, 116), Color.WHITE)
			"armadura_oca":
				for lx in [44, 72]:
					_px(img, lx, 88, 14, 34, cont)
					_px(img, lx + 2, 88, 10, 32, Color(0.52, 0.56, 0.68))
					_px(img, lx - 2, 118, 18, 6, cont)
				_px(img, 38, 48, 52, 48, cont)
				_px(img, 41, 51, 46, 42, Color(0.62, 0.66, 0.80))
				_px(img, 41, 66, 46, 6, Color(0.40, 0.44, 0.58))
				_px(img, 58, 51, 12, 42, Color(0.78, 0.82, 0.94))
				_elipse(img, 64, 72, 7, 9, Color(0.35, 0.90, 1.0)) # nucleo
				_elipse(img, 34, 54, 16, 14, cont)
				_elipse(img, 94, 54, 16, 14, cont)
				_elipse(img, 34, 53, 14, 12, Color(0.70, 0.74, 0.88))
				_elipse(img, 94, 53, 14, 12, Color(0.70, 0.74, 0.88))
				_px(img, 44, 12, 40, 40, cont)
				_px(img, 47, 15, 34, 34, Color(0.66, 0.70, 0.84)) # elmo
				_px(img, 47, 30, 34, 7, cont) # viseira
				_px(img, 52, 32, 8, 4, Color(0.35, 0.90, 1.0))
				_px(img, 68, 32, 8, 4, Color(0.35, 0.90, 1.0))
				_tri(img, Vector2(64, 14), Vector2(40, 0), Vector2(58, 2), Color(0.85, 0.25, 0.35))
				_linha_px(img, Vector2(102, 66), Vector2(122, 34), 7, Color(0.88, 0.92, 1.0)) # espada
				_linha_px(img, Vector2(96, 60), Vector2(108, 72), 6, Color(1, 0.78, 0.30))
			"esqueleto":
				_elipse(img, 64, 30, 22, 24, cont)
				_elipse(img, 64, 29, 20, 22, Color(0.92, 0.90, 0.82))
				_px(img, 52, 44, 24, 12, Color(0.92, 0.90, 0.82)) # mandibula
				_elipse(img, 55, 30, 7, 8, cont)
				_elipse(img, 73, 30, 7, 8, cont)
				_elipse(img, 55, 30, 3, 4, Color(0.45, 0.90, 1.0))
				_elipse(img, 73, 30, 3, 4, Color(0.45, 0.90, 1.0))
				_tri(img, Vector2(64, 36), Vector2(59, 46), Vector2(69, 46), cont)
				for k in 4:
					_px(img, 54 + k * 6, 50, 3, 7, cont)
				_px(img, 61, 56, 6, 34, Color(0.92, 0.90, 0.82)) # coluna
				for k in 4:
					_linha_px(img, Vector2(40, 62 + k * 8), Vector2(88, 62 + k * 8), 5, Color(0.92, 0.90, 0.82))
				_linha_px(img, Vector2(44, 60), Vector2(22, 88), 7, Color(0.92, 0.90, 0.82))
				_linha_px(img, Vector2(84, 60), Vector2(108, 44), 7, Color(0.92, 0.90, 0.82))
				_elipse(img, 112, 40, 8, 8, Color(0.92, 0.90, 0.82)) # osso na mao
				_linha_px(img, Vector2(58, 90), Vector2(44, 120), 8, Color(0.92, 0.90, 0.82))
				_linha_px(img, Vector2(70, 90), Vector2(86, 120), 8, Color(0.92, 0.90, 0.82))
			"escorpiao_ouro":
				for k in 5:
					var ang := -0.4 - float(k) * 0.42
					var cx := 30.0 + cos(ang) * 34.0
					var cy := 74.0 + sin(ang) * 44.0
					_elipse(img, cx, cy, 13, 11, cont)
					_elipse(img, cx, cy - 1, 11, 9, Color(0.85, 0.62, 0.18))
				_tri(img, Vector2(8, 18), Vector2(26, 30), Vector2(4, 38), Color(0.35, 0.90, 0.45)) # ferrao
				_elipse(img, 66, 88, 42, 22, cont)
				_elipse(img, 66, 86, 40, 20, Color(0.92, 0.68, 0.20))
				for k in 4:
					_linha_px(img, Vector2(44 + k * 14, 70), Vector2(44 + k * 14, 102), 4, Color(0.62, 0.42, 0.10))
				for lx in [40, 58, 76, 92]:
					_linha_px(img, Vector2(lx, 100), Vector2(lx - 10, 122), 6, Color(0.62, 0.42, 0.10))
				_elipse(img, 112, 70, 16, 13, cont)
				_elipse(img, 112, 69, 14, 11, Color(0.98, 0.76, 0.26)) # garra
				_tri(img, Vector2(118, 60), Vector2(128, 48), Vector2(124, 68), Color(0.98, 0.76, 0.26))
				_elipse(img, 96, 76, 4, 4, Color(1, 0.25, 0.2))
			"yeti":
				_elipse(img, 64, 76, 42, 48, cont)
				_elipse(img, 64, 74, 40, 46, Color(0.90, 0.94, 1.0))
				_elipse(img, 64, 92, 24, 28, Color(0.78, 0.86, 0.98))
				_tri(img, Vector2(38, 34), Vector2(22, 10), Vector2(50, 24), Color(0.72, 0.80, 0.94))
				_tri(img, Vector2(90, 34), Vector2(106, 10), Vector2(78, 24), Color(0.72, 0.80, 0.94))
				_elipse(img, 64, 42, 24, 22, Color(0.55, 0.66, 0.86)) # rosto
				_elipse(img, 54, 40, 5, 6, Color(0.10, 0.14, 0.28))
				_elipse(img, 74, 40, 5, 6, Color(0.10, 0.14, 0.28))
				_px(img, 52, 54, 24, 6, Color(0.30, 0.40, 0.62))
				_px(img, 56, 60, 5, 8, Color.WHITE)
				_px(img, 68, 60, 5, 8, Color.WHITE)
				_linha_px(img, Vector2(30, 66), Vector2(8, 100), 16, Color(0.86, 0.91, 1.0))
				_linha_px(img, Vector2(98, 66), Vector2(120, 100), 16, Color(0.86, 0.91, 1.0))
				for gx in [8, 120]:
					for k in 3:
						_tri(img, Vector2(gx - 6 + k * 6, 104), Vector2(gx + k * 6, 104), Vector2(gx - 3 + k * 6, 118), Color(0.65, 0.85, 1.0))
				for lx in [42, 74]:
					_px(img, lx, 112, 16, 12, Color(0.78, 0.86, 0.98))
			"aguia_gelo":
				_tri(img, Vector2(58, 64), Vector2(2, 22), Vector2(24, 78), cont)
				_tri(img, Vector2(58, 62), Vector2(12, 34), Vector2(28, 74), Color(0.55, 0.78, 0.98))
				_tri(img, Vector2(74, 64), Vector2(126, 22), Vector2(104, 78), cont)
				_tri(img, Vector2(74, 62), Vector2(116, 34), Vector2(100, 74), Color(0.55, 0.78, 0.98))
				for k in 4:
					_tri(img, Vector2(50 + k * 8, 92), Vector2(58 + k * 8, 92), Vector2(54 + k * 8, 118), Color(0.70, 0.88, 1.0))
				_elipse(img, 66, 72, 24, 30, cont)
				_elipse(img, 66, 71, 22, 28, Color(0.82, 0.92, 1.0))
				_elipse(img, 82, 46, 17, 16, cont)
				_elipse(img, 82, 45, 15, 14, Color(0.94, 0.97, 1.0))
				_tri(img, Vector2(94, 42), Vector2(116, 50), Vector2(94, 58), Color(1, 0.72, 0.25))
				_elipse(img, 84, 44, 4, 5, Color(0.10, 0.16, 0.32))
				_tri(img, Vector2(70, 32), Vector2(76, 12), Vector2(84, 30), Color(0.55, 0.85, 1.0)) # crista de gelo
				_tri(img, Vector2(80, 30), Vector2(92, 14), Vector2(94, 34), Color(0.55, 0.85, 1.0))
			"cultista":
				_tri(img, Vector2(64, 48), Vector2(32, 124), Vector2(96, 124), cont)
				_tri(img, Vector2(64, 50), Vector2(38, 122), Vector2(90, 122), Color(0.22, 0.12, 0.34))
				_px(img, 44, 92, 40, 7, Color(0.85, 0.25, 0.35))
				_elipse(img, 64, 78, 10, 12, Color(1, 0.35, 0.25)) # olho do eclipse
				_elipse(img, 64, 78, 5, 6, cont)
				_tri(img, Vector2(64, 6), Vector2(38, 52), Vector2(90, 52), cont)
				_tri(img, Vector2(64, 10), Vector2(44, 50), Vector2(84, 50), Color(0.30, 0.16, 0.44))
				_elipse(img, 64, 42, 15, 16, Color(0.08, 0.05, 0.14)) # sombra do capuz
				_elipse(img, 57, 42, 4, 5, Color(1, 0.35, 0.25))
				_elipse(img, 71, 42, 4, 5, Color(1, 0.35, 0.25))
				_linha_px(img, Vector2(102, 124), Vector2(102, 34), 7, Color(0.36, 0.24, 0.14))
				_elipse(img, 102, 28, 13, 13, Color(0.75, 0.35, 1.0))
				_elipse(img, 102, 28, 7, 7, Color(0.95, 0.75, 1.0))
				_linha_px(img, Vector2(84, 72), Vector2(100, 58), 8, Color(0.30, 0.16, 0.44))
			"golem_lava":
				for lx in [38, 74]:
					_px(img, lx, 92, 20, 32, cont)
					_px(img, lx + 2, 92, 16, 30, Color(0.30, 0.24, 0.28))
				_px(img, 32, 44, 64, 56, cont)
				_px(img, 35, 47, 58, 50, Color(0.38, 0.30, 0.34))
				_px(img, 35, 47, 58, 12, Color(0.48, 0.38, 0.42))
				_linha_px(img, Vector2(42, 58), Vector2(58, 78), 5, Color(1, 0.45, 0.12))
				_linha_px(img, Vector2(86, 56), Vector2(72, 82), 5, Color(1, 0.45, 0.12))
				_elipse(img, 64, 78, 13, 13, Color(1, 0.55, 0.15))
				_elipse(img, 64, 78, 7, 7, Color(1, 0.85, 0.35))
				_px(img, 42, 12, 44, 36, cont)
				_px(img, 45, 15, 38, 30, Color(0.42, 0.34, 0.38))
				_px(img, 50, 28, 10, 6, Color(1, 0.55, 0.15))
				_px(img, 68, 28, 10, 6, Color(1, 0.55, 0.15))
				_px(img, 52, 40, 24, 5, Color(1, 0.45, 0.12))
				_px(img, 8, 50, 24, 52, cont)
				_px(img, 11, 53, 18, 46, Color(0.34, 0.27, 0.31))
				_px(img, 96, 50, 24, 52, cont)
				_px(img, 99, 53, 18, 46, Color(0.34, 0.27, 0.31))
				_linha_px(img, Vector2(20, 62), Vector2(20, 92), 5, Color(1, 0.45, 0.12))
				_linha_px(img, Vector2(108, 62), Vector2(108, 92), 5, Color(1, 0.45, 0.12))
			"cao_tres_cabecas":
				# corpo grande + TRES cabecas distintas: esquerda morde
				# (vermelha), centro cospe fogo (laranja), direita uiva
				# (roxa, focinho para cima)
				_tri(img, Vector2(22, 70), Vector2(4, 44), Vector2(34, 56), Color(0.20, 0.14, 0.26))
				_elipse(img, 56, 84, 40, 26, cont)
				_elipse(img, 56, 82, 38, 24, Color(0.30, 0.22, 0.38))
				_elipse(img, 44, 68, 22, 10, Color(0.40, 0.30, 0.50))
				for lx in [32, 50, 70, 86]:
					_px(img, lx, 100, 10, 22, cont)
					_px(img, lx + 1, 100, 8, 20, Color(0.26, 0.19, 0.33))
					_px(img, lx - 1, 118, 14, 6, cont)
				# pescocos
				_linha_px(img, Vector2(82, 74), Vector2(96, 46), 15, Color(0.30, 0.22, 0.38))
				_linha_px(img, Vector2(88, 78), Vector2(108, 62), 15, Color(0.34, 0.25, 0.42))
				_linha_px(img, Vector2(80, 70), Vector2(84, 40), 14, Color(0.27, 0.20, 0.35))
				# cabeca 1 (esquerda/alta, roxa, uivando p/ cima)
				_elipse(img, 84, 32, 15, 14, cont)
				_elipse(img, 84, 31, 13, 12, Color(0.42, 0.30, 0.58))
				_tri(img, Vector2(74, 24), Vector2(72, 8), Vector2(84, 20), Color(0.32, 0.22, 0.46))
				_px(img, 88, 12, 12, 10, Color(0.48, 0.36, 0.64)) # focinho p/ cima
				_px(img, 96, 8, 7, 7, cont)
				_elipse(img, 82, 30, 3, 4, Color(0.85, 0.65, 1.0))
				# cabeca 2 (centro, laranja, boca de fogo aberta)
				_elipse(img, 104, 52, 16, 15, cont)
				_elipse(img, 104, 51, 14, 13, Color(0.52, 0.30, 0.20))
				_tri(img, Vector2(94, 42), Vector2(92, 26), Vector2(104, 38), Color(0.40, 0.22, 0.16))
				_tri(img, Vector2(108, 40), Vector2(114, 24), Vector2(118, 42), Color(0.40, 0.22, 0.16))
				_px(img, 112, 54, 16, 12, Color(0.60, 0.36, 0.24))
				_px(img, 114, 60, 14, 6, Color(1, 0.45, 0.12)) # fogo na boca
				_px(img, 118, 52, 4, 8, Color.WHITE)
				_elipse(img, 104, 48, 3, 4, Color(1, 0.72, 0.25))
				# cabeca 3 (direita/baixa, vermelha, mordendo)
				_elipse(img, 112, 78, 15, 13, cont)
				_elipse(img, 112, 77, 13, 11, Color(0.48, 0.20, 0.24))
				_tri(img, Vector2(102, 68), Vector2(100, 54), Vector2(112, 64), Color(0.36, 0.15, 0.19))
				_px(img, 118, 78, 12, 9, Color(0.56, 0.26, 0.30))
				_px(img, 120, 84, 4, 7, Color.WHITE)
				_px(img, 126, 78, 5, 6, cont)
				_elipse(img, 112, 74, 3, 4, Color(1, 0.30, 0.25))
				# coleira com espinhos
				for k in 5:
					_tri(img, Vector2(72 + k * 7, 66), Vector2(78 + k * 7, 66), Vector2(75 + k * 7, 56), Color(0.85, 0.88, 0.95))
			"basilisco":
				# serpente gigante enrolada, crista, olhar petrificante
				_elipse(img, 52, 104, 46, 20, cont)
				_elipse(img, 52, 102, 44, 18, Color(0.24, 0.44, 0.30))
				_elipse(img, 58, 88, 38, 17, cont)
				_elipse(img, 58, 86, 36, 15, Color(0.30, 0.54, 0.36))
				for k in 6:
					_linha_px(img, Vector2(28 + k * 13, 78), Vector2(28 + k * 13, 96), 4, Color(0.16, 0.32, 0.20))
				_tri(img, Vector2(12, 104), Vector2(0, 88), Vector2(24, 92), Color(0.24, 0.44, 0.30)) # cauda
				_linha_px(img, Vector2(84, 84), Vector2(98, 44), 22, Color(0.30, 0.54, 0.36)) # pescoco erguido
				_linha_px(img, Vector2(88, 82), Vector2(100, 46), 10, Color(0.72, 0.82, 0.52))
				_elipse(img, 104, 36, 19, 15, cont)
				_elipse(img, 104, 35, 17, 13, Color(0.34, 0.60, 0.40))
				_px(img, 112, 38, 16, 10, Color(0.40, 0.68, 0.44)) # focinho
				_px(img, 122, 46, 5, 8, Color.WHITE) # presa
				_linha_px(img, Vector2(124, 50), Vector2(128, 58), 3, Color(1, 0.30, 0.35)) # lingua
				for k in 4: # crista
					_tri(img, Vector2(88 + k * 9, 26), Vector2(94 + k * 9, 26), Vector2(91 + k * 9, 8 - (k % 2) * 4), Color(0.85, 0.30, 0.35))
				_elipse(img, 104, 32, 6, 7, Color(1, 0.85, 0.25)) # OLHO petrificante
				_px(img, 103, 27, 3, 11, cont)
				_elipse(img, 92, 40, 4, 5, Color(1, 0.85, 0.25))
			"dragao":
				# corpo grande, asas abertas, chifres, cauda com espinho
				_tri(img, Vector2(56, 58), Vector2(6, 14), Vector2(26, 74), cont)
				_tri(img, Vector2(56, 56), Vector2(14, 24), Vector2(30, 70), Color(0.55, 0.20, 0.30))
				_tri(img, Vector2(80, 52), Vector2(122, 8), Vector2(104, 66), cont)
				_tri(img, Vector2(80, 50), Vector2(114, 18), Vector2(100, 62), Color(0.65, 0.26, 0.36))
				_tri(img, Vector2(34, 92), Vector2(2, 112), Vector2(30, 112), Color(0.36, 0.16, 0.24)) # cauda
				_tri(img, Vector2(4, 112), Vector2(0, 96), Vector2(16, 108), Color(0.85, 0.88, 0.95))
				_elipse(img, 64, 82, 36, 30, cont)
				_elipse(img, 64, 80, 34, 28, Color(0.42, 0.20, 0.30))
				_elipse(img, 70, 90, 20, 20, Color(0.92, 0.72, 0.42)) # barriga
				for k in 4:
					_linha_px(img, Vector2(54, 78 + k * 9), Vector2(86, 78 + k * 9), 3, Color(0.70, 0.50, 0.26))
				for lx in [44, 78]:
					_px(img, lx, 104, 13, 18, cont)
					_px(img, lx + 1, 104, 11, 16, Color(0.36, 0.17, 0.26))
					for k in 3:
						_tri(img, Vector2(lx + k * 6, 120), Vector2(lx + 5 + k * 6, 120), Vector2(lx + 8 + k * 6, 128), Color.WHITE)
				_linha_px(img, Vector2(88, 66), Vector2(104, 42), 20, Color(0.42, 0.20, 0.30))
				_elipse(img, 108, 36, 17, 14, cont)
				_elipse(img, 108, 35, 15, 12, Color(0.50, 0.24, 0.34))
				_px(img, 114, 38, 14, 10, Color(0.58, 0.30, 0.40))
				_px(img, 118, 46, 4, 8, Color.WHITE)
				_tri(img, Vector2(98, 26), Vector2(90, 6), Vector2(106, 22), Color(0.92, 0.88, 0.78)) # chifre
				_tri(img, Vector2(110, 24), Vector2(110, 4), Vector2(118, 22), Color(0.92, 0.88, 0.78))
				_elipse(img, 108, 33, 4, 5, Color(1, 0.72, 0.25))
				for k in 4: # espinhos no lombo
					_tri(img, Vector2(40 + k * 14, 58), Vector2(48 + k * 14, 58), Vector2(44 + k * 14, 42), Color(0.85, 0.88, 0.95))
			"bruxa_voadora":
				# bruxa FEIA na vassoura: nariz grande, verruga, cabelo
				# desgrenhado, chapeu torto, vestido rasgado
				_linha_px(img, Vector2(14, 104), Vector2(112, 88), 8, Color(0.45, 0.30, 0.16)) # cabo
				for k in 7: # cerdas
					_linha_px(img, Vector2(16, 104), Vector2(0, 92 + k * 5), 5, Color(0.85, 0.64, 0.28))
				_tri(img, Vector2(70, 44), Vector2(44, 96), Vector2(96, 92), cont)
				_tri(img, Vector2(70, 46), Vector2(50, 94), Vector2(90, 90), Color(0.30, 0.14, 0.40)) # vestido
				for k in 4: # rasgos
					_tri(img, Vector2(54 + k * 10, 92), Vector2(62 + k * 10, 92), Vector2(58 + k * 10, 104), Color(0.30, 0.14, 0.40))
				_px(img, 56, 70, 30, 6, Color(1, 0.78, 0.30))
				_linha_px(img, Vector2(84, 62), Vector2(104, 88), 8, Color(0.62, 0.78, 0.52)) # braco p/ vassoura
				_linha_px(img, Vector2(58, 88), Vector2(48, 108), 8, Color(0.62, 0.78, 0.52)) # perna
				_px(img, 40, 106, 14, 7, cont) # bota
				for k in 6: # cabelo desgrenhado
					_linha_px(img, Vector2(58 + k * 5, 30), Vector2(44 + k * 8, 58 + (k % 3) * 8), 5, Color(0.55, 0.58, 0.62))
				_elipse(img, 72, 38, 16, 17, Color(0.62, 0.78, 0.52)) # rosto verde
				_tri(img, Vector2(84, 40), Vector2(106, 50), Vector2(84, 52), Color(0.58, 0.74, 0.48)) # NARIZ grande
				_elipse(img, 98, 48, 4, 4, Color(0.45, 0.30, 0.20)) # verruga
				_elipse(img, 76, 36, 4, 5, Color(1, 0.85, 0.25))
				_px(img, 70, 30, 14, 4, cont) # sobrancelha
				_linha_px(img, Vector2(76, 54), Vector2(90, 56), 4, Color(0.30, 0.16, 0.20)) # boca torta
				_px(img, 80, 56, 4, 7, Color.WHITE) # dente
				_tri(img, Vector2(84, 4), Vector2(54, 30), Vector2(94, 26), cont) # chapeu TORTO
				_tri(img, Vector2(82, 8), Vector2(60, 28), Vector2(90, 25), Color(0.20, 0.12, 0.34))
				_elipse(img, 72, 29, 30, 6, Color(0.16, 0.09, 0.28))
				_px(img, 62, 22, 22, 5, Color(0.85, 0.25, 0.35))
			"homem_peixe":
				# HOMEM-PEIXE GIGANTE: torso musculoso de escamas, cabeca
				# de peixe com dentes, barbatanas, cauda forte, tridente
				_tri(img, Vector2(46, 92), Vector2(6, 122), Vector2(30, 76), cont) # cauda
				_tri(img, Vector2(46, 90), Vector2(14, 116), Vector2(32, 78), Color(0.16, 0.55, 0.62))
				_tri(img, Vector2(46, 96), Vector2(10, 84), Vector2(34, 104), Color(0.20, 0.65, 0.70))
				_elipse(img, 58, 84, 30, 34, cont) # quadril/cauda
				_elipse(img, 58, 82, 28, 32, Color(0.18, 0.60, 0.66))
				for k in 5: # escamas da cauda
					_linha_px(img, Vector2(38 + k * 9, 66), Vector2(38 + k * 9, 104), 3, Color(0.10, 0.42, 0.50))
				_elipse(img, 64, 52, 30, 34, cont) # torso musculoso
				_elipse(img, 64, 50, 28, 32, Color(0.24, 0.68, 0.70))
				_elipse(img, 52, 44, 13, 11, Color(0.34, 0.78, 0.78)) # peitoral
				_elipse(img, 76, 44, 13, 11, Color(0.34, 0.78, 0.78))
				for k in 3: # abdome
					_linha_px(img, Vector2(50, 60 + k * 9), Vector2(78, 60 + k * 9), 3, Color(0.14, 0.50, 0.56))
				_linha_px(img, Vector2(64, 56), Vector2(64, 84), 3, Color(0.14, 0.50, 0.56))
				for k in 4: # escamas do torso
					_elipse(img, 44 + k * 13, 36, 6, 5, Color(0.16, 0.56, 0.62))
				_tri(img, Vector2(38, 34), Vector2(14, 52), Vector2(40, 58), Color(0.16, 0.55, 0.62)) # barbatana esq
				_linha_px(img, Vector2(38, 44), Vector2(18, 86), 15, Color(0.22, 0.64, 0.68)) # braco esq
				_elipse(img, 17, 90, 9, 8, Color(0.28, 0.72, 0.72))
				for k in 3: # garras
					_tri(img, Vector2(10 + k * 7, 96), Vector2(15 + k * 7, 96), Vector2(12 + k * 7, 106), Color(0.92, 0.95, 0.9))
				_linha_px(img, Vector2(90, 44), Vector2(106, 70), 15, Color(0.22, 0.64, 0.68)) # braco dir
				_elipse(img, 107, 73, 9, 8, Color(0.28, 0.72, 0.72))
				_linha_px(img, Vector2(112, 108), Vector2(112, 22), 6, Color(0.85, 0.68, 0.25)) # tridente
				for dx in [-11, 0, 11]:
					_tri(img, Vector2(112 + dx - 4, 26), Vector2(112 + dx + 4, 26), Vector2(112 + dx, 4), Color(1, 0.82, 0.35))
				_linha_px(img, Vector2(101, 26), Vector2(123, 26), 5, Color(1, 0.82, 0.35))
				_elipse(img, 64, 24, 22, 19, cont) # cabeca de peixe
				_elipse(img, 64, 23, 20, 17, Color(0.26, 0.70, 0.72))
				_tri(img, Vector2(46, 18), Vector2(30, 6), Vector2(44, 30), Color(0.16, 0.55, 0.62)) # barbatana cabeca
				_tri(img, Vector2(82, 18), Vector2(98, 6), Vector2(84, 30), Color(0.16, 0.55, 0.62))
				for k in 3: # crista
					_tri(img, Vector2(54 + k * 9, 10), Vector2(62 + k * 9, 10), Vector2(58 + k * 9, 0), Color(1, 0.55, 0.30))
				_elipse(img, 55, 20, 5, 6, Color(1, 0.85, 0.25)) # olhos brilhantes
				_elipse(img, 74, 20, 5, 6, Color(1, 0.85, 0.25))
				_px(img, 54, 17, 3, 7, cont)
				_px(img, 73, 17, 3, 7, cont)
				_px(img, 50, 30, 28, 7, Color(0.35, 0.10, 0.16)) # boca com dentes
				for k in 5:
					_tri(img, Vector2(51 + k * 6, 30), Vector2(56 + k * 6, 30), Vector2(53 + k * 6, 38), Color.WHITE)
				for k in 4:
					_tri(img, Vector2(54 + k * 6, 37), Vector2(59 + k * 6, 37), Vector2(56 + k * 6, 31), Color.WHITE)
				for bx in [30, 96, 44, 84]: # bolhas
					_elipse(img, bx, 14 + (bx % 3) * 6, 4, 4, Color(0.75, 0.95, 1, 0.8))
			"peixe_menor":
				_tri(img, Vector2(34, 64), Vector2(6, 44), Vector2(10, 84), Color(0.20, 0.60, 0.70)) # cauda
				_elipse(img, 68, 64, 42, 24, cont)
				_elipse(img, 68, 63, 40, 22, Color(0.28, 0.70, 0.76))
				_tri(img, Vector2(58, 46), Vector2(74, 46), Vector2(66, 30), Color(1, 0.55, 0.30)) # barbatana dorsal
				_tri(img, Vector2(70, 74), Vector2(88, 74), Vector2(78, 90), Color(0.20, 0.60, 0.70))
				for k in 4:
					_linha_px(img, Vector2(48 + k * 13, 50), Vector2(48 + k * 13, 78), 3, Color(0.16, 0.52, 0.60))
				_elipse(img, 96, 58, 5, 6, Color(1, 0.85, 0.25))
				_px(img, 95, 55, 3, 7, cont)
				_px(img, 102, 68, 12, 5, Color(0.35, 0.10, 0.16))
				for k in 3:
					_tri(img, Vector2(103 + k * 5, 68), Vector2(107 + k * 5, 68), Vector2(105 + k * 5, 74), Color.WHITE)
			"polvo":
				# polvo gigante: cabeca enorme, olhos, tentaculos c/ ventosas
				for k in 6:
					var tx := 18.0 + k * 19.0
					_linha_px(img, Vector2(64, 78), Vector2(tx, 112 + (k % 2) * 10), 13, Color(0.42, 0.30, 0.62))
					_elipse(img, tx, 116 + (k % 2) * 10, 8, 7, Color(0.52, 0.38, 0.74))
					for v in 3:
						_elipse(img, tx - 4 + v * 4, 104 + (k % 2) * 8, 2, 2, Color(0.85, 0.75, 1))
				_elipse(img, 64, 52, 44, 42, cont)
				_elipse(img, 64, 50, 42, 40, Color(0.48, 0.34, 0.70))
				_elipse(img, 48, 34, 18, 13, Color(0.58, 0.44, 0.82))
				for k in 5:
					_elipse(img, 36 + k * 14, 24 + (k % 2) * 8, 4, 4, Color(0.36, 0.24, 0.54))
				_elipse(img, 48, 54, 8, 10, Color(1, 0.85, 0.25))
				_elipse(img, 80, 54, 8, 10, Color(1, 0.85, 0.25))
				_px(img, 47, 48, 3, 13, cont)
				_px(img, 79, 48, 3, 13, cont)
				_px(img, 52, 76, 24, 7, Color(0.30, 0.16, 0.42))
				for k in 4:
					_tri(img, Vector2(54 + k * 6, 76), Vector2(59 + k * 6, 76), Vector2(56 + k * 6, 84), Color.WHITE)
			"demonio_fogo":
				# demonio de fogo: chifres, asas de chama, chicote de fogo
				_tri(img, Vector2(44, 52), Vector2(4, 18), Vector2(20, 74), Color(0.85, 0.32, 0.10))
				_tri(img, Vector2(84, 52), Vector2(124, 18), Vector2(108, 74), Color(0.85, 0.32, 0.10))
				_tri(img, Vector2(44, 56), Vector2(16, 34), Vector2(28, 72), Color(1, 0.55, 0.16))
				_tri(img, Vector2(84, 56), Vector2(112, 34), Vector2(100, 72), Color(1, 0.55, 0.16))
				for lx in [46, 70]:
					_px(img, lx, 92, 14, 30, cont)
					_px(img, lx + 2, 92, 10, 28, Color(0.36, 0.14, 0.14))
					_tri(img, Vector2(lx, 122), Vector2(lx + 14, 122), Vector2(lx + 18, 128), cont)
				_elipse(img, 64, 66, 30, 34, cont)
				_elipse(img, 64, 64, 28, 32, Color(0.52, 0.18, 0.16))
				_elipse(img, 64, 74, 17, 20, Color(1, 0.55, 0.16)) # nucleo de fogo
				_elipse(img, 64, 74, 10, 12, Color(1, 0.82, 0.30))
				_linha_px(img, Vector2(38, 56), Vector2(16, 88), 14, Color(0.48, 0.16, 0.14))
				_linha_px(img, Vector2(90, 56), Vector2(112, 80), 14, Color(0.48, 0.16, 0.14))
				_linha_px(img, Vector2(112, 80), Vector2(126, 58), 6, Color(1, 0.62, 0.18)) # chicote
				_linha_px(img, Vector2(126, 58), Vector2(118, 40), 5, Color(1, 0.82, 0.30))
				_elipse(img, 64, 30, 21, 19, cont)
				_elipse(img, 64, 29, 19, 17, Color(0.58, 0.20, 0.16))
				_tri(img, Vector2(48, 20), Vector2(34, 0), Vector2(56, 14), Color(0.92, 0.86, 0.72)) # chifres
				_tri(img, Vector2(80, 20), Vector2(94, 0), Vector2(72, 14), Color(0.92, 0.86, 0.72))
				_elipse(img, 56, 28, 5, 6, Color(1, 0.85, 0.25))
				_elipse(img, 73, 28, 5, 6, Color(1, 0.85, 0.25))
				_px(img, 52, 40, 24, 7, Color(0.30, 0.06, 0.06))
				for k in 4:
					_tri(img, Vector2(54 + k * 6, 40), Vector2(59 + k * 6, 40), Vector2(56 + k * 6, 48), Color.WHITE)
		tex_criatura[tipo] = ImageTexture.create_from_image(img)
		var sil := img.duplicate()
		for yy in 128:
			for xx in 128:
				var px: Color = sil.get_pixel(xx, yy)
				if px.a > 0.05:
					sil.set_pixel(xx, yy, Color(0.04, 0.04, 0.10, px.a * 0.85))
		tex_criatura_sil[tipo] = ImageTexture.create_from_image(sil)


func _gerar_caches_visuais() -> void:
	# silhuetas escuras dos sprites: contorno com 1 desenho em vez de 4
	for nome in tex.keys():
		if nome.begins_with("bg_"):
			continue
		var img: Image = tex[nome].get_image().duplicate()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				var px := img.get_pixel(x, y)
				if px.a > 0.05:
					img.set_pixel(x, y, Color(0.04, 0.04, 0.10, px.a * 0.85))
		tex_silhueta[nome] = ImageTexture.create_from_image(img)
	# vinheta: gradiente radial gerado uma vez (antes: 28 retangulos/frame)
	var vw := 288
	var vh := 162
	var vimg := Image.create(vw, vh, false, Image.FORMAT_RGBA8)
	for y in vh:
		for x in vw:
			var dx := absf(float(x) / vw - 0.5) * 2.0
			var dy := absf(float(y) / vh - 0.5) * 2.0
			var d := sqrt(dx * dx + dy * dy) / 1.4142
			var a := clampf((d - 0.52) / 0.48, 0.0, 1.0)
			vimg.set_pixel(x, y, Color(1, 1, 1, a * a * 0.42))
	tex_vinheta = ImageTexture.create_from_image(vimg)

func _detect_touch_mode() -> void:
	# Link /mobile/ (ou ?mobile=1) forca os controles de toque.
	# Fora da web (editor/desktop) nao quebra: so nao detecta nada.
	if OS.has_feature("web"):
		var href: String = str(JavaScriptBridge.eval("window.location.href"))
		if "/mobile" in href or "mobile=1" in href:
			touch_mode = true
			return
	if DisplayServer.is_touchscreen_available():
		touch_mode = true

# ---------------- save (v4, compativel com v2/v3) ----------------
func fase_atual() -> Dictionary:
	return fases[clampi(mission_idx, 0, fases.size() - 1)]

const OP_PADRAO := {"ui_escala": 1.0, "contraste": false,
	"reduzir_shake": false, "reduzir_flash": false, "touch_opacidade": 1.0,
	"touch_tamanho": 1.0, "touch_invertido": false,
	"volume_musica": -6.0, "volume_efeitos": 0.0, "qualidade": 0,
	"dificuldade": 1, "dificuldade_escolhida": false, "idioma": 0}

func _op(chave: String) -> Variant:
	# sem montar dicionario novo a cada chamada (era chamado centenas
	# de vezes por frame pelo desenho de texto/HUD)
	return opcoes.get(chave, OP_PADRAO.get(chave))

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	upgrades = cfg.get_value("progresso", "upgrades", {})
	total_crystals = int(cfg.get_value("progresso", "total_crystals", 0))
	som.mudo = bool(cfg.get_value("opcoes", "mudo", false))
	for chave in opcoes.keys():
		if cfg.has_section_key("opcoes", chave):
			opcoes[chave] = cfg.get_value("opcoes", chave, opcoes[chave])
	eclipse_liberado = bool(cfg.get_value("progresso", "eclipse_liberado", false))
	modo_eclipse = bool(cfg.get_value("progresso", "modo_eclipse", false)) and eclipse_liberado
	if cfg.has_section_key("progresso", "fases_unlocked"):
		# save v4
		unlocked = clampi(int(cfg.get_value("progresso", "fases_unlocked", 0)),
			0, Levels.TOTAL_FASES - 1)
		var st: Array = cfg.get_value("progresso", "fases_stars", [])
		var bs: Array = cfg.get_value("progresso", "fases_best", [])
		var bt: Array = cfg.get_value("progresso", "fases_best_time", [])
		var sg: Array = cfg.get_value("progresso", "segredos", [])
		var df: Array = cfg.get_value("progresso", "desafios", [])
		var ed: Array = cfg.get_value("progresso", "estrelas_dificuldade", [])
		for i in Levels.TOTAL_FASES:
			if i < st.size():
				stars[i] = clampi(int(st[i]), 0, 3)
			if i < bs.size():
				best_score[i] = int(bs[i])
			if i < bt.size():
				best_time[i] = float(bt[i])
			if i < sg.size():
				segredos[i] = bool(sg[i])
			if i < df.size():
				desafios_done[i] = bool(df[i])
			if i < ed.size():
				estrelas_dificuldade[i] = clampi(int(ed[i]), -1, 2)
	else:
		# MIGRACAO v2/v3: unlocked era a missao liberada (0..5). Quem tinha
		# a Missao N liberada ganha o mundo N inteiro a partir da 1a fase
		# (nada se perde); estrelas/recordes vao para as fases-marco.
		var velho_unlocked := clampi(int(cfg.get_value("progresso", "unlocked", 0)), 0, 5)
		unlocked = Levels.inicio_do_mundo(velho_unlocked)
		var st2: Array = cfg.get_value("progresso", "stars", [0, 0, 0, 0, 0, 0])
		var bs2: Array = cfg.get_value("progresso", "best_score", [0, 0, 0, 0, 0, 0])
		for m in 6:
			var marco: int = Levels.marco_do_mundo(m)
			if m < st2.size():
				stars[marco] = clampi(int(st2[m]), 0, 3)
			if m < bs2.size():
				best_score[marco] = int(bs2[m])
	# personagem criado (save antigo sem ele: visual padrao, sem travar)
	if cfg.has_section("personagem"):
		personagem["nome"] = str(cfg.get_value("personagem", "nome", ""))
		for parte in ["capa", "chapeu", "pele", "cabelo", "gema"]:
			personagem[parte] = clampi(
				int(cfg.get_value("personagem", parte, 0)), 0,
				PERS_CORES[parte].size() - 1)
		personagem["acessorio"] = clampi(
			int(cfg.get_value("personagem", "acessorio", 0)), 0,
			PERS_ACESSORIOS.size() - 1)
		personagem["roupa"] = clampi(
			int(cfg.get_value("personagem", "roupa", 0)), 0,
			PERS_ROUPAS.size() - 1)
		personagem["estilo_chapeu"] = clampi(
			int(cfg.get_value("personagem", "estilo_chapeu", 0)), 0,
			PERS_CHAPEUS.size() - 1)
		if cfg.has_section_key("personagem", "modelo"):
			personagem["modelo"] = clampi(
				int(cfg.get_value("personagem", "modelo", 0)), 0, 7)
		else:
			# save antigo sem modelo: entra no Modelo 1 novo
			_aplicar_modelo(0)
		personagem["criado"] = bool(cfg.get_value("personagem", "criado", false))
	select_mundo = int(fases[clampi(unlocked, 0, fases.size() - 1)]["mundo"])
	select_foco = unlocked

func _save() -> void:
	var cfg := ConfigFile.new()
	# formato v4 (76 fases)
	cfg.set_value("progresso", "fases_unlocked", unlocked)
	cfg.set_value("progresso", "fases_stars", stars)
	cfg.set_value("progresso", "fases_best", best_score)
	cfg.set_value("progresso", "fases_best_time", best_time)
	cfg.set_value("progresso", "segredos", segredos)
	cfg.set_value("progresso", "desafios", desafios_done)
	cfg.set_value("progresso", "estrelas_dificuldade", estrelas_dificuldade)
	cfg.set_value("progresso", "eclipse_liberado", eclipse_liberado)
	cfg.set_value("progresso", "modo_eclipse", modo_eclipse)
	cfg.set_value("progresso", "upgrades", upgrades)
	cfg.set_value("progresso", "total_crystals", total_crystals)
	# formato antigo tambem gravado (downgrade nao perde o essencial)
	var mundo_atual: int = int(fases[clampi(unlocked, 0, fases.size() - 1)]["mundo"])
	cfg.set_value("progresso", "unlocked", mundo_atual)
	var st_old: Array = []
	var bs_old: Array = []
	for m in 6:
		st_old.append(int(stars[Levels.marco_do_mundo(m)]))
		bs_old.append(int(best_score[Levels.marco_do_mundo(m)]))
	cfg.set_value("progresso", "stars", st_old)
	cfg.set_value("progresso", "best_score", bs_old)
	cfg.set_value("opcoes", "mudo", som.mudo)
	for chave in opcoes.keys():
		cfg.set_value("opcoes", chave, opcoes[chave])
	# personagem: fica so no save local deste aparelho/navegador
	cfg.set_value("personagem", "nome", str(personagem["nome"]))
	for parte in ["modelo", "roupa", "estilo_chapeu", "capa", "chapeu", "pele", "cabelo", "gema", "acessorio"]:
		cfg.set_value("personagem", parte, int(personagem[parte]))
	cfg.set_value("personagem", "criado", bool(personagem["criado"]))
	cfg.save(SAVE_PATH)

# ---------------- personagem: cores, recolorizacao, tela ----------------

func _cor_pers(parte: String) -> Color:
	var lista: Array = PERS_CORES[parte]
	return lista[clampi(int(personagem[parte]), 0, lista.size() - 1)][1]

func _nome_mago() -> String:
	var n := str(personagem["nome"]).strip_edges()
	return n if n != "" else "Mago"

func _sombra_rampa(cor: Color, quanto: float) -> Color:
	# rampa de cor (estudo de personagens): sombra escurece E esfria,
	# em vez de so multiplicar o brilho
	return cor.darkened(quanto).lerp(Color(0.10, 0.12, 0.30), 0.18)

func _aplicar_modelo(i: int) -> void:
	# preset do modelo: cores/roupa/chapeu/acessorio da referencia;
	# depois a pessoa ajusta cada parte por cima, se quiser
	personagem["modelo"] = clampi(i, 0, 7)
	var pr: Array = PERS_MODELO_PRESET[clampi(i, 0, 7)]
	personagem["roupa"] = pr[0]
	personagem["estilo_chapeu"] = pr[1]
	personagem["capa"] = pr[2]
	personagem["chapeu"] = pr[3]
	personagem["pele"] = pr[4]
	personagem["cabelo"] = pr[5]
	personagem["gema"] = pr[6]
	personagem["acessorio"] = pr[7]

var _tex_modelos := {} # cache das 8 fotos decodificadas (uma vez)

func _textura_modelo(i: int) -> Texture2D:
	if _tex_modelos.has(i):
		return _tex_modelos[i]
	var img := Image.new()
	var erro := img.load_png_from_buffer(
		Marshalls.base64_to_raw(str(ModelosFoto.DADOS[i]["b64"])))
	if erro != OK:
		push_warning("modelo %d nao decodificou" % (i + 1))
		img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(img)
	_tex_modelos[i] = t
	return t

func _largura_mago(altura: float = 154.0) -> float:
	var d: Dictionary = ModelosFoto.DADOS[clampi(int(personagem.get("modelo", 0)), 0, 7)]
	return altura * float(d["w"]) / float(d["h"])

func _aplicar_personagem() -> void:
	# O personagem e a FOTO EXATA do modelo escolhido (8 imagens
	# geradas, recortadas com transparencia, embutidas em base64 em
	# scripts/modelos_foto.gd). O personagem antigo nao existe mais.
	# Animacao procedural por cima (bob/squash/inclinacao); a varinha
	# da foto e a unica varinha e a magia nasce na gema dela.
	var modelo_i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var t := _textura_modelo(modelo_i)
	var sil := t.get_image().duplicate()
	for yy in sil.get_height():
		for xx in sil.get_width():
			var px: Color = sil.get_pixel(xx, yy)
			if px.a > 0.05:
				sil.set_pixel(xx, yy, Color(0.04, 0.04, 0.10, px.a * 0.85))
	var sil_tex := ImageTexture.create_from_image(sil)
	for frame_m in ["mage_idle", "mage_run1", "mage_run2", "mage_jump",
			"mage_shoot"]:
		tex[frame_m] = t
		tex_silhueta[frame_m] = sil_tex
	if int(personagem["gema"]) != _vassoura_gema:
		_vassoura_gema = int(personagem["gema"])
		_regenerar_vassoura_tex()

# ---------------- v4.5.0: personagem-foto animado em camadas ----------------
# A foto exata e separada uma vez por modelo em corpo (sem braco e
# sem botas, buracos preenchidos com a roupa), braco+varinha (gira no
# ombro seguindo a mira) e as duas botas/pernas (alternam no passo).
# Expressao e overlay desenhado sobre olho/boca de cada modelo.

func _ponto_no_poligono(x: float, y: float, poli: Array) -> bool:
	var dentro := false
	var j := poli.size() - 1
	for i in poli.size():
		var pi: Vector2 = poli[i]
		var pj: Vector2 = poli[j]
		if (pi.y > y) != (pj.y > y) and x < (pj.x - pi.x) * (y - pi.y) \
				/ (pj.y - pi.y) + pi.x:
			dentro = not dentro
		j = i
	return dentro

func _camadas_modelo(i: int) -> Dictionary:
	if _camadas_modelos.has(i):
		return _camadas_modelos[i]
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(
		str(ModelosFoto.DADOS[i]["b64"])))
	var W := img.get_width()
	var H := img.get_height()
	var meta: Dictionary = PERS_ANIM[i]
	var ombro: Vector2 = meta["ombro"] * Vector2(W, H)
	var mao: Vector2 = meta["mao"] * Vector2(W, H)
	var gem: Vector2 = ModelosFoto.DADOS[i]["gem"] * Vector2(W, H)
	var poli := [
		ombro + Vector2(-0.04 * W, -0.055 * H),
		mao + Vector2(-0.02 * W, -0.045 * H),
		gem + Vector2(0.03 * W, -0.06 * H),
		gem + Vector2(0.04 * W, 0.06 * H),
		mao + Vector2(0, 0.055 * H),
		ombro + Vector2(0.10 * W, 0.105 * H),
		ombro + Vector2(-0.03 * W, 0.075 * H)]
	var corpo := img.duplicate()
	var braco := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var px := img.get_pixel(x, y)
			if px.a < 0.04:
				continue
			# brilho da gema fora do poligono tambem sai do corpo
			var no_braco := _ponto_no_poligono(x, y, poli) or (
				x > mao.x - 0.02 * W and absf(y - gem.y) < 0.095 * H)
			if no_braco:
				braco.set_pixel(x, y, px)
				if x > ombro.x + 0.10 * W:
					corpo.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					# preenche com a roupa de baixo do braco (nunca
					# clona o proprio braco: era o braco duplicado)
					var c := img.get_pixel(x, mini(H - 1, y + 58))
					if c.a < 0.04:
						c = img.get_pixel(int(ombro.x - 10),
							int(ombro.y + 52))
					corpo.set_pixel(x, y, c)
	var pernas: Array = []
	var split := float(meta["split"])
	var bota_y := int(float(meta["bota"]) * H)
	for lado in 2:
		var perna := Image.create(W, H, false, Image.FORMAT_RGBA8)
		var x0 := int((0.30 if lado == 0 else split) * W)
		var x1 := int((split if lado == 0 else 0.70) * W)
		for y in range(bota_y, H):
			for x in range(x0, x1):
				var px2: Color = corpo.get_pixel(x, y)
				if px2.a > 0.04:
					perna.set_pixel(x, y, px2)
					corpo.set_pixel(x, y, Color(0, 0, 0, 0))
		pernas.append(ImageTexture.create_from_image(perna))
	var sil := corpo.duplicate()
	for y in H:
		for x in W:
			var px3: Color = sil.get_pixel(x, y)
			if px3.a > 0.05:
				sil.set_pixel(x, y, Color(0.04, 0.04, 0.10, px3.a * 0.85))
	var dados := {"corpo": ImageTexture.create_from_image(corpo),
		"sil": ImageTexture.create_from_image(sil),
		"braco": ImageTexture.create_from_image(braco),
		"perna0": pernas[0], "perna1": pernas[1], "w": W, "h": H}
	_camadas_modelos[i] = dados
	return dados

func _angulo_original_braco(i: int) -> float:
	# angulo "para cima" do braco na foto (radianos, 0 = frente)
	var meta: Dictionary = PERS_ANIM[i]
	var d: Dictionary = ModelosFoto.DADOS[i]
	var dx: float = (float(d["gem"].x) - float(meta["ombro"].x)) * float(d["w"])
	var dy: float = (float(d["gem"].y) - float(meta["ombro"].y)) * float(d["h"])
	return atan2(-dy, dx)

func _angulo_mira_braco(dir: Vector2) -> float:
	# angulo para cima que o braco deve apontar, com limite anatomico
	if dir.length() < 0.01:
		return 0.0
	return clampf(atan2(-dir.y, absf(dir.x)), -1.15, 1.35)

func _vetor_ombro_gema(dir: Vector2, altura: float = 154.0) -> Vector2:
	# vetor ombro->gema ja girado para a mira (magia nasce na gema)
	var i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var meta: Dictionary = PERS_ANIM[i]
	var d: Dictionary = ModelosFoto.DADOS[i]
	var larg := _largura_mago(altura)
	var v := Vector2((float(d["gem"].x) - float(meta["ombro"].x)) * larg,
		(float(d["gem"].y) - float(meta["ombro"].y)) * altura)
	v.x *= p_facing
	var theta := p_facing * (_angulo_original_braco(i)
		- _angulo_mira_braco(dir))
	return v.rotated(theta)

func _ombro_mundo(altura: float = 154.0) -> Vector2:
	var i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var meta: Dictionary = PERS_ANIM[i]
	var larg := _largura_mago(altura)
	var pp := p_pos + (Vector2(0, -18) if flying > 0.0 else Vector2.ZERO)
	return pp + Vector2(p_facing * (float(meta["ombro"].x) - 0.5) * larg,
		-(1.0 - float(meta["ombro"].y)) * altura)

func _expressao_atual() -> String:
	if state == "win":
		return "feliz"
	if state == "over":
		return "morte"
	if expr_t > 0.0 and expr_tipo != "":
		return expr_tipo
	if tiro_t > 0.0:
		return "esforco"
	if flying > 0.0:
		return "concentracao"
	if not p_ground and p_vel.y > 720.0:
		return "susto"
	if fmod(time, 3.7) < 0.12:
		return "piscar"
	return "normal"

func _estado_animacao() -> String:
	if flying > 0.0:
		return "voando"
	if not p_ground:
		return "pulando" if p_vel.y < 60.0 else "caindo"
	if pouso_t > 0.0:
		return "pouso"
	if absf(p_vel.x) > 24.0:
		return "correndo"
	return "parado"

func _desenhar_camada(t: Texture2D, pes: Vector2, altura: float,
		facing: int, pivo_frac: Vector2, theta: float,
		desloc: Vector2, modulate: Color, sx: float, sy: float,
		rot_corpo: float) -> void:
	# desenha uma camada da foto girando em torno do pivo (fracao da foto)
	var i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var d: Dictionary = ModelosFoto.DADOS[i]
	var larg := _largura_mago(altura)
	var pivo_local := Vector2(facing * (pivo_frac.x - 0.5) * larg * sx,
		-(1.0 - pivo_frac.y) * altura * sy)
	var pivo_tela := pes + pivo_local.rotated(rot_corpo) + desloc
	var esc_x := larg * sx / float(d["w"])
	var esc_y := altura * sy / float(d["h"])
	var eixo_x := Vector2(facing * esc_x, 0).rotated(theta + rot_corpo)
	var eixo_y := Vector2(0, esc_y).rotated(theta + rot_corpo)
	draw_set_transform_matrix(Transform2D(eixo_x, eixo_y, pivo_tela + shake_off))
	draw_texture_rect(t, Rect2(-pivo_frac.x * float(d["w"]),
		-pivo_frac.y * float(d["h"]), float(d["w"]), float(d["h"])),
		false, modulate)
	draw_set_transform(shake_off, 0, Vector2.ONE)

func _draw_mago_animado(pes: Vector2, altura: float, facing: int,
		dir_mira: Vector2, expressao: String, fase_corrida: float,
		estado_anim: String, modulate: Color = Color.WHITE,
		sx: float = 1.0, sy: float = 1.0, rot_corpo: float = 0.0) -> void:
	var i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var cam := _camadas_modelo(i)
	var meta: Dictionary = PERS_ANIM[i]
	var larg := _largura_mago(altura)
	var esc := altura / 154.0
	# sombra/contorno do corpo
	_desenhar_camada(cam["sil"], pes + Vector2(0, 3), altura + 7.0,
		facing, Vector2(0.5, 1.0), 0.0, Vector2.ZERO, Color.WHITE,
		sx, sy, rot_corpo)
	# pernas/botas alternando: passo de verdade, nao balanco do corpo
	var s := sin(fase_corrida)
	for lado in 2:
		var ph := s if lado == 1 else -s
		match estado_anim:
			"pulando":
				ph = 0.75 if lado == 1 else -0.5
			"caindo":
				ph = -0.4 if lado == 1 else 0.6
			"voando":
				ph = 0.35 + 0.18 * sin(time * 6.0 + lado * PI)
			"pouso":
				ph = 0.55 if lado == 1 else -0.55
			"parado":
				ph = 0.04 * sin(time * 2.2 + lado * PI)
		var pivo := Vector2(float(meta["split"]) + (-0.08 if lado == 0 else 0.08),
			float(meta["bota"]))
		var theta := -facing * ph * 0.46
		var desloc := Vector2(facing * ph * 9.0 * esc,
			-maxf(0.0, ph) * 11.0 * esc)
		_desenhar_camada(cam["perna" + str(lado)], pes, altura, facing,
			pivo, theta, desloc, modulate, sx, sy, rot_corpo)
	# corpo em fatias: capa/cabelo/manto balancam sem rasgo
	var fatias := 10
	var d: Dictionary = ModelosFoto.DADOS[i]
	for k in fatias:
		var fx0 := float(k) / fatias
		var balanco := sin(fase_corrida + k * 0.4) * (3.2 if k < 4 else 1.4) * esc
		if estado_anim == "parado":
			balanco = sin(time * 2.2 + k * 0.4) * 1.2 * esc
		var regiao := Rect2(fx0 * float(d["w"]), 0,
			float(d["w"]) / fatias + 1.0, float(d["h"]))
		var destino := Rect2(
			pes.x + facing * (fx0 - 0.5) * larg * sx + balanco * facing,
			pes.y - altura * sy, larg * sx / fatias + 1.0, altura * sy)
		if facing < 0:
			draw_set_transform(Vector2(destino.position.x + destino.size.x,
				destino.position.y) + shake_off, rot_corpo, Vector2(-1, 1))
			draw_texture_rect_region(cam["corpo"],
				Rect2(0, 0, destino.size.x, destino.size.y), regiao, modulate)
			draw_set_transform(shake_off, 0, Vector2.ONE)
		else:
			draw_texture_rect_region(cam["corpo"], destino, regiao, modulate)
	# braco+varinha girando no ombro seguindo a mira (+ recuo do tiro)
	var recuo := 0.10 * clampf(recuo_t / 0.16, 0.0, 1.0)
	var theta_braco := facing * (_angulo_original_braco(i)
		- _angulo_mira_braco(dir_mira) + recuo)
	if estado_anim == "correndo" and tiro_t <= 0.0:
		theta_braco += facing * sin(fase_corrida) * 0.05
	_desenhar_camada(cam["braco"], pes, altura, facing, meta["ombro"],
		theta_braco, Vector2.ZERO, modulate, sx, sy, rot_corpo)
	_draw_expressao(pes, altura, facing, expressao, dir_mira, esc)

func _draw_expressao(pes: Vector2, altura: float, facing: int,
		expressao: String, dir_mira: Vector2, esc: float) -> void:
	if expressao == "normal":
		# olhar seguindo a mira: brilho/pupila deslocada no olho
		var i0 := clampi(int(personagem.get("modelo", 0)), 0, 7)
		var meta0: Dictionary = PERS_ANIM[i0]
		var larg0 := _largura_mago(altura)
		var olho0 := pes + Vector2(
			facing * (float(meta0["olho"].x) - 0.5) * larg0,
			-(1.0 - float(meta0["olho"].y)) * altura)
		var olhar := Vector2(clampf(dir_mira.x, -1, 1),
			clampf(dir_mira.y, -1, 1)) * 2.4 * esc
		draw_circle(olho0 + olhar, 2.6 * esc, Color(0.10, 0.07, 0.06))
		draw_circle(olho0 + olhar + Vector2(1, -1) * esc, 1.1 * esc,
			Color.WHITE)
		return
	var i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var meta: Dictionary = PERS_ANIM[i]
	var larg := _largura_mago(altura)
	var olho := pes + Vector2(facing * (float(meta["olho"].x) - 0.5) * larg,
		-(1.0 - float(meta["olho"].y)) * altura)
	var boca := pes + Vector2(facing * (float(meta["boca"].x) - 0.5) * larg,
		-(1.0 - float(meta["boca"].y)) * altura)
	var tinta := Color(0.13, 0.08, 0.06)
	var pele := Color(0.99, 0.84, 0.68)
	match expressao:
		"piscar":
			draw_line(olho + Vector2(-5, 0) * esc, olho + Vector2(5, -1) * esc,
				tinta, 3.2 * esc, true)
		"dor", "morte":
			draw_circle(olho, 5.5 * esc, pele)
			draw_line(olho + Vector2(-5, -5) * esc, olho + Vector2(5, 4) * esc,
				tinta, 3.4 * esc, true)
			draw_line(olho + Vector2(-5, 4) * esc, olho + Vector2(5, -5) * esc,
				tinta, 3.4 * esc, true)
			draw_circle(boca + Vector2(facing * 1, 2) * esc, 4.6 * esc,
				Color(0.45, 0.10, 0.12))
			draw_arc(boca + Vector2(facing * 1, 2) * esc, 4.6 * esc, 0, TAU,
				20, tinta, 1.8 * esc, true)
			# gota de suor / estrela de dor: le em tamanho real
			draw_line(olho + Vector2(facing * 11, -14) * esc,
				olho + Vector2(facing * 15, -5) * esc,
				Color(0.45, 0.85, 1), 3.4 * esc, true)
		"feliz":
			draw_arc(olho, 5.5 * esc, PI * 1.08, PI * 1.92, 16, tinta,
				3.2 * esc, true)
			draw_arc(boca + Vector2(0, -2) * esc, 6.5 * esc, PI * 0.12,
				PI * 0.88, 18, Color(0.55, 0.18, 0.18), 3.2 * esc, true)
			draw_circle(boca + Vector2(-facing * 10, -2) * esc, 4.2 * esc,
				Color(1, 0.58, 0.58, 0.75))
			_faisca(olho + Vector2(facing * 13, -13) * esc, 6.0 * esc,
				Color(1, 0.88, 0.4))
		"esforco", "concentracao":
			draw_line(olho + Vector2(-7, -8) * esc,
				olho + Vector2(facing * 6, -3) * esc, tinta, 4.0 * esc, true)
			draw_circle(olho + Vector2(facing * 2, 1) * esc, 3.0 * esc, tinta)
			draw_line(boca + Vector2(-5, 3) * esc,
				boca + Vector2(facing * 7, 0) * esc,
				Color(0.45, 0.14, 0.14), 3.2 * esc, true)
		"susto":
			draw_circle(olho, 6.0 * esc, Color.WHITE)
			draw_circle(olho + Vector2(facing * 1.5, 0) * esc, 2.8 * esc, tinta)
			draw_circle(boca + Vector2(facing * 1, 2) * esc, 4.0 * esc,
				Color(0.45, 0.10, 0.12))
			_texto("!", olho + Vector2(facing * 12, -16) * esc,
				int(24 * esc), COR_OURO)

# ---------------- modo testador + fundos de fase ----------------

func _detectar_testador_url() -> void:
	if "--teste" in OS.get_cmdline_args() or "--teste=1" in OS.get_cmdline_args():
		modo_testador = true
	if OS.has_feature("web"):
		var busca := str(JavaScriptBridge.eval(
			"window.location.search", true))
		if "teste=1" in busca:
			modo_testador = true

func _fase_liberada(idx: int) -> bool:
	return modo_testador or idx <= unlocked

func _alternar_testador() -> void:
	modo_testador = not modo_testador
	_show_msg("MODO TESTADOR " + ("LIGADO: 76 fases e poderes liberados!"
		if modo_testador else "desligado."))
	_som_extra("desbloqueio" if modo_testador else "clique")

func _fase_submersa() -> bool:
	return bool(fase_atual().get("submersa", false))

func _textura_fundo_fase(idx: int) -> Texture2D:
	if _tex_fundos_fase.has(idx):
		return _tex_fundos_fase[idx]
	for item in FundosFase.DADOS:
		if int(item["fase"]) == idx:
			var img := Image.new()
			if img.load_jpg_from_buffer(Marshalls.base64_to_raw(
					str(item["b64"]))) == OK:
				var t := ImageTexture.create_from_image(img)
				_tex_fundos_fase[idx] = t
				return t
	_tex_fundos_fase[idx] = null
	return null

func _on_nome_digitado(texto: String) -> void:
	personagem["nome"] = texto.strip_edges().substr(0, 16)

func _sortear_nome() -> void:
	var novo: String = PERS_NOMES[randi() % PERS_NOMES.size()]
	if novo == str(personagem["nome"]):
		novo = PERS_NOMES[(PERS_NOMES.find(novo) + 1) % PERS_NOMES.size()]
	personagem["nome"] = novo
	nome_edit.text = novo
	som.tocar("clique", 1.3, -6.0)

func _personagem_aleatorio() -> void:
	_aplicar_modelo(randi() % 8)
	for parte in ["capa", "chapeu", "pele", "cabelo", "gema"]:
		personagem[parte] = randi() % PERS_CORES[parte].size()
	personagem["acessorio"] = randi() % PERS_ACESSORIOS.size()
	personagem["roupa"] = randi() % PERS_ROUPAS.size()
	personagem["estilo_chapeu"] = randi() % PERS_CHAPEUS.size()
	if str(personagem["nome"]).strip_edges() == "":
		_sortear_nome()
	_aplicar_personagem()
	som.tocar("cristal_grande", 1.1, -6.0)

func _mudar_pers(linha: String, dir: int) -> void:
	if linha == "nome":
		_sortear_nome()
		return
	if linha == "modelo":
		_aplicar_modelo(wrapi(int(personagem.get("modelo", 0)) + dir, 0, 8))
		_aplicar_personagem()
	elif linha == "roupa":
		personagem["roupa"] = wrapi(int(personagem["roupa"]) + dir,
			0, PERS_ROUPAS.size())
		_aplicar_personagem()
	elif linha == "estilo_chapeu":
		personagem["estilo_chapeu"] = wrapi(
			int(personagem["estilo_chapeu"]) + dir, 0, PERS_CHAPEUS.size())
		_aplicar_personagem()
	elif linha == "acessorio":
		personagem["acessorio"] = wrapi(int(personagem["acessorio"]) + dir,
			0, PERS_ACESSORIOS.size())
	else:
		personagem[linha] = wrapi(int(personagem[linha]) + dir,
			0, PERS_CORES[linha].size())
		_aplicar_personagem()
	som.tocar("clique", 1.2, -6.0)

func _abrir_criar() -> void:
	_pers_backup = personagem.duplicate()
	criar_foco = 0
	state = "criar"
	nome_edit.text = str(personagem["nome"])
	nome_edit.visible = true
	_som_extra("menu_abrir")

func _fechar_criar(salvar: bool) -> void:
	if salvar:
		if str(personagem["nome"]).strip_edges() == "":
			personagem["nome"] = PERS_NOMES[randi() % PERS_NOMES.size()]
		personagem["criado"] = true
		_save()
		_som_extra("confirmar")
		_show_msg("Personagem salvo: " + _nome_mago() + "!")
	else:
		personagem = _pers_backup.duplicate()
		_aplicar_personagem()
		_som_extra("voltar")
	nome_edit.visible = false
	nome_edit.release_focus()
	state = "title"

func _criar_linha_rect(i: int) -> Rect2:
	return Rect2(500, 84 + i * 46, 580, 42)

func _criar_btn_rect(i: int) -> Rect2:
	# 0 aleatorio, 1 classico, 2 salvar, 3 voltar
	return Rect2(500 + i * 148, 548, 136, 52)

func _tap_criar(m: Vector2) -> void:
	# sortear nome (dado)
	if Rect2(956, 84, 112, 42).has_point(m):
		criar_foco = 0
		_sortear_nome()
		return
	for i in range(1, PERS_LINHAS.size()):
		var linha: String = PERS_LINHAS[i]
		var r := _criar_linha_rect(i)
		if not r.has_point(m):
			continue
		criar_foco = i
		if linha in ["modelo", "roupa", "estilo_chapeu", "acessorio"]:
			_mudar_pers(linha, -1 if m.x < r.get_center().x else 1)
			return
		# amostras de cor clicaveis a direita do rotulo
		for k in PERS_CORES[linha].size():
			var centro := Vector2(684 + k * 48, r.get_center().y)
			if m.distance_to(centro) < 24.0:
				personagem[linha] = k
				_aplicar_personagem()
				som.tocar("clique", 1.2, -6.0)
				return
		_mudar_pers(linha, -1 if m.x < r.get_center().x else 1)
		return
	for b in 4:
		if _criar_btn_rect(b).has_point(m):
			match b:
				0:
					_personagem_aleatorio()
				1: # classico: volta ao Modelo 1
					_aplicar_modelo(0)
					_aplicar_personagem()
					som.tocar("clique", 1.1, -6.0)
				2:
					_fechar_criar(true)
				3:
					_fechar_criar(false)
			return

func _aplicar_layout_touch() -> void:
	# posicao dos controles de toque (normal ou invertida), salva em opcoes
	if bool(_op("touch_invertido")):
		joy_center = Vector2(VIEW_W - 150, VIEW_H - 140)
		aim_center = Vector2(150, VIEW_H - 140)
		jump_btn = Vector2(315, VIEW_H - 105)
	else:
		joy_center = Vector2(150, VIEW_H - 140)
		aim_center = Vector2(VIEW_W - 150, VIEW_H - 140)
		jump_btn = Vector2(VIEW_W - 315, VIEW_H - 105)
	joy_knob = Vector2.ZERO
	aim_knob = Vector2.ZERO

func _up(id: String) -> int:
	return int(upgrades.get(id, 0))

func _apply_upgrades() -> void:
	p_hp_max = _dif("vida_jogador") + 30.0 * _up("vida")

func _dano_mult() -> float:
	return 1.0 + 0.18 * _up("dano")

func _power_unlocked(i: int) -> bool:
	if modo_testador:
		return true
	# "desbloqueio" = mundo cuja fase-marco precisa ser vencida
	var req: int = Powers.LIST[i]["desbloqueio"]
	return req < 0 or unlocked > Levels.marco_do_mundo(req)

# ---------------- dificuldade (FACIL / MEDIO / DIFICIL) ----------------
var dificuldade_foco := 1

func _dificuldade() -> int:
	return clampi(int(opcoes.get("dificuldade", 1)), 0, 2)

func _dif(chave: String) -> float:
	return float(DIFICULDADES[_dificuldade()][chave])

func _nome_dificuldade() -> String:
	return str(DIFICULDADES[_dificuldade()]["nome"])

func _recompensa_mult() -> float:
	return _dif("recompensa") * (2.0 if modo_eclipse else 1.0)

func _escolher_dificuldade(i: int) -> void:
	opcoes["dificuldade"] = clampi(i, 0, 2)
	opcoes["dificuldade_escolhida"] = true
	dificuldade_foco = _dificuldade()
	_apply_upgrades()
	_save()
	_som_extra("confirmar")
	_show_msg("Dificuldade: " + _nome_dificuldade())
	state = "title"

func _dificuldade_card_rect(i: int) -> Rect2:
	return Rect2(96 + i * 336, 218, 312, 252)

# ---------------- idioma (PT padrao / EN / ES) ----------------
var idioma_foco := 0

func _idioma() -> int:
	return clampi(int(opcoes.get("idioma", 0)), 0, 2)

func _tr(t: String) -> String:
	# traduz a interface inteira: frase exata ou glossario de trechos
	var idm := _idioma()
	if idm == 0 or t == "":
		return t
	if I18n.EXATAS.has(t):
		return str(I18n.EXATAS[t][idm - 1])
	var r := t
	for par in I18n.GLOSSARIO:
		if str(par[0]) in r:
			r = r.replace(str(par[0]), str(par[idm]))
	return r

func _escolher_idioma(i: int) -> void:
	opcoes["idioma"] = clampi(i, 0, 2)
	idioma_foco = _idioma()
	_largura_cache.clear()
	nome_edit.placeholder_text = _tr("Digite o nome...")
	_save()
	_som_extra("confirmar")
	_show_msg("Idioma: " + I18n.IDIOMAS[_idioma()])
	state = "title"

func _idioma_card_rect(i: int) -> Rect2:
	return Rect2(96 + i * 336, 218, 312, 252)

# ---------------- varinha UNICA: ponta = origem da magia ----------------
# O sprite original tinha uma varinha desenhada E o codigo desenhava
# outra (duas varinhas, uma cruzando o rosto). A do sprite e apagada
# na textura gerada (_aplicar_personagem); fica so esta, na mao, e
# TODO projetil nasce na ponta/gema dela.
func _gema_foto(dir: Vector2 = Vector2.ZERO) -> Vector2:
	# gema da varinha da foto GIRADA com o braco para a mira: a magia
	# nasce exatamente na gema em qualquer angulo (frente/cima/baixo)
	var d: Vector2 = dir if dir.length() > 0.01 else _direcao_mira()
	return _ombro_mundo() + _vetor_ombro_gema(d)

func _mao_varinha() -> Vector2:
	return _gema_foto()

func _ponta_varinha(dir: Vector2) -> Vector2:
	# toda magia nasce na gema da varinha, com o braco girado p/ a mira
	return _gema_foto(dir)

func _direcao_mira() -> Vector2:
	if touch_mode:
		return touch_aim.normalized() if touch_aim.length() > 0.01 \
			else Vector2(p_facing, 0)
	var om := _ombro_mundo()
	var dm: Vector2 = (get_global_mouse_position() + Vector2(camera_x, 0)) - om
	return dm.normalized() if dm.length() > 8.0 else Vector2(p_facing, 0)

# ---------------- moto voadora (arte em codigo, cacheada) ----------------
func _gerar_textura_moto() -> void:
	# moto com sidecar desenhada uma vez (256x144); no jogo = 1 desenho
	var img := Image.create(256, 144, false, Image.FORMAT_RGBA8)
	var cont := Color(0.05, 0.04, 0.10)
	var corpo := Color(0.42, 0.14, 0.22)
	var corpo2 := Color(0.56, 0.20, 0.30)
	# sidecar (atras/baixo) com item dentro: pocao verde visivel
	_elipse(img, 62, 104, 44, 24, cont)
	_elipse(img, 62, 102, 42, 22, Color(0.24, 0.36, 0.48))
	_elipse(img, 62, 96, 34, 14, Color(0.32, 0.48, 0.62))
	_elipse(img, 52, 88, 10, 12, Color(0.35, 0.95, 0.45)) # pocao no sidecar
	_px(img, 48, 72, 8, 8, Color(0.55, 0.38, 0.20))
	_elipse(img, 78, 90, 9, 9, Color(0.55, 0.92, 1.0)) # cristal
	_elipse(img, 62, 126, 17, 17, cont) # roda do sidecar
	_elipse(img, 62, 126, 11, 11, Color(0.55, 0.58, 0.68))
	# rodas da moto
	for rx in [118, 216]:
		_elipse(img, rx, 118, 25, 25, cont)
		_elipse(img, rx, 118, 17, 17, Color(0.16, 0.16, 0.22))
		_elipse(img, rx, 118, 8, 8, Color(0.75, 0.78, 0.88))
		for k in 4:
			var a := float(k) * PI / 4.0
			_linha_px(img, Vector2(rx, 118) - Vector2(cos(a), sin(a)) * 15.0,
				Vector2(rx, 118) + Vector2(cos(a), sin(a)) * 15.0, 4,
				Color(0.65, 0.68, 0.78))
	# corpo/tanque/assento
	_tri(img, Vector2(108, 104), Vector2(150, 66), Vector2(196, 78), cont)
	_tri(img, Vector2(112, 100), Vector2(150, 70), Vector2(192, 80), corpo)
	_elipse(img, 166, 72, 30, 15, corpo2) # tanque
	_px(img, 118, 58, 52, 13, Color(0.30, 0.18, 0.10)) # assento de couro
	_px(img, 118, 58, 52, 5, Color(0.45, 0.28, 0.16))
	_elipse(img, 150, 96, 20, 16, Color(0.55, 0.58, 0.68)) # motor
	_elipse(img, 150, 96, 12, 10, Color(0.35, 0.38, 0.48))
	_linha_px(img, Vector2(196, 80), Vector2(216, 118), 9, Color(0.65, 0.68, 0.78)) # garfo
	_linha_px(img, Vector2(192, 72), Vector2(176, 48), 8, Color(0.25, 0.20, 0.18)) # guidao
	_linha_px(img, Vector2(176, 48), Vector2(160, 44), 7, Color(0.25, 0.20, 0.18))
	_elipse(img, 204, 66, 13, 13, cont) # farol
	_elipse(img, 206, 66, 10, 10, Color(1, 0.92, 0.55))
	_elipse(img, 209, 63, 4, 4, Color.WHITE)
	_linha_px(img, Vector2(128, 104), Vector2(84, 116), 10, Color(0.55, 0.58, 0.68)) # escapamento
	_px(img, 70, 110, 18, 12, Color(0.75, 0.78, 0.88))
	_px(img, 138, 50, 34, 8, Color(1, 0.78, 0.30)) # faixa dourada
	tex_moto = ImageTexture.create_from_image(img)

func _draw_moto(centro: Vector2, escala: float, flip: bool,
		rot: float = 0.0) -> void:
	# textura cacheada + farol/rastro animados por cima (barato)
	var dir_f := -1.0 if flip else 1.0
	var farol := centro + Vector2(78.0 * escala * dir_f, -8.0 * escala).rotated(rot)
	draw_circle(farol, 30.0 * escala, Color(1, 0.92, 0.55, 0.20))
	draw_colored_polygon(PackedVector2Array([farol,
		farol + Vector2(120.0 * escala * dir_f, -26.0 * escala).rotated(rot),
		farol + Vector2(120.0 * escala * dir_f, 30.0 * escala).rotated(rot)]),
		Color(1, 0.92, 0.55, 0.10))
	draw_set_transform(centro + shake_off, rot,
		Vector2(-escala if flip else escala, escala))
	if tex_moto != null:
		draw_texture_rect(tex_moto, Rect2(-128, -92, 256, 144), false)
	draw_set_transform(shake_off, 0, Vector2.ONE)

func _gerar_textura_hipogrifo() -> void:
	# hipogrifo desenhado em codigo, cacheado (256x160): cabeca/bico de
	# aguia, corpo de cavalo, patas dianteiras com garras, cauda, sela
	var img := Image.create(256, 160, false, Image.FORMAT_RGBA8)
	var cont := Color(0.10, 0.08, 0.14)
	var pelo := Color(0.62, 0.48, 0.36)
	var pelo2 := Color(0.74, 0.60, 0.46)
	var pena := Color(0.92, 0.90, 0.84)
	# cauda de cavalo fluindo
	for k in 5:
		_linha_px(img, Vector2(52, 82), Vector2(8 + k * 5, 118 + k * 6), 9,
			Color(0.36, 0.24, 0.16))
	# patas traseiras de cavalo (galope)
	_linha_px(img, Vector2(70, 104), Vector2(44, 138), 15, pelo)
	_linha_px(img, Vector2(44, 138), Vector2(58, 150), 11, pelo2)
	_px(img, 54, 146, 16, 8, cont)
	_linha_px(img, Vector2(88, 108), Vector2(72, 142), 15, pelo2)
	_px(img, 68, 140, 16, 8, cont)
	# corpo de cavalo
	_elipse(img, 118, 88, 68, 34, cont)
	_elipse(img, 118, 86, 66, 32, pelo)
	_elipse(img, 104, 78, 44, 20, pelo2)
	for k in 4: # manchas
		_elipse(img, 76 + k * 26, 92 + (k % 2) * 10, 10, 7, Color(0.52, 0.38, 0.27))
	# sela com manta roxa e dourada (onde o mago monta)
	_px(img, 104, 52, 52, 12, Color(0.38, 0.20, 0.55))
	_px(img, 104, 52, 52, 4, Color(1, 0.78, 0.30))
	_px(img, 112, 62, 36, 16, Color(0.46, 0.28, 0.16))
	# pescoco de penas + cabeca de aguia
	_linha_px(img, Vector2(168, 78), Vector2(196, 44), 34, pena)
	for k in 4:
		_linha_px(img, Vector2(162 + k * 8, 84), Vector2(188 + k * 6, 52), 4,
			Color(0.78, 0.76, 0.70))
	_elipse(img, 206, 38, 24, 20, cont)
	_elipse(img, 206, 37, 22, 18, pena)
	_tri(img, Vector2(222, 32), Vector2(254, 44), Vector2(220, 52), Color(1, 0.72, 0.22)) # bico
	_tri(img, Vector2(238, 40), Vector2(254, 44), Vector2(240, 52), Color(0.92, 0.58, 0.16))
	_elipse(img, 210, 34, 5, 6, Color(0.12, 0.08, 0.06)) # olho
	_elipse(img, 212, 32, 2, 2, Color.WHITE)
	_linha_px(img, Vector2(198, 26), Vector2(216, 30), 5, Color(0.55, 0.42, 0.28)) # sobrancelha
	for k in 3: # crista de penas
		_tri(img, Vector2(188 + k * 8, 24), Vector2(198 + k * 8, 24),
			Vector2(188 + k * 6, 6), pena)
	# patas dianteiras com garras de aguia (esticadas p/ frente)
	_linha_px(img, Vector2(164, 102), Vector2(202, 124), 14, Color(0.92, 0.72, 0.30))
	_linha_px(img, Vector2(150, 108), Vector2(184, 136), 14, Color(0.85, 0.64, 0.24))
	for gx in [202, 184]:
		var gy := 124 if gx == 202 else 136
		for k in 3:
			_tri(img, Vector2(gx + k * 8, gy), Vector2(gx + 7 + k * 8, gy + 4),
				Vector2(gx + 14 + k * 8, gy + 12), cont)
	tex_hipogrifo = ImageTexture.create_from_image(img)

func _draw_hipogrifo(centro: Vector2, escala: float, flip: bool,
		rot: float = 0.0) -> void:
	# corpo cacheado + asas grandes BATENDO desenhadas por cima
	var dir_f := -1.0 if flip else 1.0
	var bate: float = sin(time * 7.5) # batida de asa
	for lado_asa in [0, 1]:
		var atras: bool = lado_asa == 0
		var base := centro + Vector2(dir_f * (6.0 if atras else 26.0) * escala,
			-34.0 * escala).rotated(rot)
		var ponta := base + Vector2(dir_f * -118.0 * escala,
			(-86.0 - bate * 52.0) * escala * (0.82 if atras else 1.0)).rotated(rot)
		var meio := base + Vector2(dir_f * -52.0 * escala,
			(-58.0 - bate * 34.0) * escala).rotated(rot)
		var cor_asa := Color(0.72, 0.64, 0.58) if atras else Color(0.88, 0.82, 0.74)
		draw_colored_polygon(PackedVector2Array([base, meio, ponta,
			ponta + Vector2(dir_f * 34.0 * escala, 30.0 * escala).rotated(rot),
			base + Vector2(dir_f * -18.0 * escala, 16.0 * escala).rotated(rot)]),
			cor_asa)
		for k in 4: # penas da ponta
			var fp := ponta.lerp(base, float(k) / 5.0)
			draw_line(fp, fp + Vector2(dir_f * -16.0 * escala,
				(20.0 + bate * 10.0) * escala).rotated(rot),
				cor_asa.darkened(0.18), 5.0 * escala, true)
	draw_set_transform(centro + shake_off, rot,
		Vector2(-escala if flip else escala, escala))
	if tex_hipogrifo != null:
		draw_texture_rect(tex_hipogrifo, Rect2(-128, -104, 256, 160), false)
	draw_set_transform(shake_off, 0, Vector2.ONE)

# ---------------- fase (montada do template curado) ----------------
func _build_level() -> void:
	var f: Dictionary = fase_atual()
	var tpl: Dictionary = f["tpl"]
	world_w = float(f["largura"])
	arena_x = float(f["arena_x"])
	respiro_x = float(f["respiro_x"])
	grounds.clear()
	for g in tpl["chaos"]:
		grounds.append(Rect2(float(g[0]), GROUND_Y, float(g[1]), 140))
	platforms.clear()
	for pl in tpl["plats"]:
		platforms.append(Rect2(float(pl[0]), float(pl[1]), float(pl[2]), 18))
	# inimigos iniciais (nunca no respiro nem na arena) + encontros
	# desenhados por trecho (v4.4.0): pontos do template, pontos entre
	# eles, atiradores/voadores nas plataformas e elites deterministicos.
	# Densidade escala com pressao da fase e dificuldade.
	enemies.clear()
	defesa = {}
	aneis_voo.clear()
	obstaculos_voo.clear()
	var mix: Array = f["inimigos"]
	var spots: Array = tpl["inimigos"]
	var estrutura: String = str(f.get("estrutura", "emboscada"))
	var densidade: float = _dif("densidade") * float(f.get("pressao", 1.0))
	var rng_enc := RandomNumberGenerator.new()
	rng_enc.seed = int(f["semente"]) + 991
	var contador_spawn := 0
	for i in spots.size():
		var x := float(spots[i])
		if x > respiro_x - 260.0:
			continue
		var tipo: String = mix[i % mix.size()]
		contador_spawn += 1
		_spawn(tipo, x, _y_do_tipo(tipo), _elite_deterministico(contador_spawn, estrutura))
		# companheiro de encontro: pares combinados (chao + voador/atirador)
		if rng_enc.randf() < 0.62 * densidade and x + 190.0 < respiro_x - 300.0:
			var tipo2: String = mix[(i + 3) % mix.size()]
			contador_spawn += 1
			_spawn(tipo2, x + rng_enc.randf_range(150.0, 230.0),
				_y_do_tipo(tipo2), _elite_deterministico(contador_spawn, estrutura))
	# fases longas: encontros extras nos vaos entre os pontos do
	# template (conteudo no caminho, nao chao vazio)
	var fator_longa: float = float(f.get("fator_longa", 1.0))
	if fator_longa > 1.0:
		for i in spots.size() - 1:
			var xm: float = (float(spots[i]) + float(spots[i + 1])) * 0.5
			if xm > respiro_x - 320.0 or xm < 620.0:
				continue
			if rng_enc.randf() < 0.85 * densidade:
				var tipo_m: String = mix[(i + 1) % mix.size()]
				contador_spawn += 1
				_spawn(tipo_m, xm, _y_do_tipo(tipo_m),
					_elite_deterministico(contador_spawn, estrutura))
	# plataformas com guardiao (estrutura plataformas/subida/ponte ou sorte)
	var plats_altas_enc: Array = []
	for pl in platforms:
		if pl.position.y < GROUND_Y - 40.0 and pl.position.x < respiro_x - 320.0:
			plats_altas_enc.append(pl)
	for i in plats_altas_enc.size():
		var chance: float = 0.30
		if estrutura in ["plataformas", "subida", "ponte"]:
			chance = 0.62
		if rng_enc.randf() < chance * densidade:
			var pr: Rect2 = plats_altas_enc[i]
			var tipo_p: String = mix[(i + 5) % mix.size()]
			contador_spawn += 1
			_spawn(tipo_p, pr.get_center().x,
				pr.position.y if _eh_terrestre(tipo_p) else _y_do_tipo(tipo_p),
				_elite_deterministico(contador_spawn, estrutura))
	# mini-chefe no meio da fase (nao trava o avanco: da pra passar correndo)
	mini_chefe_pos = Vector2.ZERO
	if estrutura == "mini_chefe" or int(f["pos"]) % 4 == 3 \
			or fator_longa >= 1.45:
		var tipo_mini: String = mix[mix.size() - 1]
		if "Cão de Três Cabeças" in str(f["boss"]):
			tipo_mini = "cao_tres_cabecas"
		elif "Basilisco" in str(f["boss"]):
			tipo_mini = "basilisco"
		elif "Dragão" in str(f["boss"]):
			tipo_mini = "dragao"
		var x_mini: float = clampf(world_w * 0.56, 900.0, respiro_x - 520.0)
		mini_chefe_pos = Vector2(x_mini, _y_do_tipo(tipo_mini))
		_spawn(tipo_mini, x_mini, _y_do_tipo(tipo_mini), true, true)
	# circulo de defesa / sala de ondas opcional com recompensa (sem trava)
	if estrutura in ["defesa", "ondas_opcional"]:
		defesa = {"x": clampf(world_w * 0.46, 850.0, respiro_x - 700.0),
			"ativa": false, "onda": 0, "t": 0.0, "feita": false,
			"tipo": estrutura}
	# ondas roteirizadas por gatilho: mais bichos, dos dois lados as vezes
	ondas.clear()
	for oi in tpl["ondas"].size():
		var o: Array = tpl["ondas"][oi]
		var quantos: int = maxi(2, int(round(float(o[1]) * 1.6 * densidade)))
		ondas.append({"gatilho": float(o[0]), "quantos": quantos,
			"dx": float(o[2]), "feita": false,
			"dois_lados": estrutura == "emboscada" or oi == 1})
	if fator_longa > 1.0:
		ondas.append({"gatilho": world_w * 0.62,
			"quantos": maxi(2, int(round(3.0 * densidade))),
			"dx": 520.0, "feita": false, "dois_lados": true})
	# zonas do elemento do mundo (posicoes deterministicas sobre o chao)
	zonas.clear()
	var elemento: String = f["elemento"]
	if elemento in ["teia", "runa", "espinhos", "lava"]:
		var rng_z := RandomNumberGenerator.new()
		rng_z.seed = int(f["semente"]) + 31
		for frac in [0.18, 0.34, 0.50, 0.66, 0.80]:
			var zx: float = world_w * frac + rng_z.randf_range(-90.0, 90.0)
			if _chao_em(zx + 45.0) and zx < respiro_x - 320.0:
				zonas.append({"x": zx, "w": 118.0, "tipo": elemento})
	# itens (v4.4.0): cura ESCASSA e conquistada (plataforma arriscada ou
	# recompensa), municao curta, vassoura so em fase especifica com
	# trecho de voo desenhado -- nunca garantida nem colada no chefao.
	pickups.clear()
	var plats_altas: Array = []
	for pl in platforms:
		if pl.position.y < GROUND_Y - 40.0:
			plats_altas.append(pl)
	var tipos_item: Array = ["municao"]
	if int(f["idx"]) % 3 == 1 or _dificuldade() == 0:
		tipos_item.append("vida")
	tipos_item.append(["pocao", "energia", "escudo", "municao"][int(f["idx"]) % 4])
	for i in mini(tipos_item.size(), plats_altas.size()):
		var pr: Rect2 = plats_altas[[3, 1, 5][i] % plats_altas.size()]
		pickups.append({"tipo": tipos_item[i],
			"pos": Vector2(pr.get_center().x, pr.position.y - 42.0)})
	# respiro: municao garantida, cura so no FACIL (no resto, a fogueira
	# do checkpoint e a cura -- ver CURA_RESPIRO)
	if fator_longa > 1.0:
		# fase longa: suprimento no meio (pocao/energia/municao, sem
		# cura cheia de graca) para nao virar impossivel nem facil
		pickups.append({"tipo": "pocao",
			"pos": Vector2(world_w * 0.48, GROUND_Y - 46.0)})
		pickups.append({"tipo": "energia",
			"pos": Vector2(world_w * 0.68, GROUND_Y - 46.0)})
		pickups.append({"tipo": "municao",
			"pos": Vector2(world_w * 0.30, GROUND_Y - 46.0)})
	pickups.append({"tipo": "municao", "pos": Vector2(respiro_x - 60.0, GROUND_Y - 46.0)})
	if _dificuldade() == 0:
		pickups.append({"tipo": "vida", "pos": Vector2(respiro_x + 70.0, GROUND_Y - 46.0)})
	if bool(f.get("tem_vassoura", false)) and not plats_altas.is_empty():
		# vassoura no primeiro terco, em plataforma alta: recompensa, e o
		# voo vira trecho proprio (aneis + obstaculos + voadores)
		var pr_v: Rect2 = plats_altas[1 % plats_altas.size()]
		var pos_v := Vector2(pr_v.get_center().x, pr_v.position.y - 52.0)
		var eh_moto: bool = bool(f.get("tem_moto", false))
		var tipo_veiculo: String = str(f.get("veiculo_fase", ""))
		if tipo_veiculo == "":
			tipo_veiculo = "moto" if eh_moto else "vassoura"
		pickups.append({"tipo": tipo_veiculo, "pos": pos_v})
		# itens coletaveis no trecho de voo (recompensa, nao cura infinita)
		pickups.append({"tipo": "pocao", "pos": pos_v + Vector2(760, -190)})
		pickups.append({"tipo": "energia", "pos": pos_v + Vector2(1420, -150)})
		pickups.append({"tipo": "escudo", "pos": pos_v + Vector2(2080, -190)})
		for k in 6:
			aneis_voo.append({"pos": Vector2(pos_v.x + 420.0 + k * 330.0,
				235.0 + sin(float(k) * 1.25) * 95.0), "pego": false})
		for k in 4:
			obstaculos_voo.append({"pos": Vector2(pos_v.x + 600.0 + k * 470.0,
				300.0 + cos(float(k) * 1.7) * 110.0)})
		var voadores: Array = ["bat", "coruja_eclipse", "livro_voador",
			"aguia_gelo", "bruxa_voadora", "ghost"]
		for k in 3:
			var tv: String = voadores[(int(f["mundo"]) + k) % voadores.size()]
			if tv in mix or tv == "bat" or tv == "ghost":
				_spawn(tv, pos_v.x + 750.0 + k * 620.0, 250.0 + k * 35.0)
	# cristais: fileiras no chao, arcos sobre buracos, pontos nas plataformas
	crystals.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f["semente"])
	for g in grounds:
		var x: float = g.position.x + 320.0
		while x < g.position.x + g.size.x - 160.0 and x < respiro_x:
			for k in 3:
				crystals.append({"pos": Vector2(x + k * 62.0, GROUND_Y - 72.0),
					"grande": false, "t": rng.randf() * 6.0})
			x += 780.0
	for i in range(grounds.size() - 1):
		var fim: float = grounds[i].position.x + grounds[i].size.x
		var ini: float = grounds[i + 1].position.x
		if ini - fim > 40.0:
			for k in 3:
				var t := float(k + 1) / 4.0
				crystals.append({"pos": Vector2(lerpf(fim, ini, t),
					GROUND_Y - 84.0 - sin(t * PI) * 46.0),
					"grande": false, "t": rng.randf() * 6.0})
	for pr in plats_altas:
		crystals.append({"pos": Vector2(pr.get_center().x, pr.position.y - 46.0),
			"grande": false, "t": rng.randf() * 6.0})
	# segredo: visivel desde o inicio, atras da grade; alavanca depois
	var seg: Array = tpl["segredo"]
	segredo_pos = Vector2(float(seg[0]), float(seg[1]))
	grade_aberta = false
	alavanca_pos = Vector2(float(tpl["alavanca"]), GROUND_Y)
	alavanca_usada = false
	portal_ativo = false
	portal_cd = 0.0
	crystals.append({"pos": segredo_pos, "grande": true, "t": 0.0})
	crystals_total = crystals.size()
	crystals_got = 0
	secret_got = false
	curou_na_fase = false
	# checkpoints do template + respiro pre-chefao
	checkpoints_fase.clear()
	for cx in tpl["checkpoints"]:
		checkpoints_fase.append(float(cx))
	if fator_longa > 1.0:
		checkpoints_fase.append(world_w * 0.5)
	checkpoints_fase.append(respiro_x)
	checkpoints_fase.sort()
	checkpoint_idx = -1
	# placas: sala-aula do mundo/poder novo + respiro
	placas.clear()
	placas.append({"x": 300.0, "texto": _texto_placa_inicial(f)})
	placas.append({"x": respiro_x - 40.0,
		"texto": "Respiro: a fogueira cura um pouco. O chefão " + str(f["boss"]).split(",")[0] + " espera adiante!"})
	if estrutura == "mini_chefe" or mini_chefe_pos != Vector2.ZERO:
		placas.append({"x": maxf(mini_chefe_pos.x - 520.0, 420.0),
			"texto": "Mini-chefe adiante! Dá pra passar correndo... se conseguir."})
	if not defesa.is_empty():
		placas.append({"x": maxf(float(defesa["x"]) - 420.0, 420.0),
			"texto": "Círculo roxo: defesa opcional. Aguente as ondas e ganhe recompensa!"})
	if bool(f.get("tem_vassoura", false)):
		placas.append({"x": 620.0,
			"texto": "Tem um hipogrifo escondido no alto nesta fase. Voe pelos anéis!"
				if str(f.get("veiculo_fase", "")) == "hipogrifo" else
				("Tem moto voadora escondida no alto nesta fase. Voe pelos anéis!"
				if bool(f.get("tem_moto", false)) else
				"Tem vassoura escondida no alto nesta fase. Voe pelos anéis!")})
	# chefao proprio da fase
	var boss_hp: float = float(f["boss_hp"]) * _dif("hp_chefe") \
		* (1.65 if modo_eclipse else 1.0)
	boss = {"pos": Vector2(arena_x + 540.0, GROUND_Y), "hp": boss_hp, "hp_max": boss_hp,
		"vel": Vector2.ZERO, "t": 0.0, "dir": -1, "ground": true, "hit_t": 0.0,
		"fase": "persegue", "ataque": "", "tele_t": 0.0, "tele_total": 0.95,
		"alvo_x": 0.0, "enfureceu": false, "padrao": f["padrao"], "padrao_i": 0,
		"reforcos_usados": 0, "chuva_xs": [], "estado_t": 0.0, "cadeia": 0,
		"escudo": bool(f.get("boss_escudo", false)), "bloqueio_cd": 0.0}
	boss_active = false
	boss_defeated = false

func _eh_terrestre(tipo: String) -> bool:
	return tipo in ["spider", "knight", "lobo_musgo", "bruxa_mercado",
		"espantalho", "armadura_oca", "esqueleto", "escorpiao_ouro",
		"yeti", "cultista", "golem_lava", "cao_tres_cabecas", "basilisco"]

func _y_do_tipo(tipo: String) -> float:
	match tipo:
		"bat", "coruja_eclipse", "aguia_gelo", "bruxa_voadora":
			return 270.0
		"dragao":
			return 300.0
		"peixe_menor", "homem_peixe", "polvo", "demonio_fogo":
			return 400.0
		"ghost", "livro_voador":
			return 350.0
	return GROUND_Y

func _elite_deterministico(n: int, estrutura: String) -> bool:
	# elite ocasional e previsivel: ~1 a cada 6, mais na cacada/dificil
	var passo := 6
	if estrutura == "cacada":
		passo = 4
	if _dificuldade() == 2:
		passo = maxi(passo - 1, 3)
	return n % passo == 0

func _chao_em(x: float) -> bool:
	for g in grounds:
		if x > g.position.x + 10.0 and x < g.position.x + g.size.x - 10.0:
			return true
	return false

func _texto_placa_inicial(f: Dictionary) -> String:
	# sala-aula curta: poder novo (fase logo apos um marco), elemento do
	# mundo na 1a fase dele, ou dica do chefe
	var idx: int = int(f["idx"])
	for i in Powers.LIST.size():
		var req: int = int(Powers.LIST[i]["desbloqueio"])
		if req >= 0 and idx == Levels.marco_do_mundo(req) + 1:
			return "Poder novo: " + str(Powers.LIST[i]["nome"]) + " (tecla " 				+ str(Powers.LIST[i]["tecla"]) + ")! Teste nos inimigos daqui."
	if int(f["pos"]) == 0:
		match str(f["elemento"]):
			"teia":
				return "Teias no chão desaceleram você. Pule por cima!"
			"telhado":
				return "Use os telhados e plataformas: tem cristal e segredo no alto."
			"runa":
				return "Runas no chão são trampolins arcanos: pise e voe!"
			"espinhos":
				return "Cuidado: espinhos no chão machucam. Pule por cima!"
			"gelo":
				return "Gelo escorrega e o vento empurra. Luz espanta fantasma; gelo não!"
			"lava":
				return "Lava no chão queima! Pule por cima e não pare."
	if idx == 0:
		return "Ande, pule, mire e atire. A Luz (tecla 3) espanta aranha e fantasma!"
	if bool(f.get("boss_escudo", false)):
		return "Chefão de escudo: " + str(f["boss"]).split(",")[0] \
			+ " bloqueia de frente (BLOQUEIO). Acerte pelas costas, por cima ou no ABERTO!"
	return "Chefão desta fase: " + str(f["boss"]).split(",")[0] + ". Observe o aviso vermelho!"

func _spawn(tipo: String, x: float, y: float, elite: bool = false,
		mini_chefe: bool = false) -> void:
	var f: Dictionary = fase_atual()
	var dados: Dictionary = CRIATURAS.get(tipo, CRIATURAS["spider"])
	var hp: float = float(dados["hp"]) * float(f["escala_hp"]) \
		* _dif("hp_inimigo") * (1.55 if modo_eclipse else 1.0)
	var escala := 1.0
	if elite:
		hp *= 2.2
		escala = 1.32
	if mini_chefe:
		hp *= 4.2
		escala = 1.68
	# variante do mundo: tinta propria (identidade sem binario)
	var tinta: Color = [Color(1, 1, 1), Color(1.1, 0.92, 0.85),
		Color(0.88, 0.94, 1.15), Color(0.92, 1.12, 0.95),
		Color(0.9, 1.05, 1.15), Color(1.15, 0.85, 0.85)][int(f["mundo"])]
	if elite:
		tinta = Color(1.25, 1.05, 0.55)
	enemies.append({"tipo": tipo, "pos": Vector2(x, y), "hp": hp, "hp_max": hp,
		"t": randf() * 10.0, "dir": -1, "flee": 0.0, "slow": 0.0, "base_y": y,
		"base_x": x, "hit_t": 0.0, "estado": "patrulha", "estado_t": 0.0,
		"cd": randf_range(0.35, 1.1), "tinta": tinta, "kb": Vector2.ZERO,
		"elite": elite, "mini_chefe": mini_chefe, "escala": escala,
		"reviveu": false, "invocacoes": 0, "defesa": false, "cabeca": 0, "olhar_t": 0.0,
		"dano_contato": float(dados["dano"]) * float(f.get("escala_dano", 1.0))
			* _dif("dano_inimigo") * (1.5 if elite else 1.0)
			* (1.8 if mini_chefe else 1.0)})

func start_game(missao: int = 0) -> void:
	relampago_prox = randf_range(2.5, 6.0)
	relampago_t = 0.0
	trovao_t = -1.0
	mission_idx = clampi(missao, 0, Levels.TOTAL_FASES - 1)
	if not _fase_liberada(mission_idx):
		_show_msg("Fase bloqueada! Complete a anterior.")
		_som_extra("cadeado")
		return
	state = "play"
	select_mundo = int(fase_atual()["mundo"])
	_som_mundo(select_mundo) # transicao/banner: fora do gameplay quente
	_som_intensidade(0)
	select_foco = mission_idx
	_apply_upgrades()
	score = 0
	lives = 3
	p_hp = p_hp_max
	mission_time = 0.0
	deaths = 0
	combo = 0
	combo_t = 0.0
	combo_best = 0
	checkpoint = Vector2(140, GROUND_Y)
	p_pos = checkpoint
	p_vel = Vector2.ZERO
	flying = 0.0
	veiculo = "vassoura"
	escudo_t = 0.0
	petrificado_t = 0.0
	rastros_lava.clear()
	vassoura_inclina = 0.0
	special_meter = 0.0
	power_idx = 0
	ammo.clear()
	for p in Powers.LIST:
		ammo.append(p["municao"])
	shots.clear()
	enemy_shots.clear()
	particles.clear()
	popups.clear()
	corpses.clear()
	plat_state.clear()
	p_kb = Vector2.ZERO
	_build_level()
	hp_ghost = p_hp
	boss_ghost = 0.0
	boss_bar_t = 0.0
	afterimages.clear()
	trauma = 0.0
	var f: Dictionary = fase_atual()
	_banner("Fase " + str(mission_idx + 1) + " · " + str(f["nome_curto"]),
		str(f["mundo_nome"]) + " — Chefão: " + str(f["boss"]).split(",")[0])

func _show_msg(t: String) -> void:
	msg = t
	msg_t = 3.2

func _banner(titulo: String, sub: String = "") -> void:
	banner_titulo = titulo
	banner_sub = sub
	banner_t = 2.4

func _popup(pos: Vector2, text: String, color: Color, size: int = 34) -> void:
	popups.append({"pos":pos, "text":text, "color":color, "t":0.9, "size":size})

func _burst(pos: Vector2, color: Color, n: int = 14, speed: float = 260.0) -> void:
	var teto := 150 if qualidade_leve else 300
	if particles.size() >= teto:
		return
	n = mini(n, teto - particles.size())
	if particles.size() > 420: # teto de performance (web)
		particles = particles.slice(particles.size() - 300)
	for i in n:
		var a := randf() * TAU
		particles.append({"pos":pos, "vel":Vector2(cos(a), sin(a)) * speed * randf_range(0.3, 1.0),
			"t":randf_range(0.3, 0.8), "color":color, "r":randf_range(2.0, 5.0)})

func _shake(mag: float, dur: float = 0.25) -> void:
	# trauma ao quadrado: evento pequeno mal mexe, evento grande explode
	if bool(_op("reduzir_shake")):
		mag *= 0.22
	shake_mag = maxf(shake_mag, mag)
	shake_t = maxf(shake_t, dur)
	trauma = minf(1.0, maxf(trauma, mag / 13.0))

func _hitstop(ms: int) -> void:
	if bool(_op("reduzir_flash")):
		ms = mini(ms, 30)
	hitstop_until = Time.get_ticks_msec() + ms
	Engine.time_scale = 0.08

func _som_extra(nome: String, pitch: float = 1.0) -> void:
	# efeitos novos do som.gd, protegidos por tem_efeito/has_method
	if som.has_method("tem_efeito"):
		if som.tem_efeito(nome):
			som.tocar(nome, pitch)
	elif som.has_method("tocar"):
		som.tocar(nome, pitch)

func _som_mundo(mundo: int) -> void:
	# tema musical do mundo; gerar custa ~1s na 1a vez, por isso so
	# chamamos em selecao/transicao/banner, nunca no meio do combate
	if mundo == som_mundo_atual:
		return
	som_mundo_atual = mundo
	if som.has_method("definir_mundo"):
		som.definir_mundo(clampi(mundo, 0, 5))

func _som_intensidade(nivel: int) -> void:
	if som.has_method("definir_intensidade"):
		som.definir_intensidade(nivel)

func _aplicar_volumes() -> void:
	if som.has_method("definir_volume_musica"):
		som.definir_volume_musica(float(_op("volume_musica")))
	if som.has_method("definir_volume_efeitos"):
		som.definir_volume_efeitos(float(_op("volume_efeitos")))

func _combo_mult() -> float:
	return 1.0 + minf(float(combo) * 0.05, 2.0)

func _add_combo(n: int = 1) -> void:
	combo += n
	combo_t = 3.0
	combo_pop = 1.0
	combo_best = maxi(combo_best, combo)
	if combo in [10, 20, 30, 50]:
		_popup(p_pos + Vector2(0, -190), "COMBO x" + str(combo) + "!",
			Color(1, 0.75, 0.3), 42)
		som.tocar("desbloqueio", 1.0 + combo * 0.01)

# ---------------- entrada ----------------
func _mission_card_rect(i: int) -> Rect2:
	# i = posicao dentro do mundo (0..12): grade 5x3 na pagina do mundo
	var col := i % 5
	var row := i / 5
	return Rect2(56 + col * 212, 118 + row * 132, 196, 118)

func _mundo_seta_rect(dir: int) -> Rect2:
	return Rect2(56, 84, 64, 50) if dir < 0 else Rect2(VIEW_W - 120, 84, 64, 50)

func _iniciar_rect() -> Rect2:
	return Rect2(426, 424, 300, 66)

func _voltar_confirm_rect() -> Rect2:
	return Rect2(426, 504, 300, 50)

func _select_btn_rect(i: int) -> Rect2:
	# botoes do rodape da selecao: 0 opcoes, 1 colecao, 2 titulo
	return Rect2(56 + i * 196, VIEW_H - 62, 180, 46)

func _hotbar_rect(i: int) -> Rect2:
	var esc: float = clampf(float(_op("ui_escala")), 0.85, 1.3)
	if touch_mode:
		var passo_t := 56.0 * esc
		var total_t := Powers.LIST.size() * passo_t
		return Rect2((VIEW_W - total_t) / 2.0 + i * passo_t, 10.0, 52 * esc, 52 * esc)
	var passo := 68.0 * esc
	var total := Powers.LIST.size() * passo
	return Rect2((VIEW_W - total) / 2.0 + i * passo, VIEW_H - 22.0 - 62.0 * esc,
		62.0 * esc, 62.0 * esc)

func _hotbar_slot_at(m: Vector2) -> int:
	for i in Powers.LIST.size():
		if _hotbar_rect(i).has_point(m):
			return i
	return -1

func _select_power(i: int) -> void:
	if _power_unlocked(i):
		power_idx = i
		toast_idx = i
		toast_t = 1.2
		som.tocar("clique", 1.3, -6.0)
	else:
		var req: int = Powers.LIST[i]["desbloqueio"]
		_popup(p_pos + Vector2(0, -150),
			Powers.LIST[i]["nome"] + ": vença o Mundo " + str(req + 1),
			Color(0.85, 0.85, 1), 22)
		som.tocar("sem_municao")

func _cycle_power(dir: int) -> void:
	for passo in Powers.LIST.size():
		power_idx = (power_idx + dir + Powers.LIST.size()) % Powers.LIST.size()
		if _power_unlocked(power_idx):
			toast_idx = power_idx
			toast_t = 1.2
			som.tocar("clique", 1.3, -6.0)
			return

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		som.ligar_musica()
		var k: int = event.keycode
		if k == KEY_M and not (state == "criar" and nome_edit.has_focus()):
			som.alternar_mudo()
			_save()
			return
		if state == "criar":
			if nome_edit.has_focus():
				if k == KEY_ENTER or k == KEY_ESCAPE or k == KEY_TAB:
					nome_edit.release_focus()
				return # digitando o nome: teclas sao do campo
			if k == KEY_ESCAPE:
				_fechar_criar(false)
			elif k == KEY_ENTER:
				_fechar_criar(true)
			elif k == KEY_UP:
				criar_foco = wrapi(criar_foco - 1, 0, PERS_LINHAS.size())
				_som_extra("selecao", 1.1)
			elif k == KEY_DOWN or k == KEY_TAB:
				criar_foco = wrapi(criar_foco + 1, 0, PERS_LINHAS.size())
				_som_extra("selecao", 1.1)
			elif k == KEY_LEFT:
				_mudar_pers(PERS_LINHAS[criar_foco], -1)
			elif k == KEY_RIGHT or k == KEY_SPACE:
				_mudar_pers(PERS_LINHAS[criar_foco], 1)
			elif k == KEY_R:
				_personagem_aleatorio()
			return
		if state == "dificuldade":
			if k == KEY_LEFT:
				dificuldade_foco = wrapi(dificuldade_foco - 1, 0, 3)
			elif k == KEY_RIGHT:
				dificuldade_foco = wrapi(dificuldade_foco + 1, 0, 3)
			elif k == KEY_ENTER or k == KEY_SPACE:
				_escolher_dificuldade(dificuldade_foco)
			elif k == KEY_ESCAPE and bool(opcoes.get("dificuldade_escolhida", false)):
				state = "title"
			return
		if state == "idioma":
			if k == KEY_LEFT:
				idioma_foco = wrapi(idioma_foco - 1, 0, 3)
			elif k == KEY_RIGHT:
				idioma_foco = wrapi(idioma_foco + 1, 0, 3)
			elif k == KEY_ENTER or k == KEY_SPACE:
				_escolher_idioma(idioma_foco)
			elif k == KEY_ESCAPE:
				state = "title"
			return
		if state in ["title", "select"]:
			if k == KEY_F9:
				_alternar_testador()
				return
			var letra := OS.get_keycode_string(k)
			if letra.length() == 1 and letra >= "A" and letra <= "Z":
				_teste_seq = (_teste_seq + letra).right(5)
				if _teste_seq == "TESTE":
					_teste_seq = ""
					_alternar_testador()
					return
		if state == "title":
			if show_help:
				show_help = false
				return
			if k == KEY_UP:
				title_foco = wrapi(title_foco - 1, 0, 7)
				_som_extra("selecao", 1.1)
			elif k == KEY_DOWN:
				title_foco = wrapi(title_foco + 1, 0, 7)
				_som_extra("selecao", 1.1)
			elif k == KEY_ENTER or k == KEY_SPACE:
				_ativar_titulo(title_foco)
			return
		if state == "select":
			if k == KEY_ESCAPE:
				if select_confirm:
					select_confirm = false
				else:
					state = "title"
			elif select_confirm and (k == KEY_ENTER or k == KEY_SPACE):
				select_confirm = false
				start_game(select_foco)
			elif select_confirm:
				pass # na tela INICIAR, setas nao trocam a carta
			elif k == KEY_LEFT:
				_mudar_foco(-1)
			elif k == KEY_RIGHT:
				_mudar_foco(1)
			elif k == KEY_UP:
				_mudar_foco(-5)
			elif k == KEY_DOWN:
				_mudar_foco(5)
			elif k == KEY_PAGEUP:
				_mudar_mundo(-1)
			elif k == KEY_PAGEDOWN:
				_mudar_mundo(1)
			elif k == KEY_ENTER or k == KEY_SPACE:
				if _fase_liberada(select_foco):
					select_confirm = true
				else:
					_som_extra("cadeado")
					_show_msg("Bloqueada! Vença a Fase " + str(select_foco) + " primeiro.")
			elif k == KEY_O:
				opcoes_volta = "select"
				state = "opcoes"
				_som_extra("menu_abrir")
			elif k == KEY_C:
				opcoes_volta = "select"
				state = "colecao"
				_som_extra("menu_abrir")
			return
		if state in ["opcoes", "colecao"]:
			if k == KEY_ESCAPE or k == KEY_ENTER:
				state = opcoes_volta
			return
		if state == "win" and k == KEY_ENTER:
			_after_win()
			return
		if state == "over":
			if k == KEY_R or k == KEY_ENTER:
				start_game(mission_idx)
				return
			if k == KEY_ESCAPE:
				state = "select"
				return
		if state == "upgrade" and k >= KEY_1 and k <= KEY_3:
			_pick_upgrade(k - KEY_1)
			return
		if k == KEY_ESCAPE or k == KEY_P:
			if state == "play":
				state = "pause"
				_som_extra("pausa")
			elif state == "pause":
				state = "play"
				_som_extra("retomar")
			return
		if state == "play":
			if k >= KEY_1 and k <= KEY_8:
				_select_power(k - KEY_1)
			if k == KEY_Q:
				_cycle_power(-1)
			if k == KEY_E:
				_cycle_power(1)
			if k == KEY_SPACE or k == KEY_W or k == KEY_UP:
				p_jump_buffer = 0.14
			if k == KEY_SHIFT:
				_tentar_dash()
	if event is InputEventMouseButton and event.pressed:
		som.ligar_musica()
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and state == "play":
			_cycle_power(-1)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and state == "play":
			_cycle_power(1)
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and state == "select":
			_mudar_mundo(-1)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and state == "select":
			_mudar_mundo(1)
		if event.button_index == MOUSE_BUTTON_LEFT and not touch_mode:
			_tap(get_global_mouse_position())
	if event is InputEventScreenTouch:
		som.ligar_musica()
		touch_mode = true
		_handle_touch(event)
	if event is InputEventScreenDrag:
		_handle_drag(event)

func _mudar_mundo(dir: int) -> void:
	select_mundo = clampi(select_mundo + dir, 0, 5)
	_som_mundo(select_mundo) # tela de selecao: pode gerar o tema aqui
	_som_extra("selecao")
	var ini: int = Levels.inicio_do_mundo(select_mundo)
	var fim: int = Levels.marco_do_mundo(select_mundo)
	select_foco = clampi(select_foco, ini, fim)
	if select_foco < ini or select_foco > fim:
		select_foco = ini
	som.tocar("clique", 1.1, -6.0)

func _mudar_foco(dir: int) -> void:
	var ini: int = Levels.inicio_do_mundo(select_mundo)
	var fim: int = Levels.marco_do_mundo(select_mundo)
	select_foco = clampi(select_foco + dir, ini, fim)
	_som_extra("selecao", 1.15)

# botoes do titulo / pausa (retangulos compartilhados desenho+toque)
func _title_btn_rect(i: int) -> Rect2:
	return Rect2(452, 282 + i * 46, 350, 42)

func _ativar_titulo(i: int) -> void:
	title_foco = i
	match i:
		0:
			_som_extra("confirmar")
			state = "select"
			_som_mundo(select_mundo)
			_som_intensidade(0)
		1:
			som.tocar("clique")
			_abrir_criar()
		2:
			som.tocar("clique")
			dificuldade_foco = _dificuldade()
			state = "dificuldade"
		3:
			som.tocar("clique")
			idioma_foco = _idioma()
			state = "idioma"
		4:
			som.tocar("clique")
			show_help = true
		5:
			som.tocar("clique")
			opcoes_volta = "title"
			state = "opcoes"
		6:
			som.tocar("clique")
			opcoes_volta = "title"
			state = "colecao"

func _pause_btn_rect(i: int) -> Rect2:
	return Rect2(426, 214 + i * 55, 300, 48)

func _opcao_linha_rect(i: int) -> Rect2:
	return Rect2(276, 88 + i * 31, 600, 28)

func _tap(m: Vector2) -> void:
	# clique/toque em menus e botoes (coordenadas de tela)
	if _mute_rect().has_point(m) and state in ["title", "play", "pause", "select"]:
		som.alternar_mudo()
		_save()
		return
	match state:
		"dificuldade":
			for b in 3:
				if _dificuldade_card_rect(b).has_point(m):
					_escolher_dificuldade(b)
					return
		"idioma":
			for b in 3:
				if _idioma_card_rect(b).has_point(m):
					_escolher_idioma(b)
					return
		"title":
			if show_help:
				show_help = false
				return
			for b in 7:
				if _title_btn_rect(b).has_point(m):
					_ativar_titulo(b)
					return
		"criar":
			_tap_criar(m)
		"select":
			if select_confirm:
				if _iniciar_rect().has_point(m):
					select_confirm = false
					som.tocar("clique")
					start_game(select_foco)
				elif _voltar_confirm_rect().has_point(m):
					select_confirm = false
					_som_extra("voltar")
				return
			if _mundo_seta_rect(-1).has_point(m):
				_mudar_mundo(-1)
				return
			if _mundo_seta_rect(1).has_point(m):
				_mudar_mundo(1)
				return
			for b in 3:
				if _select_btn_rect(b).has_point(m):
					som.tocar("clique")
					opcoes_volta = "select"
					state = ["opcoes", "colecao", "title"][b]
					return
			var ini: int = Levels.inicio_do_mundo(select_mundo)
			var quantas: int = int(Levels.MUNDOS[select_mundo]["fases"])
			for pos in quantas:
				if _mission_card_rect(pos).has_point(m):
					# clica na carta -> tela INICIAR (decisao final do
					# Hiago); bloqueada so muda o fundo e mostra o motivo
					var idx: int = ini + pos
					select_foco = idx
					if _fase_liberada(idx):
						som.tocar("clique")
						select_confirm = true
					else:
						_som_extra("cadeado")
						_show_msg("Bloqueada! Vença a Fase " + str(idx) + " primeiro.")
					return
		"opcoes":
			_tap_opcoes(m)
		"colecao":
			if Rect2(426, VIEW_H - 68, 300, 50).has_point(m):
				_som_extra("voltar")
				state = opcoes_volta
		"play":
			var slot := _hotbar_slot_at(m)
			if slot >= 0:
				_select_power(slot)
			elif _pause_rect().has_point(m):
				state = "pause"
				_som_extra("pausa")
		"pause":
			for b in 5:
				if _pause_btn_rect(b).has_point(m):
					som.tocar("clique")
					match b:
						0:
							state = "play"
							_som_extra("retomar")
						1:
							opcoes_volta = "pause"
							state = "opcoes"
						2:
							opcoes_volta = "pause"
							state = "colecao"
						3:
							start_game(mission_idx)
						4:
							state = "select"
					return
		"win":
			if Rect2(426, 482, 300, 52).has_point(m):
				_after_win()
		"over":
			if Rect2(426, 400, 300, 56).has_point(m):
				start_game(mission_idx)
			elif Rect2(426, 468, 300, 50).has_point(m):
				state = "select"
		"upgrade":
			for i in upgrade_choices.size():
				if _upgrade_card_rect(i).has_point(m):
					_pick_upgrade(i)
					return

const OPCOES_LINHAS := [
	["idioma", "IDIOMA"],
	["dificuldade", "DIFICULDADE"],
	["ui_escala", "Tamanho da interface"],
	["contraste", "Contraste alto"],
	["reduzir_shake", "Reduzir tremida de tela"],
	["reduzir_flash", "Reduzir flash"],
	["qualidade", "Qualidade (FPS)"],
	["touch_opacidade", "Toque: opacidade dos controles"],
	["touch_tamanho", "Toque: tamanho dos controles"],
	["touch_invertido", "Toque: lados invertidos"],
	["mudo", "Som"],
	["volume_musica", "Volume da música"],
	["volume_efeitos", "Volume dos efeitos"],
	["eclipse", "Modo Eclipse (NG+)"],
	["testador", "Modo testador"],
]

func _opcao_valor_texto(chave: String) -> String:
	match chave:
		"idioma":
			return I18n.IDIOMAS[_idioma()]
		"dificuldade":
			return _nome_dificuldade()
		"ui_escala", "touch_opacidade", "touch_tamanho":
			return str(int(round(float(_op(chave)) * 100.0))) + "%"
		"qualidade":
			return ["AUTOMÁTICA", "ALTA", "LEVE"][clampi(int(_op(chave)), 0, 2)]
		"mudo":
			return "OFF" if som.mudo else "ON"
		"volume_musica", "volume_efeitos":
			var db: float = float(_op(chave))
			return "mudo" if db <= -24.0 else str(int(round((db + 24.0) / 24.0 * 100.0))) + "%"
		"testador":
			return "LIGADO" if modo_testador else "desligado"
		"eclipse":
			if not eclipse_liberado:
				return "vença a Fase 76"
			return "LIGADO" if modo_eclipse else "desligado"
		_:
			return "LIGADO" if bool(_op(chave)) else "desligado"

func _ajustar_opcao(chave: String, dir: int) -> void:
	match chave:
		"idioma":
			opcoes["idioma"] = wrapi(_idioma() + dir, 0, 3)
			_largura_cache.clear()
			nome_edit.placeholder_text = _tr("Digite o nome...")
		"dificuldade":
			opcoes["dificuldade"] = wrapi(_dificuldade() + dir, 0, 3)
			opcoes["dificuldade_escolhida"] = true
			_apply_upgrades()
		"qualidade":
			opcoes[chave] = (int(_op(chave)) + dir + 3) % 3
		"ui_escala":
			opcoes[chave] = clampf(float(_op(chave)) + dir * 0.15, 0.85, 1.3)
		"touch_opacidade":
			opcoes[chave] = clampf(float(_op(chave)) + dir * 0.2, 0.3, 1.0)
		"touch_tamanho":
			opcoes[chave] = clampf(float(_op(chave)) + dir * 0.15, 0.8, 1.45)
		"touch_invertido":
			opcoes[chave] = not bool(_op(chave))
			_aplicar_layout_touch()
		"mudo":
			if som.has_method("definir_mudo"):
				som.definir_mudo(not som.mudo)
			else:
				som.alternar_mudo()
		"volume_musica", "volume_efeitos":
			opcoes[chave] = clampf(float(_op(chave)) + dir * 4.0, -24.0, 0.0)
			_aplicar_volumes()
		"testador":
			# sessao apenas: nao grava no save nem falsifica progresso
			_alternar_testador()
			return
		"eclipse":
			if eclipse_liberado:
				modo_eclipse = not modo_eclipse
				_show_msg("Modo Eclipse " + ("LIGADO: inimigos mais fortes, pontos x2!"
					if modo_eclipse else "desligado."))
			else:
				som.tocar("sem_municao")
				return
		_:
			opcoes[chave] = not bool(_op(chave))
	som.tocar("clique", 1.2, -6.0)
	_atualizar_cache_opcoes()
	_save()

func _tap_opcoes(m: Vector2) -> void:
	for i in OPCOES_LINHAS.size():
		var r := _opcao_linha_rect(i)
		if r.has_point(m):
			var chave: String = OPCOES_LINHAS[i][0]
			_ajustar_opcao(chave, -1 if m.x < r.get_center().x else 1)
			return
	if Rect2(426, VIEW_H - 68, 300, 50).has_point(m):
		_som_extra("voltar")
		state = opcoes_volta

func _mute_rect() -> Rect2:
	return Rect2(VIEW_W - 92, 12, 76, 64) if state == "title" or state == "select" \
		else Rect2(VIEW_W - 64, 48, 52, 40)

func _pause_rect() -> Rect2:
	return Rect2(VIEW_W - 64, 96, 52, 40)

func _upgrade_card_rect(i: int) -> Rect2:
	return Rect2(126 + i * 310, 250, 290, 210)

# ---------------- toque ----------------
func _tentar_dash() -> bool:
	# esquiva curta: impulso na direcao que o mago encara, invulneravel
	# por um instante; recarga de 1,1s equilibra (nao da pra spammar)
	if state != "play" or dash_cd > 0.0 or flying > 0.0:
		return false
	dash_cd = 1.1
	dash_t = 0.22
	p_kb.x = p_facing * 900.0
	p_invuln = maxf(p_invuln, 0.20)
	expr_tipo = "concentracao"
	expr_t = maxf(expr_t, 0.3)
	afterimages.append({"pos":p_pos, "frame":"mage_jump",
		"flip":p_facing < 0, "t":0.3, "cor":Color(0.75, 0.85, 1, 0.45)})
	_som_extra("dash")
	_burst(p_pos + Vector2(-p_facing * 30, -8), Color(0.8, 0.9, 1, 0.85), 12, 240.0)
	return true

func _touch_botoes() -> Array:
	# botoes redondos medievais do lado da mira (espelha se invertido)
	var tam_t: float = float(_op("touch_tamanho"))
	var inv: bool = bool(_op("touch_invertido"))
	var lado: float = -1.0 if inv else 1.0
	var cx: float = 150.0 if inv else VIEW_W - 150.0
	return [
		{"id":"pulo", "pos":jump_btn, "r":56.0 * tam_t,
			"cor":Color(0.15, 0.45, 0.95), "rotulo":"PULO"},
		{"id":"dash", "pos":jump_btn + Vector2(0, -132), "r":42.0 * tam_t,
			"cor":Color(0.55, 0.42, 0.16), "rotulo":"DASH"},
		{"id":"nova", "pos":Vector2(cx - lado * 98, VIEW_H - 302), "r":43.0 * tam_t,
			"cor":Color(0.58, 0.22, 0.92), "rotulo":"NOVA"},
		{"id":"granada", "pos":Vector2(cx + lado * 40, VIEW_H - 294), "r":38.0 * tam_t,
			"cor":Color(0.16, 0.62, 0.30), "rotulo":"GRANADA"},
		{"id":"troca", "pos":Vector2(cx + lado * 40, VIEW_H - 402), "r":36.0 * tam_t,
			"cor":Color(0.45, 0.36, 0.14), "rotulo":"TROCAR"},
	]

func _handle_touch(event: InputEventScreenTouch) -> void:
	var pos := event.position
	if event.pressed:
		if state != "play":
			_tap(pos)
			return
		# durante o jogo: barrinha, pausa e mudo primeiro
		var slot := _hotbar_slot_at(pos)
		if slot >= 0:
			_select_power(slot)
			return
		if _pause_rect().has_point(pos):
			state = "pause"
			_som_extra("pausa")
			return
		if _mute_rect().has_point(pos):
			som.alternar_mudo()
			_save()
			return
		for b in _touch_botoes():
			if pos.distance_to(b["pos"]) < float(b["r"]) + 16.0:
				touch_btn_t[b["id"]] = 0.28
				match str(b["id"]):
					"pulo":
						touch_jump_held = true
						p_jump_buffer = 0.14
					"dash":
						_tentar_dash()
					"nova":
						if _power_unlocked(7):
							power_idx = 7
							if aim_id == -1:
								touch_aim = Vector2(p_facing, 0)
							tiro_buffer_t = 0.16
						else:
							_select_power(7)
					"granada":
						if _power_unlocked(6):
							power_idx = 6
							if aim_id == -1:
								touch_aim = Vector2(p_facing, -0.35).normalized()
							tiro_buffer_t = 0.16
						else:
							_select_power(6)
					"troca":
						_cycle_power(1)
				return
		var lado_andar_esq: bool = not bool(_op("touch_invertido"))
		var na_metade_andar: bool = (pos.x < VIEW_W * 0.42) == lado_andar_esq
		if na_metade_andar and joy_id == -1:
			joy_id = event.index
			joy_center = pos
			joy_knob = Vector2.ZERO
		elif not na_metade_andar and aim_id == -1:
			aim_id = event.index
			aim_center = pos
			aim_knob = Vector2.ZERO
	else:
		if event.index == joy_id:
			joy_id = -1
			touch_move = 0.0
			joy_knob = Vector2.ZERO
			_aplicar_layout_touch()
		if event.index == aim_id:
			aim_id = -1
			touch_firing = false
			aim_knob = Vector2.ZERO
			_aplicar_layout_touch()
		if pos.distance_to(jump_btn) < 96.0 * float(_op("touch_tamanho")):
			touch_jump_held = false

func _handle_drag(event: InputEventScreenDrag) -> void:
	if state != "play":
		return
	if event.index == joy_id:
		var d: Vector2 = event.position - joy_center
		var lim: float = 58.0 * float(_op("touch_tamanho"))
		joy_knob = d.limit_length(lim)
		touch_move = clampf(d.x / lim, -1.0, 1.0)
		if absf(touch_move) < 0.18:
			touch_move = 0.0
	elif event.index == aim_id:
		var d2: Vector2 = event.position - aim_center
		aim_knob = d2.limit_length(58.0 * float(_op("touch_tamanho")))
		if d2.length() > 16.0:
			touch_aim = d2.normalized()
			touch_firing = d2.length() > 26.0
		else:
			touch_firing = false

# ---------------- atualizacao ----------------
func _process(delta: float) -> void:
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= hitstop_until:
		Engine.time_scale = 1.0
	time += delta
	expr_t = maxf(0.0, expr_t - delta)
	tiro_t = maxf(0.0, tiro_t - delta)
	tiro_buffer_t = maxf(0.0, tiro_buffer_t - delta)
	recuo_t = maxf(0.0, recuo_t - delta)
	pouso_t = maxf(0.0, pouso_t - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	dash_t = maxf(0.0, dash_t - delta)
	_select_bg_t = minf(1.0, _select_bg_t + delta / 0.45)
	for bid in touch_btn_t.keys():
		touch_btn_t[bid] = maxf(0.0, float(touch_btn_t[bid]) - delta)
	# qualidade automatica: frame medio alto por ~1,5s -> efeitos leves
	# (a chuva continua, so mais barata); folga por ~4s -> volta ao cheio
	_frame_ema = lerpf(_frame_ema, clampf(delta * 1000.0, 1.0, 50.0), 0.04)
	if int(opcoes.get("qualidade", 0)) == 0:
		if not qualidade_leve and _frame_ema > 23.0:
			_qualidade_t += delta
			if _qualidade_t > 1.5:
				qualidade_leve = true
				_qualidade_t = 0.0
		elif qualidade_leve and _frame_ema < 14.5:
			_qualidade_t += delta
			if _qualidade_t > 4.0:
				qualidade_leve = false
				_qualidade_t = 0.0
		else:
			_qualidade_t = 0.0
	_atualizar_relampago(delta)
	som.orcamento_geracao_us = 1500 if state == "play" else 5000
	if state != prev_state:
		prev_state = state
		fade_t = 0.25 # transicao curta entre telas
	if fade_t > 0.0:
		fade_t -= delta
	if banner_t > 0.0:
		banner_t -= delta
	if toast_t > 0.0:
		toast_t -= delta
	combo_pop = maxf(0.0, combo_pop - delta * 6.0)
	score_pulse = maxf(0.0, score_pulse - delta * 3.0)
	crystal_pulse = maxf(0.0, crystal_pulse - delta * 3.0)
	if score != prev_score:
		prev_score = score
		score_pulse = 1.0
	# ghost damage: barra real cai na hora, fantasma drena depois
	if hp_ghost > p_hp:
		hp_ghost_t += delta
		if hp_ghost_t > 0.45:
			hp_ghost = maxf(p_hp, hp_ghost - p_hp_max * 1.4 * delta)
	else:
		hp_ghost = p_hp
		hp_ghost_t = 0.0
	if boss_active and boss_ghost > float(boss["hp"]):
		boss_ghost_t += delta
		if boss_ghost_t > 0.4:
			boss_ghost = maxf(float(boss["hp"]), boss_ghost - float(boss["hp_max"]) * 0.55 * delta)
	elif boss_active:
		boss_ghost = float(boss["hp"])
		boss_ghost_t = 0.0
	if boss_active:
		boss_bar_t = minf(1.0, boss_bar_t + delta / 0.8)
	# mola do squash/stretch
	p_squash_vel += (-p_squash * 220.0 - p_squash_vel * 16.0) * delta
	p_squash = clampf(p_squash + p_squash_vel * delta, -0.8, 0.9)
	cam_kick = cam_kick.move_toward(Vector2.ZERO, 60.0 * delta)
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["t"] -= delta
		if afterimages[i]["t"] <= 0.0:
			afterimages.remove_at(i)
	if msg_t > 0.0:
		msg_t -= delta
	trauma = maxf(0.0, trauma - 1.15 * delta)
	if shake_t > 0.0:
		shake_t -= delta
		if shake_t <= 0.0:
			shake_mag = 0.0
	var sm: float = trauma * trauma * 15.0
	shake_off = Vector2(randf_range(-sm, sm), randf_range(-sm, sm) * 0.7) + cam_kick
	if state == "play":
		mission_time += delta
		if combo_t > 0.0:
			combo_t -= delta
			if combo_t <= 0.0:
				combo = 0
		_update_player(delta)
		_update_defesa(delta)
		_update_enemies(delta)
		_update_shots(delta)
		_update_boss(delta)
		_update_pickups()
	# camera suave com lookahead na direcao do movimento (sem atraso
	# enjoativo: resposta rapida, snap em teleporte/inicio de fase)
	var alvo_cam: float = clamp(p_pos.x - VIEW_W * 0.42
		+ clampf(p_vel.x * 0.14, -70.0, 70.0), 0.0, maxf(0.0, world_w - VIEW_W))
	if state != "play" or absf(alvo_cam - camera_x) > 460.0:
		camera_x = alvo_cam
	else:
		camera_x = lerpf(camera_x, alvo_cam, clampf(delta * 7.5, 0.0, 1.0))
	for arr in [particles, popups, beams]:
		for i in range(arr.size() - 1, -1, -1):
			arr[i]["t"] -= delta
			if arr[i]["t"] <= 0.0:
				arr.remove_at(i)
	for pt in particles:
		pt["vel"].y += 1150.0 * delta
		pt["pos"] += pt["vel"] * delta
		if pt["pos"].y > GROUND_Y - 2.0 and pt["vel"].y > 0.0:
			pt["pos"].y = GROUND_Y - 2.0
			pt["vel"].y *= -0.42
			pt["vel"].x *= 0.7
	for i in range(corpses.size() - 1, -1, -1):
		var c: Dictionary = corpses[i]
		c["t"] -= delta
		c["vel"].y += 1900.0 * delta
		c["pos"] += c["vel"] * delta
		c["rot"] += c["spin"] * delta
		if c["pos"].y >= GROUND_Y and c["vel"].y > 0.0:
			c["pos"].y = GROUND_Y
			c["vel"].y *= -0.35
			c["vel"].x *= 0.55
			c["spin"] *= 0.4
		if c["t"] <= 0.0:
			corpses.remove_at(i)
	for pp in popups:
		pp["pos"].y -= 55.0 * delta
	queue_redraw()

# ---------------- relampago (chuva de tempestade) ----------------
# Barato: so desenha durante ~0,3s a cada 4,5-11s nas fases de chuva.
# Clarao respeita a opcao de reduzir flash; trovao procedural atrasado
# (distancia), sem strobo: no maximo dois pulsos de luz por raio.

func _atualizar_relampago(delta: float) -> void:
	if relampago_t > 0.0:
		relampago_t -= delta
	if trovao_t >= 0.0:
		trovao_t -= delta
		if trovao_t < 0.0:
			som.tocar("trovao", randf_range(0.85, 1.1), -3.0)
	if state != "play":
		return
	if str(fase_atual()["clima"]) != "chuva":
		return
	relampago_prox -= delta
	if relampago_prox <= 0.0:
		_disparar_relampago()

func _disparar_relampago() -> void:
	relampago_prox = randf_range(4.5, 11.0)
	relampago_t = 0.30
	trovao_t = randf_range(0.25, 0.9)
	# traco principal ramificado, do ceu ate perto do chao (tela)
	var x := randf_range(140.0, VIEW_W - 140.0)
	var y := -12.0
	var y_fim := randf_range(400.0, 515.0)
	relampago_pts = PackedVector2Array([Vector2(x, y)])
	var segs := 8
	for k in segs:
		y += (y_fim + 12.0) / segs
		x += randf_range(-52.0, 52.0) * (1.0 - float(k) / segs * 0.45)
		x = clampf(x, 40.0, VIEW_W - 40.0)
		relampago_pts.append(Vector2(x, y))
	relampago_galhos = []
	for origem in [2, 4]:
		var gp: Vector2 = relampago_pts[origem]
		var galho := PackedVector2Array([gp])
		var dir_g := 1.0 if randf() < 0.5 else -1.0
		for k in 3:
			gp += Vector2(dir_g * randf_range(26.0, 58.0),
				randf_range(34.0, 62.0))
			galho.append(gp)
		relampago_galhos.append(galho)

func _forcar_relampago() -> void:
	# para teste/captura: dispara um raio agora
	_disparar_relampago()
	relampago_t = 0.24

func _draw_relampago() -> void:
	if relampago_t <= 0.0 or relampago_pts.size() < 2:
		return
	var e := 0.30 - relampago_t # tempo desde o disparo
	# envelope: pulso forte, respiro, segundo pulso mais fraco
	var luz := exp(-e * 22.0) + 0.55 * exp(-absf(e - 0.13) * 30.0)
	luz = clampf(luz, 0.0, 1.0)
	var fraco := bool(_op("reduzir_flash"))
	# clarao sobre o cenario (entidades/HUD desenham por cima: leitura ok)
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H),
		Color(0.82, 0.88, 1.0, luz * (0.06 if fraco else 0.38)))
	# halo + nucleo do raio
	var a_raio := luz * (0.35 if fraco else 0.95)
	draw_polyline(relampago_pts, Color(0.62, 0.72, 1.0, a_raio * 0.50), 14.0, true)
	draw_polyline(relampago_pts, Color(0.97, 0.98, 1.0, a_raio), 5.0, true)
	for galho in relampago_galhos:
		draw_polyline(galho, Color(0.80, 0.86, 1.0, a_raio * 0.75), 3.0, true)
	var ponta: Vector2 = relampago_pts[relampago_pts.size() - 1]
	draw_circle(ponta, 26.0, Color(0.85, 0.90, 1.0, luz * 0.35))

func _jump_held() -> bool:
	return Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) \
		or Input.is_key_pressed(KEY_UP) or touch_jump_held

func _em_zona(tipo: String) -> bool:
	for z in zonas:
		if z["tipo"] == tipo and p_pos.x > float(z["x"]) \
				and p_pos.x < float(z["x"]) + float(z["w"]):
			return true
	return false

func _update_player(delta: float) -> void:
	p_anim += delta
	# ciclo de corrida proporcional a velocidade real no chao
	if p_ground and absf(p_vel.x) > 24.0:
		run_phase += delta * absf(p_vel.x) / 34.0
		# poeira nos pes ao correr
		if int(run_phase * 2.0) != int((run_phase - delta * absf(p_vel.x) / 34.0) * 2.0) \
				and particles.size() < 280:
			particles.append({"pos": p_pos + Vector2(-p_facing * 18, -4),
				"vel": Vector2(-p_vel.x * 0.22, randf_range(-46, -12)),
				"t": 0.45, "color": Color(0.82, 0.80, 0.72, 0.55), "r": 4.2})
	p_shoot_cd -= delta
	p_invuln -= delta
	escudo_t = maxf(0.0, escudo_t - delta)
	petrificado_t = maxf(0.0, petrificado_t - delta)
	p_coyote -= delta
	p_jump_buffer -= delta
	if _up("regen") > 0 and p_hp > 0.0:
		p_hp = minf(p_hp_max, p_hp + 1.4 * _up("regen") * delta)
	var move := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move += 1.0
	if touch_mode and touch_move != 0.0:
		move = touch_move
	p_crouch = (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
		and p_ground and flying <= 0.0
	var speed: float = (340.0 if not p_crouch else 0.0) * (1.0 + 0.12 * _up("velocidade"))
	if _fase_submersa():
		speed *= 0.74 # debaixo d'agua: mais lento e flutuante
	if petrificado_t > 0.0:
		speed *= 0.35 # olhar do basilisco: lento, nao travado
	var elemento: String = str(fase_atual()["elemento"])
	if elemento == "teia" and p_ground and _em_zona("teia"):
		speed *= 0.45 # teia da floresta gruda nos pes
	var gelo: bool = elemento == "gelo" and p_ground and flying <= 0.0
	var accel: float = 520.0 if gelo else (2700.0 if p_ground else 1700.0)
	var fric: float = 320.0 if gelo else (3200.0 if p_ground else 260.0)
	if move != 0.0:
		p_vel.x = move_toward(p_vel.x, move * speed, accel * delta)
	else:
		p_vel.x = move_toward(p_vel.x, 0.0, fric * delta)
	if elemento == "gelo":
		var vento: float = sin(time * 0.7) * 130.0 + sin(time * 2.3) * 45.0
		p_vel.x += vento * (0.35 if p_ground else 1.0) * delta
		if int(time * 14.0) % 3 == 0:
			particles.append({"pos":p_pos + Vector2(-sign(vento) * randf_range(80, 320), -randf_range(10, 190)),
				"vel":Vector2(vento * 2.4, randf_range(-14, 26)), "t":0.7,
				"color":Color(0.9, 0.96, 1.0, 0.8), "r":2.4})
	if move != 0.0:
		p_facing = int(sign(move))
	if p_ground and abs(p_vel.x) > 300.0 and not qualidade_leve \
			and int(time * 14.0) != int((time - delta) * 14.0):
		afterimages.append({"pos": p_pos, "frame": "mage_run1",
			"flip": p_facing < 0, "t": 0.22, "cor": Color(0.55, 0.7, 1, 0.22)})
	if p_ground and abs(p_vel.x) > 240.0 and int(time * 7.0) != int((time - delta) * 7.0):
		_som_extra("passo", randf_range(0.92, 1.08))
	if ((p_ground and abs(p_vel.x) > 200.0) or flying > 0.0) \
			and int(time * 30.0) != int((time - delta) * 30.0) \
			and particles.size() < (150 if qualidade_leve else 300):
		particles.append({"pos":p_pos + Vector2(-p_facing * 30, -randf_range(60, 120)),
			"vel":Vector2(-p_vel.x * 0.25, randf_range(-16, 26)), "t":0.42,
			"color":Color(0.45, 0.55, 1.0, 0.55), "r":3.4})
	if flying > 0.0 and not qualidade_leve \
			and int(time * 12.0) != int((time - delta) * 12.0):
		afterimages.append({"pos":p_pos, "frame":"mage_shoot",
			"flip":p_facing < 0, "t":0.3, "cor":Color(1, 0.85, 0.4, 0.32)})
	if flying > 0.0:
		flying -= delta
		if flying <= 0.0:
			flying = 0.0
			_popup(p_pos + Vector2(0, -150),
				"A moto cansou!" if veiculo == "moto" else "O hipogrifo cansou!" if veiculo == "hipogrifo" else "A vassoura cansou!",
				Color(1, 0.85, 0.45), 26)
			_burst(p_pos + Vector2(0, -40), Color(1, 0.85, 0.4), 16, 200.0)
			som.tocar("vassoura", 0.7, -4.0)
		var vy := 0.0
		if _jump_held():
			vy -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) \
				or (touch_mode and joy_knob.y > 30.0):
			vy += 1.0
		if touch_mode and joy_knob.y < -30.0:
			vy -= 1.0
		p_vel.y = vy * 300.0
		p_vel.x = move * (470.0 if veiculo == "moto" else 445.0 if veiculo == "hipogrifo" else 400.0)
		# inclinacao da vassoura segue a subida/descida, suave
		var alvo_inclina: float = clampf(p_vel.y / 300.0, -1.0, 1.0) \
			* 0.24 * p_facing
		vassoura_inclina = lerpf(vassoura_inclina, alvo_inclina,
			clampf(delta * 7.0, 0.0, 1.0))
		# rastro magico saindo das cerdas: dourado + cor da gema
		if int(time * 30.0) % 2 == 0:
			var cauda := p_pos + Vector2(-p_facing * 108, -44
				+ randf_range(-16, 16))
			particles.append({"pos":cauda,
				"vel":Vector2(-p_facing * randf_range(50, 110),
					randf_range(-24, 44)),
				"t":0.55, "color":Color(1, 0.85, 0.4, 0.9), "r":3.2})
			var gema_r := _cor_pers("gema")
			particles.append({"pos":cauda + Vector2(0, randf_range(-10, 10)),
				"vel":Vector2(-p_facing * randf_range(30, 80),
					randf_range(-36, 20)),
				"t":0.7, "color":Color(gema_r.r, gema_r.g, gema_r.b, 0.85),
				"r":2.6})
	else:
		var grav: float = GRAVITY
		if p_vel.y > 60.0:
			grav = GRAVITY * 1.45
		elif abs(p_vel.y) <= 130.0 and not p_ground:
			grav = GRAVITY * 0.55
		if _fase_submersa():
			grav *= 0.42 # flutua: queda lenta, pulo vira impulso de nado
		p_vel.y = min(p_vel.y + grav * delta, 520.0 if _fase_submersa() else 1250.0)
		if not _jump_held() and p_vel.y < -360.0:
			p_vel.y = -360.0
		if p_jump_buffer > 0.0:
			if p_ground or p_coyote > 0.0:
				p_vel.y = -640.0 if _fase_submersa() else -905.0
				p_jump_buffer = 0.0
				p_coyote = 0.0
				p_ground = false
				p_jumps = 1
				p_squash = -0.55 # estica ao sair do chao
				som.tocar("pulo", 1.0, -4.0)
				_burst(p_pos, Color(0.85, 0.88, 1.0, 0.8), 7, 130.0)
			elif _up("pulo_duplo") > 0 and p_jumps < 2:
				p_vel.y = -820.0
				p_jump_buffer = 0.0
				p_jumps = 2
				p_squash = -0.6
				afterimages.append({"pos":p_pos, "frame":"mage_jump",
					"flip":p_facing < 0, "t":0.32, "cor":Color(0.55, 0.85, 1, 0.4)})
				_som_extra("dash")
				_burst(p_pos + Vector2(0, -6), Color(0.7, 0.9, 1.0), 16, 220.0)
	var old_feet := p_pos.y
	var fall_speed: float = p_vel.y
	p_pos += (p_vel + p_kb) * delta
	p_kb = p_kb.move_toward(Vector2.ZERO, 2400.0 * delta)
	p_pos.x = clamp(p_pos.x, 40.0, world_w - 40.0)
	p_pos.y = min(p_pos.y, VIEW_H + 200.0)
	var was_ground := p_ground
	p_ground = false
	if p_vel.y >= 0.0:
		for gi in grounds.size():
			var r: Rect2 = grounds[gi]
			if p_pos.x > r.position.x + 6 and p_pos.x < r.position.x + r.size.x - 6:
				if old_feet <= r.position.y + 14.0 and p_pos.y >= r.position.y:
					p_pos.y = r.position.y
					p_vel.y = 0.0
					p_ground = true
		for pi in platforms.size():
			var r: Rect2 = platforms[pi]
			var st: Dictionary = plat_state.get(pi, {"t":0.0, "quebrada":false, "volta":0.0})
			if st["quebrada"]:
				continue
			if p_pos.x > r.position.x + 6 and p_pos.x < r.position.x + r.size.x - 6:
				if old_feet <= r.position.y + 14.0 and p_pos.y >= r.position.y:
					p_pos.y = r.position.y
					p_vel.y = 0.0
					p_ground = true
					if r.position.y < GROUND_Y - 40.0:
						st["t"] += delta
						if st["t"] > 1.1:
							st["quebrada"] = true
							st["volta"] = 3.5
							st["t"] = 0.0
							p_ground = false
							som.tocar("quebrou")
							_burst(Vector2(r.get_center().x, r.position.y + 8),
								Color(0.75, 0.65, 0.55), 22, 300.0)
							_popup(p_pos + Vector2(0, -150), "QUEBROU!", Color(1, 0.75, 0.45), 28)
					plat_state[pi] = st
	for pi in plat_state.keys():
		var st2: Dictionary = plat_state[pi]
		if st2["quebrada"]:
			st2["volta"] -= delta
			if st2["volta"] <= 0.0:
				st2["quebrada"] = false
				st2["t"] = 0.0
			plat_state[pi] = st2
	if p_ground:
		p_jumps = 0
		if not was_ground and fall_speed > 260.0:
			pouso_t = 0.22 # pose de pouso com agachada
		if not was_ground and fall_speed > 520.0:
			_som_extra("aterrissagem")
			p_squash = clampf(fall_speed / 1100.0, 0.35, 0.8) # achata no pouso
			_burst(p_pos, Color(0.85, 0.86, 0.95, 0.85), 12, 190.0)
	if was_ground and not p_ground and p_vel.y >= 0.0:
		p_coyote = 0.12
	if p_pos.y > VIEW_H + 120.0:
		_hurt(25.0, true)
		if state == "play":
			p_pos = checkpoint
			p_vel = Vector2.ZERO
	for ci in checkpoints_fase.size():
		var cx: float = checkpoints_fase[ci]
		if p_pos.x > cx and ci > checkpoint_idx:
			checkpoint_idx = ci
			checkpoint = Vector2(cx, GROUND_Y)
			var respiro: bool = ci == checkpoints_fase.size() - 1
			p_hp = minf(p_hp_max, p_hp + (CURA_RESPIRO if respiro else CURA_CHECKPOINT) * _dif("cura"))
			som.tocar("checkpoint")
			if respiro:
				_som_intensidade(0)
				_som_extra("cura")
			_show_msg("Respiro! Fogueira acesa, +" + str(int(CURA_RESPIRO * _dif("cura"))) + " de vida" if respiro
				else "Checkpoint! +" + str(int(CURA_CHECKPOINT * _dif("cura"))) + " de vida")
			_burst(p_pos + Vector2(0, -70), Color(0.55, 1, 0.7), 18, 240.0)
	# zonas perigosas/trampolim do elemento do mundo
	if p_ground and flying <= 0.0:
		if _em_zona("runa"):
			p_vel.y = -1120.0
			p_ground = false
			p_squash = -0.7
			som.tocar("pulo_duplo", 1.15)
			_popup(p_pos + Vector2(0, -150), "RUNA!", COR_CIANO, 30)
			_burst(p_pos, COR_CIANO, 20, 300.0)
		elif _em_zona("espinhos"):
			_hurt(16.0)
		elif _em_zona("lava"):
			_hurt(19.0)
	# ondas roteirizadas: surgem ao cruzar o gatilho (sem trava de matar
	# todos); emboscada vem dos DOIS lados, com aviso, nunca em cima
	if not boss_active:
		for o in ondas:
			if not o["feita"] and p_pos.x > float(o["gatilho"]):
				o["feita"] = true
				var mix_o: Array = fase_atual()["inimigos"]
				for k in int(o["quantos"]):
					if enemies.size() >= 18:
						break
					var tipo_o: String = mix_o[(k + int(o["gatilho"]) / 100) % mix_o.size()]
					var lado: float = 1.0
					if bool(o.get("dois_lados", false)) and k % 2 == 1:
						lado = -1.0
					var sx: float = clampf(p_pos.x + lado * (float(o["dx"]) + (k / 2) * 140.0),
						80.0, respiro_x - 200.0)
					if absf(sx - p_pos.x) < 360.0:
						sx = clampf(p_pos.x + lado * 430.0, 80.0, respiro_x - 200.0)
					_spawn(tipo_o, sx, _y_do_tipo(tipo_o), k == int(o["quantos"]) - 1 and int(o["quantos"]) >= 4)
					_burst(Vector2(sx, GROUND_Y - 50), Color(0.75, 0.6, 1), 12, 220.0)
				_som_intensidade(1)
				_popup(p_pos + Vector2(0, -215), "EMBOSCADA!", Color(1, 0.6, 0.5), 36)
				som.tocar("telegrafo", 0.8, -4.0)
	# alavanca abre a grade do segredo e acende o portal de retorno
	portal_cd = maxf(0.0, portal_cd - delta)
	if not alavanca_usada and absf(p_pos.x - alavanca_pos.x) < 62.0 and p_ground:
		alavanca_usada = true
		grade_aberta = true
		portal_ativo = true
		portal_pos = alavanca_pos + Vector2(120, 0)
		portal_destino = Vector2(segredo_pos.x + 70.0,
			minf(segredo_pos.y + 60.0, GROUND_Y))
		portal_cd = 1.2
		som.tocar("desbloqueio", 0.9)
		_som_extra("alavanca")
		_show_msg("A grade do segredo abriu! Entre no portal roxo.")
		_popup(alavanca_pos + Vector2(0, -170), "GRADE ABERTA!", COR_CIANO, 34)
	if portal_ativo and portal_cd <= 0.0 \
			and (p_pos + Vector2(0, -55)).distance_to(portal_pos + Vector2(0, -70)) < 58.0:
		p_pos = portal_destino
		p_vel = Vector2.ZERO
		camera_x = clamp(p_pos.x - VIEW_W * 0.42, 0.0, maxf(0.0, world_w - VIEW_W))
		portal_cd = 1.5
		som.tocar("vassoura", 1.3)
		_som_extra("portal")
		_burst(p_pos + Vector2(0, -60), Color(0.75, 0.55, 1), 30, 340.0)
		# portal de volta: do segredo para a alavanca (e vice-versa)
		var volta := portal_pos
		portal_pos = portal_destino + Vector2(-70, 0) \
			if portal_destino.y >= GROUND_Y - 4.0 else portal_destino + Vector2(0, 0)
		portal_destino = volta + Vector2(-120, 0)
	# corpo acompanha a mira: a varinha fica na frente, nunca no rosto
	if state == "play":
		var mira_agora := _direcao_mira()
		if absf(mira_agora.x) > 0.25:
			p_facing = 1 if mira_agora.x > 0.0 else -1
	# atirar (com buffer: clicar um instante antes da recarga acabar
	# ainda atira assim que der - sem tiro "engolido")
	if not p_crouch:
		var quer_tiro := false
		if touch_mode:
			quer_tiro = touch_firing
		else:
			var mouse_b := get_global_mouse_position()
			quer_tiro = (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
				and _hotbar_slot_at(mouse_b) < 0 and not _mute_rect().has_point(mouse_b)
				and not _pause_rect().has_point(mouse_b)) or Input.is_key_pressed(KEY_J)
		if quer_tiro:
			tiro_buffer_t = 0.16
	if p_shoot_cd <= 0.0 and not p_crouch and tiro_buffer_t > 0.0:
		tiro_buffer_t = 0.0
		if touch_mode:
			_shoot(_mira_assistida(touch_aim))
		else:
			_shoot(_direcao_mira())
	if p_pos.x > arena_x and not boss_active and not boss_defeated:
		boss_active = true
		boss_bar_t = 0.0
		boss_ghost = float(boss["hp"])
		_som_intensidade(2)
		som.tocar("chefao")
		_shake(7.0, 0.4)
		_banner(str(fase_atual()["boss"]).to_upper(),
			"Escudo erguido! Acerte pelas costas, por cima ou no ABERTO!"
			if bool(boss.get("escudo", false))
			else ("Fraqueza: RAIO! Desvie da investida e bata no ABERTO!"
				if str(fase_atual().get("boss_especial", "")) == "homem_peixe"
				else "Observe o aviso vermelho e desvie!"))

func _mira_assistida(dir: Vector2) -> Vector2:
	# magnetismo leve: inimigo proximo dentro de um cone puxa a mira um pouco
	var origem := _ponta_varinha(dir)
	var melhor: Vector2 = dir
	var melhor_ang := deg_to_rad(15.0)
	var alvos: Array = []
	for e in enemies:
		if not e.get("morto", false):
			alvos.append(e["pos"] + Vector2(0, -38))
	if boss_active:
		alvos.append(boss["pos"] + Vector2(0, -70))
	for alvo in alvos:
		var para: Vector2 = alvo - origem
		if para.length() > 760.0 or para.length() < 30.0:
			continue
		var ang: float = abs(dir.angle_to(para.normalized()))
		if ang < melhor_ang:
			melhor_ang = ang
			melhor = dir.rotated(clampf(dir.angle_to(para.normalized()),
				-deg_to_rad(10.0), deg_to_rad(10.0)))
	return melhor.normalized()

func _shoot(dir: Vector2) -> void:
	var pw: Dictionary = Powers.LIST[power_idx]
	if not _power_unlocked(power_idx):
		_select_power(power_idx)
		p_shoot_cd = 0.3
		return
	if ammo[power_idx] == 0:
		_popup(p_pos + Vector2(0, -130), "SEM MUNIÇÃO", Color(1, 0.6, 0.4), 22)
		som.tocar("sem_municao")
		p_shoot_cd = 0.3
		return
	if pw["id"] == "nova" and special_meter < 100.0:
		_popup(p_pos + Vector2(0, -130), "NOVA " + str(int(special_meter)) + "%", Color(1, 0.85, 0.3), 22)
		som.tocar("sem_municao")
		p_shoot_cd = 0.3
		return
	p_shoot_cd = pw["cd"]
	tiro_t = 0.34 if pw["id"] == "nova" else 0.20 # sobrancelha de esforco
	recuo_t = 0.16 # recuo do braco/varinha ao atirar
	cam_kick = -dir * 3.0
	if ammo[power_idx] > 0:
		ammo[power_idx] -= 1
	if absf(dir.x) > 0.05:
		p_facing = 1 if dir.x > 0.0 else -1
	# TODA magia nasce na ponta/gema da unica varinha
	var origin := _ponta_varinha(dir)
	var dano: float = float(pw["dano"]) * _dano_mult()
	match pw["id"]:
		"luz":
			som.tocar("luz")
			var end := origin + dir * float(pw["alcance"])
			beams.append({"a":origin, "b":end, "t":0.22})
			_burst(end, pw["cor"], 10, 180.0)
			for e in enemies:
				var c: Vector2 = e["pos"] + Vector2(0, -34)
				if _dist_to_segment(c, origin, end) < 70.0:
					_damage_enemy(e, dano, dir, str(pw["id"]))
					if e["tipo"] in ["spider", "ghost"]:
						e["flee"] = 3.0 # luz espanta aranhas e fantasmas!
			if boss_active and _dist_to_segment(boss["pos"] + Vector2(0, -70), origin, end) < 110.0:
				if _chefe_bloqueia(dir * 800.0):
					_bloqueio_chefe(boss["pos"] + Vector2(boss["dir"] * 95.0, -95.0))
				else:
					_damage_boss(dano, "luz")
		"nova":
			special_meter = 0.0
			som.tocar("nova")
			_shake(11.0, 0.4)
			_hitstop(70)
			var raio_nova: float = 520.0 * (1.0 + 0.25 * _up("nova"))
			_burst(origin, pw["cor"], 80, 640.0) # NOVA nasce na gema da varinha
			_popup(p_pos + Vector2(0, -170), "NOVA ARCANA!", pw["cor"], 44)
			for e in enemies:
				if e["pos"].distance_to(p_pos) < raio_nova:
					_damage_enemy(e, dano * (1.0 + 0.5 * _up("nova")), (e["pos"] - p_pos).normalized(), "nova")
			if boss_active and boss["pos"].distance_to(p_pos) < raio_nova + 40.0:
				_damage_boss(dano * (1.0 + 0.5 * _up("nova")), "nova")
		"granada":
			_som_extra("granada")
			shots.append({"pos":origin, "vel":dir * pw["vel"] + Vector2(0, -330),
				"tipo":"granada", "dano":dano, "cor":pw["cor"], "t":2.6,
				"grav":1250.0, "quiques":1, "dist":0.0,
				"alcance":float(pw["alcance"])})
		_:
			som.tocar(pw["id"] if pw["id"] in ["fogo", "raio", "gelo"] else "tiro",
				1.0, -3.0 if pw["id"] == "varinha" else 0.0)
			shots.append({"pos":origin, "vel":dir * pw["vel"], "tipo":pw["id"],
				"dano":dano, "cor":pw["cor"], "t":2.2, "grav":0.0,
				"dist":0.0, "alcance":float(pw["alcance"])})

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 1.0), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _roll_crit(dano: float) -> Array:
	if _up("critico") > 0 and randf() < 0.15:
		return [dano * 2.0, true]
	return [dano, false]

func _damage_enemy(e: Dictionary, dano_base: float, dir: Vector2,
		fonte: String = "varinha") -> void:
	if e.get("morto", false):
		return
	if str(e.get("estado", "")) == "enterrado" and fonte not in ["explosao", "granada", "nova"]:
		_popup(e["pos"] + Vector2(0, -80), "BLOQUEIO", Color(0.65, 0.9, 1.0), 26)
		return # escorpiao enterrado: so area acerta (contra-jogo claro)
	var dados_e: Dictionary = CRIATURAS.get(str(e["tipo"]), {})
	var mult_fonte := 1.0
	if fonte == str(dados_e.get("fraqueza", "")) or \
			(fonte == "granada" and str(dados_e.get("fraqueza", "")) == "explosao"):
		mult_fonte = float(dados_e.get("mult_fraqueza", 1.5))
	elif fonte == str(dados_e.get("resiste", "")):
		mult_fonte = 0.45
	var roll := _roll_crit(dano_base * mult_fonte)
	var dano: float = roll[0]
	var crit: bool = roll[1]
	if mult_fonte > 1.0 and randf() < 0.35:
		_popup(e["pos"] + Vector2(0, -150), "FRAQUEZA!", Color(1, 0.85, 0.3), 28)
	if str(e["tipo"]) == "cultista" and str(e.get("estado", "")) == "canalizando":
		e["estado"] = "patrulha"
		e["cd"] = 1.6 # bater interrompe a invocacao
	if str(e["tipo"]) == "bruxa_voadora":
		e["flee"] = maxf(float(e.get("flee", 0.0)), 0.7) # apanhou: foge e volta
	e["hp"] -= dano
	e["hit_t"] = 0.12
	var peso: float = 0.3 if e["tipo"] == "knight" else 1.0
	e["kb"] = e.get("kb", Vector2.ZERO) + dir * 300.0 * peso + Vector2(0, -70.0 * peso)
	special_meter = min(100.0, special_meter + 2.2 * (1.0 + 0.4 * _up("nova")))
	_add_combo(1)
	som.tocar("acerto", 1.0 + minf(combo * 0.012, 0.5), -5.0)
	_popup(e["pos"] + Vector2(randf_range(-18, 18), -105),
		("CRIT " if crit else "") + str(int(round(dano))),
		Color(1, 0.85, 0.25) if crit else Color(1, 1, 1), 30 if crit else 21)
	_burst(e["pos"] + Vector2(0, -34), Color(1, 0.8, 0.4), 6, 200.0)
	if e["hp"] <= 0.0 and str(e["tipo"]) == "esqueleto" \
			and not bool(e.get("reviveu", false)) \
			and fonte not in ["luz", "explosao", "granada", "nova"]:
		e["reviveu"] = true
		e["hp"] = float(e["hp_max"]) * 0.45
		e["estado"] = "montando"
		e["estado_t"] = 1.1
		_popup(e["pos"] + Vector2(0, -140), "!", Color(0.85, 0.95, 1), 36)
		_burst(e["pos"] + Vector2(0, -30), Color(0.92, 0.90, 0.82), 20, 260.0)
		return
	if e["hp"] <= 0.0:
		e["morto"] = true
		corpses.append({"tipo":e["tipo"], "pos":e["pos"],
			"vel":dir * 460.0 + Vector2(0, -430.0), "rot":0.0,
			"spin":randf_range(-7.0, 7.0), "t":1.5, "dir":e["dir"],
			"escala": float(e.get("escala", 1.0))})
		var pontos := int(round(100.0 * _combo_mult() * _recompensa_mult()
			* (2.6 if bool(e.get("elite", false)) else 1.0)
			* (4.0 if bool(e.get("mini_chefe", false)) else 1.0)))
		score += pontos
		special_meter = min(100.0, special_meter + 6.0)
		if bool(e.get("mini_chefe", false)):
			_popup(e["pos"] + Vector2(0, -190), "MINI-CHEFE DERROTADO!",
				Color(1, 0.85, 0.3), 34)
			pickups.append({"tipo": "pocao", "pos": e["pos"] + Vector2(0, -60)})
			pickups.append({"tipo": "municao", "pos": e["pos"] + Vector2(70, -60)})
		elif bool(e.get("elite", false)):
			pickups.append({"tipo": ["municao", "energia"][randi() % 2],
				"pos": e["pos"] + Vector2(0, -60)})
		som.tocar("morte_inimigo", 1.0, -3.0)
		_shake(2.5, 0.14)
		_burst(e["pos"] + Vector2(0, -34), Color(0.8, 0.6, 1.0), 26, 340.0)
		_popup(e["pos"] + Vector2(0, -140), "+" + str(pontos), Color(1, 0.9, 0.4), 24)

func _damage_boss(dano_base: float, fonte: String = "varinha") -> void:
	if not boss_active or boss_defeated:
		return
	var roll := _roll_crit(dano_base)
	var dano: float = roll[0]
	# fraqueza clara do Homem-Peixe: RAIO na agua bate x1,6
	if str(fase_atual().get("boss_especial", "")) in ["homem_peixe", "polvo"] and fonte == "raio":
		dano *= 1.6
		if randf() < 0.4:
			_popup(boss["pos"] + Vector2(0, -250), "FRAQUEZA: RAIO!", Color(0.65, 0.9, 1), 28)
	if str(fase_atual().get("boss_especial", "")) == "demonio_fogo" and fonte == "gelo":
		dano *= 1.6
	if boss["fase"] == "recuperacao":
		dano *= 1.5 # janela de punicao: desviar bem tem premio
	elif boss["fase"] == "persegue":
		dano *= 0.65 # ele se defende/mexe: luta longa sem ser esponja
	boss["hp"] -= dano
	boss_ghost_t = 0.0
	boss["hit_t"] = 0.12
	_add_combo(1)
	som.tocar("acerto", 0.8, -5.0)
	_popup(boss["pos"] + Vector2(randf_range(-50, 50), -215),
		("CRIT " if roll[1] else "") + str(int(round(dano))),
		Color(1, 0.85, 0.25) if roll[1] else Color(1, 1, 1), 30 if roll[1] else 21)
	if boss["ground"]:
		boss["pos"].x += sign(boss["pos"].x - p_pos.x) * 3.0
	special_meter = min(100.0, special_meter + 1.8 * (1.0 + 0.4 * _up("nova")))
	_burst(boss["pos"] + Vector2(randf_range(-60, 60), -70), Color(1, 0.6, 0.3), 8, 260.0)
	if boss["hp"] <= boss["hp_max"] * 0.5 and not boss["enfureceu"] and boss["hp"] > 0.0:
		boss["enfureceu"] = true
		som.tocar("chefao", 1.25)
		_shake(8.0, 0.4)
		_popup(boss["pos"] + Vector2(0, -250), "O CHEFÃO ENFURECEU!", Color(1, 0.45, 0.45), 36)
		_som_extra("furia")
		_burst(boss["pos"] + Vector2(0, -80), Color(1, 0.4, 0.4), 40, 420.0)
	if boss["hp"] <= 0.0:
		_win_mission()

func _win_mission() -> void:
	boss_defeated = true
	boss_active = false
	_som_intensidade(0)
	_som_extra("chefao_derrotado")
	score += int(round(2000.0 * _combo_mult() * _recompensa_mult()))
	som.tocar("explosao")
	som.tocar("vitoria")
	_shake(13.0, 0.55)
	_hitstop(110)
	_burst(boss["pos"] + Vector2(0, -70), Color(1, 0.85, 0.3), 110, 580.0)
	_burst(boss["pos"] + Vector2(0, -70), Color(0.8, 0.6, 1), 60, 420.0)
	var f: Dictionary = fase_atual()
	win_stars = 1
	var par: float = float(f["tempo_par"])
	win_rapido = mission_time <= par and deaths <= 1
	win_coleta = crystals_total > 0 and float(crystals_got) / float(crystals_total) >= 0.7
	if win_rapido:
		win_stars += 1
	if win_coleta:
		win_stars += 1
	first_clear = int(stars[mission_idx]) == 0
	if modo_testador:
		# testador: mostra a vitoria, mas nao grava estrela/recorde/
		# desbloqueio nem mexe no progresso salvo do jogador
		unlocked_now = "MODO TESTADOR: progresso nao gravado."
		msg_t = 0.0
		state = "win"
		return
	stars[mission_idx] = maxi(int(stars[mission_idx]), win_stars)
	estrelas_dificuldade[mission_idx] = maxi(
		int(estrelas_dificuldade[mission_idx]), _dificuldade())
	best_score[mission_idx] = maxi(int(best_score[mission_idx]), score)
	recorde_tempo_novo = float(best_time[mission_idx]) <= 0.0 \
		or mission_time < float(best_time[mission_idx])
	if recorde_tempo_novo:
		best_time[mission_idx] = mission_time
	if secret_got:
		segredos[mission_idx] = true
	# desafio opcional da fase
	desafio_ok = false
	match str(f["desafio"]):
		"sem_morrer":
			desafio_ok = deaths == 0
		"combo20":
			desafio_ok = combo_best >= 20
		"segredo":
			desafio_ok = secret_got
		"rapido":
			desafio_ok = mission_time <= par
		"sem_cura":
			desafio_ok = not curou_na_fase
	if desafio_ok:
		desafios_done[mission_idx] = true
	unlocked_now = ""
	if mission_idx == unlocked and mission_idx < Levels.TOTAL_FASES - 1:
		unlocked = mission_idx + 1
		var prox: Dictionary = fases[unlocked]
		unlocked_now = "Nova fase liberada: " + str(unlocked + 1) + " · " + str(prox["nome_curto"])
		if bool(f["marco"]):
			unlocked_now += "
Mundo vencido! " + str(f["mundo_nome"]) + " está livre."
			for i in Powers.LIST.size():
				if int(Powers.LIST[i]["desbloqueio"]) == int(f["mundo"]):
					unlocked_now += "
Novo poder: " + str(Powers.LIST[i]["nome"]) \
						+ " (tecla " + str(Powers.LIST[i]["tecla"]) + ")"
		_som_extra("mundo_desbloqueado" if bool(f["marco"]) else "missao_desbloqueada")
		if bool(f["marco"]):
			_som_extra("poder_novo")
	if mission_idx == Levels.TOTAL_FASES - 1 and not eclipse_liberado:
		eclipse_liberado = true
		unlocked_now = "VOCÊ VENCEU O ECLIPSE!
Modo Eclipse (NG+) liberado nas Opções."
		som.tocar("desbloqueio", 0.8)
	_som_extra("estrela", 0.9 + win_stars * 0.12)
	_save()
	msg_t = 0.0
	state = "win"

func _after_win() -> void:
	som.tocar("clique")
	if modo_testador:
		state = "select"
		return
	if first_clear and bool(fase_atual()["marco"]):
		# 1 ofensiva + 1 mobilidade/defesa + 1 livre; nunca NOVA antes de
		# a NOVA desbloquear (carta morta nao entra)
		var nova_ok: bool = _power_unlocked(7)
		var ofensivas: Array = []
		var suporte: Array = []
		for u in UPGRADE_POOL:
			if u["id"] == "nova" and not nova_ok:
				continue
			if u["cat"] == "ofensiva":
				ofensivas.append(u)
			else:
				suporte.append(u)
		ofensivas.shuffle()
		suporte.shuffle()
		upgrade_choices = [ofensivas[0], suporte[0]]
		var resto: Array = ofensivas.slice(1) + suporte.slice(1)
		resto.shuffle()
		upgrade_choices.append(resto[0])
		upgrade_choices.shuffle()
		_som_extra("carta")
		state = "upgrade"
	else:
		state = "select"

func _pick_upgrade(i: int) -> void:
	if modo_testador:
		state = "select"
		return
	if i < 0 or i >= upgrade_choices.size():
		return
	var id: String = upgrade_choices[i]["id"]
	upgrades[id] = _up(id) + 1
	_apply_upgrades()
	_save()
	_som_extra("carta_rara")
	_show_msg("Melhoria adquirida: " + upgrade_choices[i]["nome"])
	state = "select"

func _hurt(dano: float, ignore_invuln: bool = false) -> void:
	if state != "play":
		return
	if p_invuln > 0.0 and not ignore_invuln:
		return
	if escudo_t > 0.0 and not ignore_invuln:
		escudo_t = 0.0
		p_invuln = 0.8
		_popup(p_pos + Vector2(0, -150), "ESCUDO!", Color(0.55, 0.9, 1), 30)
		_burst(p_pos + Vector2(0, -60), Color(0.55, 0.9, 1), 18, 280.0)
		_som_extra("escudo")
		return
	p_hp -= dano * (1.25 if modo_eclipse and not ignore_invuln else 1.0)
	expr_tipo = "dor" # olho apertado, boca aberta, flash
	expr_t = 0.55
	hp_ghost_t = 0.0
	p_squash = 0.65
	p_invuln = 1.0
	combo = 0
	combo_t = 0.0
	som.tocar("dano")
	_shake(5.0, 0.25)
	if not ignore_invuln:
		p_kb = Vector2(-p_facing * 340.0, -230.0)
	_burst(p_pos + Vector2(0, -60), Color(1, 0.35, 0.35), 12, 260.0)
	if p_hp <= 0.0:
		lives -= 1
		deaths += 1
		if lives < 0:
			expr_tipo = "morte"
			expr_t = 2.0
			som.tocar("derrota")
			_som_intensidade(0)
			state = "over"
		else:
			p_hp = p_hp_max
			p_pos = checkpoint
			p_vel = Vector2.ZERO
			_show_msg("Você caiu! Vidas restantes: " + str(lives))

func _atira_inimigo(e: Dictionary, tipo_tiro: String, vel: Vector2,
		grav: float, dano_base: float) -> void:
	# projetil inimigo com identidade propria e dano escalado
	var f: Dictionary = fase_atual()
	var dano: float = dano_base * float(f.get("escala_dano", 1.0)) \
		* _dif("dano_inimigo") * (1.4 if bool(e.get("elite", false)) else 1.0) \
		* (1.25 if modo_eclipse else 1.0)
	enemy_shots.append({"pos": e["pos"] + Vector2(int(e["dir"]) * 34.0, -62.0),
		"vel": vel, "t": 3.2, "grav": grav, "tipo": tipo_tiro, "dano": dano})

func _update_defesa(delta: float) -> void:
	# circulo de defesa/ondas opcional: sem trava, recompensa ao aguentar
	if defesa.is_empty() or bool(defesa.get("feita", false)):
		return
	var dx: float = absf(p_pos.x - float(defesa["x"]))
	if not bool(defesa.get("ativa", false)):
		if dx < 150.0 and state == "play":
			defesa["ativa"] = true
			defesa["t"] = 0.6
			_popup(p_pos + Vector2(0, -200), "EMBOSCADA!", Color(1, 0.6, 0.5), 34)
			som.tocar("telegrafo", 0.8, -4.0)
		return
	# jogador pode sair: a defesa pausa, nao trava o avanco
	if dx > 620.0:
		return
	defesa["t"] = float(defesa["t"]) - delta
	var vivos_defesa := 0
	for e in enemies:
		if bool(e.get("defesa", false)) and not e.get("morto", false):
			vivos_defesa += 1
	if float(defesa["t"]) <= 0.0 and vivos_defesa == 0:
		var onda := int(defesa["onda"]) + 1
		defesa["onda"] = onda
		if onda > 3:
			defesa["feita"] = true
			defesa["ativa"] = false
			var premio := int(round(800.0 * _recompensa_mult()))
			score += premio
			_popup(p_pos + Vector2(0, -210), "DEFESA VENCIDA!",
				Color(0.5, 1, 0.65), 38)
			_popup(p_pos + Vector2(0, -165), "+" + str(premio),
				Color(1, 0.9, 0.4), 28)
			pickups.append({"tipo": "pocao",
				"pos": Vector2(float(defesa["x"]), GROUND_Y - 60.0)})
			pickups.append({"tipo": "escudo",
				"pos": Vector2(float(defesa["x"]) + 90.0, GROUND_Y - 60.0)})
			som.tocar("desbloqueio", 1.1)
			return
		var mix_d: Array = fase_atual()["inimigos"]
		var quantos := 2 + onda
		for k in quantos:
			if enemies.size() >= 18:
				break
			var tipo_d: String = mix_d[(k + onda * 2) % mix_d.size()]
			var lado := 1.0 if k % 2 == 0 else -1.0
			var sx := clampf(float(defesa["x"]) + lado * (430.0 + k * 90.0),
				80.0, respiro_x - 200.0)
			_spawn(tipo_d, sx, _y_do_tipo(tipo_d), k == quantos - 1 and onda >= 2)
			enemies[enemies.size() - 1]["defesa"] = true
			_burst(Vector2(sx, GROUND_Y - 50), Color(0.75, 0.6, 1), 12, 220.0)
		defesa["t"] = 1.2
		_som_intensidade(1)

func _update_enemies(delta: float) -> void:
	# identidade por tipo: aranha patrulha e salta, morcego mergulha,
	# fantasma some e reaparece perto, cavaleiro avanca de escudo e investe
	var vel_mult: float = float(fase_atual()["escala_vel"]) * _dif("vel_inimigo") \
		* (1.08 if modo_eclipse else 1.0)
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if e.get("morto", false):
			enemies.remove_at(i)
			continue
		e["t"] += delta
		e["hit_t"] -= delta
		e["flee"] -= delta
		e["slow"] -= delta
		e["cd"] = float(e.get("cd", 0.0)) - delta
		e["estado_t"] = float(e.get("estado_t", 0.0)) - delta
		var to_player: float = p_pos.x - e["pos"].x
		var dist: float = abs(to_player)
		var dir_sign := 1 if to_player > 0 else -1
		if e["flee"] > 0.0:
			dir_sign = -dir_sign
		e["dir"] = dir_sign
		var sp: float = vel_mult
		if e["slow"] > 0.0:
			sp *= 0.35
		var estado: String = str(e.get("estado", "patrulha"))
		match e["tipo"]:
			"spider":
				if estado == "preparo": # abaixa e treme: aviso do salto
					if e["estado_t"] <= 0.0:
						e["estado"] = "salto"
						e["estado_t"] = 0.42
						e["kb"] = Vector2(dir_sign * 430.0, -260.0)
				elif estado == "salto":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(0.8, 1.4)
				elif e["flee"] > 0.0:
					e["pos"].x += dir_sign * 165.0 * sp * delta
				elif dist < 430.0:
					e["pos"].x += dir_sign * 148.0 * sp * delta
					if estado == "patrulha" and dist > 170.0 and dist < 330.0 and e["cd"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.38
				else: # patrulha em volta do ponto de origem
					var alvo_p: float = float(e["base_x"]) + sin(e["t"] * 0.55) * 95.0
					e["pos"].x = move_toward(e["pos"].x, alvo_p, 52.0 * delta)
					e["dir"] = 1 if alvo_p > e["pos"].x else -1
				e["pos"].y = minf(e["pos"].y + 900.0 * delta, GROUND_Y) \
					if estado == "salto" else GROUND_Y
			"knight":
				if estado == "preparo": # escudo erguido, pe raspando
					if e["estado_t"] <= 0.0:
						e["estado"] = "investida"
						e["estado_t"] = 0.5
						som.tocar("telegrafo", 1.6, -10.0)
				elif estado == "investida":
					e["pos"].x += dir_sign * 390.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.1, 1.9)
				elif dist < 560.0 and dist > 90.0:
					e["pos"].x += dir_sign * 108.0 * sp * delta
					if estado == "patrulha" and dist < 300.0 and e["cd"] <= 0.0 and e["flee"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.45
				e["pos"].y = GROUND_Y
			"ghost":
				if estado == "sumindo":
					if e["estado_t"] <= 0.0:
						# reaparece a uma distancia justa (nunca em cima)
						var lado := -1.0 if p_pos.x > e["pos"].x else 1.0
						e["pos"] = Vector2(clampf(p_pos.x + lado * 245.0, 80.0, world_w - 80.0),
							p_pos.y - 120.0)
						e["estado"] = "patrulha"
						e["cd"] = randf_range(2.4, 3.6)
						_burst(e["pos"] + Vector2(0, -40), Color(0.8, 0.85, 1, 0.7), 12, 180.0)
				else:
					var target := p_pos + Vector2(0, -70)
					var d: Vector2 = target - (e["pos"] + Vector2(0, -40))
					if d.length() < 640.0:
						var v: Vector2 = d.normalized() * (-175.0 if e["flee"] > 0.0 else 118.0) * sp
						e["pos"] += v * delta
					e["pos"].y += sin(e["t"] * 3.0) * 22.0 * delta
					if estado == "patrulha" and dist > 380.0 and dist < 700.0 and e["cd"] <= 0.0 and e["flee"] <= 0.0:
						e["estado"] = "sumindo"
						e["estado_t"] = 0.55
			"bat":
				if estado == "mergulho":
					var alvo_m := p_pos + Vector2(0, -60)
					e["pos"] += (alvo_m - (e["pos"] + Vector2(0, -30))).normalized() \
						* 395.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "volta"
						e["estado_t"] = 0.8
				elif estado == "volta":
					e["pos"].y = move_toward(e["pos"].y, float(e["base_y"]), 240.0 * delta)
					e["pos"].x += dir_sign * 90.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(0.9, 1.7)
				elif dist < 640.0:
					e["pos"].x += dir_sign * 178.0 * sp * delta
					e["pos"].y = float(e["base_y"]) + sin(e["t"] * 5.0) * 46.0
					if estado == "patrulha" and dist < 330.0 and e["cd"] <= 0.0 and e["flee"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.32
				if estado == "preparo":
					e["pos"].y = move_toward(e["pos"].y, float(e["base_y"]) - 40.0, 200.0 * delta)
					if e["estado_t"] <= 0.0:
						e["estado"] = "mergulho"
						e["estado_t"] = 0.62
			"lobo_musgo":
				if estado == "preparo":
					if e["estado_t"] <= 0.0:
						e["estado"] = "investida"
						e["estado_t"] = 0.45
						e["kb"] = Vector2(dir_sign * 520.0, -180.0)
				elif estado == "investida":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(0.9, 1.6)
				elif dist < 620.0:
					e["pos"].x += dir_sign * 205.0 * sp * delta
					if dist > 200.0 and dist < 380.0 and e["cd"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.34
				e["pos"].y = GROUND_Y
			"coruja_eclipse", "aguia_gelo":
				if estado == "mergulho":
					var alvo_c := p_pos + Vector2(0, -55)
					e["pos"] += (alvo_c - (e["pos"] + Vector2(0, -30))).normalized() \
						* (470.0 if e["tipo"] == "aguia_gelo" else 430.0) * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "volta"
						e["estado_t"] = 0.9
				elif estado == "volta":
					e["pos"].y = move_toward(e["pos"].y, float(e["base_y"]), 260.0 * delta)
					e["pos"].x += dir_sign * 110.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.0, 1.8)
				elif estado == "preparo":
					if e["estado_t"] <= 0.0:
						e["estado"] = "mergulho"
						e["estado_t"] = 0.65
				elif dist < 700.0:
					e["pos"].x += dir_sign * 185.0 * sp * delta
					e["pos"].y = float(e["base_y"]) + sin(e["t"] * 4.0) * 36.0
					if dist < 420.0 and e["cd"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.36
			"bruxa_mercado":
				if dist < 760.0:
					if dist < 300.0:
						e["pos"].x -= dir_sign * 120.0 * sp * delta
					elif dist > 480.0:
						e["pos"].x += dir_sign * 130.0 * sp * delta
					if e["cd"] <= 0.0 and dist < 680.0:
						e["cd"] = randf_range(1.7, 2.5)
						var vx := clampf((p_pos.x - e["pos"].x) * 0.85, -430.0, 430.0)
						_atira_inimigo(e, "pocao", Vector2(vx, -430.0), 820.0, 17.0)
						som.tocar("cuspe", 1.2, -8.0)
				e["pos"].y = GROUND_Y
			"espantalho":
				e["pos"].y = GROUND_Y
				if dist < 260.0 and e["cd"] <= 0.0:
					e["cd"] = randf_range(2.2, 3.2)
					_burst(e["pos"] + Vector2(0, -70), Color(0.92, 0.78, 0.38), 16, 240.0)
					e["pos"].x = clampf(p_pos.x - p_facing * 230.0, 80.0, world_w - 80.0)
					_burst(e["pos"] + Vector2(0, -70), Color(0.92, 0.78, 0.38), 16, 240.0)
					som.tocar("vassoura", 1.4, -8.0)
			"livro_voador":
				if dist < 720.0:
					e["pos"].x += dir_sign * (90.0 if dist > 380.0 else -70.0) * sp * delta
					e["pos"].y = float(e["base_y"]) + sin(e["t"] * 3.4) * 52.0
					if e["cd"] <= 0.0 and dist < 640.0:
						e["cd"] = randf_range(1.8, 2.6)
						var d_p: Vector2 = (p_pos + Vector2(0, -60) \
							- (e["pos"] + Vector2(0, -40))).normalized()
						_atira_inimigo(e, "pagina", d_p * 430.0, 0.0, 15.0)
			"armadura_oca":
				if estado == "giro":
					e["pos"].x += dir_sign * 150.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.4, 2.2)
				elif dist < 640.0:
					e["pos"].x += dir_sign * 82.0 * sp * delta
					if dist < 190.0 and e["cd"] <= 0.0:
						e["estado"] = "giro"
						e["estado_t"] = 0.85
						som.tocar("telegrafo", 1.3, -10.0)
				e["pos"].y = GROUND_Y
			"esqueleto":
				if estado == "montando":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = 1.0
				elif dist < 640.0:
					e["pos"].x += dir_sign * 128.0 * sp * delta
					if e["cd"] <= 0.0 and dist > 260.0 and dist < 620.0:
						e["cd"] = randf_range(2.0, 3.0)
						var vx2 := clampf((p_pos.x - e["pos"].x) * 0.8, -400.0, 400.0)
						_atira_inimigo(e, "osso", Vector2(vx2, -400.0), 800.0, 16.0)
				e["pos"].y = GROUND_Y
			"escorpiao_ouro":
				if estado == "enterrado":
					e["pos"].x = move_toward(e["pos"].x, p_pos.x, 150.0 * sp * delta)
					if e["estado_t"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.42
						_burst(e["pos"], Color(0.85, 0.68, 0.35), 14, 200.0)
				elif estado == "preparo":
					if e["estado_t"] <= 0.0:
						e["estado"] = "ferroada"
						e["estado_t"] = 0.4
						e["kb"] = Vector2(dir_sign * 460.0, -220.0)
				elif estado == "ferroada":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.6, 2.4)
				elif dist < 620.0:
					e["pos"].x += dir_sign * 118.0 * sp * delta
					if dist > 300.0 and e["cd"] <= 0.0:
						e["estado"] = "enterrado"
						e["estado_t"] = 1.5
				e["pos"].y = GROUND_Y
			"yeti":
				if dist < 720.0:
					if dist > 340.0:
						e["pos"].x += dir_sign * 68.0 * sp * delta
					if e["cd"] <= 0.0 and dist < 680.0:
						e["cd"] = randf_range(2.2, 3.2)
						var vx3 := clampf((p_pos.x - e["pos"].x) * 0.82, -420.0, 420.0)
						_atira_inimigo(e, "neve", Vector2(vx3, -460.0), 840.0, 19.0)
				e["pos"].y = GROUND_Y
			"cultista":
				if estado == "canalizando":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(2.6, 3.6)
						if int(e.get("invocacoes", 0)) < 3 and enemies.size() < 18:
							e["invocacoes"] = int(e.get("invocacoes", 0)) + 1
							var tipo_i: String = ["spider", "bat", "ghost"][randi() % 3]
							_spawn(tipo_i, clampf(e["pos"].x + dir_sign * 190.0,
								80.0, world_w - 80.0), _y_do_tipo(tipo_i))
							_burst(enemies[enemies.size() - 1]["pos"] + Vector2(0, -40),
								Color(0.75, 0.55, 1), 18, 260.0)
				elif dist < 760.0:
					if dist < 340.0:
						e["pos"].x -= dir_sign * 105.0 * sp * delta
					elif dist > 520.0:
						e["pos"].x += dir_sign * 115.0 * sp * delta
					if e["cd"] <= 0.0 and dist < 700.0:
						e["estado"] = "canalizando"
						e["estado_t"] = 1.15
				e["pos"].y = GROUND_Y
			"golem_lava":
				if dist < 640.0:
					e["pos"].x += dir_sign * 58.0 * sp * delta
					if int(e["t"] * 2.2) != int((e["t"] - delta) * 2.2):
						rastros_lava.append({"pos": Vector2(e["pos"].x, GROUND_Y), "t": 3.2})
				e["pos"].y = GROUND_Y
			"cao_tres_cabecas":
				# tres cabecas em ciclo: morde/investe, cospe fogo, uiva
				if estado == "preparo":
					if e["estado_t"] <= 0.0:
						var cab := int(e.get("cabeca", 0)) % 3
						e["cabeca"] = cab + 1
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.5, 2.3)
						match cab:
							0:
								e["kb"] = Vector2(dir_sign * 560.0, -200.0)
								som.tocar("chefao", 1.4, -8.0)
							1:
								for k in 3:
									var d_f: Vector2 = (p_pos + Vector2(0, -60) \
										- (e["pos"] + Vector2(0, -70))).normalized()
									_atira_inimigo(e, "fogo_cao",
										d_f.rotated((k - 1) * 0.16) * 470.0, 260.0, 18.0)
								som.tocar("fogo", 0.9, -6.0)
							2:
								_popup(e["pos"] + Vector2(0, -180), "AUUU!",
									Color(0.85, 0.65, 1), 34)
								_som_extra("uivo")
								if enemies.size() < 18:
									_spawn("lobo_musgo", clampf(e["pos"].x - dir_sign * 260.0,
										80.0, world_w - 80.0), GROUND_Y)
				elif dist < 720.0:
					e["pos"].x += dir_sign * 128.0 * sp * delta
					if dist < 560.0 and e["cd"] <= 0.0:
						e["estado"] = "preparo"
						e["estado_t"] = 0.5
				e["pos"].y = GROUND_Y
			"basilisco":
				# olhar petrificante telegrafado: vire de costas ou agache
				if estado == "preparo":
					e["olhar_t"] = float(e.get("olhar_t", 0.0)) + delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(2.4, 3.4)
						var olhando: bool = p_facing == (1 if e["pos"].x > p_pos.x else -1)
						if dist < 560.0 and olhando and not p_crouch and flying <= 0.0:
							petrificado_t = 1.4
							_popup(p_pos + Vector2(0, -170), "PETRIFICADO!",
								Color(0.85, 0.90, 1), 32)
							som.tocar("telegrafo", 0.6, -4.0)
				elif estado == "bote":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.6, 2.4)
				elif dist < 760.0:
					if dist > 380.0:
						e["pos"].x += dir_sign * 96.0 * sp * delta
					if e["cd"] <= 0.0 and dist < 620.0:
						if dist < 300.0:
							e["estado"] = "bote"
							e["estado_t"] = 0.42
							e["kb"] = Vector2(dir_sign * 520.0, -240.0)
						elif int(e["t"]) % 2 == 0:
							e["estado"] = "preparo"
							e["estado_t"] = 0.85
							e["olhar_t"] = 0.0
							som.tocar("telegrafo", 0.9, -8.0)
						else:
							e["cd"] = randf_range(2.0, 2.8)
							var vx4 := clampf((p_pos.x - e["pos"].x) * 0.85, -440.0, 440.0)
							_atira_inimigo(e, "veneno", Vector2(vx4, -420.0), 820.0, 18.0)
				e["pos"].y = GROUND_Y
			"dragao":
				# voo com rasante, baforada telegrafada, pouso que treme
				if estado == "rasante":
					e["pos"] += Vector2(dir_sign * 520.0, 120.0) * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "volta"
						e["estado_t"] = 1.0
				elif estado == "volta":
					e["pos"].y = move_toward(e["pos"].y, float(e["base_y"]), 240.0 * delta)
					e["pos"].x += dir_sign * 150.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.6, 2.6)
				elif estado == "preparo":
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(2.2, 3.2)
						for k in 5:
							var d_b: Vector2 = (p_pos + Vector2((k - 2) * 70.0, -30) \
								- (e["pos"] + Vector2(0, -60))).normalized()
							_atira_inimigo(e, "fogo_cao", d_b * 500.0, 180.0, 19.0)
						rastros_lava.append({"pos": Vector2(p_pos.x, GROUND_Y), "t": 2.6})
						som.tocar("fogo", 0.7, -4.0)
						_shake(4.0, 0.25)
				elif dist < 820.0:
					e["pos"].x += dir_sign * 140.0 * sp * delta
					e["pos"].y = float(e["base_y"]) + sin(e["t"] * 2.6) * 42.0
					if e["cd"] <= 0.0 and dist < 640.0:
						if dist > 380.0:
							e["estado"] = "rasante"
							e["estado_t"] = 0.7
						else:
							e["estado"] = "preparo"
							e["estado_t"] = 0.65
							som.tocar("telegrafo", 0.8, -8.0)
			"bruxa_voadora":
				# voa em onda por cima, mergulha, cospe pocao roxa
				if estado == "mergulho":
					var alvo_b := p_pos + Vector2(0, -70)
					e["pos"] += (alvo_b - (e["pos"] + Vector2(0, -40))).normalized() \
						* 440.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "volta"
						e["estado_t"] = 0.9
				elif estado == "volta":
					e["pos"].y = move_toward(e["pos"].y, float(e["base_y"]), 280.0 * delta)
					e["pos"].x += dir_sign * 130.0 * sp * delta
					if e["estado_t"] <= 0.0:
						e["estado"] = "patrulha"
						e["cd"] = randf_range(1.2, 2.0)
				elif dist < 780.0:
					var fuga := -1.0 if e["flee"] > 0.0 else 1.0
					e["pos"].x += dir_sign * fuga * 175.0 * sp * delta
					e["pos"].y = float(e["base_y"]) + sin(e["t"] * 3.8) * 48.0
					if e["cd"] <= 0.0 and dist < 620.0 and e["flee"] <= 0.0:
						if dist < 360.0:
							e["estado"] = "mergulho"
							e["estado_t"] = 0.6
							_som_extra("risada", 1.1)
						else:
							e["cd"] = randf_range(1.9, 2.7)
							var vx5 := clampf((p_pos.x - e["pos"].x) * 0.82, -420.0, 420.0)
							_atira_inimigo(e, "pocao", Vector2(vx5, -380.0), 800.0, 17.0)
			"homem_peixe", "peixe_menor", "polvo", "demonio_fogo":
				# nadam/voam em onda atras do jogador; homem-peixe cospe bolhas
				var vel_nado: float = 150.0 if e["tipo"] in ["homem_peixe", "polvo", "demonio_fogo"] else 215.0
				if dist < 820.0:
					e["pos"].x += dir_sign * vel_nado * sp * delta
					e["pos"].y = float(e["base_y"]) + sin(e["t"] * 3.4) * 36.0
					if e["tipo"] == "homem_peixe" and e["cd"] <= 0.0 and dist < 640.0:
						e["cd"] = randf_range(1.8, 2.6)
						var d_bol: Vector2 = (p_pos + Vector2(0, -60) \
							- (e["pos"] + Vector2(0, -70))).normalized()
						_atira_inimigo(e, "bolha", d_bol * 480.0, -60.0, 18.0)
		var kb: Vector2 = e.get("kb", Vector2.ZERO)
		if kb.length() > 4.0:
			e["pos"] += kb * delta
			e["kb"] = kb.move_toward(Vector2.ZERO, 1500.0 * delta)
			if e["tipo"] in ["spider", "knight"] and str(e.get("estado", "")) != "salto":
				e["pos"].y = min(e["pos"].y, GROUND_Y)
		e["pos"].x = clamp(e["pos"].x, 60.0, world_w - 60.0)
		var dados_c: Dictionary = CRIATURAS.get(str(e["tipo"]), {})
		var raio_c: float = float(dados_c.get("raio", 46.0)) * float(e.get("escala", 1.0)) + 14.0
		if str(e.get("estado", "")) == "giro":
			raio_c += 34.0
		if str(e.get("estado", "")) not in ["enterrado", "montando"] \
				and (e["pos"] + Vector2(0, -40)).distance_to(p_pos + Vector2(0, -50)) < raio_c:
			_hurt(float(e.get("dano_contato", 16.0)))
	for i in range(rastros_lava.size() - 1, -1, -1):
		rastros_lava[i]["t"] -= delta
		if float(rastros_lava[i]["t"]) <= 0.0:
			rastros_lava.remove_at(i)
		elif p_ground and flying <= 0.0 \
				and absf(p_pos.x - float(rastros_lava[i]["pos"].x)) < 46.0:
			_hurt(14.0 * _dif("dano_inimigo"))

func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s["t"] -= delta
		s["vel"].y += s["grav"] * delta
		s["pos"] += s["vel"] * delta
		s["dist"] = float(s.get("dist", 0.0)) + s["vel"].length() * delta
		var no_alcance: bool = float(s["dist"]) >= float(s.get("alcance", 9999.0))
		var dead: bool = s["t"] <= 0.0 or s["pos"].y > GROUND_Y + 30.0 or no_alcance
		if no_alcance and s["tipo"] != "granada":
			# fim do alcance: desvanece com faisca (nada de bala eterna)
			_burst(s["pos"], Color(s["cor"].r, s["cor"].g, s["cor"].b, 0.8), 5, 110.0)
		if s["tipo"] == "granada" and s["pos"].y >= GROUND_Y - 6.0 and s["vel"].y > 0.0:
			if int(s.get("quiques", 0)) > 0 and not dead:
				s["quiques"] = int(s["quiques"]) - 1
				s["pos"].y = GROUND_Y - 6.0
				s["vel"].y *= -0.45
				s["vel"].x *= 0.65
				_burst(s["pos"], Color(0.9, 0.8, 0.6), 5, 130.0)
			else:
				_explode(s["pos"], s["dano"], 130.0, "granada")
				dead = true
		elif s["tipo"] == "granada" and dead:
			_explode(s["pos"], s["dano"], 130.0, "granada")
		if not dead:
			for e in enemies:
				if e.get("morto", false):
					continue
				var c: Vector2 = e["pos"] + Vector2(0, -38)
				var radius: float = float(CRIATURAS.get(str(e["tipo"]), {}).get("raio", 44.0)) \
					* float(e.get("escala", 1.0)) + 8.0
				if s["pos"].distance_to(c) < radius:
					# escudo do cavaleiro barra tiro vindo da frente: BLOQUEIO!
					if e["tipo"] == "knight" and s["vel"].x * e["dir"] < 0.0 and abs(s["vel"].y) < 420.0:
						_popup(e["pos"] + Vector2(0, -150), "BLOQUEIO", Color(0.65, 0.9, 1.0), 40)
						_som_extra("escudo")
						_burst(s["pos"], Color(0.8, 0.92, 1.0), 12, 300.0)
					else:
						if s["tipo"] == "gelo":
							e["slow"] = 2.5
						if s["tipo"] == "explosao":
							_explode(s["pos"], s["dano"], 110.0)
						else:
							_damage_enemy(e, s["dano"], s["vel"].normalized(), str(s["tipo"]))
					dead = s["tipo"] != "raio"
					break
			if not dead and boss_active:
				if s["pos"].distance_to(boss["pos"] + Vector2(0, -70)) < 105.0:
					if s["tipo"] == "explosao":
						_explode(s["pos"], s["dano"], 110.0) # area fura o escudo
						dead = true
					elif _chefe_bloqueia(s["vel"]):
						_bloqueio_chefe(s["pos"])
						dead = true # escudo para ate o raio perfurante
					else:
						_damage_boss(s["dano"], str(s["tipo"]))
						dead = s["tipo"] != "raio"
		if dead:
			shots.remove_at(i)
	for i in range(enemy_shots.size() - 1, -1, -1):
		var s: Dictionary = enemy_shots[i]
		s["t"] -= delta
		s["vel"].y += float(s.get("grav", 500.0)) * delta
		s["pos"] += s["vel"] * delta
		s["dist"] = float(s.get("dist", 0.0)) + s["vel"].length() * delta
		var tipo_tiro: String = str(s.get("tipo", "cuspe"))
		var acertou := false
		if tipo_tiro == "onda":
			s["pos"].y = GROUND_Y - 20.0
			acertou = p_ground and absf(s["pos"].x - p_pos.x) < 52.0
			if int(time * 20.0) % 2 == 0:
				particles.append({"pos": s["pos"] + Vector2(0, -8),
					"vel": Vector2(-s["vel"].x * 0.2, -120.0), "t": 0.4,
					"color": Color(1, 0.5, 0.25, 0.8), "r": 4.0})
		else:
			acertou = s["pos"].distance_to(p_pos + Vector2(0, -55)) < 42.0
		if acertou:
			_hurt(float(s.get("dano", 16.0 * _dif("dano_inimigo"))))
			enemy_shots.remove_at(i)
		elif s["t"] <= 0.0 or s["pos"].y > GROUND_Y + 20.0 \
				or float(s.get("dist", 0.0)) >= float(s.get("alcance", 760.0)):
			enemy_shots.remove_at(i)

func _explode(pos: Vector2, dano: float, radius: float,
		fonte: String = "explosao") -> void:
	som.tocar("explosao", 1.0, -2.0)
	_shake(6.0, 0.3)
	_hitstop(45)
	_burst(pos, Color(1, 0.55, 0.2), 34, 460.0)
	_burst(pos, Color(1, 0.85, 0.4), 18, 300.0)
	for e in enemies:
		if (e["pos"] + Vector2(0, -34)).distance_to(pos) < radius:
			_damage_enemy(e, dano, (e["pos"] - pos).normalized(), fonte)
	if boss_active and (boss["pos"] + Vector2(0, -70)).distance_to(pos) < radius + 60.0:
		_damage_boss(dano, fonte)

## Chefe de escudo bloqueia tiro FRONTAL enquanto persegue (escudo
## erguido). No telegrafo, no ataque e na janela ABERTO ele baixa o
## escudo: e a janela de punicao. Costas, tiro de cima (vel.y forte),
## explosao/granada/NOVA (dano de area) furam o bloqueio.
func _chefe_bloqueia(vel: Vector2) -> bool:
	return boss_active and bool(boss.get("escudo", false)) \
		and str(boss.get("fase", "")) == "persegue" \
		and vel.x * float(boss.get("dir", -1)) < 0.0 \
		and absf(vel.y) < 420.0

func _bloqueio_chefe(pos: Vector2) -> void:
	_burst(pos, Color(0.8, 0.92, 1.0), 14, 320.0)
	if float(boss.get("bloqueio_cd", 0.0)) > 0.0:
		return
	boss["bloqueio_cd"] = 0.35
	_popup(boss["pos"] + Vector2(0, -215), "BLOQUEIO", Color(0.65, 0.9, 1.0), 44)
	_som_extra("escudo")

func _update_boss(delta: float) -> void:
	if not boss_active:
		return
	boss["hit_t"] -= delta
	boss["bloqueio_cd"] = maxf(0.0, float(boss.get("bloqueio_cd", 0.0)) - delta)
	boss["estado_t"] = float(boss.get("estado_t", 0.0)) + delta
	var enfurecido: bool = boss["enfureceu"]
	boss["dir"] = 1 if p_pos.x > boss["pos"].x else -1
	match boss["fase"]:
		"persegue":
			if boss["ground"]:
				boss["pos"].x += boss["dir"] * (150.0 if enfurecido else 104.0) \
					* (1.12 if modo_eclipse else 1.0) / _dif("ritmo_chefe") * delta
				boss["t"] += delta
				if boss["t"] > (1.35 if enfurecido else 2.0) * _dif("ritmo_chefe") \
						* (0.82 if modo_eclipse else 1.0):
					boss["t"] = 0.0
					# padrao proprio do chefe: ciclo fixo de movimentos,
					# sempre com telegrafo antes (furia acelera, nao troca)
					var padrao: Array = boss.get("padrao", ["salto", "cuspe"])
					var atk: String = str(padrao[int(boss["padrao_i"]) % padrao.size()])
					boss["padrao_i"] = int(boss["padrao_i"]) + 1
					if atk == "reforcos" and int(boss["reforcos_usados"]) >= (3 if enfurecido else 2):
						atk = "cuspe" # reforcos limitados
					boss["ataque"] = atk
					boss["fase"] = "telegrafo"
					boss["estado_t"] = 0.0
					boss["tele_t"] = (0.68 if enfurecido else 0.88) * _dif("telegrafo")
					boss["tele_total"] = boss["tele_t"]
					boss["alvo_x"] = p_pos.x
					if atk == "chuva":
						var xs: Array = []
						for k in 5:
							xs.append(clampf(p_pos.x + (k - 2) * 150.0, arena_x + 40.0, world_w - 80.0))
						boss["chuva_xs"] = xs
					som.tocar("telegrafo")
			else:
				_boss_air(delta)
		"telegrafo":
			boss["tele_t"] -= delta
			if boss["ataque"] in ["salto", "teleporte"]:
				boss["alvo_x"] = lerpf(float(boss["alvo_x"]), p_pos.x, delta * 1.6)
			if boss["tele_t"] <= 0.0:
				_boss_attack()
		"ataque":
			if boss["ground"]:
				_boss_recuperacao()
			else:
				_boss_air(delta)
		"recuperacao":
			boss["t"] -= delta
			if boss["t"] <= 0.0:
				# cadeia: em furia/marco ele emenda outro ataque as vezes
				var quer_cadeia: bool = (enfurecido or bool(fase_atual()["marco"])) \
					and int(boss.get("cadeia", 0)) < 1 and randf() < 0.55
				if quer_cadeia:
					boss["cadeia"] = int(boss.get("cadeia", 0)) + 1
					var padrao_c: Array = boss.get("padrao", ["salto"])
					boss["ataque"] = str(padrao_c[int(boss["padrao_i"]) % padrao_c.size()])
					boss["padrao_i"] = int(boss["padrao_i"]) + 1
					boss["fase"] = "telegrafo"
					boss["tele_t"] = 0.62 * _dif("telegrafo")
					boss["tele_total"] = boss["tele_t"]
					boss["alvo_x"] = p_pos.x
					som.tocar("telegrafo", 1.2)
				else:
					boss["cadeia"] = 0
					boss["fase"] = "persegue"
					boss["t"] = 0.0
				boss["estado_t"] = 0.0
	# redemoinho do Homem-Peixe puxa o jogador durante o telegrafo/ataque
	if str(boss.get("ataque", "")) == "redemoinho" and boss["fase"] in ["telegrafo", "ataque"]:
		var centro_r: Vector2 = boss["pos"] + Vector2(boss["dir"] * 190.0, -70)
		var para_r: Vector2 = centro_r - (p_pos + Vector2(0, -55))
		if para_r.length() > 60.0 and para_r.length() < 560.0:
			p_pos += para_r.normalized() * 150.0 * delta
		if int(time * 18.0) % 2 == 0:
			particles.append({"pos": centro_r + Vector2(randf_range(-90, 90), randf_range(-70, 70)),
				"vel": Vector2(randf_range(-60, 60), -90.0), "t": 0.5,
				"color": Color(0.65, 0.92, 1, 0.8), "r": 3.6})
	boss["pos"].x = clamp(boss["pos"].x, arena_x - 80.0, world_w - 120.0)
	if (boss["pos"] + Vector2(0, -60)).distance_to(p_pos + Vector2(0, -50)) < 105.0:
		_hurt(24.0 * _dif("dano_inimigo") * (1.25 if modo_eclipse else 1.0))

func _boss_air(delta: float) -> void:
	boss["vel"].y += GRAVITY * delta
	boss["pos"] += boss["vel"] * delta
	if boss["pos"].y >= GROUND_Y:
		boss["pos"].y = GROUND_Y
		boss["ground"] = true
		som.tocar("explosao", 0.7, -4.0)
		_shake(7.0, 0.3)
		_burst(boss["pos"], Color(0.7, 0.6, 0.9), 26, 340.0)
		if abs(p_pos.x - boss["pos"].x) < 160.0 and p_ground:
			_hurt(24.0 * _dif("dano_inimigo") * (1.25 if modo_eclipse else 1.0))

func _boss_recuperacao() -> void:
	boss["fase"] = "recuperacao"
	boss["estado_t"] = 0.0
	boss["t"] = 0.72 # janela ABERTO um pouco menor: punir exige rapidez
	_popup(boss["pos"] + Vector2(0, -235), "ABERTO!", COR_OURO, 38)
	_som_extra("aberto")

func _boss_attack() -> void:
	var enfurecido: bool = boss["enfureceu"]
	boss["fase"] = "ataque"
	boss["estado_t"] = 0.0
	match boss["ataque"]:
		"salto":
			var dx: float = clampf(float(boss["alvo_x"]) - boss["pos"].x, -520.0, 520.0)
			boss["vel"] = Vector2(dx * 1.15, -800.0)
			boss["ground"] = false
		"investida":
			boss["vel"] = Vector2(boss["dir"] * (620.0 if enfurecido else 500.0), -260.0)
			boss["ground"] = false
			som.tocar("chefao", 1.5, -6.0)
		"cuspe":
			var n := 5 if enfurecido else 3
			for k in range(-(n / 2), n / 2 + 1):
				var d: Vector2 = (p_pos + Vector2(0, -60) - (boss["pos"] + Vector2(0, -90))).normalized()
				enemy_shots.append({"pos": boss["pos"] + Vector2(boss["dir"] * 70, -90),
					"vel": d.rotated(k * 0.2) * 500.0, "t": 3.0, "grav": 500.0, "tipo": "cuspe", "dano": 19.0 * _dif("dano_inimigo")})
			som.tocar("fogo", 0.8)
			_boss_recuperacao()
		"rajada":
			var n2 := 4 if enfurecido else 3
			for k in n2:
				var d2: Vector2 = (p_pos + Vector2(0, -60) - (boss["pos"] + Vector2(0, -90))).normalized()
				enemy_shots.append({"pos": boss["pos"] + Vector2(boss["dir"] * (70 + k * 46), -90),
					"vel": d2 * (600.0 + k * 60.0), "t": 2.6, "grav": 60.0, "tipo": "cuspe", "dano": 18.0 * _dif("dano_inimigo")})
			som.tocar("raio", 0.7)
			_boss_recuperacao()
		"teleporte":
			_burst(boss["pos"] + Vector2(0, -80), Color(0.75, 0.55, 1), 36, 380.0)
			var lado := -1.0 if float(boss["alvo_x"]) > boss["pos"].x else 1.0
			boss["pos"].x = clampf(float(boss["alvo_x"]) + lado * 210.0,
				arena_x - 60.0, world_w - 140.0)
			boss["pos"].y = GROUND_Y
			boss["ground"] = true
			_burst(boss["pos"] + Vector2(0, -80), Color(0.75, 0.55, 1), 36, 380.0)
			som.tocar("vassoura", 0.7)
			_som_extra("portal", 0.8)
			_boss_recuperacao()
		"onda":
			var n3 := 2 if enfurecido else 1
			for k in n3:
				var dir_o: int = boss["dir"] if k == 0 else -boss["dir"]
				enemy_shots.append({"pos": Vector2(boss["pos"].x + dir_o * 90.0, GROUND_Y - 20),
					"vel": Vector2(dir_o * 420.0, 0), "t": 2.4, "grav": 0.0, "tipo": "onda", "dano": 20.0 * _dif("dano_inimigo")})
			som.tocar("explosao", 0.9, -3.0)
			_som_extra("onda")
			_shake(5.0, 0.25)
			_boss_recuperacao()
		"chuva":
			for cx in boss.get("chuva_xs", []):
				enemy_shots.append({"pos": Vector2(float(cx), 40.0),
					"vel": Vector2(randf_range(-30.0, 30.0), 260.0), "t": 2.2,
					"grav": 620.0, "tipo": "chuva", "dano": 18.0 * _dif("dano_inimigo")})
			som.tocar("fogo", 0.6)
			_boss_recuperacao()
		"baforada":
			# baforada do dragao: cone de fogo + chao pegando fogo
			for k in 6:
				var d_bf: Vector2 = (p_pos + Vector2((k - 2) * 80.0, -20) \
					- (boss["pos"] + Vector2(boss["dir"] * 90, -100))).normalized()
				enemy_shots.append({"pos": boss["pos"] + Vector2(boss["dir"] * 90, -100),
					"vel": d_bf * 540.0, "t": 2.4, "grav": 160.0,
					"tipo": "fogo_cao", "dano": 21.0 * _dif("dano_inimigo")})
			rastros_lava.append({"pos": Vector2(p_pos.x, GROUND_Y), "t": 3.0})
			rastros_lava.append({"pos": Vector2(p_pos.x + 110.0, GROUND_Y), "t": 3.0})
			_som_extra("baforada")
			_shake(6.0, 0.35)
			_boss_recuperacao()
		"investida_agua":
			# nada em investida telegrafada; bate na parede/ruina e abre
			# a janela ABERTO (recuperacao com dano x1,5)
			boss["vel"] = Vector2(boss["dir"] * (760.0 if enfurecido else 640.0), -150.0)
			boss["ground"] = false
			som.tocar("chefao", 1.4, -6.0)
			_burst(boss["pos"] + Vector2(0, -60), Color(0.65, 0.92, 1), 24, 320.0)
		"redemoinho":
			# o redemoinho puxa no _update_boss; aqui so o espetaculo
			som.tocar("vassoura", 0.6)
			_popup(boss["pos"] + Vector2(0, -240), "REDEMOINHO!", Color(0.65, 0.92, 1), 32)
			_boss_recuperacao()
		"jato_bolhas":
			var nb := 7 if enfurecido else 5
			for k in nb:
				var db: Vector2 = (p_pos + Vector2(0, -60) - (boss["pos"] + Vector2(boss["dir"] * 80, -110))).normalized()
				enemy_shots.append({"pos": boss["pos"] + Vector2(boss["dir"] * 80, -110),
					"vel": db.rotated((k - nb / 2) * 0.16) * 520.0, "t": 2.8,
					"grav": -60.0, "tipo": "bolha", "dano": 18.0 * _dif("dano_inimigo")})
			som.tocar("fogo", 0.6)
			_boss_recuperacao()
		"cauda_onda":
			# batida de cauda levanta onda dos dois lados
			for dir_o in [boss["dir"], -boss["dir"]]:
				enemy_shots.append({"pos": Vector2(boss["pos"].x + dir_o * 110.0, GROUND_Y - 20),
					"vel": Vector2(dir_o * 460.0, 0), "t": 2.4, "grav": 0.0,
					"tipo": "onda", "dano": 21.0 * _dif("dano_inimigo")})
			som.tocar("explosao", 0.8, -3.0)
			_shake(6.0, 0.3)
			_burst(boss["pos"], Color(0.65, 0.92, 1), 30, 380.0)
			_boss_recuperacao()
		"reforcos":
			boss["reforcos_usados"] = int(boss["reforcos_usados"]) + 1
			var quantos := 3 if enfurecido else 2
			var mix_r: Array = fase_atual()["inimigos"]
			for k in quantos:
				var tipo_r: String = "peixe_menor" if str(fase_atual().get("boss_especial", "")) == "homem_peixe" else mix_r[k % mix_r.size()]
				_spawn(tipo_r, clampf(boss["pos"].x - 200.0 - k * 110.0, arena_x, world_w - 100.0),
					_y_do_tipo(tipo_r))
			_popup(boss["pos"] + Vector2(0, -210), "CHAMOU REFORÇOS!", Color(1, 0.6, 0.6), 26)
			som.tocar("chefao", 1.3, -6.0)
			_boss_recuperacao()

func _update_pickups() -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Dictionary = pickups[i]
		if pk["pos"].distance_to(p_pos + Vector2(0, -55)) < 62.0:
			match pk["tipo"]:
				"vida", "pocao":
					curou_na_fase = true
					var cura_item: float = CURA_ITEM * _dif("cura")
					p_hp = minf(p_hp_max, p_hp + cura_item)
					_som_extra("cura")
					_popup(p_pos + Vector2(0, -140),
						"POÇÃO! +" + str(int(cura_item)) if pk["tipo"] == "pocao" else "+VIDA",
						Color(0.5, 1, 0.6), 28)
				"municao":
					for j in ammo.size():
						if ammo[j] >= 0 and _power_unlocked(j):
							ammo[j] += 8
					som.tocar("coleta", 0.9)
					_popup(p_pos + Vector2(0, -140), "+MUNIÇÃO", Color(1, 0.9, 0.4), 28)
				"energia":
					special_meter = minf(100.0, special_meter + 25.0)
					som.tocar("cristal_grande", 1.2, -6.0)
					_popup(p_pos + Vector2(0, -140), "ENERGIA NOVA!",
						Color(1, 0.85, 0.3), 28)
				"escudo":
					escudo_t = 9.0
					_som_extra("escudo")
					_popup(p_pos + Vector2(0, -140), "ESCUDO!",
						Color(0.55, 0.9, 1), 30)
				"vassoura", "moto", "hipogrifo":
					veiculo = str(pk["tipo"])
					flying = VOO_DURACAO + (2.0 if veiculo == "moto" else 3.0 if veiculo == "hipogrifo" else 0.0)
					if veiculo == "moto":
						_som_extra("motor")
					elif veiculo == "hipogrifo":
						_som_extra("relincho")
						_som_extra("asas")
					else:
						som.tocar("vassoura")
					if veiculo == "hipogrifo":
						# item no voo: cristal de energia ao montar
						special_meter = minf(100.0, special_meter + 25.0)
						_popup(p_pos + Vector2(0, -185), "ENERGIA NOVA!",
							Color(1, 0.85, 0.3), 26)
					if veiculo == "moto":
						# item no sidecar: pocao coletada ao pegar a moto
						curou_na_fase = true
						p_hp = minf(p_hp_max, p_hp + 20.0 * _dif("cura"))
						_popup(p_pos + Vector2(0, -185), "POÇÃO!",
							Color(0.5, 1, 0.6), 26)
					_popup(p_pos + Vector2(0, -150),
						"MOTO VOADORA!" if veiculo == "moto" else "HIPOGRIFO!" if veiculo == "hipogrifo" else "VASSOURA VOADORA!",
						Color(1, 0.85, 0.3), 34)
					_show_msg("Voando! " + ("Joystick sobe e desce, mire e atire" if touch_mode
						else "W/S sobe e desce, mouse mira e atira"))
			expr_tipo = "feliz" # alegria ao pegar item
			expr_t = 0.7
			_burst(pk["pos"], Color(1, 0.9, 0.5), 14, 220.0)
			pickups.remove_at(i)
	for i in range(crystals.size() - 1, -1, -1):
		var c: Dictionary = crystals[i]
		c["t"] += 0.016
		if c["grande"] and not grade_aberta:
			continue # atras da grade: visivel, mas so com a alavanca
		if c["pos"].distance_to(p_pos + Vector2(0, -55)) < 58.0:
			crystals_got += 1
			if not modo_testador:
				total_crystals += 1
			if c["grande"]:
				expr_tipo = "feliz"
				expr_t = 0.8
			crystal_pulse = 1.0
			special_meter = min(100.0, special_meter + (10.0 if c["grande"] else 2.5))
			var pontos := int(round((150.0 if c["grande"] else 25.0) * _combo_mult() * _recompensa_mult()))
			score += pontos
			_add_combo(1)
			if c["grande"]:
				secret_got = true
				som.tocar("cristal_grande")
				_som_extra("segredo")
				_popup(c["pos"] + Vector2(0, -60), "SEGREDO! +" + str(pontos), Color(0.65, 0.95, 1), 34)
				_burst(c["pos"], Color(0.65, 0.95, 1), 34, 360.0)
			else:
				_som_extra("moeda", 1.0 + minf(combo * 0.02, 0.6))
				_popup(c["pos"] + Vector2(0, -36), "+" + str(pontos), Color(0.65, 0.95, 1), 20)
				_burst(c["pos"], Color(0.65, 0.95, 1), 10, 200.0)
			crystals.remove_at(i)
	# trecho de voo: aneis dao pontos/NOVA, obstaculos machucam
	if flying > 0.0:
		for anel in aneis_voo:
			if not bool(anel.get("pego", false)) \
					and (p_pos + Vector2(0, -55)).distance_to(anel["pos"]) < 62.0:
				anel["pego"] = true
				var pts_anel := int(round(150.0 * _recompensa_mult()))
				score += pts_anel
				special_meter = minf(100.0, special_meter + 8.0)
				_popup(anel["pos"] + Vector2(0, -70), "+" + str(pts_anel),
					Color(1, 0.9, 0.4), 26)
				som.tocar("cristal_grande", 1.3, -8.0)
				_burst(anel["pos"], Color(1, 0.85, 0.3), 18, 280.0)
		for obs in obstaculos_voo:
			if (p_pos + Vector2(0, -55)).distance_to(obs["pos"]) < 48.0:
				_hurt(15.0 * _dif("dano_inimigo"))

# ---------------- desenho ----------------

func _draw() -> void:
	if state not in ["opcoes", "colecao", "criar"]:
		draw_set_transform(shake_off, 0, Vector2.ONE)
		_draw_background()
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if state in ["play", "pause", "win", "over", "upgrade"]:
		_draw_fundo_animado()
		_draw_relampago()
	if state == "dificuldade":
		_draw_dificuldade()
		_draw_portrait_hint()
		_draw_fade()
		return
	if state == "idioma":
		_draw_idioma()
		_draw_portrait_hint()
		_draw_fade()
		return
	if state == "title":
		_draw_title()
		_draw_mute_btn()
		_draw_portrait_hint()
		_draw_fade()
		return
	if state == "select":
		_draw_select()
		_draw_mute_btn()
		_draw_portrait_hint()
		_draw_fade()
		return
	if state == "opcoes":
		_draw_opcoes()
		_draw_portrait_hint()
		_draw_fade()
		return
	if state == "colecao":
		_draw_colecao()
		_draw_portrait_hint()
		_draw_fade()
		return
	if state == "criar":
		_draw_criar()
		_draw_portrait_hint()
		_draw_fade()
		return
	draw_set_transform(shake_off, 0, Vector2.ONE)
	_draw_world()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_draw_vinheta()
	_draw_hud()
	if touch_mode and state in ["play", "pause"]:
		_draw_touch_controls()
	if state == "pause":
		_draw_pause()
	elif state == "win":
		_draw_win()
	elif state == "over":
		_draw_over()
	elif state == "upgrade":
		_draw_upgrade()
	if banner_t > 0.0 and state == "play":
		_draw_banner()
	elif msg_t > 0.0 and state == "play":
		_center_text(msg, 32, Color(1, 0.92, 0.6), -138)
	_draw_portrait_hint()
	_draw_fade()

func _draw_dificuldade() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.02, 0.07, 0.55))
	_center_text("ESCOLHA A DIFICULDADE", 44, Color(1, 0.88, 0.45), -252)
	_center_text("Pode trocar depois nas opções, sem perder o progresso.",
		22, COR_TEXTO, -208)
	var cores := [Color(0.45, 0.95, 0.55), Color(1, 0.85, 0.3), Color(1, 0.45, 0.4)]
	var detalhes := [
		"Vida 120 · bichos 72% HP\nDano recebido 65% · mais cura\nPontos x0,8",
		"Vida 100 · bichos 100% HP\nDano recebido 100%\nPontos x1,0",
		"Vida 100 · bichos 135% HP\nDano recebido 135% · pouca cura\nPontos x1,6"]
	for i in 3:
		var r := _dificuldade_card_rect(i)
		var foco: bool = dificuldade_foco == i
		_draw_panel(r, Color(0.10, 0.09, 0.20, 0.96) if foco
			else Color(0.05, 0.05, 0.12, 0.92), cores[i])
		if foco:
			draw_rect(r.grow(4), Color(cores[i], 0.55), false, 4.0)
		var nome: String = ["FÁCIL", "MÉDIO", "DIFÍCIL"][i]
		_texto(nome, r.position + Vector2((r.size.x - _largura(nome, 40)) / 2.0, 58),
			40, cores[i])
		var desc: String = DIFICULDADES[i]["desc"]
		_texto(desc, r.position + Vector2((r.size.x - _largura(desc, 19)) / 2.0, 96),
			19, COR_TEXTO)
		var linhas: PackedStringArray = detalhes[i].split("\n")
		for j in linhas.size():
			_texto(linhas[j], r.position + Vector2(
				(r.size.x - _largura(linhas[j], 19)) / 2.0, 142 + j * 30),
				19, Color(0.82, 0.86, 1))
		if _dificuldade() == i and bool(opcoes.get("dificuldade_escolhida", false)):
			_texto("ATUAL", r.position + Vector2(
				(r.size.x - _largura("ATUAL", 20)) / 2.0, 238), 20, cores[i])
	_center_text("Setas + Enter, clique ou toque", 20,
		Color(0.75, 0.8, 0.95), 252)

func _draw_idioma() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.02, 0.07, 0.55))
	_center_text("IDIOMA / LANGUAGE", 44, Color(1, 0.88, 0.45), -252)
	_center_text("A escolha é aplicada na hora e fica salva.",
		22, COR_TEXTO, -208)
	var amostras := ["JOGAR · CRIAR PERSONAGEM", "PLAY · CREATE CHARACTER",
		"JUGAR · CREAR PERSONAJE"]
	for i in 3:
		var r := _idioma_card_rect(i)
		var foco: bool = idioma_foco == i
		_draw_panel(r, Color(0.10, 0.09, 0.20, 0.96) if foco
			else Color(0.05, 0.05, 0.12, 0.92), COR_OURO)
		if foco:
			draw_rect(r.grow(4), Color(1, 0.85, 0.3, 0.55), false, 4.0)
		var nome: String = I18n.IDIOMAS[i]
		_texto(nome, r.position + Vector2((r.size.x - _largura(nome, 34)) / 2.0, 84),
			34, Color(1, 0.88, 0.45))
		# amostra sem passar por _tr (mostra o idioma do cartao)
		var fonte: Font = font
		var w_a: float = fonte.get_string_size(amostras[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(fonte, r.position + Vector2((r.size.x - w_a) / 2.0, 140),
			amostras[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, COR_TEXTO)
		if _idioma() == i:
			_texto("ATUAL", r.position + Vector2(
				(r.size.x - _largura("ATUAL", 20)) / 2.0, 210), 20,
				Color(0.5, 1, 0.65))
	_center_text("Setas + Enter, clique ou toque", 20,
		Color(0.75, 0.8, 0.95), 252)

func _draw_fade() -> void:
	if fade_t > 0.0 and not bool(_op("reduzir_flash")):
		draw_rect(Rect2(0, 0, VIEW_W, VIEW_H),
			Color(0.02, 0.02, 0.06, clampf(fade_t / 0.25, 0.0, 1.0) * 0.85))

func _draw_vinheta() -> void:
	# vinheta sutil empurra o olho pro centro; vermelha pulsante = vida baixa
	var baixa: bool = state == "play" and p_hp > 0.0 and p_hp < p_hp_max * 0.28
	var pulso: float = 0.5 + 0.5 * sin(time * 5.0) if baixa and not bool(_op("reduzir_flash")) else 0.0
	# gradiente pre-gerado: 1 desenho em vez de 28 retangulos com alpha
	var cor := Color(0.55, 0.05, 0.08, 0.55 + pulso * 0.75) if baixa \
		else Color(0.02, 0.02, 0.07, 0.85)
	draw_texture_rect_region(tex_vinheta, Rect2(0, 0, VIEW_W, 104),
		Rect2(0, 0, 288, 26), cor)
	draw_texture_rect_region(tex_vinheta, Rect2(0, VIEW_H - 104, VIEW_W, 104),
		Rect2(0, 136, 288, 26), cor)
	draw_texture_rect_region(tex_vinheta, Rect2(0, 104, 96, VIEW_H - 208),
		Rect2(0, 26, 24, 110), cor)
	draw_texture_rect_region(tex_vinheta, Rect2(VIEW_W - 96, 104, 96, VIEW_H - 208),
		Rect2(264, 26, 24, 110), cor)

func _draw_banner() -> void:
	var a: float = clampf(minf(banner_t, 2.4 - banner_t + 0.25) / 0.25, 0.0, 1.0)
	var bt := _tr(banner_titulo)
	var bs := _tr(banner_sub)
	var w: float = maxf(font.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x,
		font.get_string_size(bs, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x) + 90.0
	var r := Rect2((VIEW_W - w) / 2.0, 118, w, 92)
	_draw_panel(r, Color(COR_PAINEL.r, COR_PAINEL.g, COR_PAINEL.b, 0.82 * a))
	var tw: float = font.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	draw_string(font, Vector2((VIEW_W - tw) / 2.0, 162), bt,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(1, 0.9, 0.55, a))
	if banner_sub != "":
		var sw: float = font.get_string_size(bs, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(font, Vector2((VIEW_W - sw) / 2.0, 194), bs,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.9, 0.92, 1, a))


func _tam(size: int) -> int:
	return maxi(10, int(round(float(size) * _ui_escala_cache)))

func _texto(t: String, pos: Vector2, size: int, color: Color) -> void:
	# contorno forte: texto sempre legivel sobre qualquer cenario
	t = _tr(t)
	var tam := _tam(size)
	# contorno nativo: 2 desenhos em vez de 6 copias do texto por frame
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6,
		Color(0.02, 0.02, 0.06, 0.95 if _contraste_cache else 0.9))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)

func _largura(t: String, size: int) -> float:
	t = _tr(t)
	var chave := t + "|" + str(size) + "|" + str(_idioma())
	var v: Variant = _largura_cache.get(chave)
	if v != null:
		return float(v)
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _tam(size)).x
	if _largura_cache.size() > 600:
		_largura_cache.clear()
	_largura_cache[chave] = w
	return w

func _center_text(t: String, size: int, color: Color, dy: float = 0.0) -> void:
	_texto(t, Vector2((VIEW_W - _largura(t, size)) / 2.0, VIEW_H / 2.0 + dy), size, color)

func _draw_panel(r: Rect2, bg: Color = COR_PAINEL, borda: Color = COR_OURO) -> void:
	# placa escura semi-transparente, borda dourada fina, losangos nos cantos
	if bool(_op("contraste")):
		bg = Color(bg.r * 0.6, bg.g * 0.6, bg.b * 0.7, maxf(bg.a, 0.97))
		borda = borda.lightened(0.25)
	draw_rect(r, bg)
	draw_rect(r, borda, false, 2.0)
	draw_line(r.position + Vector2(6, 5), r.position + Vector2(r.size.x - 6, 5),
		Color(borda.r, borda.g, borda.b, 0.45), 1.5)
	if r.size.x < 380.0 or r.size.y < 90.0:
		return # placa pequena: sem losangos (performance)
	for c in [r.position, r.position + Vector2(r.size.x, 0),
			r.position + Vector2(0, r.size.y), r.position + r.size]:
		var pts := PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0),
			c + Vector2(0, 6), c + Vector2(-6, 0)])
		draw_colored_polygon(pts, borda)

func _draw_heart(c: Vector2, s: float, cheio: bool) -> void:
	var cor := Color(0.95, 0.35, 0.45) if cheio else Color(0.3, 0.3, 0.42, 0.8)
	draw_circle(c + Vector2(-s * 0.42, -s * 0.25), s * 0.5, cor)
	draw_circle(c + Vector2(s * 0.42, -s * 0.25), s * 0.5, cor)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.88, -s * 0.05),
		c + Vector2(s * 0.88, -s * 0.05), c + Vector2(0, s)]), cor)


func _text_at(t: String, pos: Vector2, size: int, color: Color) -> void:
	_texto(t, pos, size, color)


func _button(r: Rect2, label: String, size: int = 30, foco: bool = false) -> void:
	var hover := (r.has_point(get_global_mouse_position()) and not touch_mode) or foco
	var rr := r
	if hover:
		rr.position.x += 8.0 # desliza e brilha ao passar o mouse / tocar
	_draw_panel(rr, Color(0.18, 0.14, 0.38, 0.96) if hover else Color(0.09, 0.08, 0.22, 0.95),
		COR_OURO if hover else Color(0.72, 0.62, 0.35))
	if hover:
		var c := Vector2(rr.position.x - 16, rr.get_center().y)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0),
			c + Vector2(0, 8), c + Vector2(-8, 0)]), COR_OURO)
	_texto(label, Vector2(rr.get_center().x - _largura(label, size) / 2.0,
		rr.get_center().y + size * 0.36), size, Color(1, 0.95, 0.8) if hover else COR_TEXTO)


func _draw_mute_btn() -> void:
	var r := _mute_rect()
	draw_rect(r, Color(0.07, 0.06, 0.18, 0.92))
	_moldura_dourada(r)
	_trombeta_icone(r.get_center() + Vector2(-2, -4), 15.0, 1.0, som.mudo)
	_texto("OFF" if som.mudo else "ON",
		r.position + Vector2(r.size.x / 2.0 - _largura("OFF" if som.mudo else "ON", 13) / 2.0,
			r.size.y - 4), 13,
		Color(1, 0.55, 0.55) if som.mudo else COR_CURA)

func _draw_portrait_hint() -> void:
	if not touch_mode:
		return
	var win := DisplayServer.window_get_size()
	if win.y > win.x and win.x > 0:
		draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.03, 0.02, 0.1, 0.88))
		_center_text("VIRE O CELULAR", 64, Color(1, 0.84, 0.32), -30)
		_center_text("O jogo e em paisagem (deitado)", 30, Color.WHITE, 30)

func _draw_background() -> void:
	if state in ["title", "select"]:
		return # titulo/selecao desenham o proprio fundo de tela cheia
	var fundo: String = "academia"
	var tinta := Color(1, 1, 1)
	var horario := "dia"
	var clima := "limpo"
	if state in ["play", "pause", "win", "over", "upgrade"]:
		var f: Dictionary = fase_atual()
		fundo = str(f["fundo"])
		tinta = f["tinta"]
		horario = str(f["horario"])
		clima = str(f["clima"])
	elif state == "select":
		fundo = str(Levels.MUNDOS[select_mundo]["fundo"])
	# horario/contraste na tinta do fundo: mesmo clima visual sem veu
	# translucido de tela cheia (overdraw era um dos gargalos de FPS)
	match horario:
		"entardecer":
			tinta = Color(tinta.r * 1.06, tinta.g * 0.84, tinta.b * 0.74, tinta.a)
		"noite":
			tinta = Color(tinta.r * 0.60, tinta.g * 0.68, tinta.b * 1.06, tinta.a)
		"amanhecer":
			tinta = Color(tinta.r * 1.06, tinta.g * 0.96, tinta.b * 0.86, tinta.a)
	if _contraste_cache and state in ["play", "pause"]:
		tinta = Color(tinta.r * 0.70, tinta.g * 0.72, tinta.b * 0.80, tinta.a)
	var bg: Texture2D = tex["bg_" + fundo]
	# fundo proprio da fase (posteres do Hiago) quando houver
	if state in ["play", "pause", "win", "over", "upgrade"]:
		var fundo_fase := _textura_fundo_fase(mission_idx)
		if fundo_fase != null:
			bg = fundo_fase
			tinta = Color(tinta.r * 0.92, tinta.g * 0.94, tinta.b * 1.0, tinta.a)
		if _fase_submersa():
			tinta = Color(tinta.r * 0.55, tinta.g * 0.80, tinta.b * 1.10, tinta.a)
	var bw: float = VIEW_H * bg.get_width() / bg.get_height()
	var off: float = -fmod(camera_x * 0.35, bw)
	if state in ["title", "select", "opcoes", "colecao", "criar"]:
		off = -fmod(time * 14.0, bw)
	# so os ladrilhos visiveis (antes: 4 copias sobrepostas de tela cheia)
	var k_ini := int(floor(-off / bw))
	var k_fim := int(floor((VIEW_W - off) / bw))
	for k in range(k_ini, k_fim + 1):
		var tx: float = off + k * bw
		if k % 2 == 0:
			draw_texture_rect(bg, Rect2(tx, 0, bw, VIEW_H), false, tinta)
		else:
			draw_set_transform(Vector2(tx + bw, 0) + shake_off, 0, Vector2(-1, 1))
			draw_texture_rect(bg, Rect2(0, 0, bw, VIEW_H), false, tinta)
			draw_set_transform(shake_off, 0, Vector2.ONE)
	_draw_clima(clima)

# ---------------- fundos animados (v4.5.0) ----------------
# TODOS os 76 fundos de fase com vida em codigo por cima da imagem:
# o tipo de animacao combina com o cenario (nome do fundo em
# scripts/fundos_fase.gd). Particulas deterministicas pelo tempo
# (sem estado), com orcamento por qualidade; parallax leve pela
# camera ja existe no ladrilho do fundo e nas particulas.

func _anim_fundo_fase(idx: int) -> Array:
	var nome := ""
	for item in FundosFase.DADOS:
		if int(item["fase"]) == idx:
			nome = str(item["nome"])
			break
	var tipos: Array = []
	var regras := [
		[["submerso", "submersa", "esgotos"], ["bolhas", "ondulacao"]],
		[["lava", "forja", "vulcao", "salao_fogo", "chamas"], ["brasas", "brilho_lava"]],
		[["neve", "nevada", "montanhas_brancas"], ["neve", "neblina"]],
		[["relampago", "muralha_chuva", "vila_chuvosa"], ["chuva_fundo", "relampago"]],
		[["lago", "rio", "cachoeira", "ponte", "margem", "inundada", "pantano"],
			["ondulacao", "neblina", "vagalumes"]],
		[["floresta", "arvore", "tuneis", "covil", "cabana", "estufa",
			"campo", "borda", "colinas", "carro"], ["vagalumes", "folhas"]],
		[["salao", "biblioteca", "pocoes", "escadaria", "galeria", "sala",
			"corredor", "patio", "cozinha", "loja", "xadrez", "basilisco"],
			["poeira_magica", "tochas"]],
		[["torre", "observatorio", "duelo", "cidade_verde"], ["estrelas", "criatura_longe"]],
		[["mina", "masmorra", "tumba", "ruina", "caverna", "cofre"],
			["poeira_magica", "criatura_longe"]],
		[["batalha", "cerco", "portao", "muralha", "campo_elefante"],
			["bandeiras", "fumaca", "brasas"]],
		[["vila", "estacao", "trem", "casa", "portoes"], ["fumaca", "janelas"]],
	]
	for regra in regras:
		for chave in regra[0]:
			if chave in nome:
				for tipo in regra[1]:
					if tipo not in tipos:
						tipos.append(tipo)
				break
	if tipos.is_empty():
		tipos = ["vagalumes", "poeira_magica"]
	return tipos

func _draw_fundo_animado() -> void:
	if state not in ["play", "pause", "win", "over", "upgrade"]:
		return
	var tipos: Array = _anim_fundo_fase(mission_idx)
	var orcamento: int = 14 if qualidade_leve else 30
	var par: float = fmod(camera_x * 0.18, VIEW_W) # parallax leve
	for tipo in tipos:
		match str(tipo):
			"vagalumes", "poeira_magica", "estrelas":
				for k in orcamento:
					var px: float = fmod(k * 157.31 - par
						+ sin(time * 0.7 + k * 1.9) * 30.0, VIEW_W)
					var py: float = fmod(k * 89.77
						+ cos(time * 0.55 + k * 2.7) * 24.0, VIEW_H * 0.82)
					var pa: float = 0.25 + 0.55 * absf(sin(time * 1.9 + k * 1.31))
					var cor := Color(0.85, 1, 0.55, pa) if tipo == "vagalumes" \
						else Color(1, 0.90, 0.55, pa * 0.8) if tipo == "poeira_magica" \
						else Color(1, 0.97, 0.85, pa)
					draw_circle(Vector2(px, py), 2.1, cor)
					if tipo == "vagalumes":
						draw_circle(Vector2(px, py), 6.0,
							Color(0.85, 1, 0.55, pa * 0.14))
			"folhas":
				for k in orcamento:
					var px: float = fmod(k * 173.13 - par * 1.6
						+ time * (22.0 + (k % 5) * 7.0), VIEW_W + 40.0) - 20.0
					var py: float = fmod(k * 97.31 + time * (26.0 + (k % 4) * 9.0),
						VIEW_H)
					var giro: float = time * 2.4 + k * 1.7
					var c := Vector2(px + sin(giro) * 12.0, py)
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(cos(giro), sin(giro)) * 7.0,
						c + Vector2(-sin(giro), cos(giro)) * 3.5,
						c - Vector2(cos(giro), sin(giro)) * 7.0,
						c - Vector2(-sin(giro), cos(giro)) * 3.5]),
						Color(0.45, 0.72, 0.30, 0.75))
			"neve":
				for k in orcamento + 10:
					var px: float = fmod(k * 131.77 - par
						+ sin(time * 0.9 + k) * 18.0, VIEW_W)
					var py: float = fmod(k * 79.13 + time * (34.0 + (k % 5) * 11.0),
						VIEW_H)
					draw_circle(Vector2(px, py), 2.4, Color(1, 1, 1, 0.85))
			"chuva_fundo":
				var gotas := PackedVector2Array()
				for k in orcamento + 16:
					var px: float = fmod(k * 149.31 - par * 2.0
						+ time * 130.0, VIEW_W + 60.0) - 30.0
					var py: float = fmod(k * 83.77 + time * 430.0, VIEW_H)
					gotas.append(Vector2(px, py))
					gotas.append(Vector2(px - 5.0, py + 17.0))
				draw_multiline(gotas, Color(0.75, 0.88, 1, 0.42), 2.0)
			"relampago":
				var ciclo: float = fmod(time, 6.5)
				if ciclo < 0.14:
					var rx: float = fmod(floor(time / 6.5) * 337.0, VIEW_W * 0.8) + 90.0
					draw_polyline(PackedVector2Array([
						Vector2(rx, 0), Vector2(rx - 26, 92), Vector2(rx + 8, 96),
						Vector2(rx - 34, 196)]), Color(1, 0.98, 0.85, 0.9), 4.0)
					draw_rect(Rect2(0, 0, VIEW_W, VIEW_H),
						Color(0.85, 0.90, 1, 0.10))
			"brasas":
				for k in orcamento:
					var px: float = fmod(k * 163.31 - par
						+ sin(time * 1.4 + k * 2.1) * 16.0, VIEW_W)
					var py: float = VIEW_H - fmod(k * 101.77
						+ time * (38.0 + (k % 5) * 13.0), VIEW_H * 0.85)
					var pa: float = 0.45 + 0.5 * absf(sin(time * 3.2 + k * 1.7))
					draw_circle(Vector2(px, py), 2.3, Color(1, 0.55, 0.16, pa))
			"brilho_lava":
				for k in 4:
					var pulso: float = 0.10 + 0.05 * sin(time * 2.2 + k * 1.4)
					draw_rect(Rect2(0, VIEW_H - 26.0 - k * 22.0, VIEW_W, 26.0),
						Color(1, 0.42, 0.10, pulso))
			"bolhas":
				for k in orcamento:
					var px: float = fmod(k * 141.31 - par
						+ sin(time * 1.2 + k * 2.3) * 12.0, VIEW_W)
					var py: float = VIEW_H - fmod(k * 93.77
						+ time * (30.0 + (k % 4) * 12.0), VIEW_H)
					draw_arc(Vector2(px, py), 3.0 + float(k % 4) * 1.4, 0, TAU,
						14, Color(0.80, 0.96, 1, 0.65), 1.6)
			"ondulacao":
				for linha in 3:
					var onda := PackedVector2Array()
					for k in 25:
						var px: float = k * VIEW_W / 24.0
						onda.append(Vector2(px, VIEW_H - 44.0 - linha * 26.0
							+ sin(time * 1.8 + px * 0.02 + linha) * 4.0))
					draw_polyline(onda, Color(0.65, 0.90, 1, 0.20 - linha * 0.05), 2.5)
			"neblina":
				for k in 4:
					var nx: float = fmod(k * 360.0 - par * 2.2 + time * 12.0,
						VIEW_W + 420.0) - 210.0
					var ny: float = VIEW_H * (0.42 + k * 0.14)
					for j in 3:
						draw_circle(Vector2(nx + j * 64.0 - 64.0, ny),
							52.0 - j * 9.0, Color(0.82, 0.90, 1, 0.055))
			"tochas", "janelas":
				for k in 6:
					var tx: float = fmod(k * 211.31 - par * 1.4, VIEW_W)
					var ty: float = 150.0 + float(k % 3) * 120.0
					var tremula: float = 0.55 + 0.45 * sin(time * (4.0 + k) + k * 2.3)
					draw_circle(Vector2(tx, ty), 26.0,
						Color(1, 0.72, 0.30, 0.10 * tremula))
					if tipo == "tochas":
						_chama(Vector2(tx, ty), 11.0, 0.85 * tremula)
					else:
						draw_rect(Rect2(tx - 6, ty - 9, 12, 18),
							Color(1, 0.76, 0.34, 0.40 * tremula))
			"bandeiras":
				for k in 3:
					var bx: float = 150.0 + k * 430.0 - par * 0.6
					var onda_b: float = sin(time * 3.0 + k * 1.8) * 7.0
					draw_line(Vector2(bx, 58), Vector2(bx, 168),
						Color(0.35, 0.24, 0.14), 5.0)
					draw_colored_polygon(PackedVector2Array([
						Vector2(bx, 62), Vector2(bx + 74, 74 + onda_b),
						Vector2(bx + 62, 104 + onda_b), Vector2(bx, 112)]),
						Color(0.62, 0.14, 0.20, 0.92))
					_losango(Vector2(bx + 30, 88 + onda_b * 0.6), 9.0,
						Color(1, 0.85, 0.42, 0.9))
			"fumaca":
				for k in 12:
					var sx: float = fmod(k * 271.31 - par, VIEW_W)
					var sy: float = VIEW_H * 0.55 - fmod(k * 67.77
						+ time * 26.0, 240.0)
					var sr: float = 14.0 + fmod(k * 67.77 + time * 26.0, 240.0) * 0.09
					draw_circle(Vector2(sx + sin(time + k) * 10.0, sy), sr,
						Color(0.75, 0.78, 0.88, 0.07))
			"criatura_longe":
				# morcego/coruja/dragao distante cruzando o ceu (nao e inimigo)
				var ciclo_c: float = fmod(time + mission_idx * 3.7, 17.0)
				if ciclo_c < 7.0:
					var cx: float = -90.0 + ciclo_c / 7.0 * (VIEW_W + 180.0)
					var cy: float = 92.0 + sin(time * 1.6) * 16.0
					var batida: float = sin(time * 9.0) * 13.0
					var cor_c := Color(0.05, 0.04, 0.10, 0.88)
					draw_circle(Vector2(cx, cy), 9.0, cor_c)
					draw_colored_polygon(PackedVector2Array([
						Vector2(cx, cy), Vector2(cx - 44, cy - 16 - batida),
						Vector2(cx - 30, cy + 6), Vector2(cx - 12, cy + 4)]), cor_c)
					draw_colored_polygon(PackedVector2Array([
						Vector2(cx, cy), Vector2(cx + 44, cy - 16 - batida),
						Vector2(cx + 30, cy + 6), Vector2(cx + 12, cy + 4)]), cor_c)


func _draw_clima(clima: String) -> void:
	# clima em codigo, posicoes deterministicas pelo tempo (sem estado)
	if state in ["play", "pause"] and _fase_submersa():
		# debaixo d'agua: veu azul, raios de luz e bolhas subindo
		draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.05, 0.30, 0.55, 0.20))
		for k in 4:
			var lx := fmod(k * 340.0 + time * 22.0, VIEW_W + 220.0) - 110.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(lx, 0), Vector2(lx + 70, 0),
				Vector2(lx + 190, VIEW_H), Vector2(lx + 70, VIEW_H)]),
				Color(0.65, 0.92, 1, 0.05))
		for k in (26 if qualidade_leve else 44):
			var bx := fmod(k * 173.0 + sin(time * 1.7 + k) * 18.0, VIEW_W)
			var by := VIEW_H - fmod(k * 211.0 + time * (52.0 + (k % 5) * 13.0), VIEW_H)
			var br := 2.0 + float(k % 4) * 1.3
			draw_arc(Vector2(bx, by), br, 0, TAU, 14, Color(0.80, 0.96, 1, 0.75), 1.6)
		return
	if clima == "limpo" or state in ["title", "select", "opcoes", "colecao", "criar"]:
		return
	var leve := qualidade_leve
	match clima:
		"chuva":
			# chuva mantida, mas barata: todas as gotas num draw_multiline so
			var gotas := 36 if leve else 64
			var pts := PackedVector2Array()
			pts.resize(gotas * 2)
			for k in gotas:
				var x := fmod(k * 167.0 + time * 260.0, VIEW_W + 60.0) - 30.0
				var y := fmod(k * 211.0 + time * 620.0, VIEW_H)
				pts[k * 2] = Vector2(x, y)
				pts[k * 2 + 1] = Vector2(x - 7, y + 22)
			draw_multiline(pts, Color(0.65, 0.8, 1, 0.5), 2.0)
		"neve":
			for k in (30 if leve else 48):
				var x := fmod(k * 149.0 + time * 36.0 + sin(time + k) * 24.0, VIEW_W)
				var y := fmod(k * 193.0 + time * 74.0, VIEW_H)
				draw_circle(Vector2(x, y), 2.6, Color(1, 1, 1, 0.85))
		"folhas":
			for k in (20 if leve else 32):
				var x := fmod(k * 173.0 + time * 88.0, VIEW_W + 40.0) - 20.0
				var y := fmod(k * 131.0 + time * 52.0 + sin(time * 2.0 + k * 1.7) * 26.0, VIEW_H)
				draw_circle(Vector2(x, y), 3.4, Color(0.55, 0.85, 0.4, 0.75))
		"brasas":
			for k in (26 if leve else 40):
				var x := fmod(k * 157.0 + sin(time * 1.6 + k) * 30.0, VIEW_W)
				var y := VIEW_H - fmod(k * 181.0 + time * 96.0, VIEW_H)
				draw_circle(Vector2(x, y), 2.8, Color(1, 0.55, 0.2, 0.85))
		"estrelas":
			for k in (40 if leve else 64):
				var x := fmod(k * 179.0, VIEW_W)
				var y := fmod(k * 103.0, VIEW_H * 0.62)
				var brilho: float = 0.45 + 0.55 * absf(sin(time * 1.8 + k * 2.3))
				draw_circle(Vector2(x, y), 2.0, Color(1, 0.94, 0.7, brilho))
		"nevoa":
			for k in 5:
				var y := 330.0 + k * 52.0
				var x := fmod(time * (18.0 + k * 7.0) + k * 330.0, VIEW_W + 520.0) - 260.0
				draw_circle(Vector2(x, y), 150.0, Color(0.85, 0.9, 1, 0.07))
				draw_circle(Vector2(x + 180, y + 12), 110.0, Color(0.85, 0.9, 1, 0.06))

func _draw_star(center: Vector2, r: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad: float = r if i % 2 == 0 else r * 0.45
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	if filled:
		draw_colored_polygon(pts, Color(1, 0.84, 0.25))
	else:
		draw_colored_polygon(pts, Color(0.25, 0.25, 0.38, 0.9))

func _draw_lock(center: Vector2, s: float) -> void:
	# cadeado desenhado: arco + corpo + buraco da chave
	draw_arc(center + Vector2(0, -s * 0.28), s * 0.42, PI, TAU, 24, Color(0.92, 0.94, 1), s * 0.18)
	draw_rect(Rect2(center - Vector2(s * 0.55, s * 0.3), Vector2(s * 1.1, s * 0.95)),
		Color(0.95, 0.78, 0.3))
	draw_rect(Rect2(center - Vector2(s * 0.55, s * 0.3), Vector2(s * 1.1, s * 0.95)),
		Color(0.45, 0.32, 0.1), false, 3.0)
	draw_circle(center + Vector2(0, s * 0.08), s * 0.16, Color(0.25, 0.18, 0.08))
	draw_rect(Rect2(center + Vector2(-s * 0.07, s * 0.08), Vector2(s * 0.14, s * 0.3)),
		Color(0.25, 0.18, 0.08))


func _textura_cartao(idx: int) -> Texture2D:
	# miniatura pequena cacheada: desenhar 13 fundos 512px por frame
	# pesava na selecao (software rendering); 196x118 resolve
	if _tex_cartao_cache.has(idx):
		return _tex_cartao_cache[idx]
	var tex_fundo: Texture2D = _textura_fundo_fase(idx)
	if tex_fundo == null:
		return null
	var img := tex_fundo.get_image().duplicate()
	img.resize(196, 118, Image.INTERPOLATE_BILINEAR)
	var t := ImageTexture.create_from_image(img)
	_tex_cartao_cache[idx] = t
	return t

func _selo_cartao(pos: Vector2, texto: String, cor_fundo: Color) -> void:
	var w: float = _largura(texto, 15) + 18.0
	var r := Rect2(pos, Vector2(w, 22))
	draw_rect(r, cor_fundo)
	draw_rect(r, Color(1, 0.85, 0.42), false, 1.5)
	_losango(r.position + Vector2(0, 11), 6.0, Color(1, 0.85, 0.42))
	draw_string(font, pos + Vector2(9, 16), _tr(texto),
		HORIZONTAL_ALIGNMENT_LEFT, -1, _tam(15), Color(0.16, 0.10, 0.02))

func _draw_select() -> void:
	# selecao no visual da interface do Hiago: cabecalho dourado
	# ornamentado, status real, cartas com miniatura do fundo da fase,
	# selos DESAFIO/ATUAL/MARCO, cadeado dourado, rodape de detalhe.
	var md: Dictionary = Levels.MUNDOS[select_mundo]
	var ini: int = Levels.inicio_do_mundo(select_mundo)
	var quantas: int = int(md["fases"])
	# FUNDO GRANDE = cenario da fase selecionada (pedido do Hiago):
	# muda ao apertar/selecionar qualquer carta, com transicao suave
	if _select_bg_para != select_foco:
		_select_bg_de = _select_bg_para
		_select_bg_para = select_foco
		_select_bg_t = 0.0 if _select_bg_de >= 0 else 1.0
	if _select_bg_de >= 0 and _select_bg_t < 1.0:
		var tex_de: Texture2D = _textura_fundo_fase(_select_bg_de)
		if tex_de != null:
			draw_texture_rect(tex_de, Rect2(0, 0, VIEW_W, VIEW_H), false,
				Color(0.50, 0.54, 0.72))
	var tex_para: Texture2D = _textura_fundo_fase(_select_bg_para)
	if tex_para != null:
		draw_texture_rect(tex_para, Rect2(0, 0, VIEW_W, VIEW_H), false,
			Color(0.50, 0.54, 0.72, _select_bg_t))
	# (sem veu de tela cheia: o escurecimento vai no modulate do fundo)
	for k in 18:
		var vx: float = fmod(k * 157.31 + sin(time * 0.6 + k * 1.9) * 34.0, VIEW_W)
		var vy: float = fmod(k * 89.77 + cos(time * 0.5 + k * 2.7) * 26.0, VIEW_H)
		var va: float = 0.25 + 0.55 * absf(sin(time * 1.8 + k * 1.31))
		draw_circle(Vector2(vx, vy), 2.2, Color(0.85, 1, 0.55, va))
		draw_circle(Vector2(vx, vy), 6.0, Color(0.85, 1, 0.55, va * 0.16))
	# cabecalho ornamentado
	var titulo: String = "MUNDO " + str(select_mundo + 1) + " · " + str(md["nome"]).to_upper()
	var tw: float = _largura(titulo, 38) + 120.0
	var cab := Rect2((VIEW_W - tw) / 2.0, 14, tw, 52)
	draw_rect(cab, Color(0.10, 0.09, 0.28, 0.96))
	draw_rect(Rect2(cab.position, Vector2(cab.size.x, 20)), Color(0.32, 0.30, 0.60, 0.5))
	_moldura_dourada(cab)
	_dragaozinho(cab.position + Vector2(-6, 28), 22.0, 1, Color(0.88, 0.64, 0.22))
	_dragaozinho(cab.position + Vector2(cab.size.x + 6, 28), 22.0, -1,
		Color(0.88, 0.64, 0.22))
	_texto(titulo, Vector2((VIEW_W - _largura(titulo, 38)) / 2.0, 51), 38,
		Color(1, 0.86, 0.42))
	# setas de mundo em placas medievais
	for dir_seta in [-1, 1]:
		var sr := _mundo_seta_rect(dir_seta)
		var hover_s: bool = sr.has_point(get_global_mouse_position()) and not touch_mode
		draw_rect(sr, Color(0.16, 0.14, 0.38, 0.97) if hover_s
			else Color(0.09, 0.09, 0.26, 0.96))
		_moldura_dourada(sr)
		var c_seta := sr.get_center()
		var f_seta := float(dir_seta)
		draw_polyline(PackedVector2Array([
			c_seta + Vector2(-f_seta * 9, -14), c_seta + Vector2(f_seta * 11, 0),
			c_seta + Vector2(-f_seta * 9, 14)]), Color(1, 0.88, 0.48), 6.0)
	# linha de status com numeros reais
	var total_stars := 0
	var total_segredos := 0
	for i in Levels.TOTAL_FASES:
		total_stars += int(stars[i])
		if segredos[i]:
			total_segredos += 1
	var resumo: String = "Fases liberadas: " + str(76 if modo_testador else unlocked + 1) + "/76" + (" · TESTADOR" if modo_testador else "") + " · Estrelas: " \
		+ str(total_stars) + "/228 · Segredos: " + str(total_segredos) + "/76 · Cristais: " \
		+ str(total_crystals) + (" · MODO ECLIPSE" if modo_eclipse else "")
	var rw: float = _largura(resumo, 19) + 56.0
	var placa_resumo := Rect2((VIEW_W - rw) / 2.0, 74, rw, 30)
	draw_rect(placa_resumo, Color(0.07, 0.07, 0.20, 0.94))
	_moldura_dourada(placa_resumo)
	_draw_star(placa_resumo.position + Vector2(20, 15), 9.0, true)
	_texto(resumo, Vector2((VIEW_W - _largura(resumo, 19)) / 2.0 + 10, 95), 19,
		Color(0.88, 0.93, 1))
	# foco pelo mouse
	if not touch_mode:
		for pos in quantas:
			if _mission_card_rect(pos).has_point(get_global_mouse_position()):
				select_foco = ini + pos
	for pos in quantas:
		var idx: int = ini + pos
		var f: Dictionary = fases[idx]
		var r := _mission_card_rect(pos)
		var locked := not _fase_liberada(idx)
		var vencida: bool = int(stars[idx]) > 0
		var atual: bool = idx == unlocked and not vencida and not modo_testador
		var foco: bool = idx == select_foco
		var tex_cartao: Texture2D = _textura_cartao(idx)
		if tex_cartao == null:
			tex_cartao = tex["bg_" + str(f["fundo"])]
		draw_texture_rect(tex_cartao, r, false,
			Color(0.34, 0.34, 0.44) if locked else f["tinta"])
		if locked:
			draw_rect(r, Color(0.03, 0.02, 0.10, 0.42))
		else:
			# brilho varrendo as cartas liberadas
			var bx: float = r.position.x + fmod(time * 60.0 + pos * 47.0,
				r.size.x + 60.0) - 30.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx, r.position.y), Vector2(bx + 18, r.position.y),
				Vector2(bx + 2, r.position.y + r.size.y - 52),
				Vector2(bx - 16, r.position.y + r.size.y - 52)]),
				Color(1, 1, 1, 0.07))
		if foco:
			draw_rect(r.grow(5.0), Color(1, 0.82, 0.30,
				0.22 + 0.12 * sin(time * 5.0)))
		var borda := Color(0.55, 0.52, 0.78)
		var esp := 2.0
		if vencida:
			borda = Color(0.88, 0.64, 0.22)
			esp = 3.0
		if atual:
			borda = Color(1, 0.92, 0.55, 0.75 + 0.25 * sin(time * 4.0))
			esp = 4.0
		if foco:
			borda = Color(1, 0.86, 0.42)
			esp = 5.0
		draw_rect(r, borda, false, esp)
		if foco or vencida:
			_moldura_dourada(r)
		_texto(str(idx + 1), r.position + Vector2(10, 30), 26, Color(1, 0.92, 0.6))
		if locked:
			_draw_lock(r.get_center() + Vector2(0, -14), 36.0)
		else:
			for st in 3:
				_draw_star(r.position + Vector2(56 + st * 30, 22), 12.0, st < int(stars[idx]))
			if int(stars[idx]) > 0:
				_texto(["F", "M", "D"][clampi(int(estrelas_dificuldade[idx]), 0, 2)],
					r.position + Vector2(r.size.x - 30, 58), 17, COR_OURO)
			if segredos[idx]:
				var sp := r.position + Vector2(r.size.x - 22, 58)
				draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -11),
					sp + Vector2(7, 0), sp + Vector2(0, 11), sp + Vector2(-7, 0)]),
					Color(0.55, 0.92, 1))
		# selos
		var selo_y: float = r.position.y + 38
		if desafios_done[idx]:
			_selo_cartao(Vector2(r.position.x + 8, selo_y), "DESAFIO! ✓",
				Color(0.92, 0.68, 0.20))
		elif atual:
			_selo_cartao(Vector2(r.position.x + 8, selo_y), "ATUAL",
				Color(0.95, 0.72, 0.22))
		if bool(f["marco"]):
			_draw_star(r.position + Vector2(r.size.x - 24, 24), 14.0, true)
			_selo_cartao(Vector2(r.position.x + r.size.x - 86, selo_y), "MARCO ★",
				Color(0.92, 0.68, 0.20))
		# placa de nome/chefao
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 52, r.size.x, 52),
			Color(0.05, 0.04, 0.16, 0.92))
		draw_line(r.position + Vector2(0, r.size.y - 52),
			r.position + Vector2(r.size.x, r.size.y - 52),
			Color(0.85, 0.62, 0.20, 0.8), 2.0)
		var nome_curto: String = str(f["nome_curto"])
		var tam_nome := 18
		while _largura(nome_curto, tam_nome) > r.size.x - 16 and tam_nome > 13:
			tam_nome -= 1
		_texto(nome_curto, r.position + Vector2(9, r.size.y - 30), tam_nome,
			Color(1, 0.94, 0.78))
		var chefe_curto: String = str(f["boss"]).split(",")[0]
		var tam_chefe := 15
		while _largura(chefe_curto, tam_chefe) > r.size.x - 16 and tam_chefe > 12:
			tam_chefe -= 1
		_texto(chefe_curto, r.position + Vector2(9, r.size.y - 9), tam_chefe,
			Color(0.78, 0.82, 0.95))
	# rodape de detalhe ornamentado (marrom/dourado, como a referencia)
	var ff: Dictionary = fases[select_foco]
	var rodape: String = "Fase " + str(select_foco + 1) + " · " + str(ff["nome"]) \
		+ " · Chefão: " + str(ff["boss"]).split(",")[0]
	var rodape2: String = str(Levels.DESAFIO_TEXTO[str(ff["desafio"])]) \
		+ (" ✓" if desafios_done[select_foco] else "")
	if int(best_score[select_foco]) > 0:
		rodape2 += " · Recorde: " + str(int(best_score[select_foco])) + " pts"
	if float(best_time[select_foco]) > 0.0:
		rodape2 += " · Melhor tempo: " + _fmt_time(float(best_time[select_foco]))
	var bloqueada_foco: bool = not _fase_liberada(select_foco)
	if bloqueada_foco:
		rodape2 = "Bloqueada! Vença a Fase " + str(select_foco) + " primeiro."
	var placa_rodape := Rect2(196, 508, 760, 62)
	draw_rect(placa_rodape, Color(0.23, 0.10, 0.08, 0.96))
	draw_rect(Rect2(placa_rodape.position, Vector2(placa_rodape.size.x, 24)),
		Color(0.45, 0.22, 0.14, 0.55))
	_moldura_dourada(placa_rodape)
	_dragaozinho(placa_rodape.position + Vector2(-4, 34), 20.0, 1,
		Color(0.88, 0.64, 0.22))
	_dragaozinho(placa_rodape.position + Vector2(placa_rodape.size.x + 4, 34),
		20.0, -1, Color(0.88, 0.64, 0.22))
	_texto(rodape, Vector2((VIEW_W - _largura(rodape, 21)) / 2.0, 534), 21,
		Color(1, 0.90, 0.68))
	if bloqueada_foco:
		_draw_lock(Vector2((VIEW_W - _largura(rodape2, 19)) / 2.0 - 18, 552), 11.0)
	_texto(rodape2, Vector2((VIEW_W - _largura(rodape2, 19)) / 2.0, 560), 19,
		Color(1, 0.62, 0.58) if bloqueada_foco else Color(0.88, 0.93, 1))
	_botao_titulo(_select_btn_rect(0), "OPÇÕES", 22, false)
	_botao_titulo(_select_btn_rect(1), "COLEÇÃO", 22, false)
	_botao_titulo(_select_btn_rect(2), "TÍTULO", 22, false)
	var ajuda: String = "Setas escolhem · Enter joga · PgUp/PgDn muda de mundo" \
		if not touch_mode else "Toque numa fase para jogar · setas mudam de mundo"
	_texto(ajuda, Vector2(VIEW_W - _largura(ajuda, 18) - 40, VIEW_H - 34), 18,
		Color(0.92, 0.92, 0.98, 0.92))
	if msg_t > 0.0:
		_center_text(msg, 26, Color(1, 0.75, 0.55), -196)

	if select_confirm:
		# tela INICIAR: fundo grande da fase atras, placa com nome/
		# chefao e botao grande (Enter/Espaco inicia, Esc volta)
		draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.02, 0.08, 0.55))
		var placa_c := Rect2(276, 150, 600, 430)
		draw_rect(placa_c, Color(0.08, 0.07, 0.22, 0.97))
		draw_rect(Rect2(placa_c.position, Vector2(placa_c.size.x, 90)),
			Color(0.32, 0.30, 0.60, 0.45))
		_moldura_dourada(placa_c)
		_dragaozinho(placa_c.position + Vector2(-4, 40), 24.0, 1,
			Color(0.88, 0.64, 0.22))
		_dragaozinho(placa_c.position + Vector2(placa_c.size.x + 4, 40),
			24.0, -1, Color(0.88, 0.64, 0.22))
		var fase_c: Dictionary = fases[select_foco]
		var tit_c: String = "Fase " + str(select_foco + 1) + " · " + str(fase_c["nome_curto"])
		_texto(tit_c, Vector2((VIEW_W - _largura(tit_c, 36)) / 2.0, 208), 36,
			Color(1, 0.88, 0.48))
		var mundo_c: String = str(Levels.MUNDOS[int(fase_c["mundo"])]["nome"])
		_texto(mundo_c, Vector2((VIEW_W - _largura(mundo_c, 21)) / 2.0, 240), 21,
			Color(0.85, 0.90, 1))
		for st in 3:
			_draw_star(Vector2(VIEW_W / 2.0 - 42 + st * 42, 282), 17.0,
				st < int(stars[select_foco]))
		var chefe_c: String = "Chefão: " + str(fase_c["boss"]).split(",")[0]
		_texto(chefe_c, Vector2((VIEW_W - _largura(chefe_c, 25)) / 2.0, 332), 25,
			Color(1, 0.72, 0.60))
		var des_c: String = str(Levels.DESAFIO_TEXTO[str(fase_c["desafio"])]) \
			+ (" ✓" if desafios_done[select_foco] else "")
		_texto(des_c, Vector2((VIEW_W - _largura(des_c, 19)) / 2.0, 364), 19,
			Color(0.88, 0.93, 1))
		if int(best_score[select_foco]) > 0:
			var rec_c: String = "Recorde: " + str(int(best_score[select_foco])) + " pts" \
				+ (" · " + _fmt_time(float(best_time[select_foco]))
				if float(best_time[select_foco]) > 0.0 else "")
			_texto(rec_c, Vector2((VIEW_W - _largura(rec_c, 19)) / 2.0, 394), 19,
				Color(1, 0.90, 0.62))
		var ri := _iniciar_rect()
		draw_rect(ri.grow(6.0), Color(1, 0.82, 0.30,
			0.25 + 0.15 * sin(time * 5.0)))
		_botao_titulo(ri, "INICIAR", 34, true)
		_botao_titulo(_voltar_confirm_rect(), "VOLTAR", 24, false)


func _draw_opcoes() -> void:
	_draw_panel(Rect2(226, 24, 700, 600), Color(0, 0, 0, 0))
	_center_text("OPÇÕES", 44, COR_OURO, -264)
	_center_text("Toque/clique num lado para diminuir ou aumentar", 19, COR_TEXTO_FRACO, -232)
	for i in OPCOES_LINHAS.size():
		var chave: String = OPCOES_LINHAS[i][0]
		var r := _opcao_linha_rect(i)
		var hover := r.has_point(get_global_mouse_position()) and not touch_mode
		_draw_panel(r, Color(0.16, 0.13, 0.36, 0.97) if hover else Color(0.09, 0.08, 0.22, 0.95),
			COR_OURO if hover else Color(0.55, 0.5, 0.75))
		_texto(str(OPCOES_LINHAS[i][1]), r.position + Vector2(20, 27), 21, COR_TEXTO)
		_texto("<", r.position + Vector2(r.size.x - 210, 28), 24, COR_OURO)
		var valor: String = _opcao_valor_texto(chave)
		_texto(valor, Vector2(r.position.x + r.size.x - 96 - _largura(valor, 21) / 2.0,
			r.position.y + 27), 21, Color(1, 0.92, 0.6))
		_texto(">", r.position + Vector2(r.size.x - 34, 28), 24, COR_OURO)
	_button(Rect2(426, VIEW_H - 68, 300, 50), "VOLTAR", 26)

func _draw_colecao() -> void:
	# tela de progresso/colecao: mundos, estrelas, segredos, desafios,
	# melhorias e poderes
	_draw_panel(Rect2(126, 36, 900, 576), Color(0, 0, 0, 0))
	_center_text("COLEÇÃO E PROGRESSO", 42, COR_OURO, -252)
	var total_stars := 0
	var total_seg := 0
	var total_des := 0
	for i in Levels.TOTAL_FASES:
		total_stars += int(stars[i])
		if segredos[i]:
			total_seg += 1
		if desafios_done[i]:
			total_des += 1
	_center_text("Estrelas " + str(total_stars) + "/228 · Segredos " + str(total_seg) \
		+ "/76 · Desafios " + str(total_des) + "/76 · Cristais " + str(total_crystals) \
		+ " · Fases " + str(unlocked + 1) + "/76", 20, Color(0.8, 0.95, 1), -214)
	for m in 6:
		var ini: int = Levels.inicio_do_mundo(m)
		var fim: int = Levels.marco_do_mundo(m)
		var est := 0
		var seg := 0
		var des := 0
		var vencidas := 0
		for i in range(ini, fim + 1):
			est += int(stars[i])
			if segredos[i]:
				seg += 1
			if desafios_done[i]:
				des += 1
			if int(stars[i]) > 0:
				vencidas += 1
		var y := 168.0 + m * 44.0
		var nome_m: String = str(m + 1) + ". " + str(Levels.MUNDOS[m]["nome"])
		_texto(nome_m, Vector2(176, y), 23, Color(1, 0.92, 0.6))
		var info: String = "fases " + str(vencidas) + "/" + str(fim - ini + 1) \
			+ " · ★ " + str(est) + "/" + str((fim - ini + 1) * 3) \
			+ " · segredos " + str(seg) + " · desafios " + str(des)
		_texto(info, Vector2(560, y), 21, COR_TEXTO)
	# poderes e melhorias
	var poderes_txt := "Poderes: "
	for i in Powers.LIST.size():
		poderes_txt += str(Powers.LIST[i]["nome"]) + (" ✓  " if _power_unlocked(i) else " 🔒  ")
	_center_text(poderes_txt, 21, COR_TEXTO, 150)
	var mel_txt := "Melhorias: "
	var tem_mel := false
	for u in UPGRADE_POOL:
		if _up(str(u["id"])) > 0:
			mel_txt += str(u["nome"]) + " x" + str(_up(str(u["id"]))) + " · "
			tem_mel = true
	if not tem_mel:
		mel_txt += "nenhuma ainda (vença uma fase-marco)"
	_center_text(mel_txt, 20, Color(0.85, 0.95, 1), 182)
	_center_text("Modo Eclipse (NG+): " + ("liberado" + (" e LIGADO" if modo_eclipse else "")
		if eclipse_liberado else "vença a Fase 76 para liberar"), 20,
		COR_OURO if eclipse_liberado else COR_TEXTO_FRACO, 214)
	_button(Rect2(426, VIEW_H - 68, 300, 50), "VOLTAR", 26)

func _sprite(name: String, center_bottom: Vector2, w: float, h: float,
		flip: bool = false, modulate: Color = Color.WHITE,
		sx: float = 1.0, sy: float = 1.0, rot: float = 0.0,
		tex_override: Texture2D = null) -> void:
	var t: Texture2D = tex_override if tex_override != null else tex[name]
	var ww := w * sx
	var hh := h * sy
	var base := Vector2(center_bottom.x - camera_x, center_bottom.y)
	if rot != 0.0:
		draw_set_transform(base + shake_off, rot, Vector2(-1 if flip else 1, 1))
		draw_texture_rect(t, Rect2(-ww / 2.0, -hh, ww, hh), false, modulate)
		draw_set_transform(shake_off, 0, Vector2.ONE)
	elif flip:
		draw_set_transform(Vector2(base.x + ww / 2.0, base.y - hh) + shake_off, 0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(0, 0, ww, hh), false, modulate)
		draw_set_transform(shake_off, 0, Vector2.ONE)
	else:
		draw_texture_rect(t, Rect2(base.x - ww / 2.0, base.y - hh, ww, hh), false, modulate)

func _sprite_contorno(name: String, center_bottom: Vector2, w: float, h: float,
		flip: bool = false, modulate: Color = Color.WHITE,
		sx: float = 1.0, sy: float = 1.0, rot: float = 0.0) -> void:
	# silhueta escura cacheada um pouco maior atras: separa do fundo
	# qualquer com 2 desenhos (antes: 5 copias do sprite por entidade)
	var sil_tex: Texture2D = tex_silhueta.get(name)
	if sil_tex != null:
		_sprite(name, center_bottom + Vector2(0, 3), w + 7.0, h + 7.0,
			flip, Color.WHITE, sx, sy, rot, sil_tex)
	_sprite(name, center_bottom, w, h, flip, modulate, sx, sy, rot)

func _sombra_blob(pos_mundo: Vector2, raio: float, chao_y: float = GROUND_Y) -> void:
	var altura: float = clampf(chao_y - pos_mundo.y, 0.0, 420.0)
	var k: float = clampf(1.0 - altura / 520.0, 0.35, 1.0)
	draw_set_transform(Vector2(pos_mundo.x - camera_x, chao_y + 6) + shake_off,
		0, Vector2(1, 0.24))
	draw_circle(Vector2.ZERO, raio * k, Color(0.02, 0.02, 0.06, 0.42 * k))
	draw_set_transform(shake_off, 0, Vector2.ONE)

# ---------------- vassoura voadora (arte em codigo) ----------------
# Desenhada em camadas, sem sprite: cerdas em leque com fios individuais,
# amarracao carmesim com faixas douradas, cabo de madeira com veios e no,
# assento de couro, fita roxa ondulando e gema roxa brilhante na ponta.
# Coordenadas locais: frente (ponta do cabo) em +x, cerdas em -x.

func _vc(c: Color) -> Color:
	# cor da vassoura (ou silhueta escura com leve variacao no titulo,
	# para as cerdas nao virarem uma bola preta)
	if _vass_silhueta:
		return Color(0.05, 0.04, 0.12, 0.72 + 0.28 * c.get_luminance())
	return c

func _faisca(centro: Vector2, r: float, cor: Color,
		alvo: CanvasItem = null) -> void:
	# estrela de 4 pontas (brilho magico)
	var pts := PackedVector2Array()
	for i in 8:
		var ang := i * PI / 4.0
		var rad: float = r if i % 2 == 0 else r * 0.30
		pts.append(centro + Vector2(cos(ang), sin(ang)) * rad)
	if alvo != null:
		alvo.draw_colored_polygon(pts, cor)
	else:
		draw_colored_polygon(pts, cor)

func _draw_vassoura(centro: Vector2, escala: float, flip: bool,
		rot: float = 0.0, balanco: float = 1.0) -> void:
	# versao barata: textura cacheada + brilho/faísca animados por cima
	var tex_v: Texture2D = tex_vassoura_sil if _vass_silhueta else tex_vassoura
	if tex_v == null:
		_draw_vassoura_detalhe(centro, escala, flip, rot, balanco)
		return
	var pulso: float = 0.5 + 0.5 * sin(time * 4.2)
	if not _vass_silhueta:
		var gema_pos := centro + Vector2(100.0 * escala * (-1.0 if flip else 1.0),
			0).rotated(rot)
		draw_circle(gema_pos, (30.0 + pulso * 7.0) * escala,
			Color(0.62, 0.38, 1.0, 0.16 + pulso * 0.10))
	draw_set_transform(centro + shake_off, rot,
		Vector2(-escala if flip else escala, escala) * 0.5)
	draw_texture_rect(tex_v, Rect2(-280, -150, 560, 300), false)
	draw_set_transform(shake_off, 0, Vector2.ONE)
	if not _vass_silhueta:
		var fp := centro + Vector2(99.0 * escala * (-1.0 if flip else 1.0),
			-16.0 * escala).rotated(rot)
		_faisca(fp, (6.0 + pulso * 4.0) * escala,
			Color(1.0, 0.90, 0.50, 0.55 + pulso * 0.45))

func _regenerar_vassoura_tex() -> void:
	# gera (ou regenera, ex.: cor da gema mudou) as texturas da vassoura
	# num SubViewport, uma vez; depois e so desenhar a textura
	if _vassoura_gerando or not is_inside_tree():
		return
	_vassoura_gerando = true
	var shake_guardado := shake_off
	shake_off = Vector2.ZERO
	for silhueta in [false, true]:
		_vass_silhueta = silhueta
		var vp := SubViewport.new()
		vp.size = Vector2i(560, 300)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var rend = VassouraRender.new()
		rend.dono = self
		vp.add_child(rend)
		add_child(vp)
		rend.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		if silhueta:
			tex_vassoura_sil = ImageTexture.create_from_image(img)
		else:
			tex_vassoura = ImageTexture.create_from_image(img)
		vp.queue_free()
	_vass_silhueta = false
	shake_off = shake_guardado
	_vassoura_gerando = false

func _draw_vassoura_detalhe(centro: Vector2, escala: float, flip: bool,
		rot: float = 0.0, balanco: float = 1.0,
		alvo: CanvasItem = null) -> void:
	# desenho completo (~85 chamadas): usado so para gerar a textura
	# cacheada; no jogo quem desenha e _draw_vassoura (1 textura)
	if alvo == null:
		alvo = self
	# centro = meio do cabo, em coordenadas de tela
	var pulso: float = 0.5 + 0.5 * sin(time * 4.2)
	alvo.draw_set_transform(centro + shake_off, rot,
		Vector2(-escala if flip else escala, escala))
	# brilho magico atras da gema e das cerdas
	if not _vass_silhueta:
		alvo.draw_circle(Vector2(100, 0), 30.0 + pulso * 7.0,
			Color(0.62, 0.38, 1.0, 0.16 + pulso * 0.10))
		alvo.draw_circle(Vector2(-72, 0), 44.0, Color(1.0, 0.82, 0.30, 0.07))
	# leque de cerdas: silhueta escura (contorno) + fundo + fios
	var leque := PackedVector2Array([
		Vector2(-28, -15), Vector2(-62, -30), Vector2(-96, -40),
		Vector2(-114, -30), Vector2(-118, -8), Vector2(-116, 14),
		Vector2(-106, 34), Vector2(-78, 42), Vector2(-44, 30),
		Vector2(-28, 15)])
	alvo.draw_colored_polygon(leque, _vc(Color(0.16, 0.09, 0.04)))
	var leque2 := PackedVector2Array()
	for p in leque:
		leque2.append(p * 0.94 + Vector2(3, 0))
	alvo.draw_colored_polygon(leque2, _vc(Color(0.55, 0.36, 0.13)))
	var palha := [Color(0.93, 0.76, 0.38), Color(0.85, 0.64, 0.28),
		Color(0.97, 0.85, 0.52), Color(0.74, 0.52, 0.20),
		Color(0.89, 0.70, 0.34)]
	for i in 19:
		var t := float(i) / 18.0
		var onda: float = sin(time * 6.0 + t * 5.0) * balanco
		var ini := Vector2(-36, lerpf(-12.0, 12.0, t))
		var meio := Vector2(-72, lerpf(-26.0, 28.0, t) + onda * 2.0)
		var fim := Vector2(-104.0 - 12.0 * sin(t * PI),
			lerpf(-37.0, 39.0, t) + onda * (2.0 + 5.0 * absf(t - 0.5)))
		var cor_fio: Color = _vc(palha[i % palha.size()])
		alvo.draw_polyline(PackedVector2Array([ini, meio]), cor_fio, 6.0, true)
		alvo.draw_polyline(PackedVector2Array([meio, fim]), cor_fio, 3.6, true)
		if i % 3 == 1: # fio claro por cima: textura da palha
			alvo.draw_polyline(PackedVector2Array([ini + Vector2(0, -1.6),
				meio + Vector2(0, -1.6), fim + Vector2(0, -1.2)]),
				_vc(Color(1.0, 0.92, 0.62)), 1.7, true)
	# fitas roxas ondulando atras da amarracao (linha grossa: nunca
	# auto-intersecta como poligono)
	for f in 2:
		var base_f := Vector2(-30, -10 + f * 10)
		var pts_f := PackedVector2Array()
		for k in 7:
			var tf := float(k) / 6.0
			pts_f.append(base_f + Vector2(-tf * 54.0,
				sin(time * 7.0 - tf * 5.0 + f * 1.7) * (2.0 + tf * 7.0)
				* balanco + tf * 18.0))
		alvo.draw_polyline(pts_f, _vc(Color(0.24, 0.12, 0.46)), 9.5, true)
		alvo.draw_polyline(pts_f,
			_vc(Color(0.42, 0.22, 0.78) if f == 0 else Color(0.55, 0.32, 0.92)),
			6.5, true)
	# cabo de madeira: contorno, corpo, luz em cima, veios e no
	var cabo := PackedVector2Array([
		Vector2(-26, -7), Vector2(8, -8), Vector2(48, -7), Vector2(84, -5),
		Vector2(97, -2), Vector2(97, 3), Vector2(84, 6), Vector2(48, 8),
		Vector2(8, 9), Vector2(-26, 8)])
	var cabo_out := PackedVector2Array()
	for p in cabo:
		cabo_out.append(p + Vector2(0, -2.6 if p.y < 0 else 2.6))
	alvo.draw_colored_polygon(cabo_out, _vc(Color(0.15, 0.08, 0.03)))
	alvo.draw_colored_polygon(cabo, _vc(Color(0.54, 0.35, 0.17)))
	alvo.draw_polyline(PackedVector2Array([Vector2(-22, -5), Vector2(10, -6),
		Vector2(48, -5), Vector2(84, -3)]), _vc(Color(0.80, 0.57, 0.30)), 3.2, true)
	for v in 3:
		var yv := -1.5 + v * 3.2
		var pts_v := PackedVector2Array()
		for k in 7:
			var tv := float(k) / 6.0
			pts_v.append(Vector2(lerpf(-18.0, 88.0, tv),
				yv + sin(tv * 9.0 + v * 2.1) * 1.3))
		alvo.draw_polyline(pts_v, _vc(Color(0.38, 0.23, 0.10)), 1.8, true)
	alvo.draw_arc(Vector2(38, 1), 4.6, 0, TAU, 18, _vc(Color(0.34, 0.20, 0.09)), 2.0)
	alvo.draw_arc(Vector2(38, 1), 2.2, 0, TAU, 14, _vc(Color(0.30, 0.17, 0.07)), 1.8)
	# amarracao: faixa carmesim com cordas e listras douradas
	var amar := PackedVector2Array([
		Vector2(-46, -14), Vector2(-20, -16), Vector2(-17, 0),
		Vector2(-20, 16), Vector2(-46, 14), Vector2(-49, 0)])
	alvo.draw_colored_polygon(amar, _vc(Color(0.14, 0.05, 0.08)))
	var amar2 := PackedVector2Array()
	for p in amar:
		amar2.append(p * 0.92 + Vector2(-1, 0))
	alvo.draw_colored_polygon(amar2, _vc(Color(0.50, 0.12, 0.24)))
	for k in 4:
		var xk := -42.0 + k * 6.5
		alvo.draw_line(Vector2(xk, -13), Vector2(xk + 3, 13),
			_vc(Color(0.96, 0.78, 0.30)), 2.6)
	alvo.draw_line(Vector2(-46, -14), Vector2(-20, -16),
		_vc(Color(0.72, 0.26, 0.38)), 3.0)
	# assento de couro com borda dourada e estribo pendurado
	alvo.draw_line(Vector2(10, 7), Vector2(5, 25), _vc(Color(0.30, 0.18, 0.09)), 3.4)
	alvo.draw_arc(Vector2(5, 27), 6.0, 0, PI, 14, _vc(Color(0.96, 0.78, 0.30)), 3.0)
	var assento := PackedVector2Array([
		Vector2(-14, -8), Vector2(-10, -15), Vector2(30, -16),
		Vector2(40, -10), Vector2(38, -6), Vector2(-8, -5)])
	alvo.draw_colored_polygon(assento, _vc(Color(0.16, 0.06, 0.08)))
	var assento2 := PackedVector2Array()
	for p in assento:
		assento2.append(p + Vector2(0, 1.8))
	alvo.draw_colored_polygon(assento2, _vc(Color(0.56, 0.14, 0.22)))
	alvo.draw_polyline(PackedVector2Array([Vector2(-10, -13), Vector2(30, -14),
		Vector2(38, -9)]), _vc(Color(0.96, 0.78, 0.30)), 2.6, true)
	for k in 5:
		alvo.draw_circle(Vector2(-4 + k * 9, -9.5), 1.5, _vc(Color(1.0, 0.88, 0.45)))
	# runa dourada gravada no cabo
	var runa := Vector2(66, 0)
	alvo.draw_colored_polygon(PackedVector2Array([runa + Vector2(0, -6),
		runa + Vector2(5, 0), runa + Vector2(0, 6), runa + Vector2(-5, 0)]),
		_vc(Color(1.0, 0.82, 0.30, 0.65 + pulso * 0.35)))
	alvo.draw_circle(runa, 1.8, _vc(Color(0.35, 0.20, 0.08)))
	# ponta: anel dourado + gema roxa brilhante
	alvo.draw_circle(Vector2(99, 0), 11.5, _vc(Color(0.16, 0.10, 0.04)))
	alvo.draw_circle(Vector2(99, 0), 10.0, _vc(Color(0.96, 0.78, 0.30)))
	alvo.draw_circle(Vector2(99, 0), 7.6, _vc(_cor_pers("gema")))
	alvo.draw_circle(Vector2(97, -2), 3.6,
		_vc(_cor_pers("gema").lightened(0.45)))
	alvo.draw_circle(Vector2(96, -3), 1.7, _vc(Color.WHITE))
	if not _vass_silhueta:
		_faisca(Vector2(99, -16), 6.0 + pulso * 4.0,
			Color(1.0, 0.90, 0.50, 0.55 + pulso * 0.45), alvo)
		_faisca(Vector2(-88, -30), 4.5 + (1.0 - pulso) * 3.0,
			Color(1.0, 0.85, 0.40, 0.7), alvo)
	alvo.draw_set_transform(shake_off, 0, Vector2.ONE)

func _draw_acessorio_mago(base_pes: Vector2, escala: float, dir: int) -> void:
	# acessorio do personagem em codigo, sobre o sprite (base = pes, tela).
	# Coordenadas no espaco do sprite em jogo (132x154), frente em +x.
	var acc := int(personagem["acessorio"])
	if acc == 0:
		return
	draw_set_transform(base_pes + shake_off, 0,
		Vector2(dir * escala, escala))
	match acc:
		1: # cachecol roxo com listras douradas, ponta ondulando atras
			var pts_c := PackedVector2Array()
			for k in 7:
				var t := float(k) / 6.0
				pts_c.append(Vector2(-10 - t * 34,
					-92 + t * 46 + sin(time * 6.0 - t * 4.0) * 5.0))
			draw_polyline(pts_c, Color(0.16, 0.08, 0.30), 15.0, true)
			draw_polyline(pts_c, _cor_pers("gema").darkened(0.30), 11.0, true)
			for k in 3:
				var t3 := 0.25 + k * 0.3
				draw_line(Vector2(-16 - t3 * 34, -92 + t3 * 46),
					Vector2(-4 - t3 * 34, -92 + t3 * 46),
					Color(0.96, 0.78, 0.30), 3.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-27, -104), Vector2(27, -104), Vector2(24, -88),
				Vector2(-24, -88)]), Color(0.16, 0.08, 0.30))
			draw_colored_polygon(PackedVector2Array([
				Vector2(-25, -102), Vector2(25, -102), Vector2(22, -90),
				Vector2(-22, -90)]), _cor_pers("gema").darkened(0.18))
			draw_line(Vector2(-25, -96), Vector2(25, -96),
				Color(0.96, 0.78, 0.30), 3.0)
			draw_circle(Vector2(14, -94), 6.0, _cor_pers("gema").darkened(0.38))
		2: # estrela dourada brilhante na faixa do chapeu
			var pulso_e: float = 0.5 + 0.5 * sin(time * 4.5)
			draw_circle(Vector2(2, -148), 19.0 + pulso_e * 5.0,
				Color(1.0, 0.82, 0.30, 0.20 + pulso_e * 0.14))
			_draw_star(Vector2(2, -148), 15.5, true)
			_faisca(Vector2(20, -162), 5.0 + pulso_e * 3.5,
				Color(1.0, 0.92, 0.55, 0.9))
			_faisca(Vector2(-16, -160), 4.0 + (1.0 - pulso_e) * 3.0,
				Color(1.0, 0.92, 0.55, 0.8))
		3: # cinto dourado largo com fivela da cor da gema
			draw_rect(Rect2(-31, -56, 62, 15), Color(0.20, 0.13, 0.04))
			draw_rect(Rect2(-29, -54, 58, 11), Color(0.85, 0.64, 0.18))
			draw_rect(Rect2(-29, -54, 58, 4), Color(1.0, 0.85, 0.38))
			for k in 5:
				draw_circle(Vector2(-22 + k * 11, -48.5), 2.2,
					Color(0.55, 0.38, 0.10))
			draw_rect(Rect2(-9, -57, 18, 17), Color(0.20, 0.13, 0.04))
			draw_rect(Rect2(-7, -55, 14, 13), Color(0.96, 0.78, 0.30))
			draw_circle(Vector2.ZERO + Vector2(0, -48.5), 4.6, _cor_pers("gema"))
			draw_circle(Vector2(-1.5, -50), 1.6, Color.WHITE)
		4: # pena magica espetada no chapeu, balancando
			var bal: float = sin(time * 3.2) * 4.0
			var pena := PackedVector2Array([
				Vector2(-12, -124), Vector2(-26, -148 + bal * 0.4),
				Vector2(-44, -166 + bal), Vector2(-30, -140 + bal * 0.5),
				Vector2(-16, -118)])
			draw_colored_polygon(pena, Color(0.10, 0.22, 0.26))
			var pena2 := PackedVector2Array()
			for p in pena:
				pena2.append(p + Vector2(2, -1))
			draw_colored_polygon(pena2, Color(0.16, 0.72, 0.72))
			draw_polyline(PackedVector2Array([Vector2(-13, -122),
				Vector2(-28, -146 + bal * 0.4), Vector2(-42, -163 + bal)]),
				Color(0.85, 0.98, 0.95), 2.6, true)
			for k in 4:
				var t4 := 0.25 + k * 0.2
				var pp4 := Vector2(lerpf(-16.0, -40.0, t4),
					lerpf(-128.0, -160.0 + bal, t4))
				draw_line(pp4, pp4 + Vector2(9, 3),
					Color(0.10, 0.45, 0.48), 2.0)
			draw_circle(Vector2(-12, -124), 5.0, Color(0.96, 0.78, 0.30))
	draw_set_transform(shake_off, 0, Vector2.ONE)

func _draw_criar() -> void:
	_draw_panel(Rect2(36, 18, 1080, 612), Color(0, 0, 0, 0))
	_center_text("MEU PERSONAGEM" if bool(personagem["criado"])
		else "CRIAR PERSONAGEM", 42, COR_OURO, -262)
	# ---- previa grande animada sobre cenario do jogo ----
	var previa := Rect2(64, 92, 404, 434)
	draw_texture_rect_region(tex["bg_academia"], previa,
		Rect2(160, 0, 760, 648))
	draw_rect(previa, Color(0.03, 0.03, 0.10, 0.28))
	draw_rect(previa, COR_OURO, false, 2.0)
	var centro_p := Vector2(298, 492)
	var pulso_p: float = 0.5 + 0.5 * sin(time * 2.6)
	draw_circle(centro_p + Vector2(0, -150), 158.0 + pulso_p * 8.0,
		Color(0.62, 0.42, 1.0, 0.13 + pulso_p * 0.07))
	draw_arc(centro_p + Vector2(0, -150), 166.0, time * 0.7,
		time * 0.7 + TAU * 0.8, 48, Color(1.0, 0.85, 0.40, 0.65), 3.0)
	# pedestal de pedra
	draw_set_transform(centro_p + Vector2(0, 8), 0, Vector2(1, 0.22))
	draw_circle(Vector2.ZERO, 118.0, Color(0.10, 0.10, 0.20, 0.9))
	draw_circle(Vector2.ZERO, 104.0, Color(0.24, 0.24, 0.40))
	draw_circle(Vector2.ZERO, 84.0, Color(0.34, 0.34, 0.52))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# vassoura nova flutuando ao lado do pedestal
	_draw_vassoura(Vector2(368, 148 + sin(time * 2.1) * 5.0), 0.46, false,
		sin(time * 1.8) * 0.06, 0.8)
	# previa VIVA: mesmo personagem animado do jogo (expressao, braco
	# girando com a mira oscilante, pernas em ciclo de corrida)
	var respira_p: float = 1.0 + sin(time * 2.2) * 0.014
	var pes_p := centro_p + Vector2(0, sin(time * 2.2) * 2.0)
	var larg_p: float = _largura_mago(270.0)
	var mira_p := Vector2(cos(sin(time * 0.9) * 0.9), -sin(sin(time * 0.9) * 0.9))
	var expr_p: String = ["normal", "feliz", "esforco", "piscar"][int(time * 0.55) % 4]
	var estado_p: String = "correndo" if int(time * 0.55) % 4 == 2 else "parado"
	_draw_mago_animado(pes_p, 270.0, 1, mira_p, expr_p, time * 9.0,
		estado_p, Color.WHITE, 1.0, respira_p)
	# previa honesta: o mesmo mago no tamanho real da fase
	var mini_pes := Vector2(128, 512)
	draw_rect(Rect2(58, 348, 140, 176), Color(0.03, 0.03, 0.10, 0.55))
	draw_rect(Rect2(58, 348, 140, 176), Color(0.55, 0.50, 0.75), false, 1.5)
	_draw_mago_animado(mini_pes, 154.0, 1, mira_p, expr_p, time * 9.0,
		estado_p)
	_texto("na fase", Vector2(128 - _largura("na fase", 15) / 2.0, 518), 15,
		COR_TEXTO_FRACO)
	var d_foto: Dictionary = ModelosFoto.DADOS[clampi(int(personagem.get("modelo", 0)), 0, 7)]
	var meta_p: Dictionary = PERS_ANIM[clampi(int(personagem.get("modelo", 0)), 0, 7)]
	var ombro_p := pes_p + Vector2((float(meta_p["ombro"].x) - 0.5) * larg_p,
		-(1.0 - float(meta_p["ombro"].y)) * 270.0)
	var vet_p := Vector2((float(d_foto["gem"].x) - float(meta_p["ombro"].x)) * larg_p,
		(float(d_foto["gem"].y) - float(meta_p["ombro"].y)) * 270.0)
	var ponta_p := ombro_p + vet_p.rotated(
		_angulo_original_braco(clampi(int(personagem.get("modelo", 0)), 0, 7))
		- _angulo_mira_braco(mira_p))
	var gema_p := _cor_pers("gema")
	draw_circle(ponta_p, 22.0 + pulso_p * 6.0,
		Color(gema_p.r, gema_p.g, gema_p.b, 0.28))
	draw_circle(ponta_p, 11.0, gema_p)
	draw_circle(ponta_p + Vector2(-3, -3), 4.0, Color.WHITE)
	_faisca(ponta_p + Vector2(16, -18), 7.0 + pulso_p * 4.0,
		Color(1.0, 0.92, 0.55, 0.9))
	# placa com o nome sob a previa
	var nome_p := _nome_mago()
	var placa_p := Rect2(298 - maxf(110.0, _largura(nome_p, 27) / 2.0 + 34.0),
		484, maxf(220.0, _largura(nome_p, 27) + 68.0), 38)
	_draw_panel(placa_p)
	_texto(nome_p, Vector2(298 - _largura(nome_p, 27) / 2.0, 511), 27,
		Color(1.0, 0.92, 0.62))
	_texto("O nome fica só neste aparelho.", Vector2(78, 562), 16,
		COR_TEXTO_FRACO)
	_texto("Setas mudam · Enter salva · Esc volta", Vector2(78, 586), 16,
		COR_TEXTO_FRACO)
	# ---- linhas de opcoes ----
	for i in PERS_LINHAS.size():
		var linha: String = PERS_LINHAS[i]
		var r := _criar_linha_rect(i)
		var foco: bool = i == criar_foco
		_draw_panel(r, Color(0.16, 0.13, 0.36, 0.97) if foco
			else Color(0.09, 0.08, 0.22, 0.95),
			COR_OURO if foco else Color(0.55, 0.50, 0.75))
		if foco:
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x - 14, r.get_center().y - 8),
				Vector2(r.position.x - 4, r.get_center().y),
				Vector2(r.position.x - 14, r.get_center().y + 8)]), COR_OURO)
		_texto(str(PERS_ROTULOS[linha]), r.position + Vector2(18, 26), 20,
			COR_TEXTO)
		if linha == "nome":
			_button(Rect2(956, 84, 112, 42), "SORTEAR", 19)
		elif linha in ["modelo", "roupa", "estilo_chapeu", "acessorio"]:
			var valor_a: String
			match linha:
				"modelo":
					valor_a = PERS_MODELOS[int(personagem.get("modelo", 0))]
				"roupa":
					valor_a = PERS_ROUPAS[int(personagem["roupa"])]
				"estilo_chapeu":
					valor_a = PERS_CHAPEUS[int(personagem["estilo_chapeu"])]
				_:
					valor_a = PERS_ACESSORIOS[int(personagem["acessorio"])]
			_texto("<", Vector2(648, r.get_center().y + 9), 28, COR_OURO)
			var tam_v := 20 if linha == "modelo" else 23
			_texto(valor_a, Vector2(858 - _largura(valor_a, tam_v) / 2.0,
				r.get_center().y + 8), tam_v, Color(1.0, 0.92, 0.62))
			_texto(">", Vector2(1040, r.get_center().y + 9), 28, COR_OURO)
		else:
			var lista: Array = PERS_CORES[linha]
			var atual := int(personagem[linha])
			for k in lista.size():
				var centro_s := Vector2(676 + k * 44, r.get_center().y)
				draw_circle(centro_s, 17.0, Color(0.05, 0.04, 0.10))
				draw_circle(centro_s, 14.5, lista[k][1])
				if k == atual:
					draw_arc(centro_s, 20.5, 0, TAU, 24, COR_OURO, 3.5)
					_faisca(centro_s + Vector2(15, -15), 6.0,
						Color(1.0, 0.92, 0.55))
	_button(_criar_btn_rect(0), "ALEATÓRIO", 19)
	_button(_criar_btn_rect(1), "CLÁSSICO", 19)
	_button(_criar_btn_rect(2), "SALVAR", 23)
	_button(_criar_btn_rect(3), "VOLTAR", 21)

func _draw_elementos_fase(topo: Color, corpo: Color) -> void:
	# zonas do elemento, placas, fogueira do respiro, grade do segredo,
	# alavanca e portal - tudo desenhado em codigo
	for z in zonas:
		var zx: float = float(z["x"]) - camera_x
		if not _visivel(float(z["x"]) + 48.0):
			continue
		match str(z["tipo"]):
			"teia":
				for k in 6:
					var px := zx + 8.0 + k * 16.0
					draw_line(Vector2(px, GROUND_Y), Vector2(px + 22, GROUND_Y - 34),
						Color(0.92, 0.94, 1, 0.75), 2.5)
					draw_line(Vector2(px, GROUND_Y - 34), Vector2(px + 22, GROUND_Y),
						Color(0.92, 0.94, 1, 0.5), 2.0)
				draw_arc(Vector2(zx + 48, GROUND_Y - 16), 30, 0, TAU, 24,
					Color(0.92, 0.94, 1, 0.6), 2.0)
			"runa":
				var pulso_r: float = 0.7 + 0.3 * sin(time * 6.0)
				draw_arc(Vector2(zx + 48, GROUND_Y - 6), 40, PI, TAU, 28,
					Color(COR_CIANO.r, COR_CIANO.g, COR_CIANO.b, pulso_r), 5.0)
				_draw_star(Vector2(zx + 48, GROUND_Y - 30), 15.0, true)
				_texto("RUNA", Vector2(zx + 24, GROUND_Y - 56), 16, COR_CIANO)
			"espinhos":
				for k in 6:
					var px2 := zx + 4.0 + k * 16.0
					draw_colored_polygon(PackedVector2Array([
						Vector2(px2, GROUND_Y), Vector2(px2 + 8, GROUND_Y - 34),
						Vector2(px2 + 16, GROUND_Y)]), Color(0.85, 0.88, 0.95))
					draw_circle(Vector2(px2 + 8, GROUND_Y - 34), 2.5, COR_PERIGO)
			"lava":
				draw_rect(Rect2(zx, GROUND_Y - 8, float(z["w"]), 12),
					Color(1, 0.38, 0.08))
				for k in 5:
					var bx := zx + 12.0 + k * 20.0
					var by := GROUND_Y - 12.0 - absf(sin(time * 3.0 + k * 1.9)) * 14.0
					draw_circle(Vector2(bx, by), 5.0, Color(1, 0.62, 0.15))
	# placas de tutorial/sala-aula (texto quando perto)
	for pl in placas:
		var px3: float = float(pl["x"]) - camera_x
		if not _visivel(float(pl["x"])):
			continue
		draw_rect(Rect2(px3 - 4, GROUND_Y - 74, 8, 74), Color(0.42, 0.3, 0.18))
		_draw_panel(Rect2(px3 - 34, GROUND_Y - 118, 68, 48),
			Color(0.35, 0.24, 0.14, 0.97), Color(0.72, 0.55, 0.3))
		_texto("!", Vector2(px3 - 5, GROUND_Y - 84), 34, COR_OURO)
		if absf(p_pos.x - float(pl["x"])) < 300.0 and state == "play":
			var texto_placa: String = str(pl["texto"])
			var tw: float = _largura(texto_placa, 21) + 36.0
			var tr := Rect2(clampf(px3 - tw / 2.0, 12.0, VIEW_W - tw - 12.0),
				GROUND_Y - 196, tw, 44)
			_draw_panel(tr)
			_texto(texto_placa, Vector2(tr.position.x + 18, tr.position.y + 30),
				21, Color(1, 0.95, 0.8))
	# fogueira do respiro pre-chefao
	if _visivel(respiro_x):
		var fx := respiro_x - camera_x
		for k in 3:
			draw_line(Vector2(fx - 26 + k * 8, GROUND_Y), Vector2(fx + 18 - k * 6, GROUND_Y - 12),
				Color(0.42, 0.3, 0.18), 7.0)
		var chama: float = 1.0 + 0.18 * sin(time * 9.0)
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 20, GROUND_Y - 8),
			Vector2(fx, GROUND_Y - 58 * chama), Vector2(fx + 20, GROUND_Y - 8)]),
			Color(1, 0.5, 0.15, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 10, GROUND_Y - 8),
			Vector2(fx, GROUND_Y - 38 * chama), Vector2(fx + 10, GROUND_Y - 8)]),
			Color(1, 0.82, 0.35))
		draw_circle(Vector2(fx, GROUND_Y - 40), 64, Color(1, 0.7, 0.3, 0.10))
		_texto("RESPIRO", Vector2(fx - _largura("RESPIRO", 18) / 2.0, GROUND_Y - 84),
			18, Color(1, 0.88, 0.55))
	# grade do segredo (some quando a alavanca abre)
	if not grade_aberta and _visivel(segredo_pos.x):
		var gx := segredo_pos.x - camera_x
		var gy: float = segredo_pos.y
		for k in range(-3, 4):
			draw_line(Vector2(gx + k * 17.0, gy - 64), Vector2(gx + k * 17.0, gy + 64),
				Color(0.62, 0.66, 0.78), 5.0)
		draw_line(Vector2(gx - 58, gy - 64), Vector2(gx + 58, gy - 64),
			Color(0.62, 0.66, 0.78), 6.0)
		draw_line(Vector2(gx - 58, gy + 64), Vector2(gx + 58, gy + 64),
			Color(0.62, 0.66, 0.78), 6.0)
		_draw_lock(Vector2(gx, gy), 26.0)
		_texto("SEGREDO", Vector2(gx - _largura("SEGREDO", 17) / 2.0, gy - 76),
			17, COR_CIANO)
	# alavanca
	if _visivel(alavanca_pos.x):
		var ax := alavanca_pos.x - camera_x
		_draw_panel(Rect2(ax - 26, GROUND_Y - 34, 52, 34),
			Color(0.2, 0.18, 0.3, 0.95), Color(0.62, 0.66, 0.78))
		var ang: float = 0.7 if alavanca_usada else -0.7
		var ponta := Vector2(ax + sin(ang) * 52.0, GROUND_Y - 34 - cos(ang) * 52.0)
		draw_line(Vector2(ax, GROUND_Y - 34), ponta, Color(0.85, 0.7, 0.4), 7.0)
		draw_circle(ponta, 11, COR_CURA if alavanca_usada else COR_PERIGO)
		if not alavanca_usada:
			_texto("ALAVANCA", Vector2(ax - _largura("ALAVANCA", 16) / 2.0, GROUND_Y - 108),
				16, Color(1, 0.92, 0.6))
	# portal de retorno
	if portal_ativo and _visivel(portal_pos.x):
		var pp := portal_pos - Vector2(camera_x, 70)
		for k in 3:
			draw_arc(pp, 44.0 - k * 11.0, time * (2.4 + k) + k, time * (2.4 + k) + k + TAU * 0.8,
				36, Color(0.75, 0.55, 1, 0.9 - k * 0.2), 6.0 - k)
		draw_circle(pp, 12, Color(0.9, 0.8, 1, 0.85))
		_texto("PORTAL", Vector2(pp.x - _largura("PORTAL", 16) / 2.0, pp.y - 62),
			16, Color(0.85, 0.7, 1))

func _draw_acessorio_chefe(tipo: String, bpos: Vector2, esc: float, atras: bool) -> void:
	# identidade visual do chefe em codigo: chifres/coroa/asas/aura/etc.
	var c := Vector2(bpos.x - camera_x, bpos.y)
	var dir_b: int = int(boss.get("dir", -1))
	match tipo:
		"asas":
			if not atras:
				return
			for lado in [-1.0, 1.0]:
				var bate: float = sin(time * 5.0) * 16.0
				var base := c + Vector2(lado * 70.0 * esc, -168.0 * esc)
				draw_colored_polygon(PackedVector2Array([base,
					base + Vector2(lado * 150.0 * esc, -92.0 * esc + bate),
					base + Vector2(lado * 118.0 * esc, 6.0),
					base + Vector2(lado * 44.0 * esc, 30.0)]),
					Color(0.32, 0.2, 0.5, 0.88))
		"aura":
			if not atras:
				return
			for k in 3:
				draw_arc(c + Vector2(0, -112.0 * esc), (128.0 + k * 22.0) * esc,
					time * (1.2 + k * 0.5), time * (1.2 + k * 0.5) + TAU * 0.7, 40,
					Color(0.75, 0.55, 1, 0.5 - k * 0.13), 5.0)
		"cauda":
			if not atras:
				return
			var pts := PackedVector2Array()
			for k in 7:
				var t := float(k) / 6.0
				pts.append(c + Vector2(-dir_b * (90.0 + t * 150.0) * esc,
					-30.0 - sin(t * PI) * 70.0 * esc + sin(time * 4.0 + t * 5.0) * 10.0))
			draw_polyline(pts, Color(0.4, 0.25, 0.55), 17.0 * esc)
			draw_circle(pts[pts.size() - 1], 15.0 * esc, COR_PERIGO)
		"chifres":
			if atras:
				return
			for lado in [-1.0, 1.0]:
				var base2 := c + Vector2(lado * 56.0 * esc, -224.0 * esc)
				draw_colored_polygon(PackedVector2Array([base2 + Vector2(-13, 8),
					base2 + Vector2(lado * 34.0 * esc, -58.0 * esc),
					base2 + Vector2(13, 8)]), Color(0.92, 0.88, 0.78))
		"coroa":
			if atras:
				return
			var topo_c := c + Vector2(0, -238.0 * esc)
			draw_rect(Rect2(topo_c + Vector2(-46, -8) * esc, Vector2(92, 20) * esc),
				Color(1, 0.8, 0.25))
			for k in 5:
				var px := topo_c.x - 40.0 * esc + k * 20.0 * esc
				draw_colored_polygon(PackedVector2Array([
					Vector2(px - 8 * esc, topo_c.y - 8 * esc),
					Vector2(px, topo_c.y - 38 * esc),
					Vector2(px + 8 * esc, topo_c.y - 8 * esc)]), Color(1, 0.85, 0.35))
			draw_circle(topo_c + Vector2(0, 2), 7.0 * esc, COR_PERIGO)
		"cristais":
			if atras:
				return
			for k in 5:
				var px2: float = c.x - 92.0 * esc + k * 46.0 * esc
				var alt2: float = (44.0 + 26.0 * absf(sin(k * 2.1))) * esc
				draw_colored_polygon(PackedVector2Array([
					Vector2(px2 - 15 * esc, c.y - 196.0 * esc),
					Vector2(px2, c.y - 196.0 * esc - alt2),
					Vector2(px2 + 15 * esc, c.y - 196.0 * esc)]),
					Color(0.6, 0.9, 1, 0.92))
		"armadura":
			if atras:
				return
			for lado in [-1.0, 1.0]:
				var ombro := c + Vector2(lado * 112.0 * esc, -172.0 * esc)
				draw_circle(ombro, 40.0 * esc, Color(0.62, 0.66, 0.78))
				draw_arc(ombro, 40.0 * esc, PI, TAU, 24, Color(0.9, 0.92, 1), 5.0)
				draw_circle(ombro, 9.0 * esc, COR_OURO)
			_draw_star(c + Vector2(0, -128.0 * esc), 20.0 * esc, true)
		"olhos":
			if atras:
				return
			for k in 4:
				var ox: float = c.x - 54.0 * esc + k * 36.0 * esc
				var oy: float = c.y - (196.0 - (k % 2) * 26.0) * esc
				draw_circle(Vector2(ox, oy), 10.0 * esc, Color(1, 0.9, 0.5))
				draw_circle(Vector2(ox + dir_b * 3.0, oy), 4.5 * esc, Color(0.1, 0.05, 0.1))

func _visivel(x: float, margem: float = 260.0) -> bool:
	return x > camera_x - margem and x < camera_x + VIEW_W + margem

func _draw_world() -> void:
	var m: Dictionary = fase_atual()
	var topo: Color = m["solo_topo"]
	var corpo: Color = m["solo_corpo"]
	var linha: Color = m["solo_linha"]
	for r in grounds:
		if not _visivel(r.get_center().x, r.size.x / 2.0 + 60.0):
			continue
		var gr := Rect2(r.position.x - camera_x, r.position.y, r.size.x, r.size.y)
		draw_rect(gr, corpo)
		draw_rect(Rect2(gr.position, Vector2(gr.size.x, 13)), topo)
		var wy: float = r.position.y + 40.0
		while wy < r.position.y + r.size.y:
			draw_line(Vector2(gr.position.x, wy), Vector2(gr.position.x + gr.size.x, wy), linha, 3.0)
			wy += 34.0
		var wx: float = floor(maxf(r.position.x, camera_x - 80.0) / 72.0) * 72.0
		var wx_fim: float = minf(r.position.x + r.size.x, camera_x + VIEW_W + 80.0)
		var verticais := PackedVector2Array()
		while wx < wx_fim:
			var row: int = int(wx / 72.0) % 2
			verticais.append(Vector2(wx - camera_x, r.position.y + 18 + row * 34))
			verticais.append(Vector2(wx - camera_x, r.position.y + 52 + row * 34))
			wx += 72.0
		if not verticais.is_empty():
			draw_multiline(verticais, linha, 3.0)
	for pi in platforms.size():
		var r: Rect2 = platforms[pi]
		if not _visivel(r.get_center().x, 320.0):
			continue
		var st: Dictionary = plat_state.get(pi, {"t":0.0, "quebrada":false, "volta":0.0})
		if st["quebrada"]:
			continue
		var treme: float = sin(time * 46.0) * 2.2 * clamp(float(st["t"]), 0.0, 1.0)
		var pr := Rect2(r.position.x - camera_x + treme, r.position.y, r.size.x, 20)
		if r.position.y < GROUND_Y - 40.0:
			for px in [r.position.x + 12.0, r.position.x + r.size.x - 30.0]:
				var pil := Rect2(px - camera_x + treme, r.position.y + 16, 18,
					GROUND_Y - r.position.y - 16)
				draw_rect(pil, corpo.darkened(0.12))
				draw_rect(Rect2(pil.position - Vector2(4, 0), Vector2(26, 10)), corpo.lightened(0.12))
				var ly: float = pil.position.y + 26.0
				while ly < pil.position.y + pil.size.y:
					draw_line(Vector2(pil.position.x, ly),
						Vector2(pil.position.x + pil.size.x, ly), linha, 3.0)
					ly += 30.0
		draw_rect(Rect2(pr.position + Vector2(0, 6), Vector2(pr.size.x, 14)), corpo)
		draw_rect(Rect2(pr.position, Vector2(pr.size.x, 8)), topo)
	_draw_elementos_fase(topo, corpo)
	# cristais (diamantes girando, com brilho)
	for c in crystals:
		if not _visivel(c["pos"].x):
			continue
		var bob := sin(time * 3.4 + c["t"]) * 5.0
		var pos: Vector2 = c["pos"] + Vector2(-camera_x, bob)
		var s: float = 26.0 if c["grande"] else 14.0
		var pulso: float = 0.75 + 0.25 * sin(time * 5.0 + c["t"])
		if c["grande"]:
			draw_circle(pos, s * 1.5, Color(0.45, 0.85, 1, 0.20 * pulso))
		var pts := PackedVector2Array([pos + Vector2(0, -s), pos + Vector2(s * 0.62, 0),
			pos + Vector2(0, s), pos + Vector2(-s * 0.62, 0)])
		draw_colored_polygon(pts, Color(0.55, 0.92, 1))
		var pts2 := PackedVector2Array([pos + Vector2(0, -s), pos + Vector2(s * 0.62, 0),
			pos, pos + Vector2(-s * 0.62, 0)])
		draw_colored_polygon(pts2, Color(0.85, 0.98, 1))
		if c["grande"]:
			draw_arc(pos, s * 1.35, time * 2.0, time * 2.0 + TAU * 0.75, 28,
				Color(1, 0.88, 0.4), 3.0)
	# itens
	for pk in pickups:
		var bob := sin(time * 4.0) * 6.0
		var pos: Vector2 = pk["pos"] + Vector2(0, bob)
		if pk["tipo"] == "moto":
			var centro_m := pos - Vector2(camera_x, 10)
			var pulso_m: float = 0.5 + 0.5 * sin(time * 4.2)
			draw_circle(centro_m, 84.0 + pulso_m * 10.0,
				Color(1.0, 0.82, 0.30, 0.10 + pulso_m * 0.08))
			draw_arc(centro_m, 92.0 + pulso_m * 8.0, time * 1.6,
				time * 1.6 + TAU * 0.72, 36, Color(1.0, 0.85, 0.40, 0.75), 3.0)
			_draw_moto(centro_m, 0.72, false, sin(time * 2.1) * 0.05)
			var rotulo_m := "MOTO VOADORA"
			_texto(rotulo_m, Vector2(centro_m.x - _largura(rotulo_m, 17) / 2.0,
				centro_m.y + 66), 17, Color(1.0, 0.88, 0.45))
		elif pk["tipo"] == "hipogrifo":
			var centro_h := pos - Vector2(camera_x, 6)
			var pulso_h: float = 0.5 + 0.5 * sin(time * 4.2)
			draw_circle(centro_h, 86.0 + pulso_h * 10.0,
				Color(1.0, 0.82, 0.30, 0.10 + pulso_h * 0.08))
			draw_arc(centro_h, 94.0 + pulso_h * 8.0, time * 1.6,
				time * 1.6 + TAU * 0.72, 36, Color(1.0, 0.85, 0.40, 0.75), 3.0)
			_draw_hipogrifo(centro_h, 0.78, false, sin(time * 2.1) * 0.05)
			var rotulo_h := "HIPOGRIFO"
			_texto(rotulo_h, Vector2(centro_h.x - _largura(rotulo_h, 17) / 2.0,
				centro_h.y + 74), 17, Color(1.0, 0.88, 0.45))
		elif pk["tipo"] == "vassoura":
			# vassoura nova flutuando: halo pulsante, balanco e faiscas
			var centro_v := pos - Vector2(camera_x, 6)
			var pulso_v: float = 0.5 + 0.5 * sin(time * 4.2)
			draw_circle(centro_v, 62.0 + pulso_v * 10.0,
				Color(1.0, 0.82, 0.30, 0.10 + pulso_v * 0.08))
			draw_arc(centro_v, 70.0 + pulso_v * 8.0, time * 1.6,
				time * 1.6 + TAU * 0.72, 36, Color(1.0, 0.85, 0.40, 0.75), 3.0)
			_draw_vassoura(centro_v, 0.82, false,
				sin(time * 2.1) * 0.07, 0.8)
			for k in 4:
				var ang_f: float = time * 2.4 + k * TAU / 4.0
				_faisca(centro_v + Vector2(cos(ang_f) * 84.0,
					sin(ang_f) * 34.0), 5.0 + 3.0 * absf(sin(time * 5.0 + k)),
					Color(1.0, 0.90, 0.50, 0.9))
			var rotulo := "VASSOURA"
			_texto(rotulo, Vector2(centro_v.x - _largura(rotulo, 17) / 2.0,
				centro_v.y + 58), 17, Color(1.0, 0.88, 0.45))
		else:
			var centro_i: Vector2 = pos - Vector2(camera_x, 0)
			match pk["tipo"]:
				"pocao": # frasco de pocao de vida
					draw_circle(centro_i, 20, Color(0.5, 1, 0.6, 0.25))
					draw_circle(centro_i + Vector2(0, 4), 14, Color(0.25, 0.85, 0.4))
					draw_rect(Rect2(centro_i + Vector2(-5, -18), Vector2(10, 12)),
						Color(0.75, 0.55, 0.30))
					draw_circle(centro_i + Vector2(-4, 0), 4, Color(0.85, 1, 0.9))
				"energia": # cristal de energia NOVA
					draw_circle(centro_i, 20, Color(1, 0.85, 0.3, 0.25))
					draw_colored_polygon(PackedVector2Array([
						centro_i + Vector2(0, -20), centro_i + Vector2(12, 0),
						centro_i + Vector2(0, 20), centro_i + Vector2(-12, 0)]),
						Color(1, 0.80, 0.25))
					draw_colored_polygon(PackedVector2Array([
						centro_i + Vector2(0, -20), centro_i + Vector2(12, 0),
						centro_i, centro_i + Vector2(-12, 0)]),
						Color(1, 0.95, 0.6))
				"escudo": # escudo temporario
					draw_circle(centro_i, 20, Color(0.55, 0.9, 1, 0.25))
					draw_colored_polygon(PackedVector2Array([
						centro_i + Vector2(-14, -16), centro_i + Vector2(14, -16),
						centro_i + Vector2(16, 4), centro_i + Vector2(0, 20),
						centro_i + Vector2(-16, 4)]), Color(0.45, 0.75, 1))
					draw_circle(centro_i, 6, COR_OURO)
				_:
					var c: Color = Color(0.45, 1, 0.55) if pk["tipo"] == "vida" else Color(1, 0.85, 0.3)
					draw_circle(centro_i, 17, c)
					draw_circle(centro_i, 12, Color(0.12, 0.1, 0.22))
					var letter: String = "+" if pk["tipo"] == "vida" else "M"
					draw_string(font, pos - Vector2(camera_x + 7, -8), letter,
						HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
	# telegrafo do chefao: mostra onde o ataque vai bater
	if boss_active and boss["fase"] == "telegrafo":
		var pisca: float = 0.45 + 0.4 * sin(time * 22.0)
		_popup_telegrafo(pisca)
	# circulo de defesa opcional
	if not defesa.is_empty() and not bool(defesa.get("feita", false)):
		var cx_d: float = float(defesa["x"]) - camera_x
		if cx_d > -500.0 and cx_d < VIEW_W + 500.0:
			var ativa_d: bool = bool(defesa.get("ativa", false))
			draw_set_transform(Vector2(cx_d, GROUND_Y + 4) + shake_off, 0,
				Vector2(1, 0.20))
			draw_arc(Vector2.ZERO, 240.0, 0, TAU, 48,
				Color(0.75, 0.55, 1, 0.85 if ativa_d else 0.45), 5.0)
			draw_set_transform(shake_off, 0, Vector2.ONE)
			var rot_d := "DEFESA" + (" · ONDA " + str(int(defesa["onda"]) + 1) + "/3"
				if ativa_d else " (opcional)")
			_texto(rot_d, Vector2(cx_d - _largura(rot_d, 20) / 2.0, GROUND_Y - 210),
				20, Color(0.85, 0.7, 1))
	# aneis e obstaculos do trecho de voo
	for anel in aneis_voo:
		if bool(anel.get("pego", false)) or not _visivel(anel["pos"].x):
			continue
		var ca: Vector2 = anel["pos"] - Vector2(camera_x, 0)
		draw_arc(ca, 44.0, 0, TAU, 36, Color(1, 0.82, 0.25, 0.95), 7.0)
		draw_arc(ca, 44.0, time * 2.2, time * 2.2 + TAU * 0.4, 20,
			Color(1, 0.97, 0.7), 7.0)
	for obs in obstaculos_voo:
		if not _visivel(obs["pos"].x):
			continue
		var co: Vector2 = obs["pos"] - Vector2(camera_x, 0)
		draw_circle(co, 34.0, Color(0.30, 0.26, 0.42))
		draw_circle(co + Vector2(-10, -8), 22.0, Color(0.42, 0.38, 0.58))
		draw_circle(co + Vector2(12, 6), 18.0, Color(0.24, 0.20, 0.36))
		_texto("!", co + Vector2(-5, -40), 30, COR_PERIGO)
	# rastros de lava/fogo no chao
	for rl in rastros_lava:
		if not _visivel(rl["pos"].x):
			continue
		var cl: Vector2 = rl["pos"] - Vector2(camera_x, 0)
		var alt_l: float = 26.0 + 12.0 * absf(sin(time * 9.0 + cl.x * 0.05))
		draw_colored_polygon(PackedVector2Array([
			cl + Vector2(-42, 4), cl + Vector2(-14, -alt_l),
			cl + Vector2(6, 4), cl + Vector2(22, -alt_l * 0.8),
			cl + Vector2(42, 4)]), Color(1, 0.38, 0.10, 0.85))
		draw_colored_polygon(PackedVector2Array([
			cl + Vector2(-20, 4), cl + Vector2(0, -alt_l * 0.6),
			cl + Vector2(20, 4)]), Color(1, 0.78, 0.25, 0.9))
	# inimigos (sombra blob + contorno escuro: leitura sobre qualquer fundo)
	for e in enemies:
		if not _visivel(e["pos"].x, 340.0):
			continue
		if _eh_terrestre(str(e["tipo"])):
			_sombra_blob(e["pos"], 52.0 * float(e.get("escala", 1.0)))
		else:
			_sombra_blob(e["pos"] + Vector2(0, 40), 44.0)
		var flash: Color = Color(2.2, 1.4, 1.4) if e["hit_t"] > 0.0 and not bool(_op("reduzir_flash")) else Color.WHITE
		var tinta_e: Color = e.get("tinta", Color.WHITE)
		var mod_e := Color(flash.r * tinta_e.r, flash.g * tinta_e.g, flash.b * tinta_e.b)
		var flip: bool = e["dir"] < 0
		var estado_e: String = str(e.get("estado", "patrulha"))
		# squash/bob por estado: preparo abaixa, ataque estica, idle respira
		var esx := 1.0
		var esy := 1.0
		if estado_e == "preparo":
			esx = 1.12
			esy = 0.84
		elif estado_e in ["salto", "investida", "mergulho"]:
			esx = 1.14
			esy = 0.9
		elif estado_e == "sumindo":
			mod_e.a = 0.35 + 0.3 * sin(time * 18.0)
		else:
			esy = 1.0 + sin(e["t"] * 4.0) * 0.03
			esx = 1.0 - sin(e["t"] * 4.0) * 0.02
		match e["tipo"]:
			"spider":
				_sprite_contorno("spider", e["pos"], 142, 96, flip, mod_e, esx * float(e.get("escala", 1.0)), esy * float(e.get("escala", 1.0)))
				# olhos vermelhos brilhando (leitura + identidade)
				var olho: Vector2 = e["pos"] - Vector2(camera_x - e["dir"] * 34.0, 58)
				draw_circle(olho, 5.0, COR_PERIGO)
				draw_circle(olho + Vector2(e["dir"] * 13.0, 4), 4.0, COR_PERIGO)
				if estado_e == "preparo":
					_texto("!", e["pos"] - Vector2(camera_x + 5, 128), 36, COR_PERIGO)
			"ghost":
				var onda_g: float = sin(e["t"] * 5.0) * 0.06
				_sprite_contorno("ghost", e["pos"] + Vector2(0, 8), 110 * float(e.get("escala", 1.0)), 134 * float(e.get("escala", 1.0)), flip,
					Color(mod_e.r, mod_e.g, mod_e.b, 0.88 * mod_e.a), esx + onda_g, esy - onda_g)
				if e["flee"] > 0.0:
					_texto("!", e["pos"] - Vector2(camera_x + 5, 150), 32, Color(1, 0.95, 0.6))
			"bat":
				var fr: String = "bat1" if int(e["t"] * (14.0 if estado_e == "mergulho" else 9.0)) % 2 == 0 else "bat2"
				_sprite_contorno(fr, e["pos"] + Vector2(0, 30), 124, 74, flip, mod_e, esx * float(e.get("escala", 1.0)), esy * float(e.get("escala", 1.0)))
				if estado_e == "preparo":
					_texto("!", e["pos"] - Vector2(camera_x + 5, 66), 34, COR_PERIGO)
			"knight":
				_sprite_contorno("knight", e["pos"], 132, 168, flip, mod_e, esx * float(e.get("escala", 1.0)), esy * float(e.get("escala", 1.0)))
				# pluma do elmo na cor do mundo + escudo erguido no preparo
				var pluma: Vector2 = e["pos"] - Vector2(camera_x, 168)
				var cor_pluma: Color = [Color(0.35, 0.9, 0.45), Color(1, 0.75, 0.3),
					Color(0.45, 0.65, 1), Color(0.75, 0.5, 1),
					Color(0.55, 0.9, 1), Color(1, 0.35, 0.3)][int(fase_atual()["mundo"])]
				draw_colored_polygon(PackedVector2Array([pluma + Vector2(-8, 8),
					pluma + Vector2(-e["dir"] * 40.0, -20 + sin(time * 7.0) * 4.0),
					pluma + Vector2(-e["dir"] * 16.0, 2),
					pluma + Vector2(10, 4)]), cor_pluma)
				if estado_e == "preparo":
					var esc: Vector2 = e["pos"] - Vector2(camera_x - e["dir"] * 52.0, 92)
					draw_arc(esc, 40, -PI / 2.0, PI / 2.0, 24, Color(0.75, 0.9, 1), 6.0)
					_texto("!", e["pos"] - Vector2(camera_x + 5, 196), 36, COR_PERIGO)
			_:
				# criaturas novas: textura cacheada desenhada em codigo
				var dados_c: Dictionary = CRIATURAS.get(str(e["tipo"]), {})
				var esc_c: float = float(e.get("escala", 1.0))
				var larg_c: float = float(dados_c.get("larg", 140)) * esc_c
				var alt_c: float = float(dados_c.get("alt", 110)) * esc_c
				var pos_c: Vector2 = e["pos"]
				if str(e["tipo"]) == "bruxa_voadora":
					pos_c += Vector2(0, 26 + sin(e["t"] * 3.8) * 6.0)
					# rastro magico da vassoura da bruxa
					for k in 4:
						draw_circle(pos_c - Vector2(camera_x + e["dir"] * (60.0 + k * 26.0),
							34.0 - k * 5.0), 7.0 - k * 1.2,
							Color(0.75, 0.45, 1, 0.35 - k * 0.07))
				elif str(e["tipo"]) == "dragao":
					pos_c += Vector2(0, 30)
				elif not _eh_terrestre(str(e["tipo"])):
					pos_c += Vector2(0, 24)
				if estado_e == "enterrado":
					# so o monte de terra se movendo (contra-jogo: area)
					var monte: Vector2 = e["pos"] - Vector2(camera_x, 0)
					draw_colored_polygon(PackedVector2Array([
						monte + Vector2(-52, 2), monte + Vector2(-20, -30),
						monte + Vector2(18, -36), monte + Vector2(52, 2)]),
						Color(0.52, 0.40, 0.24))
					draw_circle(monte + Vector2(30, -30), 7.0, Color(0.92, 0.72, 0.25))
				elif estado_e == "montando":
					var pilha: Vector2 = e["pos"] - Vector2(camera_x, 0)
					draw_circle(pilha + Vector2(-24, -12), 13.0, Color(0.92, 0.90, 0.82))
					draw_circle(pilha + Vector2(8, -20), 15.0, Color(0.92, 0.90, 0.82))
					draw_circle(pilha + Vector2(30, -10), 11.0, Color(0.85, 0.83, 0.75))
					_texto("!", pilha + Vector2(-5, -52), 32, COR_PERIGO)
				else:
					var rot_c := 0.0
					if str(e["tipo"]) == "dragao":
						rot_c = sin(e["t"] * 7.0) * 0.05 # asas batendo (balanco)
						var bater: float = 1.0 + sin(e["t"] * 7.0) * 0.07
						esy *= bater
					elif str(e["tipo"]) == "bruxa_voadora":
						rot_c = sin(e["t"] * 3.8) * 0.08
					_sprite("", pos_c + Vector2(0, 3), larg_c + 7, alt_c + 7,
						flip, Color.WHITE, esx, esy, rot_c,
						tex_criatura_sil.get(str(e["tipo"])))
					_sprite("", pos_c, larg_c, alt_c, flip, mod_e, esx, esy,
						rot_c, tex_criatura.get(str(e["tipo"])))
					if estado_e == "preparo":
						_texto("!", e["pos"] - Vector2(camera_x + 5, alt_c + 26),
							36, COR_PERIGO)
					if str(e["tipo"]) == "basilisco" and estado_e == "preparo":
						# olhar petrificante: raio avisado ate o jogador
						var olho_b: Vector2 = e["pos"] + Vector2(e["dir"] * 62.0, -92) \
							- Vector2(camera_x, 0)
						var alvo_b: Vector2 = p_pos + Vector2(0, -80) - Vector2(camera_x, 0)
						var pisca_b: float = 0.35 + 0.3 * sin(time * 20.0)
						draw_line(olho_b, alvo_b, Color(0.75, 0.9, 1, pisca_b), 7.0)
						draw_line(olho_b, alvo_b, Color(1, 1, 1, pisca_b), 2.5)
						_texto("OLHAR! VIRE DE COSTAS", Vector2(
							alvo_b.x - _largura("OLHAR! VIRE DE COSTAS", 20) / 2.0,
							alvo_b.y - 56), 20, Color(0.85, 0.92, 1))
					if str(e["tipo"]) == "cultista" and estado_e == "canalizando":
						draw_arc(e["pos"] - Vector2(camera_x, 70), 54.0,
							time * 3.0, time * 3.0 + TAU * 0.75, 32,
							Color(0.75, 0.55, 1, 0.9), 4.0)
			# elite/mini-chefe: coroa dourada + nome do mini
		if bool(e.get("elite", false)) or bool(e.get("mini_chefe", false)):
			var esc_m: float = float(e.get("escala", 1.0))
			var topo_m: Vector2 = e["pos"] - Vector2(camera_x,
				float(CRIATURAS.get(str(e["tipo"]), {}).get("alt", 120)) * esc_m + 16.0)
			draw_colored_polygon(PackedVector2Array([
				topo_m + Vector2(-16, 0), topo_m + Vector2(-16, -14),
				topo_m + Vector2(-6, -5), topo_m + Vector2(0, -18),
				topo_m + Vector2(6, -5), topo_m + Vector2(16, -14),
				topo_m + Vector2(16, 0)]), COR_OURO)
			if bool(e.get("mini_chefe", false)):
				var nome_mini: String = CRIATURAS.get(str(e["tipo"]), {}).get("nome", "")
				_texto(nome_mini, topo_m + Vector2(-_largura(nome_mini, 19) / 2.0, -24),
					19, Color(1, 0.88, 0.45))
		if e["hp"] < e["hp_max"]:
			var bw := 64.0 * float(e.get("escala", 1.0))
			var bp: Vector2 = e["pos"] - Vector2(camera_x + bw / 2.0, 128 if e["tipo"] == "knight" else 104)
			draw_rect(Rect2(bp, Vector2(bw, 7)), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(bp, Vector2(bw * clamp(e["hp"] / e["hp_max"], 0, 1), 7)),
				Color(0.95, 0.35, 0.4))
	for c in corpses:
		var tex_c: Texture2D = null
		var tam := Vector2(140, 110)
		if tex_criatura.has(str(c["tipo"])):
			tex_c = tex_criatura[str(c["tipo"])]
			var dados_cd: Dictionary = CRIATURAS.get(str(c["tipo"]), {})
			tam = Vector2(float(dados_cd.get("larg", 140)),
				float(dados_cd.get("alt", 110))) * float(c.get("escala", 1.0))
		else:
			var nome_c: String = {"spider":"spider", "ghost":"ghost",
				"bat":"bat1", "knight":"knight"}.get(str(c["tipo"]), "spider")
			tam = {"spider":Vector2(142, 96), "ghost":Vector2(110, 134),
				"bat":Vector2(124, 74), "knight":Vector2(132, 168)}.get(
					str(c["tipo"]), Vector2(140, 110))
			tam *= float(c.get("escala", 1.0))
			tex_c = tex[nome_c]
		var centro: Vector2 = c["pos"] - Vector2(camera_x, tam.y / 2.0)
		draw_set_transform(centro + shake_off, c["rot"], Vector2.ONE)
		draw_texture_rect(tex_c, Rect2(-tam.x / 2.0, -tam.y / 2.0, tam.x, tam.y),
			false, Color(1, 1, 1, clamp(float(c["t"]), 0.0, 1.0)))
		draw_set_transform(shake_off, 0, Vector2.ONE)
	# boss (flash branco ao apanhar; treme no telegrafo)
	if not boss_defeated:
		_sombra_blob(boss["pos"], 120.0)
		var f_boss: Dictionary = fase_atual()
		var bs: String = str(f_boss["boss_sprite"])
		var bpos: Vector2 = boss["pos"]
		if boss_active and boss["fase"] == "telegrafo":
			bpos += Vector2(randf_range(-3, 3), 0)
		var tinta_b: Color = f_boss["boss_tinta"]
		var bflash: Color = Color(2.0, 1.5, 1.5) if boss["hit_t"] > 0.0 and not bool(_op("reduzir_flash")) else tinta_b
		if boss["enfureceu"]:
			bflash = Color(bflash.r * 1.12, bflash.g * 0.8, bflash.b * 0.8)
		var esc_b: float = float(f_boss["boss_escala"])
		var bsx := esc_b
		var bsy := esc_b
		# poses por estado via transformacao (sem binario novo)
		if boss_active and boss["fase"] == "telegrafo":
			bsy = esc_b * 0.9 # abaixa e segura a pose: aviso legivel
			bsx = esc_b * 1.08
		elif boss_active and boss["fase"] == "ataque":
			bsx = esc_b * 1.1
			bsy = esc_b * 0.94
		elif boss_active and boss["fase"] == "recuperacao":
			bsy = esc_b * (0.92 + 0.02 * sin(time * 6.0)) # caido, respirando
			draw_arc(bpos - Vector2(camera_x, 105), 128 + 8 * sin(time * 8.0), 0, TAU, 44,
				Color(COR_OURO.r, COR_OURO.g, COR_OURO.b, 0.8), 4.0)
			for k in 3: # estrelinhas girando na cabeca: ABERTO
				var ang_e: float = time * 5.0 + k * TAU / 3.0
				_draw_star(bpos - Vector2(camera_x, 238 * esc_b) \
					+ Vector2(cos(ang_e) * 44.0, sin(ang_e) * 13.0), 11.0, true)
		else:
			bsy = esc_b * (1.0 + sin(time * 2.0) * 0.018) # respiracao idle
		if boss["enfureceu"] and boss_active:
			# aura de furia: chamas em codigo atras do chefe
			for k in 7:
				var ax2: float = bpos.x - camera_x - 130.0 + k * 43.0
				var alt: float = 60.0 + 46.0 * absf(sin(time * 7.0 + k * 1.8))
				draw_colored_polygon(PackedVector2Array([
					Vector2(ax2 - 20, bpos.y), Vector2(ax2, bpos.y - alt - 70.0),
					Vector2(ax2 + 20, bpos.y)]), Color(1, 0.35, 0.15, 0.4))
		var chefe_especial := ""
		if str(f_boss.get("boss_especial", "")) in ["homem_peixe", "polvo", "demonio_fogo"]:
			chefe_especial = str(f_boss["boss_especial"])
		elif "Dragão" in str(f_boss["boss"]):
			chefe_especial = "dragao"
		elif "Basilisco" in str(f_boss["boss"]):
			chefe_especial = "basilisco"
		elif "Cão de Três Cabeças" in str(f_boss["boss"]):
			chefe_especial = "cao_tres_cabecas"
		if chefe_especial != "":
			var bater_b: float = 1.0 + sin(time * 6.0) * 0.05 \
				if chefe_especial in ["dragao", "homem_peixe", "polvo", "demonio_fogo"] else 1.0
			if chefe_especial == "homem_peixe":
				# bolhas ao redor do Homem-Peixe gigante
				for k in 8:
					var ang_bol: float = time * 1.8 + k * TAU / 8.0
					var pos_bol := bpos - Vector2(camera_x, 120) + Vector2(
						cos(ang_bol) * 150.0, sin(ang_bol) * 95.0)
					draw_arc(pos_bol, 5.0 + float(k % 3) * 2.0, 0, TAU, 14,
						Color(0.80, 0.96, 1, 0.8), 2.0)
			var pos_esp: Vector2 = bpos + Vector2(0, 26 if chefe_especial == "dragao" else 0)
			_sprite("", pos_esp + Vector2(0, 4), 400 * esc_b, 300 * esc_b,
				boss["dir"] < 0, Color.WHITE, bsx, bsy * bater_b,
				sin(time * 6.0) * 0.03 if chefe_especial == "dragao" else 0.0,
				tex_criatura_sil.get(chefe_especial))
			_sprite("", pos_esp, 392 * esc_b, 292 * esc_b,
				boss["dir"] < 0, bflash, bsx, bsy * bater_b,
				sin(time * 6.0) * 0.03 if chefe_especial == "dragao" else 0.0,
				tex_criatura.get(chefe_especial))
		else:
			_draw_acessorio_chefe(str(f_boss["acessorio"]), bpos, esc_b, true)
			_sprite_contorno(bs, bpos, 345, 238, boss["dir"] < 0, bflash, bsx, bsy)
			_draw_acessorio_chefe(str(f_boss["acessorio"]), bpos, esc_b, false)
		if boss_active and bool(boss.get("escudo", false)) \
				and str(boss.get("fase", "")) == "persegue":
			# escudo erguido na frente: postura de bloqueio legivel.
			# Baixa no telegrafo/ataque/ABERTO (some da tela = pode bater)
			var dir_e: float = float(boss["dir"])
			var centro_e := Vector2(bpos.x - camera_x + dir_e * 118.0 * esc_b,
				bpos.y - 112.0 * esc_b)
			var pulso_e: float = 0.92 + 0.08 * sin(time * 6.0)
			var pts_e := PackedVector2Array([
				centro_e + Vector2(-34, -78) * esc_b * pulso_e,
				centro_e + Vector2(34, -78) * esc_b * pulso_e,
				centro_e + Vector2(38, 18) * esc_b * pulso_e,
				centro_e + Vector2(0, 86) * esc_b * pulso_e,
				centro_e + Vector2(-38, 18) * esc_b * pulso_e])
			draw_colored_polygon(pts_e, Color(0.55, 0.62, 0.78, 0.96))
			draw_polyline(PackedVector2Array([pts_e[0], pts_e[1], pts_e[2],
				pts_e[3], pts_e[4], pts_e[0]]), Color(0.92, 0.95, 1.0), 5.0)
			draw_line(centro_e + Vector2(0, -70) * esc_b,
				centro_e + Vector2(0, 70) * esc_b, COR_OURO, 6.0)
			draw_circle(centro_e, 13.0 * esc_b, COR_OURO)
			draw_circle(centro_e, 6.0 * esc_b, Color(0.65, 0.9, 1.0))
	# afterimages (pulo duplo / vassoura)
	for ai in afterimages:
		_sprite(ai["frame"], ai["pos"], _largura_mago(154.0), 154, ai["flip"],
			Color(ai["cor"].r, ai["cor"].g, ai["cor"].b, ai["cor"].a * clampf(ai["t"] / 0.32, 0, 1)))
	# jogador
	_sombra_blob(p_pos, 46.0, p_pos.y if p_ground else GROUND_Y)
	var blink := p_invuln > 0.0 and int(time * 16.0) % 2 == 0
	if not blink:
		var frame := "mage_idle"
		# voando: mago sobe um pouco e senta no assento da vassoura
		var pp := p_pos + (Vector2(0, -18) if flying > 0.0 else Vector2.ZERO)
		if flying > 0.0:
			var vel_bal: float = 0.7 + clampf(p_vel.length() / 420.0, 0.0, 1.1)
			if veiculo == "hipogrifo":
				# hipogrifo: mago montado na sela, asas batendo
				_draw_hipogrifo(p_pos - Vector2(camera_x, 34), 0.98,
					p_facing < 0, vassoura_inclina * 0.8)
				if int(time * 7.5) % 2 == 0 and particles.size() < 280:
					particles.append({"pos": p_pos + Vector2(-p_facing * 70, -30),
						"vel": Vector2(-p_facing * 60, 40), "t": 0.5,
						"color": Color(0.92, 0.90, 0.84, 0.7), "r": 3.0})
			elif veiculo == "moto":
				# moto voadora: mago montado, inclinacao, faiscas do escapamento
				_draw_moto(p_pos - Vector2(camera_x, 26), 0.92, p_facing < 0,
					vassoura_inclina * 0.8)
				for k in 3:
					var esc_p: Vector2 = p_pos - Vector2(
						camera_x + p_facing * (86.0 + k * 22.0), 6.0 - k * 7.0)
					draw_circle(esc_p, 6.0 - k * 1.4,
						Color(0.75, 0.65, 1, 0.40 - k * 0.11))
					_faisca(esc_p + Vector2(-p_facing * 8.0, -6), 4.5,
						Color(1, 0.85, 0.4, 0.9))
			else:
				_draw_vassoura(p_pos - Vector2(camera_x - p_facing * 6.0, 44),
					1.06, p_facing < 0, vassoura_inclina, vel_bal)
			frame = "mage_shoot"
		elif not p_ground:
			frame = "mage_jump"
		elif abs(p_vel.x) > 20.0:
			frame = "mage_run1" if int(p_anim * 10.0) % 2 == 0 else "mage_run2"
		if p_shoot_cd > 0.05:
			frame = "mage_shoot"
		var h: float = 116.0 if p_crouch else 154.0
		var respira: float = 1.0 + sin(time * 2.2) * 0.012 if p_ground and abs(p_vel.x) < 20.0 else 1.0
		var inclina: float = clampf(p_vel.x / 340.0, -1.0, 1.0) * 0.07 if p_ground else clampf(p_vel.y / 1400.0, -0.08, 0.1) * p_facing
		# PERSONAGEM VIVO: foto exata em camadas - expressao, braco com
		# varinha girando na mira, pernas em ciclo, capa/manto balancando
		var mira_j := _direcao_mira()
		_draw_mago_animado(pp - Vector2(camera_x, 0), h, p_facing, mira_j,
			_expressao_atual(), run_phase, _estado_animacao(),
			Color(0.75, 0.80, 0.92) if petrificado_t > 0.0 else Color.WHITE,
			1.0 + 0.15 * p_squash, (1.0 - 0.15 * p_squash) * respira,
			vassoura_inclina * 0.55 if flying > 0.0 else inclina)
		# a varinha da FOTO e a unica varinha; brilho da gema por cima
		var ponta_v: Vector2 = _gema_foto(mira_j) - Vector2(camera_x, 0) + (pp - p_pos)
		# gema da varinha: nucleo na cor do personagem, halo na cor do
		# poder (cinza em recarga, dourado pulsante com a NOVA cheia)
		if escudo_t > 0.0:
			draw_arc(pp - Vector2(camera_x, 78), 86.0, time * 1.8,
				time * 1.8 + TAU * 0.85, 40, Color(0.55, 0.9, 1, 0.75), 4.0)
			draw_circle(pp - Vector2(camera_x, 78), 86.0,
				Color(0.55, 0.9, 1, 0.07))
		if petrificado_t > 0.0:
			_texto("PETRIFICADO!", pp - Vector2(camera_x
				+ _largura("PETRIFICADO!", 20) / 2.0, 178), 20,
				Color(0.85, 0.90, 1))
		var gema: Vector2 = ponta_v
		var gcor: Color = Powers.LIST[power_idx]["cor"]
		if special_meter >= 100.0:
			gcor = Color(1, 0.85, 0.3, 0.75 + 0.25 * sin(time * 9.0))
		elif p_shoot_cd > 0.03:
			gcor = Color(0.45, 0.48, 0.58)
		draw_circle(gema, 13, Color(gcor.r, gcor.g, gcor.b, 0.30))
		draw_circle(gema, 6.5, _cor_pers("gema") if p_shoot_cd <= 0.03
			else Color(0.45, 0.48, 0.58))
		draw_circle(gema, 2.5, Color.WHITE)
		if state == "play":
			# ponto final do alcance do poder atual (discreto)
			var pw_atual: Dictionary = Powers.LIST[power_idx]
			var fim_mira: Vector2 = _ponta_varinha(mira_j) \
				+ mira_j * float(pw_atual["alcance"]) - Vector2(camera_x, 0)
			if fim_mira.x > -20.0 and fim_mira.x < VIEW_W + 20.0 \
					and fim_mira.y > -20.0 and fim_mira.y < VIEW_H + 20.0:
				_losango(fim_mira, 7.0, Color(pw_atual["cor"].r,
					pw_atual["cor"].g, pw_atual["cor"].b, 0.45))
				draw_arc(fim_mira, 11.0, 0, TAU, 20,
					Color(1, 1, 1, 0.28), 1.5)
	for b in beams:
		draw_line(b["a"] - Vector2(camera_x, 0), b["b"] - Vector2(camera_x, 0),
			Color(1, 0.95, 0.6, 0.9), 13.0)
		draw_line(b["a"] - Vector2(camera_x, 0), b["b"] - Vector2(camera_x, 0),
			Color(1, 1, 1, 0.95), 5.0)
	for s in shots:
		# tiro do jogador alongado na direcao (forma != perigo redondo)
		var pos: Vector2 = s["pos"] - Vector2(camera_x, 0)
		var dir_t: Vector2 = s["vel"].normalized()
		draw_line(pos - dir_t * 20.0, pos + dir_t * 8.0,
			Color(s["cor"].r, s["cor"].g, s["cor"].b, 0.45), 9.0)
		draw_line(pos - dir_t * 14.0, pos + dir_t * 6.0, s["cor"], 5.0)
		draw_circle(pos, 3.5, Color.WHITE)
	for s in enemy_shots:
		var pos: Vector2 = s["pos"] - Vector2(camera_x, 0)
		if str(s.get("tipo", "")) == "onda":
			var alt_o: float = 54.0 + 14.0 * sin(time * 16.0 + pos.x * 0.08)
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-30, 20), pos + Vector2(0, -alt_o),
				pos + Vector2(30, 20)]), Color(1, 0.42, 0.12, 0.92))
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-16, 20), pos + Vector2(0, -alt_o * 0.62),
				pos + Vector2(16, 20)]), Color(1, 0.78, 0.3))
			continue
		# projetil inimigo: grande, perigoso, identidade por tipo
		var pulso: float = 1.0 + 0.16 * sin(time * 18.0 + pos.x * 0.05)
		var cor_tiro := Color(1, 0.18, 0.38)
		match str(s.get("tipo", "")):
			"pocao":
				cor_tiro = Color(0.72, 0.35, 1)
			"pagina":
				cor_tiro = Color(0.95, 0.90, 0.75)
			"osso":
				cor_tiro = Color(0.92, 0.90, 0.82)
			"neve":
				cor_tiro = Color(0.75, 0.92, 1)
			"veneno":
				cor_tiro = Color(0.45, 0.95, 0.35)
			"bolha":
				cor_tiro = Color(0.65, 0.92, 1.0)
			"fogo_cao":
				cor_tiro = Color(1, 0.45, 0.12)
		draw_circle(pos, 15.0 * pulso, Color(cor_tiro.r, cor_tiro.g, cor_tiro.b, 0.35))
		draw_circle(pos, 10.5 * pulso, Color(0.08, 0.02, 0.06))
		draw_circle(pos, 9.0 * pulso, cor_tiro)
		draw_circle(pos, 4.0 * pulso, Color.WHITE)
	for pt in particles:
		draw_circle(pt["pos"] - Vector2(camera_x, 0), pt["r"], pt["color"])
	for pp in popups:
		var txt_pp := _tr(str(pp["text"]))
		var w: float = font.get_string_size(txt_pp, HORIZONTAL_ALIGNMENT_LEFT, -1, pp["size"]).x
		var pos: Vector2 = pp["pos"] - Vector2(camera_x + w / 2.0, 0)
		draw_string(font, pos + Vector2(2, 2), txt_pp, HORIZONTAL_ALIGNMENT_LEFT, -1,
			pp["size"], Color(0, 0, 0, 0.8))
		draw_string(font, pos, txt_pp, HORIZONTAL_ALIGNMENT_LEFT, -1, pp["size"], pp["color"])
	# mira (ponto que o Hiago gostou): cursor no PC, direcao do joystick no celular
	if state == "play":
		var mira_pos: Vector2
		if touch_mode:
			var origem := p_pos + Vector2(p_facing * 36.0, -88.0)
			mira_pos = origem - Vector2(camera_x, 0) + touch_aim * 150.0
		else:
			mira_pos = get_global_mouse_position()
		draw_arc(mira_pos, 15, 0, TAU, 32, Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(-22, 0), mira_pos + Vector2(-7, 0), Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(7, 0), mira_pos + Vector2(22, 0), Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(0, -22), mira_pos + Vector2(0, -7), Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(0, 7), mira_pos + Vector2(0, 22), Color(1, 0.9, 0.4), 2.5)
		draw_circle(mira_pos, 2.5, Color(1, 0.9, 0.4))


func _popup_telegrafo(pisca: float) -> void:
	# a zona ENCHE conforme o tempo acaba: o preenchimento e o relogio
	var total: float = maxf(float(boss.get("tele_total", 0.95)), 0.01)
	var prog: float = clampf(1.0 - float(boss["tele_t"]) / total, 0.0, 1.0)
	var cor := Color(1, 0.3, 0.3, pisca)
	match boss["ataque"]:
		"salto":
			var alvo := Vector2(boss["alvo_x"] - camera_x, GROUND_Y)
			draw_circle(alvo, 95, Color(1, 0.25, 0.25, 0.16))
			draw_circle(alvo, 95.0 * prog, Color(1, 0.25, 0.25, 0.42))
			draw_arc(alvo, 95, 0, TAU, 40, cor, 4.0)
			if prog > 0.85:
				draw_arc(alvo, 95, 0, TAU, 40, Color(1, 1, 1, 0.9), 2.5)
			_texto("!", alvo + Vector2(-6, -110), 52, Color(1, 0.4, 0.4))
		"investida":
			var ini: Vector2 = boss["pos"] - Vector2(camera_x, 60)
			var fim: Vector2 = ini + Vector2(boss["dir"] * 560.0, 0)
			draw_line(ini, fim, Color(1, 0.25, 0.25, 0.18), 30.0)
			draw_line(ini, ini.lerp(fim, prog), Color(1, 0.25, 0.25, 0.5), 30.0)
			draw_line(ini, fim, cor, 3.0)
			_texto("!", ini + Vector2(-6, -150), 52, Color(1, 0.4, 0.4))
		"cuspe":
			var boca: Vector2 = boss["pos"] - Vector2(camera_x - boss["dir"] * 70, 90)
			draw_circle(boca, 34, Color(1, 0.25, 0.25, 0.18))
			draw_circle(boca, 10.0 + 24.0 * prog, Color(1, 0.3, 0.4, pisca))
			draw_circle(boca, 6.0 + 8.0 * prog, Color.WHITE)
			_texto("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(1, 0.4, 0.4))
		"teleporte":
			var alvo_t := Vector2(float(boss["alvo_x"]) - camera_x, GROUND_Y)
			draw_arc(alvo_t + Vector2(0, -80), 62, time * 4.0, time * 4.0 + TAU * 0.8, 36,
				Color(0.8, 0.6, 1, pisca + 0.3), 5.0)
			draw_line(alvo_t + Vector2(0, -150), alvo_t, Color(0.8, 0.6, 1, 0.5), 3.0)
			_texto("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(0.85, 0.65, 1))
		"onda":
			var ini_o: Vector2 = boss["pos"] - Vector2(camera_x, 18)
			var fim_o: Vector2 = ini_o + Vector2(boss["dir"] * 640.0, 0)
			draw_line(ini_o, fim_o, Color(1, 0.45, 0.15, 0.20), 26.0)
			draw_line(ini_o, ini_o.lerp(fim_o, prog), Color(1, 0.5, 0.2, 0.55), 26.0)
			_texto("PULE!", ini_o + Vector2(boss["dir"] * 190.0 - 40, -56), 34,
				Color(1, 0.65, 0.3))
		"chuva":
			for cx in boss.get("chuva_xs", []):
				var alvo_c := Vector2(float(cx) - camera_x, GROUND_Y)
				draw_circle(alvo_c, 52, Color(1, 0.25, 0.25, 0.16))
				draw_circle(alvo_c, 52.0 * prog, Color(1, 0.25, 0.25, 0.42))
				draw_arc(alvo_c, 52, 0, TAU, 32, cor, 3.5)
				draw_line(alvo_c + Vector2(0, -300), alvo_c + Vector2(0, -60),
					Color(1, 0.4, 0.4, 0.35), 2.5)
			_texto("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(1, 0.4, 0.4))
		"rajada":
			var boca_r: Vector2 = boss["pos"] - Vector2(camera_x - boss["dir"] * 70, 90)
			var dir_r: Vector2 = (p_pos + Vector2(0, -60) - (boss["pos"] + Vector2(0, -90))).normalized()
			draw_line(boca_r, boca_r + dir_r * 420.0, Color(1, 0.3, 0.3, 0.25), 8.0)
			draw_circle(boca_r, 8.0 + 18.0 * prog, Color(1, 0.35, 0.45, pisca))
			_texto("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(1, 0.4, 0.4))
		"reforcos":
			for k in 2:
				var mx: float = boss["pos"].x - 180.0 - k * 90.0 - camera_x
				draw_circle(Vector2(mx, GROUND_Y), 46, Color(1, 0.25, 0.25, 0.16))
				draw_circle(Vector2(mx, GROUND_Y), 46.0 * prog, Color(1, 0.25, 0.25, 0.42))
				draw_arc(Vector2(mx, GROUND_Y), 46, 0, TAU, 32, cor, 3.5)
			_texto("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(1, 0.4, 0.4))

func _fmt_time(seg: float) -> String:
	var s := int(seg)
	return str(s / 60) + ":" + ("%02d" % (s % 60))


func _draw_power_icon(id: String, c: Vector2, tam: float, cor: Color) -> void:
	# silhueta propria por poder: distinguivel mesmo sem cor (teste do cinza)
	match id:
		"varinha":
			draw_line(c + Vector2(-tam * 0.5, tam * 0.55), c + Vector2(tam * 0.35, -tam * 0.3),
				Color(0.75, 0.55, 0.35), 4.5)
			_draw_star(c + Vector2(tam * 0.45, -tam * 0.45), tam * 0.42, true)
		"fogo":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -tam * 0.75),
				c + Vector2(tam * 0.55, tam * 0.25), c + Vector2(tam * 0.3, tam * 0.65),
				c + Vector2(-tam * 0.3, tam * 0.65), c + Vector2(-tam * 0.55, tam * 0.25)]), cor)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -tam * 0.1),
				c + Vector2(tam * 0.28, tam * 0.35), c + Vector2(0, tam * 0.62),
				c + Vector2(-tam * 0.28, tam * 0.35)]), Color(1, 0.85, 0.4))
		"luz":
			draw_circle(c, tam * 0.34, Color(1, 0.96, 0.75))
			var raios := PackedVector2Array()
			for k in 8:
				var a := k * TAU / 8.0
				raios.append(c + Vector2(cos(a), sin(a)) * tam * 0.45)
				raios.append(c + Vector2(cos(a), sin(a)) * tam * 0.78)
			draw_multiline(raios, cor, 3.5)
		"raio":
			draw_colored_polygon(PackedVector2Array([c + Vector2(tam * 0.25, -tam * 0.8),
				c + Vector2(-tam * 0.45, tam * 0.15), c + Vector2(-tam * 0.02, tam * 0.15),
				c + Vector2(-tam * 0.25, tam * 0.8), c + Vector2(tam * 0.48, -tam * 0.18),
				c + Vector2(tam * 0.05, -tam * 0.18)]), cor)
		"gelo":
			var floco := PackedVector2Array()
			for k in 6:
				var a := k * TAU / 6.0
				var ponta: Vector2 = c + Vector2(cos(a), sin(a)) * tam * 0.75
				floco.append(c)
				floco.append(ponta)
				floco.append(ponta)
				floco.append(ponta + Vector2(cos(a + 2.5), sin(a + 2.5)) * tam * 0.3)
				floco.append(ponta)
				floco.append(ponta + Vector2(cos(a - 2.5), sin(a - 2.5)) * tam * 0.3)
			draw_multiline(floco, cor, 3.0)
			draw_circle(c, tam * 0.16, Color.WHITE)
		"explosao":
			var pts := PackedVector2Array()
			for k in 16:
				var a := k * TAU / 16.0
				var r: float = tam * (0.8 if k % 2 == 0 else 0.42)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, cor)
			draw_circle(c, tam * 0.3, Color(1, 0.9, 0.55))
		"granada":
			draw_circle(c + Vector2(0, tam * 0.18), tam * 0.55, Color(0.25, 0.5, 0.3))
			draw_arc(c + Vector2(0, tam * 0.18), tam * 0.55, 0, TAU, 28, Color(0.12, 0.3, 0.16), 3.0)
			draw_line(c + Vector2(-tam * 0.5, tam * 0.18), c + Vector2(tam * 0.5, tam * 0.18),
				Color(0.12, 0.3, 0.16), 3.0)
			draw_rect(Rect2(c + Vector2(-tam * 0.16, -tam * 0.62), Vector2(tam * 0.32, tam * 0.3)),
				Color(0.7, 0.72, 0.8))
			draw_arc(c + Vector2(tam * 0.3, -tam * 0.55), tam * 0.22, -1.2, 1.6, 14, COR_OURO, 3.0)
		"nova":
			draw_arc(c, tam * 0.72, 0, TAU, 36, cor, 5.0)
			draw_arc(c, tam * 0.45, 0, TAU, 32, Color(1, 0.95, 0.7), 3.5)
			_draw_star(c, tam * 0.34, true)

# ---------------- HUD medieval arcade (v4.5.0) ----------------
# Referencia do Hiago: retrato em moldura dourada, barra de vida
# vermelha grande com dragaozinho na ponta, mana azul com pocao e
# estrelas, coracoes/escudo/vidas; estados cheia brilhando, danificada
# com rachadura, critica pulsando com batimento e fogo, escudo
# dourado-azul. Barra de chefe larga com caveira de chifres em escudo
# e dragoes/gargulas nas pontas. Tudo desenhado em codigo (sem asset
# novo); ornamentos sao primitivas baratas e o retrato usa a textura
# da foto ja cacheada do modelo escolhido.

func _losango(c: Vector2, s: float, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s),
		c + Vector2(s * 0.7, 0), c + Vector2(0, s), c + Vector2(-s * 0.7, 0)]), cor)

func _moldura_dourada(r: Rect2, alpha: float = 1.0) -> void:
	var ouro := Color(0.85, 0.62, 0.20, alpha)
	var ouro_claro := Color(1.0, 0.86, 0.42, alpha)
	var ouro_escuro := Color(0.42, 0.28, 0.08, alpha)
	draw_rect(r.grow(3.0), ouro_escuro, false, 5.0)
	draw_rect(r.grow(3.0), ouro, false, 2.5)
	draw_rect(r, ouro_claro, false, 1.5)
	for c in [r.position, r.position + Vector2(r.size.x, 0),
			r.position + Vector2(0, r.size.y), r.position + r.size]:
		_losango(c, 6.0, ouro_claro)
		draw_circle(c, 2.0, Color(0.35, 0.75, 1.0, alpha))

func _dragaozinho(c: Vector2, s: float, flip: int, cor: Color) -> void:
	# dragao de perfil (silhueta dourada): asa, pescoco, chifres, cauda
	var f := float(flip)
	var corpo := PackedVector2Array()
	for pt in [Vector2(-0.95, 0.45), Vector2(-0.60, 0.05), Vector2(-0.10, 0.12),
			Vector2(0.30, -0.18), Vector2(0.58, -0.50), Vector2(1.02, -0.58),
			Vector2(1.08, -0.28), Vector2(0.68, -0.12), Vector2(0.48, 0.30),
			Vector2(0.42, 0.65), Vector2(0.08, 0.65), Vector2(-0.05, 0.42),
			Vector2(-0.42, 0.65), Vector2(-0.72, 0.65)]:
		corpo.append(c + Vector2(pt.x * f, pt.y) * s)
	draw_colored_polygon(corpo, cor)
	# asa aberta (dois triangulos: poligono unico se cruzava)
	for tri in [[Vector2(-0.05, 0.0), Vector2(-0.90, -0.95), Vector2(-0.40, -0.30)],
			[Vector2(-0.05, 0.0), Vector2(-0.40, -0.30), Vector2(0.18, -0.32)]]:
		var asa := PackedVector2Array()
		for pt in tri:
			asa.append(c + Vector2(pt.x * f, pt.y) * s)
		draw_colored_polygon(asa, cor.darkened(0.18))
	# chifres + olho + cauda enrolada
	draw_line(c + Vector2(0.62 * f, -0.48) * s, c + Vector2(0.38 * f, -0.85) * s, cor, s * 0.14)
	draw_line(c + Vector2(0.80 * f, -0.52) * s, c + Vector2(0.66 * f, -0.88) * s, cor, s * 0.12)
	draw_circle(c + Vector2(0.78 * f, -0.38) * s, s * 0.09, Color(0.15, 0.08, 0.02, cor.a))
	draw_arc(c + Vector2(-0.95 * f, 0.45) * s, s * 0.34, 0.4, 4.6, 18, cor, s * 0.16)
	_losango(c + Vector2(-1.22 * f, 0.12) * s, s * 0.20, cor)

func _gargula(c: Vector2, s: float, flip: int, cor: Color) -> void:
	# gargula de pedra: asas de morcego, corpo agachado, chifres
	var f := float(flip)
	for lado in [-1.0, 1.0]:
		var asa := PackedVector2Array()
		for pt in [Vector2(0.05, -0.25), Vector2(1.05, -1.0), Vector2(0.85, -0.35),
				Vector2(1.0, -0.05), Vector2(0.45, 0.05), Vector2(0.10, 0.25)]:
			asa.append(c + Vector2(pt.x * lado * f, pt.y) * s)
		draw_colored_polygon(asa, cor.darkened(0.22))
	draw_circle(c + Vector2(0, -0.42) * s, s * 0.34, cor) # cabeca
	var corpo := PackedVector2Array()
	for pt in [Vector2(-0.38, -0.25), Vector2(0.38, -0.25), Vector2(0.48, 0.55),
			Vector2(0.18, 0.55), Vector2(0.10, 0.28), Vector2(-0.10, 0.28),
			Vector2(-0.18, 0.55), Vector2(-0.48, 0.55)]:
		corpo.append(c + pt * s)
	draw_colored_polygon(corpo, cor)
	draw_line(c + Vector2(-0.22, -0.68) * s, c + Vector2(-0.45, -1.0) * s, cor, s * 0.13)
	draw_line(c + Vector2(0.22, -0.68) * s, c + Vector2(0.45, -1.0) * s, cor, s * 0.13)
	draw_circle(c + Vector2(-0.13, -0.45) * s, s * 0.07, Color(1, 0.35, 0.3, cor.a))
	draw_circle(c + Vector2(0.13, -0.45) * s, s * 0.07, Color(1, 0.35, 0.3, cor.a))

func _escudo_icone(c: Vector2, s: float, cor_interna: Color, alpha: float = 1.0) -> void:
	var forma := PackedVector2Array([c + Vector2(-s * 0.72, -s * 0.8),
		c + Vector2(s * 0.72, -s * 0.8), c + Vector2(s * 0.72, s * 0.05),
		c + Vector2(0, s), c + Vector2(-s * 0.72, s * 0.05)])
	draw_colored_polygon(forma, Color(0.85, 0.62, 0.20, alpha))
	var interna := PackedVector2Array()
	for pt in forma:
		interna.append(c + (pt - c) * 0.78)
	draw_colored_polygon(interna, Color(cor_interna.r, cor_interna.g, cor_interna.b, alpha))
	_losango(c + Vector2(0, -s * 0.08), s * 0.30, Color(1, 0.88, 0.45, alpha))

func _caveira_icone(c: Vector2, s: float, alpha: float = 1.0) -> void:
	var osso := Color(0.92, 0.85, 0.68, alpha)
	draw_line(c + Vector2(-s * 0.55, -s * 0.55), c + Vector2(-s * 1.0, -s * 1.05), osso, s * 0.22)
	draw_line(c + Vector2(s * 0.55, -s * 0.55), c + Vector2(s * 1.0, -s * 1.05), osso, s * 0.22)
	draw_circle(c + Vector2(0, -s * 0.18), s * 0.72, osso)
	draw_rect(Rect2(c + Vector2(-s * 0.42, s * 0.28), Vector2(s * 0.84, s * 0.55)), osso)
	draw_circle(c + Vector2(-s * 0.30, -s * 0.15), s * 0.20, Color(0.10, 0.06, 0.05, alpha))
	draw_circle(c + Vector2(s * 0.30, -s * 0.15), s * 0.20, Color(0.10, 0.06, 0.05, alpha))
	draw_circle(c + Vector2(-s * 0.30, -s * 0.15), s * 0.07, Color(1, 0.3, 0.25, alpha))
	draw_circle(c + Vector2(s * 0.30, -s * 0.15), s * 0.07, Color(1, 0.3, 0.25, alpha))
	var dentes := PackedVector2Array()
	for k in 4:
		var tx: float = c.x - s * 0.30 + k * s * 0.20
		dentes.append(Vector2(tx, c.y + s * 0.48))
		dentes.append(Vector2(tx, c.y + s * 0.78))
	draw_multiline(dentes, Color(0.25, 0.18, 0.10, alpha), 2.0)

func _coroa_icone(c: Vector2, s: float, alpha: float = 1.0) -> void:
	var ouro := Color(0.95, 0.72, 0.22, alpha)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.55),
		c + Vector2(-s * 0.85, -s * 0.55), c + Vector2(-s * 0.35, s * 0.05),
		c + Vector2(0, -s * 0.85), c + Vector2(s * 0.35, s * 0.05),
		c + Vector2(s * 0.85, -s * 0.55), c + Vector2(s, s * 0.55)]), ouro)
	draw_rect(Rect2(c + Vector2(-s, s * 0.55), Vector2(s * 2, s * 0.32)), ouro.darkened(0.15))
	draw_circle(c, s * 0.18, Color(0.85, 0.2, 0.3, alpha))

func _moeda_icone(c: Vector2, s: float, alpha: float = 1.0) -> void:
	draw_circle(c, s, Color(0.85, 0.62, 0.18, alpha))
	draw_circle(c, s * 0.78, Color(1.0, 0.80, 0.30, alpha))
	draw_arc(c, s * 0.55, 0, TAU, 24, Color(0.70, 0.48, 0.12, alpha), 2.5)
	_losango(c, s * 0.34, Color(0.85, 0.62, 0.18, alpha))

func _pocao_icone(c: Vector2, s: float, cor: Color, alpha: float = 1.0) -> void:
	draw_circle(c + Vector2(0, s * 0.28), s * 0.72, Color(cor.r, cor.g, cor.b, alpha))
	draw_rect(Rect2(c + Vector2(-s * 0.22, -s * 0.85), Vector2(s * 0.44, s * 0.55)),
		Color(0.75, 0.85, 0.95, alpha))
	draw_rect(Rect2(c + Vector2(-s * 0.30, -s * 1.05), Vector2(s * 0.60, s * 0.26)),
		Color(0.62, 0.42, 0.22, alpha))
	draw_circle(c + Vector2(-s * 0.25, s * 0.05), s * 0.16, Color(1, 1, 1, 0.75 * alpha))
	draw_arc(c + Vector2(0, s * 0.28), s * 0.72, 0, TAU, 28,
		Color(0.85, 0.65, 0.25, alpha), 2.5)

func _coracao_med(c: Vector2, s: float, estado: int, alpha: float = 1.0) -> void:
	# estado: 2 cheio, 1 metade, 0 quebrado/vazio
	var cor := Color(0.92, 0.16, 0.26, alpha) if estado > 0 else Color(0.42, 0.40, 0.55, alpha)
	draw_circle(c + Vector2(-s * 0.42, -s * 0.28), s * 0.52, cor)
	draw_circle(c + Vector2(s * 0.42, -s * 0.28), s * 0.52, cor)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.90, -s * 0.02),
		c + Vector2(s * 0.90, -s * 0.02), c + Vector2(0, s)]), cor)
	if estado == 1:
		var vazio := Color(0.22, 0.20, 0.34, alpha)
		draw_circle(c + Vector2(s * 0.42, -s * 0.28), s * 0.52, vazio)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.02),
			c + Vector2(s * 0.90, -s * 0.02), c + Vector2(0, s)]), vazio)
	if estado == 2:
		draw_circle(c + Vector2(-s * 0.38, -s * 0.38), s * 0.17, Color(1, 1, 1, 0.8 * alpha))
	if estado == 0:
		draw_polyline(PackedVector2Array([c + Vector2(0, -s * 0.55),
			c + Vector2(-s * 0.22, -s * 0.15), c + Vector2(s * 0.18, s * 0.18),
			c + Vector2(-s * 0.10, s * 0.62)]), Color(0.80, 0.76, 0.92, alpha), 2.5)

func _chama(c: Vector2, s: float, alpha: float = 1.0) -> void:
	var tremor: float = sin(time * 13.0 + c.x * 0.05) * s * 0.14
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.55, s * 0.6),
		c + Vector2(tremor, -s), c + Vector2(s * 0.55, s * 0.6),
		c + Vector2(0, s * 0.85)]), Color(1, 0.45, 0.10, alpha))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.28, s * 0.6),
		c + Vector2(tremor * 0.6, -s * 0.45), c + Vector2(s * 0.28, s * 0.6)]),
		Color(1, 0.85, 0.30, alpha))

func _barra_medieval(r: Rect2, frac: float, ghost: float, cor: Color,
		estado: String = "normal", ornamento: String = "dragao") -> void:
	# calha escura + preenchimento em faixas (sombra/meio/brilho),
	# segmentos a cada 10%, moldura dourada e ornamento na ponta
	draw_rect(r.grow(2.0), Color(0.05, 0.04, 0.09, 0.94))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.62),
		Vector2(r.size.x, r.size.y * 0.38)), Color(0.16, 0.10, 0.16, 0.9))
	if ghost > frac:
		draw_rect(Rect2(r.position, Vector2(r.size.x * ghost, r.size.y)),
			Color(1, 0.90, 0.60, 0.85))
	var fw: float = r.size.x * clampf(frac, 0.0, 1.0)
	if fw > 1.0:
		var pulso: float = 1.0
		if estado == "critico":
			pulso = 0.82 + 0.18 * sin(time * 7.0)
		var base := Color(cor.r * pulso, cor.g * pulso, cor.b * pulso, 1)
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y)), base.darkened(0.28))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.18),
			Vector2(fw, r.size.y * 0.52)), base)
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.10),
			Vector2(fw, r.size.y * 0.22)), base.lightened(0.45))
		# brilho que corre pela barra cheia
		if frac >= 0.99:
			var bx: float = r.position.x + fmod(time * 130.0, r.size.x)
			draw_rect(Rect2(bx, r.position.y + 2, 16, r.size.y - 4),
				Color(1, 1, 1, 0.28))
			for k in 3:
				var sp := r.position + Vector2(fmod(k * 97.0 + time * 40.0, r.size.x),
					-4.0 - 3.0 * sin(time * 5.0 + k * 2.1))
				draw_line(sp + Vector2(-5, 0), sp + Vector2(5, 0), Color(1, 0.9, 0.5), 2.0)
				draw_line(sp + Vector2(0, -5), sp + Vector2(0, 5), Color(1, 0.9, 0.5), 2.0)
		# danificada: rachaduras sobre o preenchimento + faisca na ponta
		if frac < 0.65 and estado in ["normal", "critico"] and r.size.y >= 20.0:
			var escuro := Color(0.08, 0.04, 0.06, 0.75)
			for k in 3:
				var cx0: float = r.position.x + fw * (0.25 + k * 0.28)
				if cx0 > r.position.x + 8.0:
					draw_polyline(PackedVector2Array([
						Vector2(cx0, r.position.y + 2),
						Vector2(cx0 - 5, r.position.y + r.size.y * 0.45),
						Vector2(cx0 + 4, r.position.y + r.size.y * 0.7),
						Vector2(cx0 - 3, r.position.y + r.size.y - 2)]), escuro, 2.0)
			var ponta := Vector2(r.position.x + fw, r.position.y + r.size.y * 0.5)
			if int(time * 9.0) % 3 != 0:
				draw_line(ponta, ponta + Vector2(9, -8), Color(1, 0.8, 0.35), 2.5)
				draw_line(ponta, ponta + Vector2(11, 5), Color(1, 0.6, 0.25), 2.5)
	var ticks := PackedVector2Array()
	for k in range(1, 10):
		var tx: float = r.position.x + r.size.x * k / 10.0
		ticks.append(Vector2(tx, r.position.y + 2))
		ticks.append(Vector2(tx, r.position.y + r.size.y - 2))
	draw_multiline(ticks, Color(0, 0, 0, 0.45), 2.0)
	if estado == "critico":
		# batimento cardiaco desenhado sobre a barra + fogo nas pontas
		var onda := PackedVector2Array()
		var n := 28
		for k in n + 1:
			var fx: float = float(k) / n
			var fase_b: float = fmod(fx * 3.0 - time * 1.6, 1.0)
			var amp: float = 0.0
			if fase_b > 0.42 and fase_b < 0.50:
				amp = -r.size.y * 0.34
			elif fase_b >= 0.50 and fase_b < 0.58:
				amp = r.size.y * 0.30
			onda.append(Vector2(r.position.x + fx * r.size.x,
				r.position.y + r.size.y * 0.52 + amp))
		draw_polyline(onda, Color(1, 0.75, 0.55, 0.95), 2.5)
		_chama(r.position + Vector2(-6, r.size.y * 0.5), r.size.y * 0.62)
		_chama(r.position + Vector2(r.size.x + 6, r.size.y * 0.5), r.size.y * 0.62)
	if estado == "escudo":
		# buff dourado-azul por cima + escudo no meio + runas (losangos)
		draw_rect(r, Color(0.35, 0.75, 1.0, 0.30 + 0.10 * sin(time * 4.0)))
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)),
			Color(1, 0.85, 0.4, 0.35))
		for k in 6:
			_losango(r.position + Vector2(r.size.x * (0.10 + k * 0.16),
				r.size.y * 0.5), 5.0, Color(1, 0.9, 0.55, 0.9))
		_escudo_icone(r.get_center(), r.size.y * 0.72, Color(0.20, 0.55, 0.95))
	_moldura_dourada(r)
	if ornamento == "dragao":
		_dragaozinho(r.position + Vector2(r.size.x + 16, r.size.y * 0.52),
			r.size.y * 0.78, -1, Color(0.88, 0.64, 0.22))
	elif ornamento == "gargulas":
		_gargula(r.position + Vector2(r.size.x + 22, r.size.y * 0.55),
			r.size.y * 0.9, -1, Color(0.52, 0.48, 0.62))
		_dragaozinho(r.position + Vector2(r.size.x * 0.80, -r.size.y * 0.55),
			r.size.y * 0.62, -1, Color(0.88, 0.64, 0.22))


func _draw_hud() -> void:
	# HUD medieval arcade: retrato dourado + vida vermelha com dragao,
	# mana azul (NOVA) com pocao/estrelas, coracoes/escudo/vidas
	var frac: float = clampf(p_hp / p_hp_max, 0.0, 1.0)
	var ghost_frac: float = clampf(hp_ghost / p_hp_max, 0.0, 1.0)
	var retrato := Rect2(12, 10, 62, 72) if touch_mode else Rect2(14, 12, 76, 88)
	# retrato: foto do modelo escolhido recortada no rosto
	draw_rect(retrato, Color(0.10, 0.14, 0.30, 0.95))
	var modelo_i := clampi(int(personagem.get("modelo", 0)), 0, 7)
	var tex_m := _textura_modelo(modelo_i)
	var mw := float(tex_m.get_width())
	var mh := float(tex_m.get_height())
	draw_texture_rect_region(tex_m, retrato.grow(-4.0),
		Rect2(mw * 0.26, mh * 0.01, mw * 0.54, mh * 0.37))
	if escudo_t > 0.0:
		draw_rect(retrato.grow(5.0), Color(0.45, 0.85, 1.0, 0.55 + 0.25 * sin(time * 4.0)), false, 3.0)
	elif frac < 0.28 and state == "play":
		draw_rect(retrato.grow(5.0), Color(1, 0.25, 0.25, 0.55 + 0.35 * sin(time * 7.0)), false, 3.0)
	_moldura_dourada(retrato)
	_texto("1P", retrato.position + Vector2(5, 19), 16, Color(1, 0.88, 0.45))
	# selo de vidas embaixo do retrato
	var selo := Rect2(retrato.position.x + 4, retrato.position.y + retrato.size.y - 13, 54, 24)
	draw_rect(selo, Color(0.07, 0.06, 0.16, 0.95))
	_moldura_dourada(selo)
	_coracao_med(selo.position + Vector2(15, 12), 8.0, 2)
	_texto("x" + str(maxi(lives, 0)), selo.position + Vector2(27, 18), 17, Color(1, 0.92, 0.65))
	# barra de vida grande
	var bx: float = retrato.position.x + retrato.size.x + 16
	var bw_vida: float = 198.0 if touch_mode else 292.0
	_texto("HP", Vector2(bx, 20), 15, Color(1, 0.85, 0.5))
	var bar := Rect2(bx, 24, bw_vida, 30)
	var estado_vida := "normal"
	if escudo_t > 0.0:
		estado_vida = "escudo"
	elif frac < 0.28:
		estado_vida = "critico"
	_barra_medieval(bar, frac, ghost_frac, Color(0.94, 0.14, 0.20), estado_vida, "dragao")
	var hp_txt: String = str(int(ceil(p_hp))) + "/" + str(int(p_hp_max))
	_texto(hp_txt, Vector2(bar.position.x + bar.size.x - _largura(hp_txt, 19) - 8, 46),
		19, Color.WHITE)
	if frac < 0.28 and state == "play":
		_texto("!", Vector2(bar.position.x + 6, 47), 24, Color(1, 0.85, 0.4))
	# mana azul = medidor NOVA, pocao na esquerda, estrelas na direita
	_pocao_icone(Vector2(bx + 10, 72), 11.0, Color(0.25, 0.65, 1.0))
	var mana := Rect2(bx + 26, 63, bw_vida - 92, 17)
	_barra_medieval(mana, special_meter / 100.0, 0.0, Color(0.18, 0.55, 1.0),
		"normal", "nenhum")
	for k in 5:
		_draw_star(Vector2(mana.position.x + mana.size.x + 16 + k * 17, 71), 8.0,
			special_meter >= (k + 1) * 20.0)
	_texto("NOVA " + str(int(special_meter)) + "%", Vector2(bx + 26, 97), 15,
		COR_OURO if special_meter >= 100.0 else Color(0.75, 0.88, 1))
	# coracoes + escudo ativo
	for k in 3:
		_coracao_med(Vector2(bx + 128 + k * 30, 90), 11.0, 2 if k < lives else 0)
	if escudo_t > 0.0:
		_escudo_icone(Vector2(bx + 228, 90), 12.0, Color(0.20, 0.55, 0.95))
		_texto(str(int(ceil(escudo_t))) + "s", Vector2(bx + 242, 96), 16,
			Color(0.55, 0.9, 1))
	# fase / nome / testador abaixo, sem cobrir o centro
	var ty: float = retrato.position.y + retrato.size.y + 34
	_texto("Fase " + str(mission_idx + 1) + "/76 · " + str(fase_atual()["nome"]),
		Vector2(14, ty), 17, Color(0.88, 0.92, 1, 0.9))
	if bool(personagem["criado"]):
		_coroa_icone(Vector2(26, ty + 20), 10.0)
		_texto(_nome_mago(), Vector2(42, ty + 26), 18, Color(1.0, 0.90, 0.55))
	if modo_testador:
		_texto("TESTADOR", Vector2(190, ty + 26), 16, COR_OURO)
	if flying > 0.0:
		# tempo de voo: miniatura do veiculo + barra que esvazia
		var placa_v := Rect2(12, ty + 38, 216, 42)
		draw_rect(placa_v, Color(0.07, 0.06, 0.18, 0.92))
		_moldura_dourada(placa_v)
		if veiculo == "hipogrifo":
			_draw_hipogrifo(Vector2(60, ty + 60), 0.30, false, sin(time * 3.0) * 0.06)
		elif veiculo == "moto":
			_draw_moto(Vector2(60, ty + 57), 0.26, false, sin(time * 3.0) * 0.06)
		else:
			_draw_vassoura(Vector2(60, ty + 57), 0.30, false,
				sin(time * 3.0) * 0.06, 1.0)
		var frac_v: float = clampf(flying / (VOO_DURACAO + (2.0 if veiculo == "moto" else 3.0 if veiculo == "hipogrifo" else 0.0)), 0.0, 1.0)
		_barra_medieval(Rect2(102, ty + 50, 76, 14), frac_v, 0.0,
			Color(1, 0.25, 0.25) if flying < 3.0 else Color(1.0, 0.75, 0.20),
			"normal", "nenhum")
		_texto(str(int(ceil(flying))) + "s", Vector2(186, ty + 63), 18,
			Color(1, 0.88, 0.4))
	# canto oposto: moeda/pontos dourados, cristais, tempo, dificuldade
	var placa := Rect2(VIEW_W - 274, 12, 196, 64)
	draw_rect(placa, Color(0.07, 0.06, 0.18, 0.92))
	_moldura_dourada(placa)
	var cpos := Vector2(placa.position.x + 24, placa.position.y + 22)
	var cs: float = 11.0 + crystal_pulse * 6.0
	draw_colored_polygon(PackedVector2Array([cpos + Vector2(0, -cs), cpos + Vector2(cs * 0.62, 0),
		cpos + Vector2(0, cs), cpos + Vector2(-cs * 0.62, 0)]), Color(0.55, 0.92, 1))
	_texto(str(crystals_got) + "/" + str(crystals_total) + (" SEGREDO!" if secret_got else ""),
		placa.position + Vector2(44, 30), 20, Color(0.75, 0.95, 1))
	_moeda_icone(placa.position + Vector2(22, 50), 10.0)
	var pts_size: int = 19 + int(score_pulse * 4.0)
	_texto(str(score) + "  " + _fmt_time(mission_time) + "  " + _nome_dificuldade(),
		placa.position + Vector2(40, 57), pts_size, Color(1, 0.88, 0.42))
	_draw_mute_btn()
	# pausa: espadas cruzadas em moldura dourada
	var pr := _pause_rect()
	draw_rect(pr, Color(0.07, 0.06, 0.18, 0.92))
	_moldura_dourada(pr)
	_espadas_icone(pr.get_center(), 15.0, 1.0)
	# combo contextual: so enquanto vivo, escala ao subir, barra de decaimento
	if combo >= 3 and state == "play":
		var tamanho: int = int(34.0 * (1.0 + combo_pop * 0.28))
		var ct := "COMBO x" + str(combo)
		var cw: float = _largura(ct, tamanho)
		var cx: float = VIEW_W - cw - 24
		var ccor := Color(1, 0.95, 0.85)
		if combo >= 20:
			ccor = COR_OURO
		elif combo >= 10:
			ccor = Color(1, 0.82, 0.4)
		_texto(ct, Vector2(cx, 186), tamanho, ccor)
		draw_rect(Rect2(cx, 196, cw, 7), Color(0, 0, 0, 0.6))
		var rest: float = clampf(combo_t / 3.0, 0.0, 1.0)
		draw_rect(Rect2(cx, 196, cw * rest, 7),
			COR_PERIGO if rest < 0.3 else Color(1, 0.78, 0.3))
		var mt := "pontos x" + ("%.1f" % _combo_mult())
		_texto(mt, Vector2(VIEW_W - _largura(mt, 19) - 24, 226), 19, Color(1, 0.92, 0.65))
	# barra do chefe: larga embaixo, caveira de chifres em escudo na
	# esquerda, gargula/dragao nas pontas, nome acima, furia e ABERTO
	if boss_active:
		var bw: float = 520.0 if touch_mode else 680.0
		var centro_x: float = 500.0 if touch_mode else VIEW_W / 2.0
		var placa_y: float = VIEW_H - 232.0 if touch_mode else VIEW_H - 176.0
		var bp := Vector2(centro_x - bw / 2.0, placa_y + 42)
		var nome_b: String = str(fase_atual()["boss"]).to_upper()
		_texto(nome_b, Vector2(centro_x - _largura(nome_b, 25) / 2.0, placa_y + 28), 25,
			Color(1, 0.72, 0.55))
		if boss["enfureceu"]:
			var ft := "⚠ FÚRIA"
			_texto(ft, Vector2(bp.x + bw - _largura(ft, 19), placa_y + 28), 19, COR_PERIGO)
		var bfrac: float = clampf(float(boss["hp"]) / float(boss["hp_max"]), 0.0, 1.0) * boss_bar_t
		var bghost: float = clampf(boss_ghost / float(boss["hp_max"]), 0.0, 1.0) * boss_bar_t
		var aberto: bool = str(boss.get("fase", "")) == "recuperacao"
		_barra_medieval(Rect2(bp, Vector2(bw, 22)), bfrac, bghost,
			Color(0.80, 0.16, 0.38) if not boss["enfureceu"] else Color(1, 0.18, 0.28),
			"critico" if boss["enfureceu"] and bfrac < 0.5 else "normal", "gargulas")
		# marcador de furia (50%): losango + rotulo
		var fx: float = bp.x + bw / 2.0
		draw_line(Vector2(fx, bp.y - 4), Vector2(fx, bp.y + 26), Color(1, 0.85, 0.4), 3.0)
		_losango(Vector2(fx, bp.y - 8), 7.0, Color(1, 0.85, 0.4))
		_texto("50%", Vector2(fx + 9, bp.y + 16), 14, Color.WHITE)
		# caveira em escudo sobre a ponta esquerda
		_escudo_icone(Vector2(bp.x - 6, bp.y + 11), 30.0, Color(0.30, 0.12, 0.30))
		_caveira_icone(Vector2(bp.x - 6, bp.y + 12), 17.0)
		if aberto:
			var at := "ABERTO! x1,5"
			if int(time * 6.0) % 2 == 0:
				_texto(at, Vector2(centro_x - _largura(at, 24) / 2.0, bp.y + 19), 24, COR_OURO)
	# barrinha de poderes com icone desenhado por poder
	for i in Powers.LIST.size():
		var pw: Dictionary = Powers.LIST[i]
		var r := _hotbar_rect(i)
		var sel := i == power_idx
		var locked := not _power_unlocked(i)
		if sel:
			r.position.y -= 7.0 # selecionado elevado
			r = r.grow(3.0)
		_draw_panel(r, Color(0.14, 0.11, 0.30, 0.95) if sel else Color(0.08, 0.07, 0.18, 0.88),
			COR_OURO if sel else Color(0.55, 0.5, 0.75))
		var centro := r.get_center() + Vector2(0, -10 if not touch_mode else -8)
		if locked:
			_draw_lock(centro, 15.0)
			var lt := "Missão " + str(int(pw["desbloqueio"]) + 1)
			_texto(lt, Vector2(r.get_center().x - _largura(lt, 13) / 2.0,
				r.position.y + r.size.y - 6), 13, COR_TEXTO_FRACO)
		else:
			_draw_power_icon(pw["id"], centro, 17.0 if touch_mode else 19.0, pw["cor"])
			var ammo_text: String = "∞" if ammo[i] < 0 else str(ammo[i])
			if pw["id"] == "nova":
				ammo_text = str(int(special_meter)) + "%"
			var acor := Color(1, 0.9, 0.5)
			if ammo[i] == 0:
				acor = COR_PERIGO
			_texto(ammo_text, Vector2(r.get_center().x - _largura(ammo_text, 15) / 2.0,
				r.position.y + r.size.y - 6), 15, acor)
		if not touch_mode:
			_texto(pw["tecla"], r.position + Vector2(5, 16), 14, Color(0.75, 0.8, 1))
	# toast ao trocar de poder
	if toast_t > 0.0 and toast_idx >= 0 and state == "play":
		var pw2: Dictionary = Powers.LIST[toast_idx]
		var tt: String = pw2["nome"] + " · alcance " + str(pw2["alcance_rotulo"]) \
			+ " (" + str(int(pw2["alcance"])) + ")"
		var tw2: float = _largura(tt, 24) + 76.0
		var ty2: float = 118.0 if touch_mode else VIEW_H - 226.0
		var tr := Rect2((VIEW_W - tw2) / 2.0, ty2, tw2, 44)
		_draw_panel(tr)
		_draw_power_icon(pw2["id"], tr.position + Vector2(30, 22), 16.0, pw2["cor"])
		_texto(tt, tr.position + Vector2(56, 32), 24, COR_TEXTO)
	# dicas do tutorial na Missao 1
	if mission_idx == 0 and state == "play" and int(stars[0]) == 0:
		var dica := ""
		if p_pos.x < 620.0:
			dica = "Joystick esquerdo anda - botão PULO pula" if touch_mode \
				else "A/D anda - Espaço pula"
		elif p_pos.x < 1150.0:
			dica = "Joystick direito: arraste para mirar e atirar" if touch_mode \
				else "Mouse mira - segure o botão esquerdo para atirar"
		elif p_pos.x < 1750.0:
			dica = "Toque na barrinha (topo) para trocar de poder" if touch_mode \
				else "Teclas 1 a 8 (ou roda do mouse) trocam de poder"
		elif p_pos.x < 2400.0:
			dica = "Magia de LUZ espanta aranhas e fantasmas!"
		elif p_pos.x < 3100.0:
			dica = "Pegue cristais e explore as plataformas: tem segredo escondido..."
		if dica != "":
			var dw: float = _largura(dica, 24)
			_draw_panel(Rect2((VIEW_W - dw) / 2.0 - 16, VIEW_H - 152, dw + 32, 40))
			_texto(dica, Vector2((VIEW_W - dw) / 2.0, VIEW_H - 124), 24, Color(1, 0.95, 0.8))

func _espadas_icone(c: Vector2, s: float, alpha: float) -> void:
	for lado in [-1.0, 1.0]:
		var base := c + Vector2(lado * s * 0.45, s * 0.75)
		var ponta := c + Vector2(lado * s * 0.30, -s * 0.95)
		draw_line(base, ponta, Color(0.88, 0.90, 0.98, alpha), 4.5)
		draw_line(c + Vector2(lado * s * 0.45 - s * 0.32, s * 0.48),
			c + Vector2(lado * s * 0.45 + s * 0.32, s * 0.48),
			Color(0.88, 0.64, 0.22, alpha), 4.0)
		draw_circle(base + Vector2(0, s * 0.16), 3.5, Color(0.88, 0.64, 0.22, alpha))

func _trombeta_icone(c: Vector2, s: float, alpha: float, mudo: bool) -> void:
	var ouro := Color(0.92, 0.68, 0.24, alpha)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.18),
		c + Vector2(s * 0.45, -s * 0.62), c + Vector2(s * 0.45, s * 0.42),
		c + Vector2(-s * 0.8, s * 0.18)]), ouro)
	draw_rect(Rect2(c + Vector2(-s * 0.95, -s * 0.28), Vector2(s * 0.2, s * 0.56)), ouro.darkened(0.2))
	draw_arc(c + Vector2(-s * 0.1, s * 0.35), s * 0.42, 0.2, 2.6, 16, ouro, 3.5)
	if mudo:
		draw_line(c + Vector2(-s, -s * 0.8), c + Vector2(s, s * 0.8),
			Color(1, 0.35, 0.35, alpha), 4.5)
	else:
		draw_arc(c + Vector2(s * 0.55, -s * 0.1), s * 0.42, -0.9, 0.9, 14,
			Color(0.75, 0.95, 1, alpha), 3.0)

func _botao_medieval(c: Vector2, r: float, cor: Color, alpha: float,
		apertado: bool) -> void:
	# botao redondo: aro dourado com pontas, miolo colorido com brilho
	var rr: float = r * (0.92 if apertado else 1.0)
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		_losango(c + Vector2(cos(a), sin(a)) * (rr + 3.0), 6.0,
			Color(0.88, 0.64, 0.22, alpha))
	draw_circle(c, rr + 4.0, Color(0.42, 0.28, 0.08, alpha))
	draw_circle(c, rr + 2.0, Color(0.92, 0.70, 0.26, alpha))
	draw_circle(c, rr - 3.0, Color(cor.r, cor.g, cor.b, alpha))
	draw_circle(c + Vector2(0, rr * 0.18), rr * 0.78,
		Color(cor.r * 0.72, cor.g * 0.72, cor.b * 0.72, alpha * 0.65))
	draw_circle(c + Vector2(-rr * 0.32, -rr * 0.38), rr * 0.30,
		Color(1, 1, 1, (0.42 if apertado else 0.30) * alpha))
	draw_arc(c, rr - 3.0, 0, TAU, 40, Color(1, 0.88, 0.48, alpha), 2.5)

func _bota_alada_icone(c: Vector2, s: float, alpha: float) -> void:
	var couro := Color(0.62, 0.40, 0.18, alpha)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.35, -s * 0.85),
		c + Vector2(s * 0.25, -s * 0.85), c + Vector2(s * 0.25, s * 0.25),
		c + Vector2(s * 0.95, s * 0.55), c + Vector2(s * 0.95, s * 0.85),
		c + Vector2(-s * 0.35, s * 0.85)]), couro)
	draw_rect(Rect2(c + Vector2(-s * 0.42, -s * 1.0), Vector2(s * 0.75, s * 0.28)),
		Color(0.88, 0.64, 0.22, alpha))
	for k in 3:
		var y0: float = -s * 0.55 + k * s * 0.34
		draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.30, y0),
			c + Vector2(-s * (1.15 - k * 0.18), y0 - s * 0.30),
			c + Vector2(-s * 0.28, y0 + s * 0.22)]), Color(0.92, 0.95, 1, alpha))

func _draw_touch_controls() -> void:
	# controles medievais: cruz dourada flutuante (andar), mira/tiro
	# redonda vermelha e botoes de acao com moldura dourada.
	# tamanho e opacidade ajustaveis nas Opcoes (salvos).
	var tam_t: float = float(_op("touch_tamanho"))
	var opa: float = float(_op("touch_opacidade"))
	var a_esq: float = (0.95 if joy_id != -1 else 0.62) * opa
	var a_dir: float = (0.95 if aim_id != -1 else 0.62) * opa
	# ---- cruz direcional dourada com gema azul ----
	var cs: float = 78.0 * tam_t # meia-largura da cruz
	var braco: float = 30.0 * tam_t
	var cruz := PackedVector2Array()
	for pt in [Vector2(-braco, -cs), Vector2(braco, -cs), Vector2(braco, -braco),
			Vector2(cs, -braco), Vector2(cs, braco), Vector2(braco, braco),
			Vector2(braco, cs), Vector2(-braco, cs), Vector2(-braco, braco),
			Vector2(-cs, braco), Vector2(-cs, -braco), Vector2(-braco, -braco)]:
		cruz.append(joy_center + pt)
	var cruz_sombra := PackedVector2Array()
	for pt in cruz:
		cruz_sombra.append(pt + Vector2(0, 4))
	draw_colored_polygon(cruz_sombra, Color(0.05, 0.04, 0.10, 0.55 * a_esq))
	draw_colored_polygon(cruz, Color(0.30, 0.30, 0.38, 0.88 * a_esq))
	var cruz_interna := PackedVector2Array()
	for pt in cruz:
		cruz_interna.append(joy_center + (pt - joy_center) * 0.86)
	draw_colored_polygon(cruz_interna, Color(0.72, 0.52, 0.18, 0.92 * a_esq))
	for dir_v in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		var ponta: Vector2 = joy_center + dir_v * cs * 0.78
		var perp := Vector2(-dir_v.y, dir_v.x)
		draw_colored_polygon(PackedVector2Array([ponta,
			ponta - dir_v * 20.0 * tam_t + perp * 11.0 * tam_t,
			ponta - dir_v * 20.0 * tam_t - perp * 11.0 * tam_t]),
			Color(1, 0.88, 0.48, a_esq))
	# gema central segue o dedo (knob)
	var gema_c: Vector2 = joy_center + joy_knob * 0.55
	draw_circle(gema_c, 25.0 * tam_t, Color(0.42, 0.28, 0.08, a_esq))
	draw_circle(gema_c, 21.0 * tam_t, Color(0.15, 0.55, 1.0, a_esq))
	draw_circle(gema_c + Vector2(-6, -7) * tam_t, 7.0 * tam_t, Color(1, 1, 1, 0.8 * a_esq))
	_texto("ANDAR", joy_center + Vector2(-_largura("ANDAR", 17) / 2.0, cs + 26), 17,
		Color(1, 0.92, 0.7, 0.95 * a_esq + 0.1 * opa))
	# ---- mira/tiro: botao redondo vermelho com espada ----
	var raio := 74.0 * tam_t
	_botao_medieval(aim_center, raio, Color(0.78, 0.14, 0.14), a_dir, touch_firing)
	var mira_c: Vector2 = aim_center + aim_knob * 0.55
	draw_line(mira_c + Vector2(-20, 20) * tam_t, mira_c + Vector2(24, -24) * tam_t,
		Color(0.92, 0.94, 1, a_dir), 7.0 * tam_t)
	draw_line(mira_c + Vector2(-24, 8) * tam_t, mira_c + Vector2(-8, 24) * tam_t,
		Color(0.92, 0.70, 0.26, a_dir), 6.0 * tam_t)
	draw_circle(mira_c + Vector2(-24, 24) * tam_t, 6.0 * tam_t,
		Color(0.92, 0.70, 0.26, a_dir))
	if touch_firing:
		_chama(mira_c + Vector2(30, -30) * tam_t, 16.0 * tam_t, a_dir)
	_texto("TIRO", aim_center + Vector2(-_largura("TIRO", 19) / 2.0, raio + 28), 19,
		Color(1, 0.88, 0.7, 0.95 * a_dir + 0.1 * opa))
	# ---- botoes de acao ----
	for b in _touch_botoes():
		var id: String = b["id"]
		var c: Vector2 = b["pos"]
		var r: float = b["r"]
		var apertado: bool = float(touch_btn_t.get(id, 0.0)) > 0.0 \
			or (id == "pulo" and touch_jump_held)
		var alpha: float = (0.98 if apertado else 0.82) * opa
		var cor: Color = b["cor"]
		if id == "nova" and special_meter < 100.0:
			cor = cor.lerp(Color(0.35, 0.32, 0.45), 0.55)
		if id == "granada" and not _power_unlocked(6):
			cor = Color(0.32, 0.34, 0.40)
		if id == "dash" and dash_cd > 0.0:
			cor = cor.lerp(Color(0.35, 0.34, 0.40), 0.6)
		_botao_medieval(c, r, cor, alpha, apertado)
		match id:
			"pulo":
				_bota_alada_icone(c + Vector2(4, 0), r * 0.52, alpha)
			"dash":
				_escudo_icone(c, r * 0.52, Color(0.55, 0.62, 0.85), alpha)
				for lado in [-1.0, 1.0]:
					for k in 2:
						var y0: float = c.y - r * 0.30 + k * r * 0.34
						draw_colored_polygon(PackedVector2Array([
							Vector2(c.x + lado * r * 0.42, y0),
							Vector2(c.x + lado * r * 1.05, y0 - r * 0.28),
							Vector2(c.x + lado * r * 0.45, y0 + r * 0.20)]),
							Color(0.92, 0.95, 1, alpha))
				if dash_cd > 0.0:
					draw_arc(c, r - 6.0, -PI / 2.0,
						-PI / 2.0 + TAU * (1.0 - dash_cd / 1.1), 32,
						Color(1, 0.88, 0.48, alpha), 5.0)
			"nova":
				_dragaozinho(c, r * 0.55, 1, Color(1, 0.80, 0.30, alpha))
				draw_arc(c, r - 6.0, -PI / 2.0,
					-PI / 2.0 + TAU * special_meter / 100.0, 36,
					Color(1, 0.88, 0.48, alpha), 5.0)
			"granada":
				if _power_unlocked(6):
					_draw_power_icon("granada", c, r * 0.55, Color(0.75, 1, 0.75))
					_texto(str(ammo[6]), c + Vector2(r * 0.42, -r * 0.55), 18,
						Color(1, 0.95, 0.75, alpha))
				else:
					_draw_lock(c, r * 0.42)
			"troca":
				draw_arc(c, r * 0.52, 0.5, 4.4, 24, Color(1, 0.88, 0.48, alpha), 5.0)
				draw_arc(c, r * 0.52, PI + 0.5, PI + 4.4, 24,
					Color(1, 0.88, 0.48, alpha), 5.0)
				_espadas_icone(c, r * 0.42, alpha)
		var rotulo: String = b["rotulo"]
		_texto(rotulo, c + Vector2(-_largura(rotulo, 16) / 2.0, r + 22), 16,
			Color(1, 0.92, 0.72, alpha))


func _panel() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.03, 0.02, 0.1, 0.62))


func _draw_pause() -> void:
	_panel()
	_draw_panel(Rect2(276, 56, 600, 536))
	_center_text("PAUSA", 52, COR_OURO, -218)
	_center_text("Fase " + str(mission_idx + 1) + " · " + str(fase_atual()["nome"])
		+ "  ·  " + str(score) + " pts  ·  "
		+ str(crystals_got) + "/" + str(crystals_total) + " cristais  ·  "
		+ _fmt_time(mission_time), 20, COR_TEXTO_FRACO, -180)
	_center_text(str(Levels.DESAFIO_TEXTO[str(fase_atual()["desafio"])]),
		19, Color(0.85, 0.95, 1), -150)
	var rotulos := ["CONTINUAR", "OPÇÕES", "COLEÇÃO", "REINICIAR FASE", "FASES"]
	for b in rotulos.size():
		_button(_pause_btn_rect(b), rotulos[b], 26)
	var linhas := [
		"PC: A/D anda - Espaço pula - Mouse mira - Botão esquerdo atira",
		"1 a 8 / Q / E / roda: poder - Shift: dash - M: som - Esc/P: pausa",
		"Celular: cruz anda - TIRO mira/atira - PULO/DASH/NOVA/GRANADA/TROCAR",
		"Luz espanta aranha e fantasma! Chefão ABERTO = dano x1,5.",
	]
	for i in linhas.size():
		_center_text(linhas[i], 18, COR_TEXTO_FRACO, 178 + i * 26)

func _draw_win() -> void:
	_panel()
	_draw_panel(Rect2(226, 66, 700, 516))
	_center_text("FASE " + str(mission_idx + 1) + " COMPLETA!", 50, COR_OURO, -202)
	if bool(personagem["criado"]):
		_center_text("Parabéns, " + _nome_mago() + "!", 26,
			Color(1.0, 0.90, 0.60), -166)
	for st in 3:
		_draw_star(Vector2(VIEW_W / 2.0 - 70 + st * 70, 192), 30.0, st < win_stars)
	# checklist das estrelas: o que conseguiu e o que faltou (o "quase" visivel)
	var par: float = float(fase_atual()["tempo_par"])
	var faltam_cristais: int = maxi(0, int(ceil(crystals_total * 0.7)) - crystals_got)
	var linhas := [
		["★ Vencer o chefão", true],
		["★ Rápido e firme: " + _fmt_time(mission_time) + " (meta " + _fmt_time(par)
			+ "), mortes " + str(deaths) + " (máx. 1)", win_rapido],
		["★ Coletar 70% dos cristais: " + str(crystals_got) + "/" + str(crystals_total)
			+ ("" if win_coleta else " (faltaram " + str(faltam_cristais) + ")"), win_coleta],
	]
	for i in linhas.size():
		var ok: bool = linhas[i][1]
		_texto(("✓ " if ok else "✗ ") + linhas[i][0],
			Vector2(VIEW_W / 2.0 - 300, 258 + i * 34), 23,
			COR_CURA if ok else Color(0.85, 0.75, 0.75))
	_center_text("Pontos: " + str(score) + "   Combo máximo: x" + str(combo_best)
		+ ("   Segredo achado!" if secret_got else "   Segredo: não achado"),
		24, COR_TEXTO, 56)
	_center_text("Tempo: " + _fmt_time(mission_time)
		+ (" (NOVO RECORDE!)" if recorde_tempo_novo else " (recorde " + _fmt_time(float(best_time[mission_idx])) + ")")
		+ "   " + ("✓ " if desafio_ok else "✗ ")
		+ str(Levels.DESAFIO_TEXTO[str(fase_atual()["desafio"])]),
		21, COR_CURA if desafio_ok else Color(0.85, 0.8, 0.85), 88)
	if unlocked_now != "":
		var ul := unlocked_now.split("
")
		for i in ul.size():
			_center_text(ul[i], 23, COR_CURA, 104 + i * 25)
	_button(Rect2(426, 482, 300, 52),
		"ESCOLHER MELHORIA" if first_clear and bool(fase_atual()["marco"]) else "CONTINUAR",
		26 if first_clear and bool(fase_atual()["marco"]) else 30)
	_center_text("Enter continua", 18, COR_TEXTO_FRACO, 232)


func _draw_over() -> void:
	_panel()
	_draw_panel(Rect2(276, 100, 600, 462))
	_center_text("O MAGO CAIU...", 58, Color(1, 0.5, 0.5), -168)
	_center_text("Pontos: " + str(score) + "   Cristais: " + str(crystals_got)
		+ "/" + str(crystals_total) + "   Combo máximo: x" + str(combo_best),
		25, COR_TEXTO, -96)
	_center_text("Progresso, estrelas e melhorias continuam salvos.",
		21, COR_TEXTO_FRACO, -58)
	_button(Rect2(426, 400, 300, 56), "TENTAR DE NOVO")
	_button(Rect2(426, 468, 300, 50), "FASES", 26)
	_center_text("R tenta de novo na hora", 19, COR_TEXTO_FRACO, 214)


func _draw_upgrade() -> void:
	_panel()
	_center_text("ESCOLHA UMA MELHORIA", 50, COR_OURO, -196)
	_center_text("Ela fica salva e vale para todas as fases", 24, COR_TEXTO_FRACO, -158)
	var cat_nome := {"ofensiva":"OFENSIVA", "mobilidade":"MOBILIDADE", "defesa":"DEFESA"}
	var cat_cor := {"ofensiva":Color(1, 0.55, 0.35), "mobilidade":COR_CIANO, "defesa":COR_CURA}
	for i in upgrade_choices.size():
		var u: Dictionary = upgrade_choices[i]
		var r := _upgrade_card_rect(i)
		var hover := r.has_point(get_global_mouse_position()) and not touch_mode
		if hover:
			r.position.y -= 10.0
		_draw_panel(r, Color(0.16, 0.13, 0.36, 0.97) if hover else Color(0.09, 0.08, 0.22, 0.97),
			COR_OURO if hover else Color(0.72, 0.62, 0.35))
		_texto(str(i + 1), r.position + Vector2(14, 30), 22, COR_TEXTO_FRACO)
		var cat: String = cat_nome[u["cat"]]
		_texto(cat, Vector2(r.position.x + r.size.x - _largura(cat, 17) - 14,
			r.position.y + 28), 17, cat_cor[u["cat"]])
		_draw_upgrade_icon(u["id"], r.get_center() + Vector2(0, -52), 34.0)
		var nome: String = u["nome"]
		_texto(nome, Vector2(r.get_center().x - _largura(nome, 27) / 2.0,
			r.position.y + 132), 27, Color(1, 0.92, 0.6))
		_texto(u["num"], Vector2(r.get_center().x - _largura(u["num"], 30) / 2.0,
			r.position.y + 168), 30, COR_OURO)
		var desc: String = u["desc"]
		if _largura(desc, 19) > r.size.x - 24:
			var palavras := desc.split(" ")
			var metade := ""
			var resto := ""
			for li in palavras.size():
				if li < palavras.size() / 2:
					metade += palavras[li] + " "
				else:
					resto += palavras[li] + " "
			_texto(metade.strip_edges(), Vector2(r.get_center().x - _largura(metade.strip_edges(), 18) / 2.0,
				r.position.y + 184), 18, COR_TEXTO)
			_texto(resto.strip_edges(), Vector2(r.get_center().x - _largura(resto.strip_edges(), 18) / 2.0,
				r.position.y + 205), 18, COR_TEXTO)
		else:
			_texto(desc, Vector2(r.get_center().x - _largura(desc, 19) / 2.0,
				r.position.y + 194), 18, COR_TEXTO)
		if _up(u["id"]) > 0:
			_texto("Você já tem x" + str(_up(u["id"])), r.position + Vector2(14, 54),
				16, Color(0.75, 0.95, 1))
	_center_text("Toque numa carta ou aperte 1, 2 ou 3", 22, COR_TEXTO_FRACO, 186)

func _draw_upgrade_icon(id: String, c: Vector2, tam: float) -> void:
	match id:
		"vida":
			_draw_heart(c, tam * 0.8, true)
		"dano":
			_draw_power_icon("varinha", c, tam, Color(0.5, 0.9, 1))
		"pulo_duplo":
			for k in 2:
				var y: float = tam * 0.45 - k * tam * 0.75
				draw_polyline(PackedVector2Array([c + Vector2(-tam * 0.7, y),
					c + Vector2(0, y - tam * 0.5), c + Vector2(tam * 0.7, y)]),
					COR_CIANO, 7.0)
		"regen":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -tam * 0.85),
				c + Vector2(tam * 0.55, tam * 0.3), c + Vector2(tam * 0.28, tam * 0.7),
				c + Vector2(-tam * 0.28, tam * 0.7), c + Vector2(-tam * 0.55, tam * 0.3)]),
				Color(1, 0.5, 0.25))
			_texto("+", c + Vector2(-9, tam * 0.55), 34, Color.WHITE)
		"nova":
			_draw_power_icon("nova", c, tam, COR_OURO)
		"velocidade":
			for k in 3:
				var y2: float = -tam * 0.45 + k * tam * 0.45
				draw_line(c + Vector2(-tam * 0.8, y2), c + Vector2(tam * 0.35, y2), COR_CIANO, 6.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(tam * 0.35, -tam * 0.55),
				c + Vector2(tam * 0.9, 0), c + Vector2(tam * 0.35, tam * 0.55)]), COR_CIANO)
		"critico":
			draw_arc(c, tam * 0.7, 0, TAU, 36, COR_OURO, 5.0)
			draw_arc(c, tam * 0.42, 0, TAU, 32, Color(1, 0.6, 0.35), 4.0)
			draw_circle(c, tam * 0.16, Color(1, 0.35, 0.35))


var _tex_titulo: Texture2D

func _textura_titulo() -> Texture2D:
	if _tex_titulo != null:
		return _tex_titulo
	var img := Image.new()
	var erro := img.load_jpg_from_buffer(Marshalls.base64_to_raw(TituloFundo.B64))
	if erro != OK:
		push_warning("fundo do titulo nao decodificou")
		img = Image.create(1152, 648, false, Image.FORMAT_RGB8)
	_tex_titulo = ImageTexture.create_from_image(img)
	return _tex_titulo

func _botao_titulo(r: Rect2, rotulo: String, size: int, foco: bool) -> void:
	# placa azul-marinho com moldura dourada e losangos vermelhos,
	# no estilo das placas da interface do Hiago
	var hover: bool = foco or (r.has_point(get_global_mouse_position())
		and not touch_mode)
	var rr := r
	if hover:
		rr = r.grow(2.0)
		draw_rect(rr.grow(5.0), Color(1, 0.82, 0.30,
			0.20 + 0.10 * sin(time * 5.0)))
	draw_rect(rr, Color(0.13, 0.13, 0.34, 0.97) if hover
		else Color(0.09, 0.09, 0.26, 0.96))
	draw_rect(Rect2(rr.position, Vector2(rr.size.x, rr.size.y * 0.42)),
		Color(0.30, 0.30, 0.58, 0.55 if hover else 0.35))
	_moldura_dourada(rr)
	for lado in [rr.position + Vector2(0, rr.size.y / 2.0),
			rr.position + Vector2(rr.size.x, rr.size.y / 2.0)]:
		_losango(lado, 9.0, Color(0.75, 0.16, 0.22))
		_losango(lado, 4.5, Color(1, 0.85, 0.45))
	if hover:
		# seta-lsango pulsante a esquerda + faiscas nas pontas
		var seta := Vector2(rr.position.x - 22.0 - 3.0 * sin(time * 5.0),
			rr.get_center().y)
		_losango(seta, 10.0, Color(1, 0.85, 0.35))
		for k in 4:
			var sp := rr.position + Vector2(
				fmod(k * 89.0 + time * 55.0, rr.size.x), 3.0)
			draw_line(sp + Vector2(-4, 0), sp + Vector2(4, 0),
				Color(1, 0.9, 0.55, 0.9), 2.0)
			draw_line(sp + Vector2(0, -4), sp + Vector2(0, 4),
				Color(1, 0.9, 0.55, 0.9), 2.0)
	_texto(rotulo, Vector2(rr.get_center().x - _largura(rotulo, size) / 2.0,
		rr.get_center().y + size * 0.36), size,
		Color(1, 0.94, 0.72) if hover else Color(0.93, 0.90, 0.82))

func _draw_title() -> void:
	# interface do Hiago como base (castelo, lua, estandarte, titulo
	# dourado), animada por cima em codigo. SEM placa de status
	# (pedido dele). Menu/subtitulo/versao/frase sao reais e traduzidos.
	draw_texture_rect(_textura_titulo(), Rect2(0, 0, VIEW_W, VIEW_H), false)
	# brilho pulsante da lua (centro aprox. na imagem)
	var lua := Vector2(584, 100)
	for k in 3:
		draw_circle(lua, 118.0 - k * 26.0,
			Color(1, 0.95, 0.78, 0.028 + 0.014 * sin(time * 1.6 + k)))
	# estrelas cintilando
	for k in 42:
		var sx: float = fmod(k * 173.31, VIEW_W)
		var sy: float = fmod(k * 71.77, 250.0)
		var cintila: float = 0.35 + 0.65 * absf(sin(time * (1.2 + (k % 5) * 0.35) + k * 1.7))
		draw_circle(Vector2(sx, sy), 1.6, Color(1, 0.97, 0.85, cintila))
		if k % 9 == 0:
			draw_line(Vector2(sx - 5, sy), Vector2(sx + 5, sy),
				Color(1, 0.95, 0.8, cintila * 0.8), 1.5)
			draw_line(Vector2(sx, sy - 5), Vector2(sx, sy + 5),
				Color(1, 0.95, 0.8, cintila * 0.8), 1.5)
	# nuvens deslizando devagar
	for k in 4:
		var nx: float = fmod(k * 340.0 + time * (7.0 + k * 2.5), VIEW_W + 360.0) - 180.0
		var ny: float = 52.0 + k * 42.0
		for j in 3:
			draw_circle(Vector2(nx + j * 44.0 - 44.0, ny + (j % 2) * 8.0),
				30.0 - j * 5.0, Color(0.55, 0.65, 0.90, 0.10))
	# bruxas na vassoura cruzando a lua, com rastro de faisca
	_vass_silhueta = true
	for k in 2:
		var vel: float = 62.0 + k * 22.0
		var x: float = fmod(time * vel + k * 560.0, VIEW_W + 340.0) - 170.0
		var y: float = 56.0 + k * 44.0 + sin(time * 1.8 + k * 2.4) * 8.0
		for t in 9:
			var tx: float = x - 46.0 - t * 15.0
			var ty: float = y + 8.0 + sin(time * 6.0 - t * 0.9 + k) * 5.0 + t * 1.6
			var ta: float = (1.0 - t / 9.0) * 0.85
			draw_circle(Vector2(tx, ty), 2.6 - t * 0.2, Color(1, 0.88, 0.45, ta))
		_draw_vassoura(Vector2(x, y), 0.52, false, sin(time * 1.7 + k) * 0.05, 1.0)
		var larg_t: float = _largura_mago(64.0)
		draw_texture_rect(tex["mage_idle"],
			Rect2(x - larg_t / 2.0, y - 52, larg_t, 64), false,
			Color(0.04, 0.03, 0.10, 0.95))
	_vass_silhueta = false
	# luzes das janelas do castelo tremulando (pontos aprox. na imagem)
	var janelas := [Vector2(948, 176), Vector2(976, 214), Vector2(948, 252),
		Vector2(1004, 288), Vector2(884, 330), Vector2(920, 366),
		Vector2(1046, 344), Vector2(1092, 318), Vector2(1018, 410),
		Vector2(1078, 452), Vector2(896, 282), Vector2(1120, 386)]
	for k in janelas.size():
		var tremula: float = 0.55 + 0.45 * sin(time * (3.0 + (k % 4)) + k * 2.3)
		draw_rect(Rect2(janelas[k] - Vector2(4, 7), Vector2(8, 14)),
			Color(1, 0.72, 0.30, 0.35 * tremula))
		draw_circle(janelas[k], 11.0, Color(1, 0.75, 0.35, 0.10 * tremula))
	# estandarte: brilho ondulando sobre o pano vermelho
	for k in 5:
		var ey: float = 238.0 + k * 34.0
		var ex: float = 168.0 + sin(time * 2.2 + k * 0.8) * 7.0
		draw_line(Vector2(ex, ey), Vector2(ex + 52.0, ey + 5.0),
			Color(1, 0.55, 0.40, 0.16), 7.0)
	# particulas magicas subindo
	for k in 26:
		var px: float = fmod(k * 149.13 + sin(time * 0.7 + k) * 22.0, VIEW_W)
		var py: float = VIEW_H - fmod(k * 97.31 + time * (16.0 + (k % 5) * 6.0), VIEW_H)
		draw_circle(Vector2(px, py), 2.0,
			Color(1, 0.88, 0.45, 0.35 + 0.35 * sin(time * 2.5 + k * 1.3)))
	# subtitulo real (traduzido) sob o titulo dourado da imagem
	var sub := "- A GUERRA DOS MAGOS -"
	_texto(sub, Vector2(627.0 - _largura(sub, 30) / 2.0, 248), 30,
		Color(0.96, 0.93, 0.85))
	_losango(Vector2(627.0 - _largura(sub, 30) / 2.0 - 22, 238), 7.0, COR_OURO)
	_losango(Vector2(627.0 + _largura(sub, 30) / 2.0 + 22, 238), 7.0, COR_OURO)
	# menu nas placas, alinhado com a imagem
	_botao_titulo(_title_btn_rect(0), "JOGAR", 29, title_foco == 0)
	_botao_titulo(_title_btn_rect(1),
		"MEU PERSONAGEM" if bool(personagem["criado"]) else "CRIAR PERSONAGEM",
		24, title_foco == 1)
	_botao_titulo(_title_btn_rect(2), "DIFICULDADE: " + _nome_dificuldade(), 23, title_foco == 2)
	_botao_titulo(_title_btn_rect(3), "IDIOMA: " + I18n.IDIOMAS[_idioma()], 23, title_foco == 3)
	_botao_titulo(_title_btn_rect(4), "COMO JOGAR", 25, title_foco == 4)
	_botao_titulo(_title_btn_rect(5), "OPÇÕES", 25, title_foco == 5)
	_botao_titulo(_title_btn_rect(6), "COLEÇÃO", 25, title_foco == 6)
	_texto(VERSAO + " - Godot", Vector2(18, VIEW_H - 16), 18,
		Color(0.92, 0.92, 0.98, 0.9))
	var frase := "A magia nunca se apaga..."
	_texto(frase, Vector2(VIEW_W - _largura(frase, 18) - 18, VIEW_H - 16), 18,
		Color(0.92, 0.92, 0.98, 0.9))
	if show_help:
		_panel()
		_draw_panel(Rect2(126, 36, 900, 576))
		_center_text("COMO JOGAR", 48, COR_OURO, -248)
		var linhas := [
			"PC: A/D anda - Espaço pula - Mouse mira - Botão esquerdo atira",
			"1 a 8 / Q / E / roda: poder - Shift: dash - M: som - Esc/P: pausa",
			"",
			"Celular: cruz anda - TIRO mira/atira - PULO/DASH/NOVA/GRANADA/TROCAR",
			"Toque na barrinha (topo da tela) para trocar de poder.",
			"",
			"76 fases em 6 mundos, cada uma com um chefão diferente!",
			"Vença para liberar a próxima fase; vença o marco do mundo",
			"para ganhar um poder novo e uma melhoria.",
			"O segredo fica atrás da grade: ache a alavanca e use o portal!",
			"Magia de LUZ espanta aranhas e fantasmas. Escudo (cavaleiro e",
			"chefão de escudo) barra de frente: BLOQUEIO! Acerte por trás,",
			"por cima, com explosão/granada/NOVA ou na janela ABERTO!",
			"Chefão com aviso vermelho vai bater: desvie e aproveite o ABERTO!",
			"Crie seu mago em CRIAR PERSONAGEM: nome, cores e acessório!",
			"",
			"Toque ou clique para fechar",
		]
		for i in linhas.size():
			_center_text(linhas[i], 22, COR_TEXTO, -198 + i * 29)
	if msg_t > 0.0:
		_center_text(msg, 24, Color(1, 0.92, 0.6), 196)
