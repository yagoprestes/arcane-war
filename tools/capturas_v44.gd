extends SceneTree
## Capturas da v4.4.0 p/ conferencia visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/capturas_v44.gd -- <pasta>

var g: Node
var pasta := "/tmp/capturas-v44"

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
	g.banner_t = 0.0
	g.msg_t = 0.0
	g.opcoes["dificuldade"] = 1
	g.opcoes["dificuldade_escolhida"] = true
	g.opcoes["idioma"] = 0
	for i in 20:
		await process_frame
	# telas novas
	g.state = "dificuldade"
	await _foto("dificuldade")
	g.state = "idioma"
	await _foto("idioma")
	g.state = "title"
	await _foto("titulo-pt")
	g.opcoes["idioma"] = 1
	await _foto("titulo-en")
	g.opcoes["idioma"] = 2
	await _foto("titulo-es")
	g.opcoes["idioma"] = 0
	# 8 modelos na criacao
	for m in 8:
		g._aplicar_modelo(m)
		g._aplicar_personagem()
		g._abrir_criar()
		await _foto("modelo-%d" % (m + 1))
		g._fechar_criar(false)
	# roupas e chapeus (modelo 1)
	g._aplicar_modelo(0)
	for r in 6:
		g.personagem["roupa"] = r
		g._aplicar_personagem()
		g._abrir_criar()
		await _foto("roupa-%d" % r)
		g._fechar_criar(false)
	g.personagem["roupa"] = 0
	for c in 7:
		g.personagem["estilo_chapeu"] = c
		g._aplicar_personagem()
		g._abrir_criar()
		await _foto("chapeu-%d" % c)
		g._fechar_criar(false)
	g._aplicar_modelo(0)
	g._aplicar_personagem()
	# criaturas novas em fila na fase 1
	g.unlocked = 75
	g.start_game(0)
	g.state = "play"
	g.enemies.clear()
	g.ondas.clear()
	var novas: Array = g.CRIATURAS_NOVAS
	for k in novas.size():
		var tipo: String = novas[k]
		g._spawn(tipo, 500.0 + (k % 4) * 330.0, g._y_do_tipo(tipo))
		g.enemies[g.enemies.size() - 1]["estado"] = "patrulha"
		g.enemies[g.enemies.size() - 1]["cd"] = 99.0
	g.p_pos = Vector2(220, g.GROUND_Y)
	g.camera_x = 0.0
	await _foto("criaturas-1")
	for e in g.enemies:
		e["pos"].x -= 1320.0
	await _foto("criaturas-2")
	for e in g.enemies:
		e["pos"].x -= 1320.0
	await _foto("criaturas-3")
	for e in g.enemies:
		e["pos"].x -= 1320.0
	await _foto("criaturas-4")
	# mago atirando p/ cima/diagonal/frente (uma varinha, magia na ponta)
	g.enemies.clear()
	g.p_pos = Vector2(500, g.GROUND_Y)
	g.camera_x = 0.0
	g.touch_mode = true
	g.touch_aim = Vector2(0.3, -1).normalized()
	g._shoot(g.touch_aim)
	await _foto("mago-atirando-cima")
	g.shots.clear()
	g.touch_aim = Vector2(1, -0.4).normalized()
	g._shoot(g.touch_aim)
	await _foto("mago-atirando-diagonal")
	g.shots.clear()
	g.touch_aim = Vector2(1, 0)
	g._shoot(g.touch_aim)
	await _foto("mago-atirando-frente")
	g.touch_mode = false
	# moto voadora com item + voo
	g.start_game(6)
	g.state = "play"
	var pk_moto := {}
	for pk in g.pickups:
		if pk["tipo"] in ["moto", "vassoura"]:
			pk_moto = pk
	if not pk_moto.is_empty():
		g.p_pos = pk_moto["pos"] + Vector2(0, 55)
		g._update_pickups()
		g.p_pos += Vector2(320, -60)
		g.camera_x = maxf(0.0, g.p_pos.x - 420.0)
		await _foto("moto-voando")
	# chefao dragao (fase do Dragao das Cinzas ou marco montanhas)
	var idx_dragao := -1
	for i in g.fases.size():
		if "Dragão" in str(g.fases[i]["boss"]):
			idx_dragao = i
			break
	if idx_dragao >= 0:
		g.start_game(idx_dragao)
		g.state = "play"
		g.p_pos = Vector2(g.boss["pos"].x - 520.0, g.GROUND_Y)
		g.camera_x = maxf(0.0, g.p_pos.x - 380.0)
		g.boss_active = true
		await _foto("chefao-dragao")
	# fase 1 combate
	g.start_game(0)
	g.state = "play"
	g.p_pos = Vector2(900, g.GROUND_Y)
	g.camera_x = 420.0
	await _foto("fase1-combate")
	# HUD ingles
	g.opcoes["idioma"] = 1
	await _foto("hud-en")
	g.opcoes["idioma"] = 0
	print("capturas v44 prontas em ", pasta)
	quit(0)
