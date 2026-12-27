extends SceneTree
## Capturas v4.6.0: sprites prontos CC0 (personagem + inimigos).
## xvfb-run Godot --path . --script tools/capturas_v46.gd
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
	root.get_texture().get_image().save_png("/tmp/capturas-v46/" + nome + ".png")
	print("foto: ", nome)

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/capturas-v46")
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
	# previa modelo 6 (a maga que tinha a mancha)
	g.state = "criar"
	g.personagem["modelo"] = 5
	g.time = 0.4
	await _foto("criar-modelo6")
	# fase com inimigos de sprite pronto alinhados
	g.personagem["modelo"] = 0
	g.start_game(0)
	g.state = "play"
	g.p_pos = Vector2(300, g.GROUND_Y)
	g.camera_x = 80.0
	g.enemies.clear()
	var tipos := ["bat", "knight", "esqueleto", "cultista",
		"bruxa_mercado", "armadura_oca", "coruja_eclipse", "espantalho"]
	for i in tipos.size():
		g._spawn(tipos[i], 520.0 + i * 82.0, g.GROUND_Y)
	for e in g.enemies:
		e["estado"] = "patrulha"
		e["t"] = 0.7
	await _foto("inimigos-sprite")
	# chefe feiticeiro com sprite
	g.start_game(49)
	g.state = "play"
	g.boss_active = true
	g.boss["fase"] = "persegue"
	g.p_pos = Vector2(g.boss["pos"].x - 420.0, g.GROUND_Y)
	g.camera_x = g.boss["pos"].x - 760.0
	await _foto("chefe-sprite")
	print("FIM")
	quit(0)
