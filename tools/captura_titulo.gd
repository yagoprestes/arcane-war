extends SceneTree
## Captura rapida so do titulo: xvfb-run Godot --path . --resolution 1152x648 --script tools/captura_titulo.gd
func _init() -> void:
	call_deferred("_r")
func _r() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.state = "title"
	g.touch_mode = false
	g.title_foco = 0
	g.msg_t = 0.0
	g.banner_t = 0.0
	g.time = 3.2
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capturas-v45/titulo-novo.png")
	print("foto titulo ok")
	# selecao com progresso de exemplo (so na memoria, sem salvar)
	g.state = "select"
	g.touch_mode = true
	g.select_mundo = 0
	g.select_foco = 2
	g.unlocked = 2
	g.stars[0] = 3
	g.stars[1] = 2
	g.desafios_done[0] = true
	g.total_crystals = 41
	g.time = 2.4
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capturas-v45/selecao-nova.png")
	print("foto selecao ok")
	# fundo grande muda com a carta: outra fase/mundo selecionado
	g.select_mundo = 3
	g.select_foco = 41
	g._select_bg_t = 1.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capturas-v45/selecao-nova-2.png")
	print("foto selecao 2 ok")
	g.select_mundo = 0
	g.select_foco = 2
	g.select_confirm = true
	g._select_bg_para = 2
	g._select_bg_t = 1.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capturas-v45/selecao-iniciar.png")
	print("foto iniciar ok")
	quit(0)
