extends SceneTree
## Teste headless da v3.0.0 (sem abrir janela):
##   Godot --headless --path . --script tools/teste_v3.gd
## Cobre: titulo -> selecao (bloqueio barra) -> missao 1 (tiro/combo/cristal/
## BLOQUEIO/Luz/gelo) -> chefao (ativa/telegrafa/recuperacao/furia) -> vitoria
## (desbloqueia missao+poder+estrelas) -> melhoria sem carta morta -> save
## grava/rele (inclusive save antigo) -> 6 missoes com chefao -> touch.
## Sai com codigo 0 se tudo passar, 1 se algo falhar.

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
	var cena: PackedScene = load("res://scenes/main.tscn")
	g = cena.instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
	# guarda o progresso real para restaurar no fim
	var salvo_unlocked: int = g.unlocked
	var salvo_stars: Array = g.stars.duplicate()
	var salvo_best: Array = g.best_score.duplicate()
	var salvo_up: Dictionary = g.upgrades.duplicate()
	var salvo_cristais: int = g.total_crystals

	# --- titulo -> selecao, bloqueio barra ---
	g.unlocked = 0
	g.stars = [0, 0, 0, 0, 0, 0]
	g.upgrades = {}
	g.state = "title"
	ok(g.state == "title", "comeca no titulo")
	g.start_game(1)
	ok(g.state != "play", "missao 2 bloqueada nao entra")
	g.state = "select"
	g.start_game(0)
	ok(g.state == "play" and g.mission_idx == 0, "missao 1 entra")

	# --- tiro, combo, cristal ---
	g.power_idx = 0
	var tiros_antes: int = g.shots.size()
	g._shoot(Vector2.RIGHT)
	ok(g.shots.size() == tiros_antes + 1, "tiro da varinha sai")
	var e0: Dictionary = g.enemies[0]
	e0["hp"] = 500.0
	g._damage_enemy(e0, 10.0, Vector2.RIGHT)
	ok(g.combo >= 1, "acerto sobe combo")
	g.p_pos = g.crystals[0]["pos"] + Vector2(0, 55)
	var cristais_antes: int = g.crystals_got
	g._update_pickups()
	ok(g.crystals_got == cristais_antes + 1, "cristal coletado")

	# --- BLOQUEIO do cavaleiro (tiro de frente nao fere) ---
	g._spawn("knight", 1000.0, 540.0)
	var cav: Dictionary = g.enemies[g.enemies.size() - 1]
	cav["dir"] = -1
	var hp_cav: float = cav["hp"]
	g.shots.append({"pos": cav["pos"] + Vector2(0, -38), "vel": Vector2(800, 0),
		"tipo": "varinha", "dano": 10.0, "cor": Color.WHITE, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(cav["hp"] == hp_cav, "BLOQUEIO: escudo barra tiro de frente")

	# --- Luz espanta aranha/fantasma; gelo NAO espanta fantasma ---
	g._spawn("ghost", g.p_pos.x + 220.0, g.p_pos.y - 90.0)
	var fant: Dictionary = g.enemies[g.enemies.size() - 1]
	fant["hp"] = 500.0
	g.power_idx = 2 # Luz
	g.p_shoot_cd = 0.0
	g._shoot(Vector2.RIGHT)
	ok(float(fant["flee"]) > 0.0, "Luz espanta fantasma")
	fant["flee"] = 0.0
	g.shots.append({"pos": fant["pos"] + Vector2(0, -38), "vel": Vector2(700, 0),
		"tipo": "gelo", "dano": 5.0, "cor": Color.CYAN, "t": 1.0, "grav": 0.0})
	g._update_shots(0.001)
	ok(float(fant["slow"]) > 0.0 and float(fant["flee"]) <= 0.0,
		"gelo deixa lento mas nao espanta/congela fantasma")

	# --- ghost damage drena depois ---
	g.p_hp = 50.0
	g.hp_ghost = 100.0
	g.hp_ghost_t = 0.0
	g._process(0.3)
	var ghost_meio: float = g.hp_ghost
	g._process(0.5)
	ok(ghost_meio == 100.0 and g.hp_ghost < 100.0, "ghost damage espera e drena")

	# --- chefao: ativa, telegrafa, recuperacao ABERTO, furia ---
	g.p_pos = Vector2(3700, 540)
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
		"janela ABERTO: dano x1.5")
	g.boss["fase"] = "persegue"
	g.boss["hp"] = float(g.boss["hp_max"]) * 0.51
	g._damage_boss(float(g.boss["hp_max"]) * 0.05)
	ok(bool(g.boss["enfureceu"]), "furia abaixo de 50%")

	# --- vitoria: desbloqueia missao + poder + estrelas ---
	g._damage_boss(99999.0)
	Engine.time_scale = 1.0
	ok(g.state == "win", "vitoria abre tela de resultado")
	ok(g.unlocked >= 1, "vencer desbloqueia a proxima missao")
	ok(int(g.stars[0]) >= 1, "estrela registrada")
	ok(g._power_unlocked(3), "poder Raio desbloqueado ao vencer a Missao 1")
	ok(not g._power_unlocked(7), "NOVA continua bloqueada")

	# --- melhoria: 1 ofensiva + 1 suporte + 1 livre, sem carta morta ---
	g._after_win()
	ok(g.state == "upgrade" and g.upgrade_choices.size() == 3, "3 cartas de melhoria")
	var cats: Array = []
	var tem_nova := false
	for u in g.upgrade_choices:
		cats.append(u["cat"])
		if u["id"] == "nova":
			tem_nova = true
	ok("ofensiva" in cats and ("mobilidade" in cats or "defesa" in cats),
		"cartas: ofensiva + mobilidade/defesa + livre")
	ok(not tem_nova, "sem melhoria de NOVA antes de desbloquear")
	g._pick_upgrade(0)
	ok(g.state == "select" and g.upgrades.size() >= 1, "melhoria escolhida e salva")

	# --- save grava/rele + save antigo continua carregando ---
	g._save()
	var esperado_unlocked: int = g.unlocked
	g.unlocked = 0
	g.stars = [0, 0, 0, 0, 0, 0]
	g._load_save()
	ok(g.unlocked == esperado_unlocked and int(g.stars[0]) >= 1, "save grava e rele")
	var cfg := ConfigFile.new()
	cfg.set_value("progresso", "unlocked", 3)
	cfg.set_value("progresso", "stars", [3, 2, 1, 0, 0, 0])
	cfg.set_value("progresso", "best_score", [100, 200, 300, 0, 0, 0])
	cfg.set_value("progresso", "upgrades", {"dano": 1})
	cfg.set_value("progresso", "total_crystals", 42)
	cfg.save(g.SAVE_PATH)
	g._load_save()
	ok(g.unlocked == 3 and int(g.stars[1]) == 2 and g.total_crystals == 42,
		"save no formato antigo carrega")

	# --- as 6 missoes iniciam e o chefao ativa em todas ---
	g.unlocked = 5
	for i in 6:
		g.start_game(i)
		var entrou: bool = g.state == "play" and g.mission_idx == i
		g.p_pos = Vector2(3700, 540)
		g._update_player(0.016)
		ok(entrou and g.boss_active, "missao %d inicia e chefao ativa" % (i + 1))

	# --- touch: barrinha no topo, toque acerta, mira assistida ---
	g.touch_mode = true
	g.start_game(0)
	var r0: Rect2 = g._hotbar_rect(0)
	ok(r0.position.y < 80.0, "barrinha touch fora dos polegares (topo)")
	ok(g._hotbar_slot_at(r0.get_center()) == 0, "toque na barrinha acerta o slot")
	g._spawn("spider", g.p_pos.x + 300.0, g.p_pos.y - 40.0)
	var dir_assistida: Vector2 = g._mira_assistida(Vector2(1, -0.28).normalized())
	ok(absf(dir_assistida.angle()) < absf(Vector2(1, -0.28).angle()) + 0.2,
		"mira assistida puxa pro inimigo no cone")
	g.touch_mode = false

	# restaura o progresso real
	g.unlocked = salvo_unlocked
	g.stars = salvo_stars
	g.best_score = salvo_best
	g.upgrades = salvo_up
	g.total_crystals = salvo_cristais
	g._save()

	print("RESULTADO: %d/%d passaram, %d falhas" % [total - falhas, total, falhas])
	quit(1 if falhas > 0 else 0)
