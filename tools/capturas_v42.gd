extends SceneTree
## Capturas da v4.2.0 (vassoura nova + criar personagem) p/ conferencia
## visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/capturas_v42.gd -- <pasta>

var g: Node
var pasta := "/tmp/capturas-v42"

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
	# 1) titulo com menu novo (CRIAR PERSONAGEM)
	g.state = "title"
	g.title_foco = 1
	await _foto("titulo")
	# 2) tela de criacao com personagem customizado
	g.personagem = {"nome": "Luna", "capa": 1, "chapeu": 7, "pele": 4,
		"cabelo": 5, "gema": 1, "acessorio": 1, "criado": true}
	g._aplicar_personagem()
	g._abrir_criar()
	g.criar_foco = 1
	await _foto("criar-personagem")
	# 3) criacao com outro visual (cachecol -> pena, cores extremas)
	g.personagem = {"nome": "Dante", "capa": 4, "chapeu": 0, "pele": 6,
		"cabelo": 4, "gema": 4, "acessorio": 4, "criado": true}
	g._aplicar_personagem()
	g.nome_edit.text = "Dante"
	g.criar_foco = 6
	await _foto("criar-personagem-2")
	# 4) fase: mago customizado voando na vassoura nova
	g._fechar_criar(true)
	g.unlocked = 75
	g.som_mundo_atual = 0
	g.start_game(0)
	g.enemies.clear()
	g.p_pos = Vector2(900, 330)
	g.p_facing = 1
	g.flying = 11.0
	g.vassoura_inclina = -0.18
	g.p_vel = Vector2(400, -300)
	g.camera_x = 420.0
	g.banner_t = 0.0
	g.msg_t = 0.0
	g.popups.clear()
	for k in 14: # rastro atras das cerdas
		g.particles.append({"pos": g.p_pos + Vector2(-110 - k * 16,
			-44 + (k % 5 - 2) * 9), "vel": Vector2(-80, 20), "t": 0.5,
			"color": Color(1, 0.85, 0.4, 0.9), "r": 3.2})
	await _foto("voando-na-vassoura")
	# 5) fase: vassoura esperando coleta numa plataforma
	g.flying = 0.0
	g.vassoura_inclina = 0.0
	var alvo := Vector2.ZERO
	for pk in g.pickups:
		if pk["tipo"] == "vassoura":
			alvo = pk["pos"]
	g.p_pos = Vector2(alvo.x - 260.0, 540)
	g.p_vel = Vector2.ZERO
	g.p_ground = true
	g.p_facing = 1
	g.camera_x = clampf(alvo.x - 640.0, 0.0, 99999.0)
	g.enemies.clear()
	g.banner_t = 0.0
	g.msg_t = 0.0
	await _foto("vassoura-coleta")
	# 6) mago customizado no chao (leitura + acessorio)
	g.p_pos = Vector2(700, 540)
	g.camera_x = 260.0
	g.p_facing = 1
	await _foto("mago-customizado-fase")
	quit(0)
