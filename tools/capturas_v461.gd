extends SceneTree
## Capturas v4.6.1: ataque curto + 6 modelos novos.
## xvfb-run Godot --path . --script tools/capturas_v461.gd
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
	root.get_texture().get_image().save_png("/tmp/capturas-v461/" + nome + ".png")
	print("foto: ", nome)

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/capturas-v461")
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
	# previa dos 6 modelos novos (9-14)
	g.state = "criar"
	for m in range(8, 14):
		g.personagem["modelo"] = m
		g.time = 0.4
		await _foto("criar-modelo%d" % (m + 1))
	# ataque curto do mago e da maga na fase (2 quadros)
	for m in [0, 5, 10]:
		g.personagem["modelo"] = m
		g.start_game(0)
		g.state = "play"
		g.p_pos = Vector2(300, g.GROUND_Y)
		g.camera_x = 80.0
		g.enemies.clear()
		g.tiro_especial = false
		g.tiro_anim_t = 0.03
		g.tiro_t = 0.17
		await _foto("ataque-curto-m%d-a" % (m + 1))
		g.tiro_anim_t = 0.13
		g.tiro_t = 0.07
		await _foto("ataque-curto-m%d-b" % (m + 1))
	# NOVA: animacao inteira
	g.personagem["modelo"] = 0
	g.start_game(0)
	g.state = "play"
	g.p_pos = Vector2(300, g.GROUND_Y)
	g.camera_x = 80.0
	g.enemies.clear()
	g.tiro_especial = true
	g.tiro_anim_t = 0.30
	g.tiro_t = 0.2
	await _foto("nova-animacao-inteira")
	print("FIM")
	quit(0)
