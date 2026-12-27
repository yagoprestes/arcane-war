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
const Powers = preload("res://scripts/powers.gd")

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
	g.enemies.clear() # isola: nenhum outro bicho intercepta o tiro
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
	# flee aqui e o da Luz (3s); gelo nao pode renovar a fuga
	ok(float(fant["slow"]) > 0.0 and float(fant["flee"]) <= 3.0,
		"gelo deixa lento mas nao espanta/congela fantasma")

	# onda roteirizada por gatilho (fase 7: a fase 1 nao tem onda, v4.5.2)
	g.modo_testador = true
	g.start_game(6)
	var inimigos_antes: int = g.enemies.size()
	g.p_pos = Vector2(float(g.ondas[0]["gatilho"]) + 10.0, 540)
	g._update_player(0.016)
	ok(g.enemies.size() > inimigos_antes, "onda surge ao cruzar o gatilho (sem trava)")
	g.modo_testador = false
	g.start_game(0)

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
	ok(g.VERSAO == "v4.6.4", "versao v4.6.4")
	ok(g.CRIATURAS_NOVAS.size() >= 16, "16 criaturas novas (12 + cao/basilisco/dragao/bruxa)")
	var todas_texturas := true
	for tipo_n in g.CRIATURAS_NOVAS:
		if not g.SPRITE_INIMIGO.has(tipo_n):
			todas_texturas = false
	ok(todas_texturas, "v462 todas as criaturas novas tem sprite pronto")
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
	for m in 14:
		g._aplicar_modelo(m)
		g._aplicar_personagem()
		ok(g.tex.has("mage_idle") and int(g.personagem["modelo"]) == m,
			"modelo %d aplica" % (m + 1))
	ok(not g.tex.has("mage_original"), "personagem antigo nao existe mais")
	# v4.6.1: 14 modelos com sprite pronto + ataque curto (2 quadros)
	ok(g.PERS_MODELOS.size() == 14 and g.MODELO_SPRITE.size() == 14,
		"14 modelos de personagem")
	for nome_spr in g.MODELO_SPRITE:
		ok(g.SpritesProntos.DADOS.has(nome_spr),
			"sprite do modelo existe: " + str(nome_spr))
	ok(g.ATAQUE_CURTO["mago"].size() == 2
		and g.ATAQUE_CURTO["maga"].size() == 2,
		"ataque curto usa so 2 quadros")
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

	# ---- v4.5.0: expressao, braco, pes, testador, fundos, homem-peixe ----
	g.start_game(0)
	g.state = "play"
	g.time = 0.05
	g.expr_t = 0.0; g.tiro_t = 0.0; g.flying = 0.0
	ok(g._expressao_atual() == "piscar", "v45 personagem pisca")
	g.time = 1.0
	g.p_hp = g.p_hp_max; g.p_invuln = 0.0; g.escudo_t = 0.0
	g._hurt(5.0)
	ok(g._expressao_atual() == "dor", "v45 dano muda expressao p/ dor")
	g.expr_t = 0.0; g.p_invuln = 0.0
	g.power_idx = 0; g.p_shoot_cd = 0.0; g.shots.clear()
	g._shoot(Vector2.RIGHT)
	ok(g._expressao_atual() == "esforco" and g.recuo_t > 0.0,
		"v45 atirar = esforco + recuo do braco")
	g.state = "win"
	ok(g._expressao_atual() == "feliz", "v45 vitoria = alegria")
	g.state = "play"; g.tiro_t = 0.0; g.expr_t = 0.0
	# braco acompanha a mira e projetil nasce na gema girada
	var ang_cima: float = g._angulo_mira_braco(Vector2(0.2, -1).normalized())
	var ang_baixo: float = g._angulo_mira_braco(Vector2(0.2, 1).normalized())
	ok(ang_cima > 1.0 and ang_baixo < -0.9, "v45 angulo do braco acompanha mira cima/baixo")
	for dir_t in [Vector2.RIGHT, Vector2.UP, Vector2(0.7, 0.7).normalized(),
			Vector2(-1, -0.3).normalized()]:
		g.p_facing = 1 if dir_t.x >= 0 else -1
		g.shots.clear(); g.power_idx = 0; g.p_shoot_cd = 0.0
		g._shoot(dir_t)
		ok(not g.shots.is_empty() and g.shots[0]["pos"].distance_to(
			g._ponta_varinha(dir_t)) < 1.0,
			"v45 projetil nasce na gema girada " + str(dir_t))
	# estados de animacao das pernas
	g.flying = 0.0; g.p_ground = true; g.p_vel = Vector2.ZERO; g.pouso_t = 0.0
	ok(g._estado_animacao() == "parado", "v45 anim parado")
	g.p_vel = Vector2(300, 0)
	ok(g._estado_animacao() == "correndo", "v45 anim correndo")
	g.p_ground = false; g.p_vel = Vector2(0, -400)
	ok(g._estado_animacao() == "pulando", "v45 anim pulando")
	g.p_vel = Vector2(0, 500)
	ok(g._estado_animacao() == "caindo", "v45 anim caindo")
	g.p_ground = true; g.pouso_t = 0.2
	ok(g._estado_animacao() == "pouso", "v45 anim pouso")
	g.flying = 3.0
	ok(g._estado_animacao() == "voando", "v45 anim voando")
	g.flying = 0.0; g.pouso_t = 0.0
	# camadas dos 8 modelos geram sem erro
	var camadas_ok := true
	for mi in 8:
		var cam: Dictionary = g._camadas_modelo(mi)
		if cam.get("corpo") == null or cam.get("braco") == null \
				or cam.get("perna0") == null or cam.get("perna1") == null:
			camadas_ok = false
	ok(camadas_ok, "v45 camadas corpo/braco/pernas nos 8 modelos")
	# modo testador: abre tudo sem falsificar save
	var unlocked_antes: int = g.unlocked
	var estrelas_antes: int = int(g.stars[75])
	g.modo_testador = true
	ok(g._fase_liberada(75) and g._power_unlocked(7),
		"v45 testador libera fase 76 e poderes")
	g.start_game(75)
	ok(g.state == "play" and g.mission_idx == 75, "v45 testador entra na fase 76")
	g.boss_active = true
	g._win_mission()
	ok(g.state == "win" and g.unlocked == unlocked_antes
		and int(g.stars[75]) == estrelas_antes,
		"v45 testador vence sem gravar progresso")
	g.modo_testador = false
	ok(not g._fase_liberada(75) or unlocked_antes >= 75,
		"v45 testador desligado volta a progressao")
	# fundos proprios: 44 fases carregam
	var fundos_ok := 0
	for item in g.FundosFase.DADOS:
		if g._textura_fundo_fase(int(item["fase"])) != null:
			fundos_ok += 1
	ok(fundos_ok == 76, "v45 76/76 fundos de fase carregam (%d)" % fundos_ok)
	# fases submersas + homem-peixe
	ok(bool(g.fases[40].get("submersa", false))
		and bool(g.fases[41].get("submersa", false)),
		"v45 fases 41/42 submersas")
	ok(str(g.fases[41]["boss"]) == "Rei do Lago Negro"
		and "investida_agua" in g.fases[41]["padrao"]
		and "redemoinho" in g.fases[41]["padrao"],
		"v45 Rei do Lago Negro com padrao proprio")
	g.modo_testador = true
	g.start_game(41)
	g.state = "play"
	g.boss_active = true
	g.boss["fase"] = "persegue"
	var hp_antes: float = float(g.boss["hp"])
	g._damage_boss(100.0, "raio")
	var dano_raio: float = hp_antes - float(g.boss["hp"])
	g.boss["hp"] = hp_antes
	g._damage_boss(100.0, "varinha")
	var dano_normal: float = hp_antes - float(g.boss["hp"])
	ok(dano_raio > dano_normal * 1.4, "v45 fraqueza RAIO do homem-peixe")
	for atk in ["investida_agua", "redemoinho", "jato_bolhas", "cauda_onda"]:
		g.boss["ataque"] = atk
		g.boss["fase"] = "telegrafo"
		g.enemy_shots.clear()
		g._boss_attack()
		ok(g.boss["fase"] in ["ataque", "recuperacao"],
			"v45 ataque do homem-peixe: " + atk)
	g.boss["fase"] = "recuperacao"
	g.boss["hp"] = 10.0
	g._damage_boss(100.0, "raio")
	ok(g.state == "win", "v45 homem-peixe morre e vence a fase")
	g.modo_testador = false


	# hipogrifo: fases coerentes, pega, voa, tempo acaba, item coleta
	var fases_hipo := 0
	for f in g.fases:
		if str(f.get("veiculo_fase", "")) == "hipogrifo":
			fases_hipo += 1
	ok(fases_hipo == 4, "v45 hipogrifo em 4 fases (%d)" % fases_hipo)
	g.modo_testador = true
	g.start_game(8) # campo de voo
	g.state = "play"
	var pk_hipo: Dictionary = {}
	for pk in g.pickups:
		if pk["tipo"] == "hipogrifo":
			pk_hipo = pk
	ok(not pk_hipo.is_empty(), "v45 hipogrifo pegavel na fase de voo")
	g.special_meter = 0.0
	g.p_pos = pk_hipo["pos"] + Vector2(0, 55)
	g._update_pickups()
	ok(g.veiculo == "hipogrifo" and g.flying > 0.0 and g.special_meter >= 25.0,
		"v45 montou no hipogrifo voando + item de energia")
	g.flying = 0.01
	g._update_player(0.05)
	ok(g.flying == 0.0, "v45 tempo de voo do hipogrifo acaba (pouso seguro)")
	ok(g.som.tem_efeito("relincho") and g.som.tem_efeito("asas"),
		"v45 sons relincho/asas existem")
	# polvo e demonio de fogo chefes
	ok(str(g.fases[38]["boss"]) == "Polvo do Lago Profundo"
		and str(g.fases[64]["boss"]) == "Demônio da Ponte de Lava",
		"v45 polvo gigante e demonio de fogo sao chefes")
	# fluidez: buffer de tiro e coyote
	g.start_game(0)
	g.state = "play"
	g.tiro_buffer_t = 0.16
	g.p_shoot_cd = 0.0
	g.power_idx = 0
	g.shots.clear()
	g.touch_mode = true
	g.touch_firing = false
	g.touch_aim = Vector2.RIGHT
	g._update_player(0.016)
	ok(not g.shots.is_empty(), "v45 buffer de tiro dispara ao liberar recarga")
	g.touch_mode = false
	g.p_ground = false
	g.p_coyote = 0.12
	g.p_jump_buffer = 0.14
	g.p_vel = Vector2.ZERO
	g._update_player(0.016)
	ok(g.p_vel.y < -500.0, "v45 coyote time + buffer de pulo funcionam")
	g.modo_testador = false

	# HUD medieval + controles mobile + dash (v4.5.0)
	g.modo_testador = true
	g.start_game(0)
	g.state = "play"
	g.touch_mode = true
	g._aplicar_layout_touch()
	var botoes: Array = g._touch_botoes()
	ok(botoes.size() == 5, "v45 mobile tem 5 botoes medievais (pulo/dash/nova/granada/troca)")
	var ids := []
	for b in botoes:
		ids.append(str(b["id"]))
		ok(float(b["r"]) >= 34.0, "v45 botao " + str(b["id"]) + " tem alvo grande p/ dedo")
	ok(ids.has("dash") and ids.has("nova") and ids.has("granada"),
		"v45 botoes dash/nova/granada existem")
	# dash: impulso + invulneravel + recarga barra o spam
	g.p_facing = 1
	g.p_kb = Vector2.ZERO
	g.dash_cd = 0.0
	g.flying = 0.0
	ok(g._tentar_dash() and g.p_kb.x > 700.0 and g.p_invuln > 0.0,
		"v45 dash da impulso e invulnerabilidade curta")
	ok(not g._tentar_dash(), "v45 dash nao spamma (recarga 1,1s)")
	g.dash_cd = 0.0
	g.flying = 5.0
	ok(not g._tentar_dash(), "v45 dash nao funciona voando")
	g.flying = 0.0
	# toque no botao DASH dispara o dash de verdade
	g.dash_cd = 0.0
	g.p_kb = Vector2.ZERO
	var pos_dash := Vector2.ZERO
	for b in g._touch_botoes():
		if str(b["id"]) == "dash":
			pos_dash = b["pos"]
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = pos_dash
	ev.index = 7
	g._handle_touch(ev)
	ok(g.dash_cd > 0.0 and float(g.touch_btn_t.get("dash", 0.0)) > 0.0,
		"v45 toque no DASH dispara e marca estado apertado")
	# toque no TROCAR troca de poder
	var antes: int = g.power_idx
	var pos_troca := Vector2.ZERO
	for b in g._touch_botoes():
		if str(b["id"]) == "troca":
			pos_troca = b["pos"]
	var ev2 := InputEventScreenTouch.new()
	ev2.pressed = true
	ev2.position = pos_troca
	ev2.index = 8
	g._handle_touch(ev2)
	ok(g.power_idx != antes, "v45 toque no TROCAR troca o poder")
	# toque na GRANADA (testador libera) seleciona e agenda o tiro
	g.power_idx = 0
	g.tiro_buffer_t = 0.0
	var pos_gran := Vector2.ZERO
	for b in g._touch_botoes():
		if str(b["id"]) == "granada":
			pos_gran = b["pos"]
	var ev3 := InputEventScreenTouch.new()
	ev3.pressed = true
	ev3.position = pos_gran
	ev3.index = 9
	g._handle_touch(ev3)
	ok(g.power_idx == 6 and g.tiro_buffer_t > 0.0,
		"v45 toque na GRANADA seleciona e joga")
	g.touch_mode = false
	g.modo_testador = false

	# titulo novo animado (interface do Hiago, sem placa de status)
	g.state = "title"
	var tex_tit: Texture2D = g._textura_titulo()
	ok(tex_tit.get_width() == 1152 and tex_tit.get_height() == 648,
		"v45 fundo do titulo carrega 1152x648")
	var botoes_ok := true
	for b in 7:
		var r: Rect2 = g._title_btn_rect(b)
		if r.position.x < 0 or r.position.y < 0 or r.position.x + r.size.x > 1152 \
				or r.position.y + r.size.y > 648 or r.size.y < 40:
			botoes_ok = false
	ok(botoes_ok, "v45 7 botoes do titulo dentro da tela com alvo bom")
	g.title_foco = 0
	var ev_down := InputEventKey.new()
	ev_down.keycode = KEY_DOWN
	ev_down.pressed = true
	g._input(ev_down)
	ok(g.title_foco == 1, "v45 seta pra baixo navega no menu do titulo")
	var ev_up := InputEventKey.new()
	ev_up.keycode = KEY_UP
	ev_up.pressed = true
	g._input(ev_up)
	g._input(ev_up)
	ok(g.title_foco == 6, "v45 seta pra cima da a volta no menu do titulo")
	g.title_foco = 0
	g._ativar_titulo(0)
	ok(g.state == "select", "v45 JOGAR abre a selecao de fases")
	g.state = "title"

	# selecao: fundo grande muda + um clique entra direto
	g.state = "select"
	g.select_mundo = 0
	g.modo_testador = false
	g.unlocked = 2
	g.select_foco = 0
	g._select_bg_para = -1
	g._draw_select()
	ok(g._select_bg_para == 0, "v45 fundo grande da selecao segue a carta")
	g.select_foco = 5
	g._draw_select()
	ok(g._select_bg_para == 5 and g._select_bg_de == 0,
		"v45 fundo grande muda ao selecionar outra carta (bloqueada inclusa)")
	# clica na carta liberada -> tela INICIAR -> aperta INICIAR e joga
	g.state = "select"
	g.select_foco = 0
	g.select_confirm = false
	g.touch_mode = false
	var centro_carta: Vector2 = g._mission_card_rect(1).get_center()
	g._tap(centro_carta)
	ok(g.state == "select" and g.select_confirm and g.select_foco == 1,
		"v45 clique na carta abre a tela INICIAR")
	g._tap(g._iniciar_rect().get_center())
	ok(g.state == "play" and g.mission_idx == 1 and not g.select_confirm,
		"v45 INICIAR entra na fase")
	# VOLTAR fecha a confirmacao sem jogar; Esc tambem
	g.state = "select"
	g.select_confirm = true
	g._tap(g._voltar_confirm_rect().get_center())
	ok(g.state == "select" and not g.select_confirm,
		"v45 VOLTAR volta para a selecao")
	g.select_confirm = true
	var ev_esc := InputEventKey.new()
	ev_esc.keycode = KEY_ESCAPE
	ev_esc.pressed = true
	g._input(ev_esc)
	ok(g.state == "select" and not g.select_confirm,
		"v45 Esc fecha a tela INICIAR")
	# Enter na selecao abre INICIAR; Enter de novo joga
	g.select_foco = 1
	var ev_enter := InputEventKey.new()
	ev_enter.keycode = KEY_ENTER
	ev_enter.pressed = true
	g._input(ev_enter)
	ok(g.select_confirm, "v45 Enter abre a tela INICIAR")
	g._input(ev_enter)
	ok(g.state == "play" and g.mission_idx == 1,
		"v45 Enter na tela INICIAR joga")
	# clique em bloqueada nao entra, so seleciona/mostra motivo
	g.state = "select"
	g.select_foco = 0
	g._tap(g._mission_card_rect(5).get_center())
	ok(g.state == "select" and g.select_foco == 5 and not g.select_confirm,
		"v45 clique em bloqueada nao entra nem abre INICIAR")
	# testador: qualquer carta abre INICIAR e joga
	g.state = "select"
	g.modo_testador = true
	g._tap(g._mission_card_rect(5).get_center())
	ok(g.select_confirm and g.select_foco == 5,
		"v45 testador qualquer carta abre INICIAR")
	g._tap(g._iniciar_rect().get_center())
	ok(g.state == "play" and g.mission_idx == 5,
		"v45 testador INICIAR entra em qualquer fase")
	# fases mais longas: marcos/voo/submersas alongadas com conteudo
	var longas := 0
	var marcos_longos := 0
	for f in fases:
		if float(f.get("fator_longa", 1.0)) > 1.0:
			longas += 1
		if bool(f["marco"]) and float(f["largura"]) > 5000.0:
			marcos_longos += 1
	ok(longas >= 40, "v45 fases alongadas (" + str(longas) + "/76)")
	ok(marcos_longos == 6, "v45 6 marcos longos")
	ok(float(fases[75]["largura"]) > 8000.0, "v45 fase final bem longa")
	ok(float(fases[41]["largura"]) > 6500.0, "v45 submersa longa")
	g.modo_testador = true
	g.start_game(11)
	var ck_ordenado := true
	for i in g.checkpoints_fase.size() - 1:
		if float(g.checkpoints_fase[i]) > float(g.checkpoints_fase[i + 1]):
			ck_ordenado = false
	ok(ck_ordenado and g.checkpoints_fase.size() >= 4,
		"v45 checkpoint extra no meio da fase longa")
	ok(g.enemies.size() >= 18,
		"v45 fase longa com encontros extras (" + str(g.enemies.size()) + ")")
	var itens_meio := 0
	for pk in g.pickups:
		if str(pk["tipo"]) in ["pocao", "energia"] \
				and float(pk["pos"].x) > g.world_w * 0.4 \
				and float(pk["pos"].x) < g.world_w * 0.75:
			itens_meio += 1
	ok(itens_meio >= 2, "v45 suprimento no meio da fase longa")
	g.modo_testador = false
	g.state = "title"

	# alcance definido por poder (v4.5.0)
	g.modo_testador = true
	for i in Powers.LIST.size():
		var pw_t: Dictionary = Powers.LIST[i]
		ok(float(pw_t.get("alcance", 0)) >= 400.0,
			"v45 poder " + str(pw_t["id"]) + " tem alcance definido")
	# mede o alcance real: projétil morre perto do alcance, nao atravessa a fase
	for i in [0, 1, 3, 4, 5]:
		g.start_game(0)
		g.state = "play"
		g.enemies.clear()
		g.ondas.clear()
		g.boss_active = false
		g.p_pos = Vector2(400, g.GROUND_Y)
		g.camera_x = 0.0
		g.power_idx = i
		g.ammo[i] = 99
		g.p_shoot_cd = 0.0
		g.shots.clear()
		g._shoot(Vector2.RIGHT)
		var origem_x: float = g.shots[0]["pos"].x if not g.shots.is_empty() else 400.0
		var ultimo_x := origem_x
		for passo in 240:
			if g.shots.is_empty():
				break
			ultimo_x = g.shots[0]["pos"].x
			g._update_shots(1.0 / 60.0)
		var dist_real: float = ultimo_x - origem_x
		var alcance_esperado: float = float(Powers.LIST[i]["alcance"])
		ok(g.shots.is_empty() and dist_real <= alcance_esperado + 30.0
			and dist_real >= alcance_esperado - 90.0,
			"v45 alcance real " + str(Powers.LIST[i]["id"]) + " ~" + str(int(dist_real)) + "px")
	# fundos animados: toda fase tem animacao ativa
	var sem_anim := 0
	var tipos_vistos := {}
	for idx in 76:
		var tipos_f: Array = g._anim_fundo_fase(idx)
		if tipos_f.is_empty():
			sem_anim += 1
		for tipo_f in tipos_f:
			tipos_vistos[str(tipo_f)] = true
	ok(sem_anim == 0, "v45 76/76 fundos com animacao ativa")
	ok(tipos_vistos.size() >= 12,
		"v45 variedade de animacoes de fundo (" + str(tipos_vistos.size()) + " tipos)")
	g.modo_testador = false
	g.state = "title"

	# ---- v4.5.1: distribuicao, estreia e rig ----
	var todas_fases: Array = Levels.fases()
	var mix1: Array = todas_fases[0]["inimigos"]
	var so_basico := true
	for tipo1 in mix1:
		if str(tipo1) not in ["spider", "bat"]:
			so_basico = false
	ok(so_basico, "v451 fase 1 so aranha/morcego: " + str(mix1))
	var estreia := {"lobo_musgo": 1, "ghost": 3, "coruja_eclipse": 4,
		"bruxa_voadora": 7, "knight": 8, "bruxa_mercado": 13,
		"espantalho": 16, "livro_voador": 25, "armadura_oca": 28,
		"basilisco": 31, "esqueleto": 38, "escorpiao_ouro": 41,
		"yeti": 51, "aguia_gelo": 54, "dragao": 57, "cultista": 64,
		"golem_lava": 67, "cao_tres_cabecas": 70}
	var estreia_ok := true
	var estreia_msg := ""
	for idx in 76:
		for tipo_f in todas_fases[idx]["inimigos"]:
			if estreia.has(str(tipo_f)) and idx < int(estreia[str(tipo_f)]):
				estreia_ok = false
				estreia_msg = str(tipo_f) + " na fase " + str(idx + 1)
	ok(estreia_ok, "v451 nenhuma criatura antes da estreia " + estreia_msg)
	g.modo_testador = true
	g.start_game(0)
	var elite_cedo := false
	var mini_cedo := false
	for e1 in g.enemies:
		if bool(e1.get("elite", false)):
			elite_cedo = true
		if bool(e1.get("mini_chefe", false)):
			mini_cedo = true
	ok(not elite_cedo and not mini_cedo, "v451 fase 1 sem elite/mini-chefe")
	ok(g.enemies.size() <= 22,
		"v451 fase 1 pouca quantidade (" + str(g.enemies.size()) + " bichos)")
	g.modo_testador = false
	# rig: gema no cristal (nao na borda do brilho) nos 8 modelos
	var gema_ok := true
	for mi in 8:
		var meta_m: Dictionary = g.PERS_ANIM[mi]
		if float(meta_m["gema"].x) > 0.92 or float(meta_m["gema"].x) < 0.80:
			gema_ok = false
	ok(gema_ok, "v451 gema no cristal nos 8 modelos")
	# inimigos redesenhados: textura de todos os tipos
	var arte_ok := true
	for tipo_a in g.CRIATURAS.keys():
		var spr_a: String = g.SPRITE_INIMIGO.get(str(tipo_a), "")
		if spr_a == "" or g._tex_pronto(spr_a) == null:
			arte_ok = false
	ok(arte_ok, "v462 sprite pronto em TODAS as criaturas (" + str(g.CRIATURAS.size()) + " tipos)")

	# ---- v4.5.2: pressao inicial, modal INICIAR, mao baixa ----
	# curva facil->dificil: totais crescentes e fase 1 ensinando
	var totais_inicio: Array = []
	var pressao_ok := true
	for fi in 6:
		g.modo_testador = true
		g.start_game(fi)
		var n_ondas_fi := 0
		for o_fi in g.ondas:
			n_ondas_fi += int(o_fi["quantos"])
			if bool(o_fi.get("dois_lados", false)):
				pressao_ok = false # sem emboscada dos dois lados no comeco
		totais_inicio.append(g.enemies.size() + n_ondas_fi)
		for e_fi in g.enemies:
			if bool(e_fi.get("elite", false)) or bool(e_fi.get("mini_chefe", false)):
				pressao_ok = false
	ok(totais_inicio[0] <= 6, "v452 fase 1 poucos bichos (" + str(totais_inicio[0]) + ")")
	ok(totais_inicio[0] < totais_inicio[2] and totais_inicio[2] < totais_inicio[5],
		"v452 curva facil->dificil " + str(totais_inicio))
	ok(pressao_ok, "v452 fases 1-6 sem elite/mini/emboscada dos dois lados")
	g.start_game(0)
	ok(g.ondas.is_empty(), "v452 fase 1 sem onda roteirizada")
	# modal INICIAR: seletor atras nao responde a clique/roda/tecla/hover
	g.state = "select"
	g.select_mundo = 0
	g.modo_testador = true
	g.select_foco = 2
	g.select_confirm = true
	g.touch_mode = false
	g._tap(g._mission_card_rect(4).get_center())
	ok(g.select_confirm and g.select_foco == 2 and g.state == "select",
		"v452 modal: clique na carta atras nao troca de fase")
	g._tap(Vector2(80, 600))
	ok(g.select_confirm and g.select_foco == 2,
		"v452 modal: clique fora nao fecha nem trava")
	g._mudar_mundo(1)
	g._mudar_foco(1)
	ok(g.select_mundo == 0 and g.select_foco == 2,
		"v452 modal: roda/setas nao mexem no seletor atras")
	var ev_seta := InputEventKey.new()
	ev_seta.keycode = KEY_RIGHT
	ev_seta.pressed = true
	g._input(ev_seta)
	ok(g.select_confirm and g.select_foco == 2,
		"v452 modal: tecla de seta nao troca a carta")
	g._draw_select()
	ok(g.select_foco == 2, "v452 modal: hover do mouse nao troca o foco atras")
	g._tap(g._iniciar_rect().get_center())
	ok(g.state == "play" and g.mission_idx == 2,
		"v452 modal: INICIAR entra na fase escolhida")
	# mao baixa em repouso, levanta mirando/atirando, desce sozinha
	g.start_game(0)
	g.braco_mira_t = 0.0
	g.braco_blend = 0.0
	g.tiro_t = 0.0
	ok(g._angulo_braco(Vector2(1, -0.6).normalized(), 0.0) < -0.7,
		"v452 mao baixa em repouso mesmo com mira alta")
	ok(g._angulo_braco(Vector2(1, -0.6).normalized(), 1.0) > 0.4,
		"v452 mao levanta na mira ao atirar")
	g._shoot(Vector2.RIGHT)
	ok(g.braco_mira_t > 0.9 and g.braco_blend > 0.8,
		"v452 atirar levanta a mao")
	g.braco_mira_t = 0.0
	g.tiro_t = 0.0
	for passo_b in 40:
		g._process(0.05)
	ok(g.braco_blend < 0.05, "v452 mao desce sozinha depois de atirar")
	g.modo_testador = false

	# v4.6.0: sprites prontos CC0 carregam e mapeiam
	var SpritesProntosT = load("res://scripts/sprites_prontos.gd")
	ok(SpritesProntosT.DADOS.size() == 32, "v462 32 atlas de sprite pronto")
	var atlas_ok := true
	for nome_spr in SpritesProntosT.DADOS:
		var img_spr := Image.new()
		if img_spr.load_png_from_buffer(Marshalls.base64_to_raw(
				str(SpritesProntosT.DADOS[nome_spr]["b64"]))) != OK:
			atlas_ok = false
	ok(atlas_ok, "v46 todos os atlas decodificam")
	ok(g._tex_pronto("mago1") != null and g._tex_pronto("maga2") != null,
		"v46 textura do personagem carrega")
	ok(g.SPRITE_INIMIGO.get("esqueleto", "") == "esqueleto"
		and g.SPRITE_INIMIGO.get("bat", "") == "morcego",
		"v46 inimigos mapeados para sprite pronto")

	# v4.6.2: montaria sentado + agachar de verdade
	g.start_game(2)
	g.state = "play"
	g.flying = 10.0
	g.veiculo = "hipogrifo"
	ok(g._desloc_montado().y == -17.0 and g.tex_hipogrifo != null,
		"v462 hipogrifo: quadril na sela, textura pronta")
	g.veiculo = "moto"
	ok(g._desloc_montado().x > 0.0, "v462 moto: cavaleiro sobre o assento")
	g.veiculo = "vassoura"
	ok(g._desloc_montado().y == -2.0, "v462 vassoura: sentado no cabo")
	g.flying = 0.0
	ok(g._desloc_montado() == Vector2.ZERO, "v462 a pe: sem deslocamento")
	g.p_agacha = 1.0
	g.p_crouch = false
	for passo_a in 40:
		g._process(0.05)
	ok(g.p_agacha < 0.05, "v462 agachar solta suave ao largar o S")

	# v4.6.4: carregamento web blindado contra "unreachable" pos-deploy
	var shell_txt := FileAccess.get_file_as_string("res://shell.html")
	ok(shell_txt.contains("index.pck?v=4.6.4")
		and shell_txt.contains("aw_retry")
		and shell_txt.contains("Recarregar"),
		"v463 shell web: pacote versionado + retry automatico")
	var preset_txt := FileAccess.get_file_as_string("res://export_presets.cfg")
	ok(preset_txt.contains('custom_html_shell="res://shell.html"'),
		"v463 export web usa o shell blindado")

	# v4.6.4: base64 em pedacos de 100 chars virava concatenacao com
	# 1000+ termos e estourava a pilha do WASM ao carregar o script
	# na web ("unreachable" antes do titulo; nativo passava). Pedacos
	# grandes (6000) = no maximo ~21 termos. Trava de regressao:
	for arq_b64 in ["res://scripts/sprites_prontos.gd",
			"res://scripts/fundos_fase.gd", "res://scripts/titulo_fundo.gd"]:
		var txt_b64 := FileAccess.get_file_as_string(arq_b64)
		var maior_seq := 0
		var seq := 0
		for linha_b64 in txt_b64.split("\n"):
			if linha_b64.strip_edges().ends_with("+"):
				seq += 1
				maior_seq = maxi(maior_seq, seq)
			else:
				seq = 0
		ok(maior_seq <= 30, "v464 base64 sem concatenacao profunda: "
			+ arq_b64.get_file() + " (maior sequencia " + str(maior_seq) + ")")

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
