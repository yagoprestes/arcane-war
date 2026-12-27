extends SceneTree
## Capturas v4.5.1: 8 modelos x estados (conferencia do rig)
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/capturas_v451.gd -- <pasta>

var g: Node
var pasta := "/tmp/capturas-v451"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	call_deferred("_rodar")

func _foto(nome: String) -> void:
	g.fade_t = 0.0
	g.banner_t = 0.0
	g.msg_t = 0.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + "/" + nome + ".png")
	print("foto: ", nome)

func _preparar(modelo: int) -> void:
	g._aplicar_modelo(modelo)
	g._aplicar_personagem()
	g.modo_testador = true
	g.start_game(0)
	g.state = "play"
	g.enemies.clear()
	g.ondas.clear()
	g.pickups.clear()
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
	g.som.mudo = true
	g.opcoes["dificuldade"] = 1
	g.opcoes["dificuldade_escolhida"] = true
	g.opcoes["idioma"] = 0
	for i in 20:
		await process_frame
	for m in 8:
		for par in [["frente", Vector2.RIGHT], ["cima", Vector2(0.25, -1)],
				["diag", Vector2(0.8, -0.6)], ["baixo", Vector2(0.4, 1)],
				["esquerda", Vector2(-1, -0.3)]]:
			_preparar(m)
			g.touch_aim = Vector2(par[1]).normalized()
			g.p_facing = 1 if g.touch_aim.x >= 0 else -1
			await _foto("m%d-%s" % [m + 1, par[0]])
		_preparar(m)
		g.p_vel = Vector2(320, 0)
		g.run_phase = PI / 2.0
		await _foto("m%d-correndo" % (m + 1))
		_preparar(m)
		g.p_ground = false
		g.p_vel = Vector2(180, -500)
		g.p_pos.y = g.GROUND_Y - 150
		await _foto("m%d-pulando" % (m + 1))
		_preparar(m)
		g.expr_tipo = "dor"
		g.expr_t = 0.6
		await _foto("m%d-dor" % (m + 1))
		_preparar(m)
		g.flying = 5.0
		g.veiculo = "vassoura"
		g.p_pos.y = g.GROUND_Y - 170
		g.touch_aim = Vector2(0.8, -0.4).normalized()
		await _foto("m%d-voando" % (m + 1))
	# selecao e titulo (fluidez/visual)
	g.touch_mode = false
	g.modo_testador = true
	g.state = "select"
	g.select_mundo = 0
	g.select_foco = 3
	await _foto("selecao")
	g.state = "title"
	await _foto("titulo")
	# fases de mundos diferentes (fundos novos)
	for idx in [0, 12, 25, 40, 41, 51, 63, 75]:
		_preparar(0)
		g.start_game(idx)
		g.state = "play"
		g.enemies.clear()
		g.p_pos = Vector2(620, g.GROUND_Y)
		g.camera_x = 220.0
		await _foto("fase-%d" % (idx + 1))
	print("CAPTURAS FIM")
	quit(0)
