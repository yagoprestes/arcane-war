extends SceneTree
## Capturas reais das telas/fases da v4 para conferencia visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 --script tools/capturas_v4.gd -- <pasta>
## Salva PNGs: titulo, selecao dos 6 mundos, opcoes, colecao, gameplay de
## amostra de cada mundo, segredo/alavanca/portal, respiro, chefao
## telegrafando, pausa, vitoria, cartas, touch e game over.

const Levels = preload("res://scripts/level_data.gd")

var g: Node
var pasta := "/tmp/capturas-v4"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	call_deferred("_rodar")

func _foto(nome: String) -> void:
	g.fade_t = 0.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + "/" + nome + ".png")
	print("foto: ", nome, " ", img.get_size())

func _entrar(idx: int) -> void:
	g.unlocked = 75
	g.som_mundo_atual = int(Levels.fases()[idx]["mundo"]) # nao regerar tema
	g.start_game(idx)
	g.banner_t = 0.0
	Engine.time_scale = 1.0

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	g.unlocked = 30
	for i in 76:
		g.stars[i] = 3 if i < 11 else (2 if i < 23 else 0)
		g.segredos[i] = i % 3 == 0
		g.desafios_done[i] = i % 4 == 0
		g.best_score[i] = 5000 + i * 37 if i < 30 else 0
		g.best_time[i] = 80.0 + i if i < 30 else 0.0
	g.total_crystals = 214
	g.upgrades = {"dano": 1, "vida": 1, "pulo_duplo": 1}
	g.state = "title"
	await _foto("01-titulo")
	g.state = "select"
	for m in 6:
		g.select_mundo = m
		g.select_foco = Levels.inicio_do_mundo(m) + 2
		await _foto("02-selecao-mundo" + str(m + 1))
	g.opcoes_volta = "select"
	g.state = "opcoes"
	await _foto("03-opcoes")
	g.state = "colecao"
	await _foto("04-colecao")
	# gameplay de amostra de cada mundo (fase do meio, com HUD/combo)
	for m in 6:
		var idx: int = Levels.inicio_do_mundo(m) + 4
		_entrar(idx)
		g.p_pos = Vector2(1500, 540)
		g.camera_x = 1010.0
		g.p_invuln = 0.0
		g.combo = 14
		g.combo_t = 2.0
		g.score = 3250
		g.crystals_got = 6
		g.special_meter = 100.0
		g.p_hp = 68.0
		g.hp_ghost = 86.0
		g.toast_idx = 2
		g.toast_t = 1.0
		g.power_idx = 2
		await _foto("05-jogo-mundo" + str(m + 1))
	# segredo atras da grade + placa
	_entrar(0)
	g.p_pos = Vector2(300, 540)
	g.camera_x = 0.0
	g.p_invuln = 0.0
	await _foto("06-segredo-grade")
	# alavanca + portal abertos
	g.p_pos = Vector2(g.alavanca_pos.x - 160.0, 540)
	g.p_ground = true
	g._update_player(0.016)
	g.p_pos = Vector2(g.alavanca_pos.x - 40.0, 540)
	g.camera_x = g.p_pos.x - 480.0
	g.msg_t = 0.0
	await _foto("07-alavanca-portal")
	# respiro pre-chefao
	_entrar(20)
	g.p_pos = Vector2(g.respiro_x - 120.0, 540)
	g.camera_x = g.p_pos.x - 480.0
	g.p_invuln = 0.0
	g.enemies.clear()
	g.popups.clear()
	g.msg_t = 0.0
	await _foto("08-respiro")
	# chefao telegrafando (chuva) enfurecido, barra com ghost
	_entrar(Levels.marco_do_mundo(5))
	g.p_pos = Vector2(g.arena_x + 240.0, 540)
	g._update_player(0.016)
	g.banner_t = 0.0
	g.boss["hp"] = float(g.boss["hp_max"]) * 0.42
	g.boss_ghost = float(g.boss["hp_max"]) * 0.55
	g.boss["enfureceu"] = true
	g.boss_bar_t = 1.0
	g.boss["fase"] = "telegrafo"
	g.boss["ataque"] = "chuva"
	g.boss["tele_t"] = 0.35
	g.boss["tele_total"] = 0.95
	g.boss["chuva_xs"] = [g.p_pos.x - 300, g.p_pos.x - 150, g.p_pos.x,
		g.p_pos.x + 150, g.p_pos.x + 300]
	g.combo = 0
	g.toast_t = 0.0
	g.enemies.clear()
	g.popups.clear()
	g.msg_t = 0.0
	await _foto("09-chefao-chuva")
	g.boss["fase"] = "recuperacao"
	await _foto("10-chefao-aberto")
	g.state = "pause"
	await _foto("11-pausa")
	# vitoria com checklist/desafio/recorde
	g.state = "play"
	g.mission_time = 82.0
	g.deaths = 0
	g.crystals_got = 14
	g.combo_best = 23
	g.score = 9120
	g.secret_got = true
	g.stars[g.mission_idx] = 0
	g._win_mission()
	Engine.time_scale = 1.0
	await _foto("12-vitoria")
	g._after_win()
	await _foto("13-cartas")
	# touch
	g.touch_mode = true
	_entrar(0)
	g.p_pos = Vector2(520, 540)
	g.camera_x = 160.0
	g.p_invuln = 0.0
	g.combo = 8
	g.combo_t = 2.2
	await _foto("14-touch")
	g.touch_mode = false
	g.state = "over"
	await _foto("15-gameover")
	print("capturas prontas em ", pasta)
	quit(0)
