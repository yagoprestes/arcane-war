extends SceneTree
## Captura do BLOQUEIO de chefe de escudo (Fase 2, Coruja do Eclipse
## Menor) para conferencia visual (Xvfb):
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/captura_bloqueio.gd -- <pasta>

var g: Node
var pasta := "/tmp/captura-bloqueio"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	call_deferred("_rodar")

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	g.unlocked = 75
	g.som_mundo_atual = 0
	g.start_game(1) # Fase 2: chefe de escudo
	g.enemies.clear()
	g.p_pos = Vector2(g.arena_x + 180.0, 540)
	g._update_player(0.016) # ativa o chefe
	g.banner_t = 0.0
	g.popups.clear()
	g.msg_t = 0.0
	g.enemies.clear()
	g.boss["fase"] = "persegue"
	g.boss["dir"] = -1
	g.boss["bloqueio_cd"] = 0.0
	g.camera_x = g.arena_x - 60.0
	g.p_facing = 1
	# tiro frontal batendo no escudo: BLOQUEIO + faisca
	g.shots.append({"pos": g.boss["pos"] + Vector2(-95, -95),
		"vel": Vector2(800, 0), "tipo": "varinha", "dano": 10.0,
		"cor": Color(0.5, 0.9, 1.0), "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	g.fade_t = 0.0
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + "/bloqueio-chefe-fase2.png")
	print("foto: bloqueio-chefe-fase2 ", img.get_size())
	quit(0)
