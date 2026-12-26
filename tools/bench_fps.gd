extends SceneTree
## Benchmark de FPS/tempo de frame (Xvfb, sem vsync, sem teto):
##   xvfb-run Godot --path . --resolution 1152x648 \
##     --script tools/bench_fps.gd
## Mede cenas representativas: titulo, criar personagem, selecao,
## fase em combate (tiro+particulas), chefao ativo e voo de vassoura.
## Imprime ms/frame medio, pior 1% e FPS equivalente de cada cena.

var g: Node
const FRAMES := 240

func _init() -> void:
	call_deferred("_rodar")

func _medir(nome: String, acao: Callable) -> void:
	# aquecimento
	for i in 30:
		acao.call(i)
		await process_frame
	var tempos: Array = []
	var t0 := Time.get_ticks_usec()
	var anterior := t0
	for i in FRAMES:
		acao.call(i)
		await process_frame
		var agora := Time.get_ticks_usec()
		tempos.append(float(agora - anterior) / 1000.0)
		anterior = agora
	var total_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	tempos.sort()
	var media := total_ms / FRAMES
	var p99: float = tempos[int(FRAMES * 0.99) - 1]
	var pior: float = tempos[FRAMES - 1]
	print("BENCH %-22s media %6.2f ms  p99 %6.2f ms  pior %6.2f ms  -> %5.1f FPS" % [
		nome, media, p99, pior, 1000.0 / media])

func _rodar() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	g.som.mudo = true
	g.banner_t = 0.0
	g.msg_t = 0.0

	# titulo
	g.state = "title"
	await _medir("titulo", func(_i): pass)

	# criar personagem (previa animada)
	g.personagem = {"nome": "Luna", "capa": 1, "chapeu": 7, "pele": 4,
		"cabelo": 5, "gema": 1, "acessorio": 1, "criado": true}
	g._aplicar_personagem()
	g._abrir_criar()
	await _medir("criar-personagem", func(_i): pass)
	g._fechar_criar(false)

	# selecao de fases
	g.state = "select"
	await _medir("selecao", func(_i): pass)

	# fase em combate: anda, atira, particulas, inimigos na tela
	g.unlocked = 75
	g.start_game(0)
	g.banner_t = 0.0
	g.msg_t = 0.0
	await _medir("fase-combate", func(i):
		g.p_pos.x = 700.0 + fmod(float(i) * 6.0, 900.0)
		g.p_facing = 1
		if i % 6 == 0:
			g._shoot(Vector2(1, -0.15))
		if i % 20 == 0:
			g._burst(g.p_pos + Vector2(200, -80), Color(1, 0.7, 0.3), 26, 380.0))

	# chefao ativo (arena, telegrafo/ataque, tiros)
	g.start_game(11) # marco da floresta: Aranha Demoníaca
	g.banner_t = 0.0
	g.msg_t = 0.0
	var f: Dictionary = g.fase_atual()
	g.p_pos = Vector2(float(f["arena_x"]) + 260.0, 500.0)
	for i in 90:
		await process_frame
	await _medir("chefao", func(i):
		g.p_hp = g.p_hp_max
		if i % 6 == 0:
			g._shoot(Vector2(1, -0.1))
		if i % 24 == 0:
			g._burst(g.boss["pos"] + Vector2(0, -80), Color(0.8, 0.6, 1), 30, 420.0))

	# voo de vassoura
	g.start_game(0)
	g.banner_t = 0.0
	g.msg_t = 0.0
	g.enemies.clear()
	g.flying = 999.0
	g.flying = 999.0
	await _medir("vassoura-voo", func(i):
		g.flying = 999.0
		g.p_pos = Vector2(700.0 + fmod(float(i) * 9.0, 1200.0),
			300.0 + sin(float(i) * 0.11) * 90.0)
		g.p_vel = Vector2(420, cos(float(i) * 0.11) * 160.0)
		g.p_facing = 1)

	# fase com clima pesado (chuva/neve/brasas): acha uma e mede
	var idx_clima := -1
	for i in g.fases.size():
		if str(g.fases[i]["clima"]) == "chuva":
			idx_clima = i
			break
	if idx_clima >= 0:
		g.start_game(idx_clima)
		g.banner_t = 0.0
		g.msg_t = 0.0
		print("clima medido: fase ", idx_clima, " ", g.fases[idx_clima]["clima"])
		await _medir("chuva+relampago", func(i):
			g.p_pos.x = 700.0 + fmod(float(i) * 6.0, 900.0)
			if i % 45 == 0:
				g._forcar_relampago()
			if i % 6 == 0:
				g._shoot(Vector2(1, -0.15)))

	print("BENCH FIM")
	quit(0)
