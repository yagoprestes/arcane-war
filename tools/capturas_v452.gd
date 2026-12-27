extends SceneTree
## Capturas da v4.5.2: modal INICIAR, fase 1 leve e mao baixa/levantada.
## Rodar com Xvfb (nao headless): xvfb-run Godot --path . --script tools/capturas_v452.gd
var g: Node

func _init() -> void:
	call_deferred("_rodar")

func _foto(nome: String) -> void:
	g.fade_t = 0.0
	g.banner_t = 0.0
	g.msg_t = 0.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capturas-v452/" + nome + ".png")
	print("foto: ", nome)

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/capturas-v452")
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.som.mudo = true
	g.opcoes["dificuldade"] = 1
	g.opcoes["dificuldade_escolhida"] = true
	g.opcoes["idioma"] = 0
	g.modo_testador = true
	g.touch_mode = false
	for i in 15:
		await process_frame
	# modal INICIAR sobre o seletor (fundo escurecido, seletor inativo)
	g.state = "select"
	g.select_mundo = 0
	g.select_foco = 2
	g.select_confirm = true
	Input.warp_mouse(Vector2(576, 457))
	await _foto("modal-iniciar")
	# fase 1: comeco limpo, primeiro bicho longe
	g.start_game(0)
	g.state = "play"
	g.p_pos = Vector2(420, g.GROUND_Y)
	g.camera_x = 120.0
	g.braco_blend = 0.0
	g.braco_mira_t = 0.0
	Input.warp_mouse(Vector2(900, 200))
	await _foto("fase1-parado-mao-baixa")
	# correndo sem atirar: mao baixa balancando
	g.p_vel.x = 300.0
	g.run_phase = 1.2
	await _foto("correndo-mao-baixa")
	g.p_vel.x = 0.0
	# mirando/atirando: mao levantada na mira
	g._shoot(Vector2(1, -0.45).normalized())
	await _foto("atirando-mao-levantada")
	# depois de atirar: mao desceu sozinha
	g.braco_mira_t = 0.0
	g.tiro_t = 0.0
	g.braco_blend = 0.0
	g.shots.clear()
	await _foto("depois-mao-baixa")
	print("FIM")
	quit(0)
