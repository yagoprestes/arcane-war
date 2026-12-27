extends SceneTree
## Capturas das montarias (hipogrifo, vassoura, moto) com mago e maga.
## xvfb-run Godot --path . --script tools/capturas_montarias.gd -- <pasta>
var g: Node
var pasta := "/tmp/capturas-montarias"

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
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto: ", nome)

func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	DirAccess.make_dir_recursive_absolute(pasta)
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
	for veiculo in ["hipogrifo", "vassoura", "moto"]:
		for modelo in [0, 5]:
			g.personagem["modelo"] = modelo
			g.start_game(2) # Fase 3 Rio das Nevoas (hipogrifo)
			g.state = "play"
			g.enemies.clear()
			g.boss_active = false
			g.p_pos = Vector2(520, 330)
			g.camera_x = 60.0
			g.p_facing = 1
			g.p_vel = Vector2(300, -40)
			g.veiculo = veiculo
			g.flying = 12.0
			g.vassoura_inclina = -0.08
			g.time = 0.30 # asa no meio da batida
			g.tiro_anim_t = 9.0
			g.tiro_t = 0.0
			await _foto("%s-modelo%d" % [veiculo, modelo + 1])
			# atirando montado
			g.tiro_anim_t = 0.05
			g.tiro_t = 0.15
			g.tiro_especial = false
			await _foto("%s-modelo%d-atirando" % [veiculo, modelo + 1])
	# agachar: parado vs agachado (mago e maga)
	for modelo in [0, 5]:
		g.personagem["modelo"] = modelo
		g.start_game(0)
		g.state = "play"
		g.enemies.clear()
		g.boss_active = false
		g.flying = 0.0
		g.p_pos = Vector2(520, g.GROUND_Y)
		g.camera_x = 60.0
		g.p_facing = 1
		g.p_vel = Vector2.ZERO
		g.p_crouch = false
		g.p_agacha = 0.0
		await _foto("parado-modelo%d" % (modelo + 1))
		g.p_crouch = true
		g.p_agacha = 1.0
		g.set_process(false) # senao o _process solta o agachar na foto
		await _foto("agachado-modelo%d" % (modelo + 1))
		g.set_process(true)
	print("FIM")
	quit(0)
