extends SceneTree
## Capturas reais das telas da v3 para conferencia visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 --script tools/capturas_v3.gd -- <pasta>
## Salva PNGs de titulo, selecao, HUD, chefao, pausa, vitoria, cartas e touch.

var g: Node
var pasta := "/tmp/capturas-v3"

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

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	g.unlocked = 2
	g.stars = [3, 2, 0, 0, 0, 0]
	g.best_score = [8450, 6230, 0, 0, 0, 0]
	g.total_crystals = 57
	g.select_foco = 2
	g.state = "title"
	await _foto("01-titulo")
	g.state = "select"
	await _foto("02-selecao")
	# HUD em jogo: combo, toast, cristal, banner fora, inimigos e tiros
	g.start_game(0)
	g.banner_t = 0.0
	g.p_pos = Vector2(620, 540)
	g.camera_x = 200.0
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
	g.enemy_shots.append({"pos": Vector2(1050, 430), "vel": Vector2(-300, 0), "t": 2.0})
	g.shots.append({"pos": Vector2(900, 455), "vel": Vector2(700, -120),
		"tipo": "fogo", "dano": 10.0, "cor": Color(1, 0.45, 0.15), "t": 1.0, "grav": 0.0})
	await _foto("03-hud")
	# chefao telegrafando, enfurecido, barra com ghost
	g.p_pos = Vector2(3750, 540)
	g._update_player(0.016)
	g.banner_t = 2.0
	g.boss["hp"] = float(g.boss["hp_max"]) * 0.42
	g.boss_ghost = float(g.boss["hp_max"]) * 0.55
	g.boss["enfureceu"] = true
	g.boss_bar_t = 1.0
	g.boss["fase"] = "telegrafo"
	g.boss["ataque"] = "salto"
	g.boss["tele_t"] = 0.35
	g.boss["tele_total"] = 0.95
	g.boss["alvo_x"] = 3780.0
	g.combo = 0
	g.toast_t = 0.0
	await _foto("04-chefao")
	g.state = "pause"
	await _foto("05-pausa")
	# vitoria com checklist (2 de 3 estrelas: faltou coleta)
	g.state = "play"
	g.mission_time = 82.0
	g.deaths = 0
	g.crystals_got = 11
	g.combo_best = 23
	g.score = 9120
	g.secret_got = true
	g.stars[0] = 0
	g._win_mission()
	Engine.time_scale = 1.0
	await _foto("06-vitoria")
	g._after_win()
	await _foto("07-cartas")
	# touch: barrinha no topo, joysticks, PULO
	g.touch_mode = true
	g.start_game(0)
	g.banner_t = 0.0
	g.p_pos = Vector2(520, 540)
	g.camera_x = 160.0
	g.p_invuln = 0.0
	g.combo = 8
	g.combo_t = 2.2
	await _foto("08-touch")
	# game over
	g.touch_mode = false
	g.state = "over"
	await _foto("09-gameover")
	print("capturas prontas em ", pasta)
	quit(0)
