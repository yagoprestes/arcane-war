extends SceneTree
var g: Node
func _init() -> void:
	call_deferred("_rodar")
func _foto(nome: String) -> void:
	g.fade_t = 0.0; g.banner_t = 0.0; g.msg_t = 0.0
	g.queue_redraw()
	await process_frame; await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capturas-v451b/" + nome + ".png")
	print("foto: ", nome)
func _rodar() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame; await process_frame
	g.som.mudo = true
	g.opcoes["dificuldade"] = 1; g.opcoes["dificuldade_escolhida"] = true
	g.opcoes["idioma"] = 0; g.modo_testador = true
	for i in 15: await process_frame
	# fase 1 com inimigos reais
	g.start_game(0); g.state = "play"; g.touch_mode = false
	g.p_pos = Vector2(420, g.GROUND_Y); g.camera_x = 120.0
	await _foto("final-fase1")
	# bruxa voadora + cao + basilisco + dragao
	g.start_game(20); g.state = "play"; g.enemies.clear()
	g.p_pos = Vector2(420, g.GROUND_Y); g.camera_x = 120.0
	g._spawn("bruxa_voadora", 760.0, g.GROUND_Y - 190.0)
	g._spawn("cao_tres_cabecas", 980.0, g.GROUND_Y)
	await _foto("final-bruxa-cao")
	g.enemies.clear()
	g._spawn("basilisco", 820.0, g.GROUND_Y)
	g._spawn("dragao", 1050.0, g.GROUND_Y - 160.0)
	await _foto("final-basilisco-dragao")
	# chefe fase 2 (escudo) e fase 76
	for idx in [1, 75]:
		g.start_game(idx); g.state = "play"; g.enemies.clear()
		g.boss_active = true
		g.p_pos = Vector2(g.boss["pos"].x - 520.0, g.GROUND_Y)
		g.camera_x = g.p_pos.x - 300.0
		await _foto("final-chefe-%d" % (idx + 1))
	print("FIM"); quit(0)
