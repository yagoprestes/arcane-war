extends SceneTree
## Capturas da expressao: 8 modelos x expressoes na tela de criar
## (previa grande + miniatura "na fase"). Rodar com Xvfb:
## xvfb-run Godot --path . --script tools/capturas_expressao.gd -- <pasta>
var g: Node
var pasta := "/tmp/capturas-expressao"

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
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto: ", nome)

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.som.mudo = true
	g.opcoes["dificuldade"] = 1
	g.opcoes["dificuldade_escolhida"] = true
	g.opcoes["idioma"] = 0
	g.touch_mode = false
	for i in 15:
		await process_frame
	g.state = "criar"
	# ciclo da previa: normal/feliz/esforco/piscar por int(time*0.55)%4
	var tempos := {"normal": 0.4, "feliz": 2.2, "esforco": 4.0, "piscar": 5.8}
	for modelo in 8:
		g.personagem["modelo"] = modelo
		for expr in tempos:
			g.time = tempos[expr]
			await _foto("modelo%d-%s" % [modelo + 1, expr])
	# dor e susto na fase (modelo 6 e 1), tamanho real
	for modelo in [0, 5]:
		g.personagem["modelo"] = modelo
		g.start_game(0)
		g.state = "play"
		g.p_pos = Vector2(420, g.GROUND_Y)
		g.camera_x = 120.0
		g.expr_tipo = "dor"
		g.expr_t = 2.0
		await _foto("fase-modelo%d-dor" % (modelo + 1))
		g.expr_tipo = "susto"
		g.expr_t = 2.0
		await _foto("fase-modelo%d-susto" % (modelo + 1))
		g.expr_tipo = ""
		g.expr_t = 0.0
	print("FIM")
	quit(0)
