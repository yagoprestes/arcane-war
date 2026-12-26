extends SceneTree
## Capturas da v4.3.0 (performance + chuva com relampago) p/ conferencia
## visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/capturas_v43.gd -- <pasta>

var g: Node
var pasta := "/tmp/capturas-v43"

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
	# espera as texturas da vassoura ficarem prontas
	for i in 30:
		await process_frame
	# 1) titulo (vassouras silhueta cacheadas)
	g.state = "title"
	await _foto("titulo")
	# 2) criar personagem
	g.personagem = {"nome": "Luna", "capa": 1, "chapeu": 7, "pele": 4,
		"cabelo": 5, "gema": 1, "acessorio": 1, "criado": true}
	g._aplicar_personagem()
	for i in 20:
		await process_frame
	g._abrir_criar()
	await _foto("criar-personagem")
	g._fechar_criar(true)
	# 3) fase de chuva com relampago forcado
	g.unlocked = 75
	var idx_chuva := -1
	for i in g.fases.size():
		if str(g.fases[i]["clima"]) == "chuva":
			idx_chuva = i
			break
	g.start_game(idx_chuva)
	g.banner_t = 0.0
	g.msg_t = 0.0
	g.enemies.clear()
	g.p_pos = Vector2(760, 540)
	for i in 10:
		await process_frame
	g._forcar_relampago()
	g.relampago_t = 0.27
	await _foto("chuva-relampago")
	# 4) mesma fase sem raio (chuva normal)
	g.relampago_t = 0.0
	await _foto("chuva")
	# 5) selecao de fases
	g.state = "select"
	await _foto("selecao")
	quit(0)
