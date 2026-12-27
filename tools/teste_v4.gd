extends SceneTree
## Teste headless da v4.0.0 (sem abrir janela):
##   Godot --headless --path . --script tools/teste_v4.gd
## Cobre: dados das 76 fases (6 mundos, 76 chefes unicos, buracos pulaveis
## com margem, plataformas alcancaveis, segredo/alavanca/respiro), caminho
## principal (titulo -> selecao paginada -> fase -> tiro/combo/cristal/
## BLOQUEIO/Luz/gelo -> onda -> alavanca/portal/segredo -> chefao ->
## vitoria/estrela/recorde/desafio -> marco libera poder+melhoria sem carta
## morta), as 76 fases uma a uma (inicia, chefao ativa, cada ataque do
## padrao telegrafa e sai, ABERTO x1,5, furia, vitoria destrava a proxima),
## comportamentos de inimigo, ataques novos de chefao, save antigo (v2/v3)
## migrando + save novo, opcoes/acessibilidade/touch e integracao de som.
## Sai com codigo 0 se tudo passar, 1 se algo falhar.

const Levels = preload("res://scripts/level_data.gd")

var falhas := 0
var total := 0
var g: Node

func ok(cond: bool, nome: String) -> void:
	total += 1
	if cond:
		print("PASS  ", nome)
	else:
		falhas += 1
		print("FAIL  ", nome)

func _init() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	# guarda o progresso real para restaurar no fim
	var salvo := {
		"unlocked": g.unlocked, "stars": g.stars.duplicate(),
		"best": g.best_score.duplicate(), "best_time": g.best_time.duplicate(),
		"segredos": g.segredos.duplicate(), "desafios": g.desafios_done.duplicate(),
		"up": g.upgrades.duplicate(), "cristais": g.total_crystals,
		"opcoes": g.opcoes.duplicate(), "eclipse_lib": g.eclipse_liberado,
		"eclipse": g.modo_eclipse, "mudo": g.som.mudo,
	}

	# ---------- dados das 76 fases ----------
	var fases: Array = Levels.fases()
	ok(fases.size() == 76, "76 fases geradas")
	var por_mundo := [0, 0, 0, 0, 0, 0]
	var nomes_chefe := {}
	var combos := {}
	var marcos_ok := true
	for f in fases:
		por_mundo[int(f["mundo"])] += 1
		nomes_chefe[str(f["boss"])] = true
		combos[str(f["padrao"]) + "|" + str(f["acessorio"]) + "|" + str(f["boss_sprite"])] = true
		if bool(f["marco"]) and str(f["boss"]) != str(Levels.MUNDOS[int(f["mundo"])]["boss"]):
			marcos_ok = false
	ok(por_mundo == [12, 12, 13, 13, 13, 13], "mundos com 12/12/13/13/13/13 fases: " + str(por_mundo))
	ok(nomes_chefe.size() == 76, "76 chefes com nomes diferentes")
	ok(combos.size() >= 70, "padrao+acessorio+sprite distintos em %d/76 chefes" % combos.size())
	ok(marcos_ok, "fases-marco mantem os 6 chefes principais")

	# buracos pulaveis + plataformas alcancaveis + estrutura, fase a fase
	var problemas: Array = []
	for f in fases:
		var tpl: Dictionary = f["tpl"]
		var chaos: Array = tpl["chaos"]
		var pontes: Array = []
		for pl in tpl["plats"]:
			if float(pl[1]) > 500.0:
				pontes.append([float(pl[0]), float(pl[0]) + float(pl[2])])
		for i in range(chaos.size() - 1):
			var fim: float = float(chaos[i][0]) + float(chaos[i][1])
			var ini: float = float(chaos[i + 1][0])
			var vao: float = ini - fim
			if vao > 175.0:
				var coberto := false
				for ponte in pontes:
					if ponte[0] <= fim + 30.0 and ponte[1] >= ini - 30.0:
						coberto = true
				if not coberto:
					problemas.append("fase %d buraco %.0f sem ponte" % [int(f["idx"]) + 1, vao])
		# plataformas altas alcancaveis (grafo a partir do chao y=540)
		var altas: Array = []
		for pl in tpl["plats"]:
			if float(pl[1]) <= 500.0:
				altas.append(pl)
		var alcancadas := {}
		var mudou := true
		while mudou:
			mudou = false
			for i in altas.size():
				if alcancadas.has(i):
					continue
				var py: float = float(altas[i][1])
				var px: float = float(altas[i][0]) + float(altas[i][2]) / 2.0
				if 540.0 - py <= 155.0:
					alcancadas[i] = true
					mudou = true
					continue
				for j in altas.size():
					if not alcancadas.has(j):
						continue
					var qy: float = float(altas[j][1])
					var qx: float = float(altas[j][0]) + float(altas[j][2]) / 2.0
					if qy - py <= 155.0 and absf(px - qx) <= 340.0:
						alcancadas[i] = true
						mudou = true
						break
		if alcancadas.size() < altas.size():
			problemas.append("fase %d plataforma inalcancavel" % (int(f["idx"]) + 1))
		if float(tpl["segredo"][0]) > 1100.0:
			problemas.append("fase %d segredo longe do inicio" % (int(f["idx"]) + 1))
		if float(tpl["alavanca"]) <= float(tpl["segredo"][0]) + 600.0:
			problemas.append("fase %d alavanca cedo demais" % (int(f["idx"]) + 1))
		if float(f["respiro_x"]) >= float(f["arena_x"]):
			problemas.append("fase %d respiro depois da arena" % (int(f["idx"]) + 1))
		for o in tpl["ondas"]:
			if float(o[0]) > float(f["respiro_x"]) - 300.0:
				problemas.append("fase %d onda no respiro" % (int(f["idx"]) + 1))
	ok(problemas.is_empty(), "76 fases: buracos/plataformas/segredo/respiro validos"
		+ ("" if problemas.is_empty() else " -> " + str(problemas.slice(0, 4))))

	# simulacao do pulo: alcance e altura com margem sobre o maior buraco
	var vx := 340.0
	var vy := -905.0
	var x := 0.0
	var y := 0.0
	var altura_max := 0.0
	var dt := 1.0 / 240.0
	for passo in 480:
		var grav := 1900.0
		if vy > 60.0:
			grav = 1900.0 * 1.45
		elif absf(vy) <= 130.0:
			grav = 1900.0 * 0.55
		vy += grav * dt
		x += vx * dt
		y += vy * dt
		altura_max = maxf(altura_max, -y)
		if y >= 0.0 and passo > 10:
			break
	ok(x > 260.0, "pulo alcanca %.0fpx (maior buraco sem ponte: 165px)" % x)
	ok(altura_max > 190.0, "pulo sobe %.0fpx (maior degrau: 155px)" % altura_max)

	# ---------- caminho principal ----------
	g.unlocked = 0
	g.stars = []
	g.best_score = []
	g.best_time = []
	g.segredos = []
	g.desafios_done = []
	for i in 76:
		g.stars.append(0)
		g.best_score.append(0)
		g.best_time.append(0.0)
		g.segredos.append(false)
		g.desafios_done.append(false)
	g.upgrades = {}
	g.modo_eclipse = false
	g.state = "title"
	ok(g.state == "title", "comeca no titulo")
	g.start_game(1)
	ok(g.state != "play", "fase 2 bloqueada nao entra")
	g.state = "select"
	g.select_mundo = 0
	g._mudar_mundo(1)
	ok(g.select_mundo == 1 and g.select_foco >= Levels.inicio_do_mundo(1),
		"selecao pagina por mundo")
	g._mudar_mundo(-1)
	g.start_game(0)
	ok(g.state == "play" and g.mission_idx == 0, "fase 1 entra")

	g.power_idx = 0
	var tiros_antes: int = g.shots.size()
	g._shoot(Vector2.RIGHT)
	ok(g.shots.size() == tiros_antes + 1, "tiro da varinha sai")
	var e0: Dictionary = g.enemies[0]
	e0["hp"] = 500.0
	g._damage_enemy(e0, 10.0, Vector2.RIGHT)
	ok(g.combo >= 1, "acerto sobe combo")
	# cristal comum (nao o segredo atras da grade)
	var cristal_comum: Dictionary = {}
	for c in g.crystals:
		if not c["grande"]:
			cristal_comum = c
			break
	g.p_pos = cristal_comum["pos"] + Vector2(0, 55)
	var cristais_antes: int = g.crystals_got
	g._update_pickups()
	ok(g.crystals_got == cristais_antes + 1, "cristal coletado")
	# segredo atras da grade nao coleta antes da alavanca
	g.p_pos = g.segredo_pos + Vector2(0, 55)
	g._update_pickups()
	ok(not g.secret_got, "segredo atras da grade nao coleta")
	# alavanca abre grade + portal leva ao segredo
	g.p_pos = Vector2(g.alavanca_pos.x, 540)
	g.p_ground = true
	g._update_player(0.016)
	ok(g.grade_aberta and g.portal_ativo, "alavanca abre a grade e acende o portal")
	g.portal_cd = 0.0
	g.p_pos = g.portal_pos
	g._update_player(0.016)
	ok(g.p_pos.distance_to(g.segredo_pos) < 160.0, "portal leva para perto do segredo")
	g.p_pos = g.segredo_pos + Vector2(0, 55)
	g._update_pickups()
	ok(g.secret_got, "segredo coletado apos a grade abrir")

	# BLOQUEIO do cavaleiro
	g._spawn("knight", 1000.0, 540.0)
	var cav: Dictionary = g.enemies[g.enemies.size() - 1]
	cav["dir"] = -1
	var hp_cav: float = cav["hp"]
	g.shots.append({"pos": cav["pos"] + Vector2(0, -38), "vel": Vector2(800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(cav["hp"] == hp_cav, "BLOQUEIO: escudo barra tiro de frente")

	# Luz espanta; gelo nao espanta/congela fantasma
	g._spawn("ghost", g.p_pos.x + 220.0, g.p_pos.y - 90.0)
	var fant: Dictionary = g.enemies[g.enemies.size() - 1]
	fant["hp"] = 500.0
	g.power_idx = 2
	g.p_shoot_cd = 0.0
	g._shoot(Vector2.RIGHT)
	ok(float(fant["flee"]) > 0.0, "Luz espanta fantasma")
	fant["flee"] = 0.0
	g.shots.append({"pos": fant["pos"] + Vector2(0, -38), "vel": Vector2(700, 0),
		"tipo": "gelo", "dano": 5.0, "cor": Color.CYAN, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(fant["slow"]) > 0.0 and float(fant["flee"]) <= 0.0,
		"gelo deixa lento mas nao espanta/congela fantasma")

	# onda roteirizada por gatilho
	g.start_game(0)
	var inimigos_antes: int = g.enemies.size()
	g.p_pos = Vector2(float(g.ondas[0]["gatilho"]) + 10.0, 540)
	g._update_player(0.016)
	ok(g.enemies.size() > inimigos_antes, "onda surge ao cruzar o gatilho (sem trava)")

	# ghost damage
	g.p_hp = 50.0
	g.hp_ghost = 100.0
	g.hp_ghost_t = 0.0
	g._process(0.3)
	var ghost_meio: float = g.hp_ghost
	g._process(0.5)
	ok(ghost_meio == 100.0 and g.hp_ghost < 100.0, "ghost damage espera e drena")

	# chefao da fase 1: ativa/telegrafa/ABERTO/furia/vitoria
	g.p_pos = Vector2(g.arena_x + 60.0, 540)
	g._update_player(0.016)
	ok(g.boss_active, "chefao ativa na arena")
	g.boss["fase"] = "persegue"
	g.boss["ground"] = true
	g.boss["t"] = 99.0
	g._update_boss(0.016)
	ok(g.boss["fase"] == "telegrafo", "chefao telegrafa antes de atacar")
	g.boss["tele_t"] = 0.01
	g._update_boss(0.05)
	ok(g.boss["fase"] in ["ataque", "recuperacao"], "ataque sai depois do telegrafo")
	g._boss_recuperacao()
	var hp_boss_antes: float = g.boss["hp"]
	g._damage_boss(10.0)
	ok(absf((hp_boss_antes - float(g.boss["hp"])) - 15.0) < 0.01,
		"janela ABERTO: dano x1,5")
	g.boss["fase"] = "persegue"
	g.boss["hp"] = float(g.boss["hp_max"]) * 0.51
	g._damage_boss(float(g.boss["hp_max"]) * 0.05)
	ok(bool(g.boss["enfureceu"]), "furia abaixo de 50%")
	g.mission_time = 60.0
	g.deaths = 0
	g._damage_boss(99999.0)
	Engine.time_scale = 1.0
	ok(g.state == "win", "vitoria abre tela de resultado")
	ok(g.unlocked == 1, "vencer destrava a proxima fase")
	ok(int(g.stars[0]) >= 1, "estrela registrada")
	ok(float(g.best_time[0]) > 0.0, "recorde de tempo registrado")
	ok(not g._power_unlocked(3), "Raio ainda bloqueado (so no marco do mundo)")

	# marco do mundo 1: libera Raio + melhoria sem carta morta
	g.unlocked = Levels.marco_do_mundo(0)
	g.som_mundo_atual = 0
	g.start_game(Levels.marco_do_mundo(0))
	g.p_pos = Vector2(g.arena_x + 60.0, 540)
	g._update_player(0.016)
	g._damage_boss(99999.0)
	Engine.time_scale = 1.0
	ok(g.unlocked == Levels.marco_do_mundo(0) + 1, "marco vencido destrava o mundo 2")
	ok(g._power_unlocked(3), "poder Raio desbloqueado no marco do Mundo 1")
	ok(not g._power_unlocked(7), "NOVA continua bloqueada")
	g._after_win()
	ok(g.state == "upgrade" and g.upgrade_choices.size() == 3, "3 cartas de melhoria no marco")
	var cats: Array = []
	var tem_nova := false
	for u in g.upgrade_choices:
		cats.append(u["cat"])
		if u["id"] == "nova":
			tem_nova = true
	ok("ofensiva" in cats and ("mobilidade" in cats or "defesa" in cats),
		"cartas: ofensiva + mobilidade/defesa + livre")
	ok(not tem_nova, "sem melhoria de NOVA antes de desbloquear")
	g.upgrades = {}
	g._pick_upgrade(0)
	ok(g.state == "select" and g.upgrades.size() >= 1, "melhoria escolhida e salva")
	g.upgrades = {}

	# ---------- BLOQUEIO de chefe de escudo (v4.1) ----------
	var n_escudo := 0
	var n_knight := 0
	for f2 in fases:
		if bool(f2.get("boss_escudo", false)):
			n_escudo += 1
		if str(f2["boss_sprite"]) == "boss_knight":
			n_knight += 1
			ok(bool(f2.get("boss_escudo", false)),
				"chefe cavaleiro bloqueia: fase " + str(int(f2["idx"]) + 1))
	ok(n_knight == 12 and n_escudo == 18,
		"18 chefes de escudo (12 cavaleiros + 6 armadura): " + str(n_escudo))
	ok(bool(fases[1].get("boss_escudo", false))
		and str(fases[1]["boss"]) == "Coruja do Eclipse Menor",
		"Fase 2: Coruja do Eclipse Menor e chefe de escudo")
	ok(not bool(fases[0].get("boss_escudo", false)),
		"Fase 1: aranha nao tem escudo")
	g.unlocked = 75
	g.start_game(1)
	g.enemies.clear()
	g.shots.clear()
	g.p_pos = Vector2(g.arena_x + 60.0, 540)
	g._update_player(0.016)
	ok(g.boss_active and bool(g.boss.get("escudo", false)),
		"Fase 2: chefe de escudo ativo na arena")
	g.boss["fase"] = "persegue"
	g.boss["dir"] = -1 # olhando para o jogador, a esquerda
	g.boss["bloqueio_cd"] = 0.0
	g.popups.clear()
	var hp_e: float = g.boss["hp"]
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	var viu_bloqueio := false
	for pp in g.popups:
		if str(pp["text"]) == "BLOQUEIO":
			viu_bloqueio = true
	ok(float(g.boss["hp"]) == hp_e and viu_bloqueio,
		"BLOQUEIO chefe: tiro frontal barrado com texto na tela")
	# pelas costas acerta
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(-800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(g.boss["hp"]) < hp_e, "chefe de escudo: tiro pelas costas acerta")
	# por cima acerta (vel.y forte)
	hp_e = float(g.boss["hp"])
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(200, 700),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(g.boss["hp"]) < hp_e, "chefe de escudo: tiro por cima acerta")
	# explosao (area) fura de frente
	hp_e = float(g.boss["hp"])
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(560, 0),
		"tipo": "explosao", "dano": 10.0, "cor": Color.ORANGE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(g.boss["hp"]) < hp_e, "chefe de escudo: explosao de frente fura o bloqueio")
	# telegrafo: escudo baixo, frontal acerta
	g.boss["fase"] = "telegrafo"
	hp_e = float(g.boss["hp"])
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(g.boss["hp"]) < hp_e, "chefe de escudo: no telegrafo nao bloqueia")
	# ABERTO: frontal acerta com x1,5
	g._boss_recuperacao()
	hp_e = float(g.boss["hp"])
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(absf((hp_e - float(g.boss["hp"])) - 15.0) < 0.01,
		"chefe de escudo: ABERTO frontal acerta x1,5")
	# chefe sem escudo nao bloqueia (Fase 1, aranha)
	g.start_game(0)
	g.enemies.clear()
	g.shots.clear()
	g.p_pos = Vector2(g.arena_x + 60.0, 540)
	g._update_player(0.016)
	g.boss["fase"] = "persegue"
	g.boss["dir"] = -1
	hp_e = float(g.boss["hp"])
	g.shots.append({"pos": g.boss["pos"] + Vector2(0, -70), "vel": Vector2(800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(g.boss["hp"]) < hp_e, "chefe sem escudo nao bloqueia tiro frontal")

	# ---------- comportamentos de inimigo ----------
	g.unlocked = 75
	g.start_game(0)
	g.enemies.clear()
	g._spawn("spider", g.p_pos.x + 260.0, 540.0)
	var aranha: Dictionary = g.enemies[0]
	aranha["cd"] = 0.0
	g._update_enemies(0.016)
	var aranha_preparo: bool = str(aranha["estado"]) == "preparo"
	aranha["estado_t"] = 0.0
	g._update_enemies(0.016)
	ok(aranha_preparo and str(aranha["estado"]) == "salto", "aranha: preparo -> salto")
	g.enemies.clear()
	g._spawn("knight", g.p_pos.x + 260.0, 540.0)
	var cav2: Dictionary = g.enemies[0]
	cav2["cd"] = 0.0
	g._update_enemies(0.016)
	var cav_preparo: bool = str(cav2["estado"]) == "preparo"
	cav2["estado_t"] = 0.0
	g._update_enemies(0.016)
	ok(cav_preparo and str(cav2["estado"]) == "investida", "cavaleiro: preparo -> investida")
	g.enemies.clear()
	g._spawn("ghost", g.p_pos.x + 520.0, 400.0)
	var fant2: Dictionary = g.enemies[0]
	fant2["cd"] = 0.0
	g._update_enemies(0.016)
	var fant_sumindo: bool = str(fant2["estado"]) == "sumindo"
	fant2["estado_t"] = 0.0
	g._update_enemies(0.016)
	ok(fant_sumindo and absf(fant2["pos"].x - g.p_pos.x) > 200.0,
		"fantasma: some e reaparece a distancia justa")
	g.enemies.clear()
	g._spawn("bat", g.p_pos.x + 260.0, 290.0)
	var morcego: Dictionary = g.enemies[0]
	morcego["cd"] = 0.0
	g._update_enemies(0.016)
	morcego["estado_t"] = 0.0
	g._update_enemies(0.016)
	ok(str(morcego["estado"]) == "mergulho", "morcego: preparo -> mergulho")

	# ---------- ataques novos de chefao ----------
	g.start_game(0)
	g.p_pos = Vector2(g.arena_x + 200.0, 540)
	g._update_player(0.016)
	for atk in ["teleporte", "onda", "chuva", "rajada"]:
		g.boss["fase"] = "telegrafo"
		g.boss["ataque"] = atk
		g.boss["tele_t"] = 0.0
		g.boss["alvo_x"] = g.p_pos.x
		g.boss["chuva_xs"] = [g.p_pos.x - 150, g.p_pos.x, g.p_pos.x + 150]
		g.boss["pos"] = Vector2(g.arena_x + 560.0, 540)
		g.boss["ground"] = true
		var tiros_ini: int = g.enemy_shots.size()
		var pos_ini: float = g.boss["pos"].x
		g._update_boss(0.016)
		var funcionou := false
		if atk == "teleporte":
			funcionou = absf(g.boss["pos"].x - pos_ini) > 100.0
		else:
			funcionou = g.enemy_shots.size() > tiros_ini
		ok(funcionou and g.boss["fase"] == "recuperacao",
			"ataque de chefao '" + atk + "' sai e abre janela ABERTO")
		g.enemy_shots.clear()

	# ---------- as 76 fases, uma a uma ----------
	var falhas_fases: Array = []
	var por_mundo_ok := [0, 0, 0, 0, 0, 0]
	for i in 76:
		g.unlocked = 75
		g.som_mundo_atual = int(fases[i]["mundo"]) # tema ja testado; nao regerar
		g.start_game(i)
		var entrou: bool = g.state == "play" and g.mission_idx == i
		g.p_pos = Vector2(g.arena_x + 60.0, 540)
		g._update_player(0.016)
		var ativou: bool = g.boss_active
		# cada ataque do padrao proprio telegrafa e sai
		var padrao_ok := true
		for atk in fases[i]["padrao"]:
			g.boss["fase"] = "telegrafo"
			g.boss["ataque"] = str(atk)
			g.boss["tele_t"] = 0.0
			g.boss["alvo_x"] = g.p_pos.x
			g.boss["chuva_xs"] = [g.p_pos.x]
			g.boss["pos"] = Vector2(g.arena_x + 540.0, 540)
			g.boss["ground"] = true
			g.boss["reforcos_usados"] = 0
			g._update_boss(0.016)
			if g.boss["fase"] not in ["ataque", "recuperacao"]:
				padrao_ok = false
			g.enemy_shots.clear()
			g.enemies.clear()
		g._boss_recuperacao()
		var hp_a: float = g.boss["hp"]
		g._damage_boss(10.0)
		var aberto_ok: bool = absf((hp_a - float(g.boss["hp"])) - 15.0) < 0.01
		g.boss["hp"] = float(g.boss["hp_max"]) * 0.51
		g.boss["enfureceu"] = false
		g._damage_boss(float(g.boss["hp_max"]) * 0.05)
		var furia_ok: bool = bool(g.boss["enfureceu"])
		g.unlocked = i # vencer esta fase destrava a proxima
		g._damage_boss(999999.0)
		Engine.time_scale = 1.0
		var vitoria_ok: bool = g.state == "win" and int(g.stars[i]) >= 1 \
			and (i == 75 or g.unlocked == i + 1)
		if entrou and ativou and padrao_ok and aberto_ok and furia_ok and vitoria_ok:
			por_mundo_ok[int(fases[i]["mundo"])] += 1
		else:
			falhas_fases.append("fase %d entrou=%s ativou=%s padrao=%s aberto=%s furia=%s vitoria=%s"
				% [i + 1, entrou, ativou, padrao_ok, aberto_ok, furia_ok, vitoria_ok])
	ok(falhas_fases.is_empty(), "76/76 fases jogaveis de ponta a ponta (mundos: "
		+ str(por_mundo_ok) + ")"
		+ ("" if falhas_fases.is_empty() else " -> " + str(falhas_fases.slice(0, 3))))
	ok(g.eclipse_liberado, "vencer a Fase 76 libera o Modo Eclipse")

	# ---------- save: antigo migra, novo grava/rele ----------
	var cfg := ConfigFile.new()
	cfg.set_value("progresso", "unlocked", 3)
	cfg.set_value("progresso", "stars", [3, 2, 1, 0, 0, 0])
	cfg.set_value("progresso", "best_score", [100, 200, 300, 0, 0, 0])
	cfg.set_value("progresso", "upgrades", {"dano": 1})
	cfg.set_value("progresso", "total_crystals", 42)
	cfg.save(g.SAVE_PATH)
	g._load_save()
	ok(g.unlocked == Levels.inicio_do_mundo(3)
		and int(g.stars[Levels.marco_do_mundo(1)]) == 2
		and g.total_crystals == 42 and g._power_unlocked(3),
		"save v2/v3 migra sem perder progresso/poderes")
	g.unlocked = 40
	g.stars[40] = 3
	g.segredos[40] = true
	g.desafios_done[40] = true
	g.best_time[40] = 77.0
	g.opcoes["ui_escala"] = 1.15
	g.opcoes["contraste"] = true
	g.opcoes["touch_invertido"] = true
	g._save()
	g.unlocked = 0
	g.stars[40] = 0
	g.segredos[40] = false
	g.opcoes["ui_escala"] = 1.0
	g._load_save()
	ok(g.unlocked == 40 and int(g.stars[40]) == 3 and bool(g.segredos[40])
		and bool(g.desafios_done[40]) and absf(float(g.best_time[40]) - 77.0) < 0.01
		and absf(float(g.opcoes["ui_escala"]) - 1.15) < 0.01
		and bool(g.opcoes["contraste"]) and bool(g.opcoes["touch_invertido"]),
		"save v4 grava/rele progresso, segredos, desafios, recordes e opcoes")
	g.opcoes["ui_escala"] = 1.0
	g.opcoes["contraste"] = false
	g.opcoes["touch_invertido"] = false
	g._aplicar_layout_touch()

	# ---------- opcoes / acessibilidade / eclipse ----------
	g._ajustar_opcao("ui_escala", 1)
	var escala_ok: bool = float(g.opcoes["ui_escala"]) > 1.0
	g._ajustar_opcao("ui_escala", -1)
	g._ajustar_opcao("reduzir_shake", 1)
	var shake_ok: bool = bool(g.opcoes["reduzir_shake"])
	g._ajustar_opcao("reduzir_shake", 1)
	g._ajustar_opcao("touch_invertido", 1)
	var invertido_ok: bool = g.joy_center.x > g.aim_center.x
	g._ajustar_opcao("touch_invertido", 1)
	ok(escala_ok and shake_ok and invertido_ok and g.joy_center.x < g.aim_center.x,
		"opcoes: escala de interface, reduzir shake, toque invertido")
	g.eclipse_liberado = false
	g.modo_eclipse = false
	g._ajustar_opcao("eclipse", 1)
	var eclipse_bloqueado: bool = not g.modo_eclipse
	g.eclipse_liberado = true
	g._ajustar_opcao("eclipse", 1)
	ok(eclipse_bloqueado and g.modo_eclipse, "Modo Eclipse so apos vencer a Fase 76")
	g.modo_eclipse = false

	# ---------- touch ----------
	g.touch_mode = true
	g.unlocked = 75
	g.som_mundo_atual = 0
	g.start_game(0)
	var r0: Rect2 = g._hotbar_rect(0)
	ok(r0.position.y < 80.0, "barrinha touch fora dos polegares (topo)")
	ok(g._hotbar_slot_at(r0.get_center()) == 0, "toque na barrinha acerta o slot")
	g._spawn("spider", g.p_pos.x + 300.0, g.p_pos.y - 40.0)
	var dir_assistida: Vector2 = g._mira_assistida(Vector2(1, -0.28).normalized())
	ok(absf(dir_assistida.angle()) < absf(Vector2(1, -0.28).angle()) + 0.2,
		"mira assistida puxa pro inimigo no cone")
	g.touch_mode = false

	# ---------- integracao de som ----------
	var som_ok := true
	if g.som.has_method("tem_efeito"):
		for nome in ["portal", "segredo", "aberto", "furia", "estrela",
				"missao_desbloqueada", "mundo_desbloqueado", "poder_novo",
				"cadeado", "carta_rara", "pausa", "retomar", "menu_abrir",
				"selecao", "confirmar", "voltar", "dash", "granada",
				"aterrissagem", "passo", "escudo", "moeda", "cura",
				"chefao_derrotado"]:
			if not g.som.tem_efeito(nome):
				som_ok = false
	ok(som_ok, "efeitos novos do som.gd disponiveis e integrados")
	ok(g.som.tem_efeito("trovao"), "trovao procedural do relampago existe")
	# relampago: dispara, tem traco ramificado e agenda o trovao
	g._forcar_relampago()
	ok(g.relampago_t > 0.0 and g.relampago_pts.size() >= 8
		and g.relampago_galhos.size() == 2 and g.trovao_t >= 0.0,
		"relampago dispara com traco ramificado e trovao agendado")
	ok(g.has_method("_draw_relampago") and g.has_method("_atualizar_relampago"),
		"relampago integrado ao desenho/update")
	ok(g.som.has_method("definir_mundo") and g.som.has_method("definir_intensidade")
		and g.som.has_method("definir_volume_musica")
		and g.som.has_method("definir_volume_efeitos"),
		"API de som: mundo/intensidade/volumes")

	# ---------- vassoura voadora (v4.2) ----------
	var pers_salvo: Dictionary = g.personagem.duplicate()
	g.touch_mode = false
	g.unlocked = 75
	g.som_mundo_atual = 0
	var pos_vassoura := Vector2.ZERO
	for fase_v in 76:
		g.start_game(fase_v)
		for pk in g.pickups:
			if pk["tipo"] == "vassoura":
				pos_vassoura = pk["pos"]
		if pos_vassoura != Vector2.ZERO:
			break
	g.enemies.clear()
	ok(pos_vassoura != Vector2.ZERO, "vassoura existe como item em fase de voo")
	g.p_pos = pos_vassoura + Vector2(0, 55)
	g._update_pickups()
	ok(g.flying == g.VOO_DURACAO, "pegar a vassoura da o tempo de voo")
	var voo_antes: float = g.flying
	for k in 30:
		g._update_player(1.0 / 60.0)
	ok(g.flying < voo_antes and g.flying > g.VOO_DURACAO - 1.0,
		"tempo de voo diminui voando")
	g.flying = 0.01
	g._update_player(1.0 / 60.0)
	ok(g.flying == 0.0, "voo acaba e devolve o controle (queda normal)")

	# ---------- criar personagem (v4.2) ----------
	g.personagem = {"nome": "Teste", "modelo": 4, "capa": 2, "chapeu": 5,
		"pele": 5, "cabelo": 6, "gema": 3, "acessorio": 2, "criado": true,
		"roupa": 0, "estilo_chapeu": 0}
	g._aplicar_personagem()
	var img_nova: Image = g.tex["mage_idle"].get_image()
	ok(img_nova.get_height() == 320 and img_nova.get_width() > 200,
		"modelo e a foto exata recortada (320px)")
	ok(not g.has_method("_desenhar_mago"), "sem redesenho: foto exata no jogo")
	g._save()
	g.personagem = {"nome": "", "capa": 0, "chapeu": 0, "pele": 0,
		"cabelo": 0, "gema": 0, "acessorio": 0, "criado": false}
	g._load_save()
	ok(str(g.personagem["nome"]) == "Teste" and bool(g.personagem["criado"])
		and int(g.personagem["capa"]) == 2
		and int(g.personagem["acessorio"]) == 2,
		"personagem salva e rele do save")
	# editar: abrir, mudar, voltar sem salvar restaura; salvar persiste
	g._abrir_criar()
	g._mudar_pers("modelo", 1)
	g._fechar_criar(false)
	ok(int(g.personagem["modelo"]) == 4, "voltar sem salvar desfaz a edicao")
	g._abrir_criar()
	g._mudar_pers("modelo", 1)
	g._fechar_criar(true)
	ok(int(g.personagem["modelo"]) == 5, "salvar persiste a edicao")
	# jogar uma fase com o personagem
	g.start_game(0)
	ok(g.state == "play" and g._nome_mago() == "Teste",
		"joga fase com o personagem criado")
	# save antigo sem personagem continua valido
	var cfg_velho := ConfigFile.new()
	cfg_velho.set_value("progresso", "fases_unlocked", 3)
	cfg_velho.save(g.SAVE_PATH)
	g.personagem = {"nome": "", "capa": 0, "chapeu": 0, "pele": 0,
		"cabelo": 0, "gema": 0, "acessorio": 0, "criado": false}
	g._load_save()
	ok(not bool(g.personagem["criado"]) and g.unlocked == 3,
		"save antigo sem personagem carrega com visual padrao")
	g.personagem = pers_salvo
	g._aplicar_personagem()

	# ---------- v4.4: rebalanceamento, criaturas, dificuldade, idioma ----------
	ok(g.VERSAO == "v4.4.0", "versao v4.4.0")
	ok(g.CRIATURAS_NOVAS.size() >= 16, "16 criaturas novas (12 + cao/basilisco/dragao/bruxa)")
	var todas_texturas := true
	for tipo_n in g.CRIATURAS_NOVAS:
		if not g.tex_criatura.has(tipo_n):
			todas_texturas = false
	ok(todas_texturas, "todas as criaturas novas tem textura cacheada")
	# cada criatura nova: aparece, ataca/age, morre, fraqueza funciona
	for tipo_n in g.CRIATURAS_NOVAS:
		g.start_game(0)
		g.state = "play"
		g.enemies.clear()
		g.ondas.clear()
		g.p_pos = Vector2(760, g.GROUND_Y)
		g.p_hp = g.p_hp_max
		g._spawn(tipo_n, 950.0, g._y_do_tipo(tipo_n))
		var e_n: Dictionary = g.enemies[g.enemies.size() - 1]
		e_n["cd"] = 0.0
		var pos_antes: Vector2 = e_n["pos"]
		for passo in 90:
			g._update_enemies(1.0 / 30.0)
		var agiu: bool = e_n["pos"].distance_to(pos_antes) > 4.0 \
			or not g.enemy_shots.is_empty() or g.enemies.size() > 1 \
			or str(e_n.get("estado", "")) != "patrulha"
		ok(agiu, "criatura age/ataca: " + tipo_n)
		var fraq: String = str(g.CRIATURAS[tipo_n].get("fraqueza", "varinha"))
		var hp_antes_f: float = e_n["hp"]
		e_n["estado"] = "patrulha"
		g._damage_enemy(e_n, 10.0, Vector2.RIGHT, fraq)
		var dano_fraq: float = hp_antes_f - float(e_n["hp"])
		ok(dano_fraq >= 13.0, "fraqueza funciona: " + tipo_n)
		e_n["hp"] = 5.0
		e_n["reviveu"] = true
		g._damage_enemy(e_n, 50.0, Vector2.RIGHT, "luz")
		ok(bool(e_n.get("morto", false)), "criatura morre: " + tipo_n)
	# esqueleto revive uma vez (exceto Luz)
	g.start_game(30)
	g.state = "play"
	g.enemies.clear()
	g._spawn("esqueleto", 900.0, g.GROUND_Y)
	var e_esq: Dictionary = g.enemies[g.enemies.size() - 1]
	e_esq["hp"] = 5.0
	g._damage_enemy(e_esq, 50.0, Vector2.RIGHT, "varinha")
	ok(not bool(e_esq.get("morto", false)) and str(e_esq["estado"]) == "montando",
		"esqueleto se monta de novo uma vez")
	# basilisco: olhar petrifica quem olha, nao quem vira de costas
	g.start_game(30)
	g.state = "play"
	g.enemies.clear()
	g.p_pos = Vector2(600, g.GROUND_Y)
	g.p_facing = 1
	g.p_crouch = false
	g.flying = 0.0
	g.petrificado_t = 0.0
	g._spawn("basilisco", 1000.0, g.GROUND_Y)
	var e_bas: Dictionary = g.enemies[g.enemies.size() - 1]
	e_bas["estado"] = "preparo"
	e_bas["estado_t"] = 0.01
	g._update_enemies(0.05)
	ok(g.petrificado_t > 0.0, "olhar do basilisco petrifica quem olha")
	g.petrificado_t = 0.0
	g.p_facing = -1
	e_bas["estado"] = "preparo"
	e_bas["estado_t"] = 0.01
	g._update_enemies(0.05)
	ok(g.petrificado_t <= 0.0, "virar de costas evita o olhar do basilisco")
	# vassoura rara + moto com item
	g.unlocked = 75
	var fases_voo := 0
	var fases_moto := 0
	for i in 76:
		g.start_game(i)
		for pk in g.pickups:
			if pk["tipo"] == "vassoura":
				fases_voo += 1
			if pk["tipo"] == "moto":
				fases_moto += 1
				fases_voo += 1
	ok(fases_voo >= 8 and fases_voo <= 32,
		"voo e recompensa em fases especificas (%d/76)" % fases_voo)
	ok(fases_moto >= 2, "moto voadora aparece em fases especificas (%d)" % fases_moto)
	g.start_game(6)
	g.state = "play"
	var pk_moto := {}
	for pk in g.pickups:
		if pk["tipo"] in ["moto", "vassoura"]:
			pk_moto = pk
	if not pk_moto.is_empty():
		g.p_hp = 40.0
		g.p_pos = pk_moto["pos"] + Vector2(0, 55)
		g._update_pickups()
		ok(g.flying > 0.0, "pega veiculo e voa")
		if str(pk_moto["tipo"]) == "moto":
			ok(g.p_hp > 40.0, "item no sidecar da moto cura ao pegar")
		g.flying = 0.01
		g._update_player(0.05)
		ok(g.flying <= 0.0, "tempo de voo acaba (pouso)")
	# itens: pocao/energia/escudo
	g.start_game(0)
	g.state = "play"
	g.p_hp = 40.0
	g.special_meter = 0.0
	g.pickups = [{"tipo": "pocao", "pos": g.p_pos + Vector2(0, -55)},
		{"tipo": "energia", "pos": g.p_pos + Vector2(0, -55)},
		{"tipo": "escudo", "pos": g.p_pos + Vector2(0, -55)}]
	g._update_pickups()
	ok(g.p_hp > 40.0 and g.special_meter >= 25.0 and g.escudo_t > 0.0,
		"itens pocao/energia/escudo funcionam")
	var hp_esc: float = g.p_hp
	g.p_invuln = 0.0
	g._hurt(30.0)
	ok(g.p_hp == hp_esc and g.escudo_t <= 0.0, "escudo absorve um golpe")
	# dificuldade: multiplicadores e troca
	g.opcoes["dificuldade"] = 0
	g._apply_upgrades()
	var vida_facil: float = g.p_hp_max
	g.start_game(0)
	var hp_facil: float = g.boss["hp_max"]
	g.opcoes["dificuldade"] = 2
	g._apply_upgrades()
	g.start_game(0)
	ok(vida_facil > g.p_hp_max and float(g.boss["hp_max"]) > hp_facil * 1.5,
		"dificuldade muda vida e HP do chefao")
	ok(g._recompensa_mult() > 1.5, "dificil paga recompensa maior")
	g.opcoes["dificuldade"] = 1
	g._apply_upgrades()
	# idioma: troca aplica e persiste no save
	g.opcoes["idioma"] = 1
	ok(g._tr("JOGAR") == "PLAY" and g._tr("BLOQUEIO") == "BLOCKED",
		"ingles traduz interface e avisos")
	g.opcoes["idioma"] = 2
	ok(g._tr("JOGAR") == "JUGAR" and g._tr("ABERTO!") == "¡ABIERTO!",
		"espanhol traduz interface e avisos")
	g.opcoes["idioma"] = 0
	ok(g._tr("JOGAR") == "JOGAR", "portugues e o padrao")
	# modelos/roupas/chapeus: troca, salva, rele; antigo some
	for m in 8:
		g._aplicar_modelo(m)
		g._aplicar_personagem()
		ok(g.tex.has("mage_idle") and int(g.personagem["modelo"]) == m,
			"modelo %d aplica" % (m + 1))
	ok(not g.tex.has("mage_original"), "personagem antigo nao existe mais")
	g._aplicar_modelo(6)
	g.personagem["roupa"] = 3
	g.personagem["estilo_chapeu"] = 1
	g._aplicar_personagem()
	g._save()
	var modelo_salvo: int = int(g.personagem["modelo"])
	g.personagem["modelo"] = 0
	g._load_save()
	ok(int(g.personagem["modelo"]) == modelo_salvo
		and int(g.personagem["roupa"]) == 3,
		"modelo/roupa/chapeu salvam e releem")
	# save antigo sem modelo entra no Modelo 1 novo
	var cfg_antigo := ConfigFile.new()
	cfg_antigo.set_value("progresso", "fases_unlocked", 5)
	cfg_antigo.set_value("personagem", "nome", "Velho")
	cfg_antigo.set_value("personagem", "criado", true)
	cfg_antigo.set_value("personagem", "capa", 0)
	cfg_antigo.save(g.SAVE_PATH)
	g._load_save()
	ok(int(g.personagem["modelo"]) == 0 and g.unlocked == 5,
		"save antigo sem modelo entra no Modelo 1 sem perder progresso")
	ok(int(g.opcoes.get("idioma", 0)) == 0
		and int(g.opcoes.get("dificuldade", 1)) == 1,
		"save antigo carrega portugues + medio")
	# magia nasce na ponta da unica varinha em varias direcoes
	g.start_game(0)
	g.state = "play"
	g.p_pos = Vector2(600, g.GROUND_Y)
	g.p_facing = 1
	for dir_t in [Vector2.RIGHT, Vector2(0.3, -1).normalized(),
			Vector2(-1, -0.4).normalized(), Vector2.UP]:
		g.shots.clear()
		g.power_idx = 0
		g.p_shoot_cd = 0.0
		g._shoot(dir_t)
		var ponta: Vector2 = g._ponta_varinha(dir_t)
		ok(not g.shots.is_empty()
			and g.shots[0]["pos"].distance_to(ponta) < 1.0,
			"magia nasce na ponta da varinha " + str(dir_t))
	# defesa opcional completa e recompensa
	g.start_game(0)
	g.state = "play"
	g.defesa = {"x": g.p_pos.x, "ativa": false, "onda": 0, "t": 0.0,
		"feita": false, "tipo": "defesa"}
	g.enemies.clear()
	g._update_defesa(0.1)
	ok(bool(g.defesa.get("ativa", false)), "defesa opcional ativa no circulo")
	var score_antes_def: int = g.score
	for onda_i in 5:
		g.enemies.clear()
		g.defesa["t"] = 0.0
		g._update_defesa(0.1)
	ok(bool(g.defesa.get("feita", false)) and g.score > score_antes_def,
		"defesa vencida paga recompensa sem travar avanco")
	# chefao dragao tem baforada no padrao
	var dragao_ok := false
	for f in g.fases:
		if "Dragão" in str(f["boss"]) and "baforada" in f["padrao"]:
			dragao_ok = true
	ok(dragao_ok, "chefe dragao usa baforada de verdade")
	# som novo
	ok(g.som.tem_efeito("motor") and g.som.tem_efeito("risada")
		and g.som.tem_efeito("uivo") and g.som.tem_efeito("baforada"),
		"sons motor/risada/uivo/baforada existem")

	# restaura o progresso real
	g.unlocked = salvo["unlocked"]
	g.stars = salvo["stars"]
	g.best_score = salvo["best"]
	g.best_time = salvo["best_time"]
	g.segredos = salvo["segredos"]
	g.desafios_done = salvo["desafios"]
	g.upgrades = salvo["up"]
	g.total_crystals = salvo["cristais"]
	g.opcoes = salvo["opcoes"]
	g.eclipse_liberado = salvo["eclipse_lib"]
	g.modo_eclipse = salvo["eclipse"]
	if g.som.has_method("definir_mudo"):
		g.som.definir_mudo(salvo["mudo"])
	g._aplicar_layout_touch()
	g._aplicar_volumes()
	g._save()

	print("RESULTADO: %d/%d passaram, %d falhas" % [total - falhas, total, falhas])
	quit(1 if falhas > 0 else 0)
