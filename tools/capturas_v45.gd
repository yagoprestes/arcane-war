extends SceneTree
## Capturas da v4.5.0 p/ conferencia visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/capturas_v45.gd -- <pasta>

var g: Node
var pasta := "/tmp/capturas-v45"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	call_deferred("_rodar")

func _foto(nome: String) -> void:
	g.fade_t = 0.0
	g.banner_t = 0.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + "/" + nome + ".png")
	print("foto: ", nome, " ", img.get_size())

func _preparar(modelo: int) -> void:
	g._aplicar_modelo(modelo)
	g._aplicar_personagem()
	g.modo_testador = true
	g.start_game(0)
	g.state = "play"
	g.enemies.clear()
	g.ondas.clear()
	g.p_pos = Vector2(620, g.GROUND_Y)
	g.camera_x = 220.0
	g.p_facing = 1
	g.p_ground = true
	g.p_vel = Vector2.ZERO
	g.flying = 0.0
	g.expr_t = 0.0
	g.tiro_t = 0.0
	g.recuo_t = 0.0
	g.pouso_t = 0.0
	g.time = 1.0
	g.touch_mode = true
	g.touch_aim = Vector2.RIGHT

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	g.opcoes["dificuldade"] = 1
	g.opcoes["dificuldade_escolhida"] = true
	g.opcoes["idioma"] = 0
	for i in 20:
		await process_frame
	# previa grande + mini (masculino e feminino)
	for m in [0, 4]:
		g._aplicar_modelo(m)
		g._aplicar_personagem()
		g.touch_mode = false
		g._abrir_criar()
		g.time = 2.0
		await _foto("criar-modelo-%d" % (m + 1))
		g._fechar_criar(false)
	# expressoes em tamanho real de fase
	for m in [0, 4]:
		for expr in ["normal", "piscar", "esforco", "dor", "feliz", "susto"]:
			_preparar(m)
			if expr == "piscar":
				g.time = 0.05
			elif expr == "esforco":
				g.tiro_t = 0.2
				g.recuo_t = 0.12
			elif expr == "susto":
				g.p_ground = false
				g.p_vel = Vector2(0, 800)
				g.p_pos.y = g.GROUND_Y - 190
			elif expr != "normal":
				g.expr_tipo = expr
				g.expr_t = 0.6
			await _foto("expr-m%d-%s" % [m + 1, expr])
	# braco/mira frente/cima/diagonal/baixo
	for m in [0, 4]:
		for par in [["frente", Vector2.RIGHT], ["cima", Vector2(0.25, -1)],
				["diag", Vector2(0.8, -0.6)], ["baixo", Vector2(0.4, 1)],
				["esquerda", Vector2(-1, -0.3)]]:
			_preparar(m)
			g.touch_aim = Vector2(par[1]).normalized()
			g.p_facing = 1 if g.touch_aim.x >= 0 else -1
			await _foto("braco-m%d-%s" % [m + 1, par[0]])
	# corrida 4 quadros + pulo/queda/pouso
	for m in [0, 4]:
		for q in 4:
			_preparar(m)
			g.p_vel = Vector2(320, 0)
			g.run_phase = float(q) * PI / 2.0
			await _foto("corrida-m%d-q%d" % [m + 1, q])
		_preparar(m)
		g.p_ground = false
		g.p_vel = Vector2(180, -500)
		g.p_pos.y = g.GROUND_Y - 150
		await _foto("pulo-m%d" % (m + 1))
		_preparar(m)
		g.p_ground = false
		g.p_vel = Vector2(120, 420)
		g.p_pos.y = g.GROUND_Y - 110
		await _foto("queda-m%d" % (m + 1))
		_preparar(m)
		g.pouso_t = 0.2
		g.p_squash = 0.55
		await _foto("pouso-m%d" % (m + 1))
	# selecao com testador (tudo liberado)
	g.touch_mode = false
	g.modo_testador = true
	g.unlocked = 0
	g.select_mundo = 3
	g.select_foco = 41
	g.state = "select"
	await _foto("selecao-testador")
	# 44 fundos de fase (inicio de cada fase com fundo proprio)
	g.touch_mode = true
	for item in g.FundosFase.DADOS:
		var idx: int = int(item["fase"])
		g.start_game(idx)
		g.state = "play"
		g.enemies.clear()
		g.p_pos = Vector2(620, g.GROUND_Y)
		g.camera_x = 220.0
		g.touch_aim = Vector2.RIGHT
		await _foto("fundo-fase-%02d-%s" % [idx + 1, str(item["nome"])])
	# arena submersa com o Homem-Peixe gigante
	for idx in [40, 41]:
		g.start_game(idx)
		g.state = "play"
		g.enemies.clear()
		g.p_pos = Vector2(g.arena_x + 180.0, g.GROUND_Y)
		g.camera_x = g.arena_x - 60.0
		g.boss_active = true
		g.boss_bar_t = 1.0
		g.boss_ghost = float(g.boss["hp"])
		g.touch_aim = Vector2.RIGHT
		await _foto("submersa-boss-fase-%d" % (idx + 1))
	# hipogrifo: pegavel e montado
	g.start_game(8)
	g.state = "play"
	g.enemies.clear()
	for pk in g.pickups:
		if pk["tipo"] == "hipogrifo":
			g.p_pos = pk["pos"] + Vector2(-260, 55)
			g.camera_x = g.p_pos.x - 380.0
	await _foto("hipogrifo-pegavel")
	g.veiculo = "hipogrifo"
	g.flying = 12.0
	g.p_pos = Vector2(900, 300)
	g.camera_x = 420.0
	g.touch_aim = Vector2.RIGHT
	await _foto("hipogrifo-montado")
	# chefes polvo e demonio de fogo
	for idx in [38, 64]:
		g.start_game(idx)
		g.state = "play"
		g.enemies.clear()
		g.p_pos = Vector2(g.arena_x + 180.0, g.GROUND_Y)
		g.camera_x = g.arena_x - 60.0
		g.boss_active = true
		g.boss_bar_t = 1.0
		g.boss_ghost = float(g.boss["hp"])
		await _foto("chefe-fase-%d" % (idx + 1))
	
	# HUD medieval: vida cheia / metade rachada / critica / escudo
	_preparar(0)
	g.touch_mode = false
	g.p_hp = g.p_hp_max
	g.hp_ghost = g.p_hp
	g.special_meter = 100.0
	g.escudo_t = 0.0
	g.lives = 3
	await _foto("hud-vida-cheia")
	g.p_hp = g.p_hp_max * 0.5
	g.hp_ghost = g.p_hp_max * 0.72
	g.special_meter = 45.0
	g.lives = 2
	await _foto("hud-vida-metade")
	g.p_hp = g.p_hp_max * 0.12
	g.hp_ghost = g.p_hp
	g.lives = 1
	await _foto("hud-vida-critica")
	g.p_hp = g.p_hp_max * 0.8
	g.hp_ghost = g.p_hp
	g.escudo_t = 7.0
	g.lives = 3
	await _foto("hud-escudo")
	g.escudo_t = 0.0
	# barra de chefe medieval (furia + aberto)
	g.start_game(11)
	g.state = "play"
	g.enemies.clear()
	g.p_pos = Vector2(g.arena_x + 180.0, g.GROUND_Y)
	g.camera_x = g.arena_x - 60.0
	g.boss_active = true
	g.boss_bar_t = 1.0
	g.boss["hp"] = float(g.boss["hp_max"]) * 0.42
	g.boss_ghost = float(g.boss["hp_max"]) * 0.55
	g.boss["enfureceu"] = true
	g.boss["fase"] = "recuperacao"
	await _foto("hud-barra-chefe")
	# controles mobile medievais (layout completo + apertado)
	_preparar(4)
	g.touch_mode = true
	g._aplicar_layout_touch()
	g.special_meter = 100.0
	g.p_hp = g.p_hp_max
	g.hp_ghost = g.p_hp
	await _foto("mobile-controles")
	g.touch_btn_t["pulo"] = 0.28
	g.touch_btn_t["nova"] = 0.28
	g.touch_jump_held = true
	g.touch_firing = true
	g.joy_knob = Vector2(38, 0)
	g.aim_knob = Vector2(30, -30)
	await _foto("mobile-controles-apertado")
	g.touch_jump_held = false
	g.touch_firing = false
	
	# titulo novo animado (sem placa de status)
	g.state = "title"
	g.touch_mode = false
	g.title_foco = 0
	g.show_help = false
	g.msg_t = 0.0
	g.banner_t = 0.0
	g.time = 3.2
	await _foto("titulo-novo")
	g.title_foco = 2
	g.time = 7.8
	await _foto("titulo-novo-foco")
	g.title_foco = 0
	quit(0)
