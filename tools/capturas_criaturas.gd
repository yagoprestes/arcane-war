extends SceneTree
## Folha de capturas de TODAS as criaturas (v4.6.2 sprite em todas).
func _init() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	var g = cena.instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.modo_testador = true
	var grupos := [
		["spider", "bat", "ghost", "knight", "lobo_musgo", "coruja_eclipse",
			"bruxa_mercado", "espantalho"],
		["livro_voador", "armadura_oca", "esqueleto", "escorpiao_ouro",
			"yeti", "aguia_gelo", "cultista", "bruxa_voadora"],
		["cao_tres_cabecas", "basilisco", "dragao", "homem_peixe",
			"polvo", "demonio_fogo", "peixe_menor", "golem_lava"],
	]
	for gi in grupos.size():
		g.start_game(0)
		g.state = "play"
		g.enemies.clear()
		g.ondas.clear()
		g.boss_defeated = true
		g.camera_x = 0.0
		g.p_pos = Vector2(-200, g.GROUND_Y)
		g.banner_t = 0.0
		g.msg_t = 0.0
		for i in grupos[gi].size():
			var tipo: String = grupos[gi][i]
			var x := 180.0 + float(i % 4) * 300.0
			var y: float = g.GROUND_Y - (270.0 if i >= 4 else 0.0)
			g._spawn(tipo, x, y)
			g.enemies[g.enemies.size() - 1]["t"] = 0.35 + float(i) * 0.21
		g.set_process(false)
		g.queue_redraw()
		await process_frame
		await process_frame
		var img := root.get_texture().get_image()
		img.save_png("/tmp/criaturas-%d.png" % gi)
		print("captura criaturas ", gi)
	quit()
