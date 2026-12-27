extends SceneTree
## Pressao das primeiras fases: total de inimigos (iniciais + ondas),
## elites/mini-chefe e maximo simultaneo numa janela de uma tela (1152px).
##   Godot --headless --path . --script tools/diag_pressao.gd

func _init() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.som.mudo = true
	g.unlocked = 75
	print("PRESSAO versao=", g.VERSAO, " dificuldade=", g._dificuldade())
	for i in 8:
		g.start_game(i)
		var n_ondas := 0
		var dois_lados := 0
		for o in g.ondas:
			n_ondas += int(o["quantos"])
			if bool(o.get("dois_lados", false)):
				dois_lados += 1
		var elites := 0
		var minis := 0
		var xs: Array = []
		for e in g.enemies:
			if bool(e.get("elite", false)):
				elites += 1
			if bool(e.get("mini_chefe", false)):
				minis += 1
			xs.append(float(e["pos"].x))
		xs.sort()
		var simultaneos := 0
		for a in xs.size():
			var n := 0
			for b in xs.size():
				if xs[b] >= xs[a] and xs[b] < xs[a] + 1152.0:
					n += 1
			simultaneos = maxi(simultaneos, n)
		var primeiro := 99999.0
		for x in xs:
			primeiro = minf(primeiro, x)
		print("PRESSAO fase=%d total=%d iniciais=%d ondas=%d(%d dois_lados) elites=%d mini=%d simultaneos_tela=%d primeiro_x=%.0f estrutura=%s" % [
			i + 1, g.enemies.size() + n_ondas, g.enemies.size(), n_ondas,
			dois_lados, elites, minis, simultaneos, primeiro,
			str(g.fases[i].get("estrutura", ""))])
	quit(0)
