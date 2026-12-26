extends Node2D
## ARCANE WAR - A Guerra dos Magos (Godot 4)
## Acao e plataforma 2D em pixel art: ande, pule, mire e atire.
## PC: mouse mira, botao esquerdo atira. Celular (link /mobile/ ou toque
## na tela): joystick esquerdo anda, joystick direito mira e atira.
## Progressao: so a Missao 1 comeca liberada; vencer desbloqueia a proxima,
## um poder novo e uma melhoria a escolher. Progresso salvo entre sessoes.
## Sem trava de matar todos: avance livre; so o chefao fecha a arena.

const Powers = preload("res://scripts/powers.gd")
const Levels = preload("res://scripts/level_data.gd")
const SomScript = preload("res://scripts/som.gd")

const VIEW_W := 1152.0
const VIEW_H := 648.0
const WORLD_W := 4400.0
const GROUND_Y := 540.0
const GRAVITY := 1900.0
const SAVE_PATH := "user://arcane_war_save.cfg"

var tex := {}
var font: Font
var som: Node
var state := "title" # title | select | play | pause | win | over | upgrade
var mission_idx := 0
var time := 0.0
var camera_x := 0.0
var score := 0
var lives := 3
var checkpoint := Vector2(140, GROUND_Y)

# ---- progresso salvo ----
var unlocked := 0 # maior indice de missao liberada
var stars: Array = [0, 0, 0, 0, 0, 0]
var best_score: Array = [0, 0, 0, 0, 0, 0]
var upgrades := {} # id -> quantidade
var total_crystals := 0

# ---- jogador (pos = centro dos pes) ----
var p_pos := Vector2(140, GROUND_Y)
var p_vel := Vector2.ZERO
var p_hp := 100.0
var p_hp_max := 100.0
var p_facing := 1
var p_ground := true
var p_coyote := 0.0
var p_jump_buffer := 0.0
var p_invuln := 0.0
var p_shoot_cd := 0.0
var p_anim := 0.0
var p_crouch := false
var p_jumps := 0 # pulos usados no ar (pulo duplo)
var flying := 0.0
var special_meter := 35.0
var p_kb := Vector2.ZERO

var power_idx := 0
var ammo: Array = []

# ---- missao atual ----
var mission_time := 0.0
var deaths := 0
var crystals_got := 0
var crystals_total := 0
var secret_got := false
var first_clear := false
var win_stars := 0
var unlocked_now := "" # texto do que a vitoria desbloqueou
var upgrade_choices: Array = []

# ---- combo e juice ----
var combo := 0
var combo_t := 0.0
var combo_best := 0
var shake_t := 0.0
var shake_mag := 0.0
var shake_off := Vector2.ZERO
var hitstop_until := 0

# ---- mundo ----
var platforms: Array = []
var grounds: Array = []
var enemies: Array = []
var shots: Array = []
var enemy_shots: Array = []
var particles: Array = []
var popups: Array = []
var pickups: Array = []
var crystals: Array = []
var beams: Array = []
var corpses: Array = []
var plat_state := {}
var boss := {}
var boss_active := false
var boss_defeated := false
var msg := ""
var msg_t := 0.0
var show_help := false

# ---- toque (celular) ----
var touch_mode := false
var touch_move := 0.0
var touch_aim := Vector2.RIGHT
var touch_firing := false
var touch_jump_held := false
var joy_id := -1
var aim_id := -1
var joy_knob := Vector2.ZERO
var aim_knob := Vector2.ZERO
var joy_center := Vector2(150, VIEW_H - 140)
var aim_center := Vector2(VIEW_W - 150, VIEW_H - 140)
var jump_btn := Vector2(VIEW_W - 315, VIEW_H - 105)

const UPGRADE_POOL := [
	{"id":"vida", "nome":"Coracao Arcano", "desc":"+30 de vida maxima"},
	{"id":"dano", "nome":"Varinha Afiada", "desc":"+18% de dano em tudo"},
	{"id":"pulo_duplo", "nome":"Botas do Vento", "desc":"Pulo duplo no ar"},
	{"id":"regen", "nome":"Sangue de Fenix", "desc":"Regenera vida aos poucos"},
	{"id":"nova", "nome":"Nova Suprema", "desc":"NOVA +50% e medidor enche mais rapido"},
	{"id":"velocidade", "nome":"Manto Leve", "desc":"+12% de velocidade"},
	{"id":"critico", "nome":"Olho do Cacador", "desc":"15% de chance de dano critico x2"},
]

func _ready() -> void:
	randomize()
	var lbl := Label.new()
	add_child(lbl)
	font = lbl.get_theme_default_font()
	lbl.queue_free()
	som = SomScript.new()
	add_child(som)
	var names := ["mage_idle","mage_run1","mage_run2","mage_jump","mage_shoot",
		"spider","boss_spider","boss_knight","boss_guardian","boss_sorcerer",
		"boss_serpent","boss_nyxaroth","ghost","bat1","bat2","knight","broom","ground","platform"]
	for n in names:
		tex[n] = load("res://assets/sprites/" + n + ".png")
	tex["bg_far"] = load("res://assets/backgrounds/bg_far.png")
	tex["bg_near"] = load("res://assets/backgrounds/bg_near.png")
	for bg in ["academia", "vila", "floresta", "ruinas", "montanhas", "fortaleza"]:
		tex["bg_" + bg] = load("res://assets/backgrounds/" + bg + ".png")
	_load_save()
	_detect_touch_mode()
	_apply_upgrades()
	for p in Powers.LIST:
		ammo.append(p["municao"])
	_build_level()

func _detect_touch_mode() -> void:
	# Link /mobile/ (ou ?mobile=1) forca os controles de toque.
	# Fora da web (editor/desktop) nao quebra: so nao detecta nada.
	if OS.has_feature("web"):
		var href: String = str(JavaScriptBridge.eval("window.location.href"))
		if "/mobile" in href or "mobile=1" in href:
			touch_mode = true
			return
	if DisplayServer.is_touchscreen_available():
		touch_mode = true

# ---------------- save ----------------
func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked = clampi(int(cfg.get_value("progresso", "unlocked", 0)), 0, 5)
	var st: Array = cfg.get_value("progresso", "stars", [0, 0, 0, 0, 0, 0])
	var bs: Array = cfg.get_value("progresso", "best_score", [0, 0, 0, 0, 0, 0])
	for i in 6:
		if i < st.size():
			stars[i] = clampi(int(st[i]), 0, 3)
		if i < bs.size():
			best_score[i] = int(bs[i])
	upgrades = cfg.get_value("progresso", "upgrades", {})
	total_crystals = int(cfg.get_value("progresso", "total_crystals", 0))
	som.mudo = bool(cfg.get_value("opcoes", "mudo", false))

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progresso", "unlocked", unlocked)
	cfg.set_value("progresso", "stars", stars)
	cfg.set_value("progresso", "best_score", best_score)
	cfg.set_value("progresso", "upgrades", upgrades)
	cfg.set_value("progresso", "total_crystals", total_crystals)
	cfg.set_value("opcoes", "mudo", som.mudo)
	cfg.save(SAVE_PATH)

func _up(id: String) -> int:
	return int(upgrades.get(id, 0))

func _apply_upgrades() -> void:
	p_hp_max = 100.0 + 30.0 * _up("vida")

func _dano_mult() -> float:
	return 1.0 + 0.18 * _up("dano")

func _power_unlocked(i: int) -> bool:
	var req: int = Powers.LIST[i]["desbloqueio"]
	return req < 0 or unlocked > req

# ---------------- fase ----------------
func _build_level() -> void:
	grounds = [
		Rect2(-100, GROUND_Y, 1250, 140),
		Rect2(1240, GROUND_Y, 980, 140),
		Rect2(2310, GROUND_Y, 1050, 140),
		Rect2(3450, GROUND_Y, 1100, 140),
	]
	var dy: Array = Levels.MISSIONS[mission_idx]["plat_dy"]
	var base_plats := [
		Rect2(520, 430, 190, 18), Rect2(820, 350, 170, 18),
		Rect2(1500, 420, 190, 18), Rect2(1820, 335, 170, 18),
		Rect2(2560, 415, 190, 18), Rect2(2900, 330, 180, 18),
		Rect2(3680, 420, 180, 18), Rect2(4050, 420, 180, 18),
	]
	platforms = [
		Rect2(1130, GROUND_Y - 6, 130, 18),
		Rect2(2200, GROUND_Y - 6, 130, 18),
		Rect2(3340, GROUND_Y - 6, 130, 18),
	]
	for i in base_plats.size():
		var r: Rect2 = base_plats[i]
		platforms.append(Rect2(r.position.x, r.position.y + float(dy[i]), r.size.x, r.size.y))
	enemies.clear()
	var mix: Array = Levels.MISSIONS[mission_idx]["inimigos"]
	var spots := [700.0, 1050.0, 1400.0, 1700.0, 1980.0, 2450.0,
		2750.0, 3050.0, 3250.0, 3400.0, 900.0, 2150.0]
	for i in spots.size():
		var tipo: String = mix[i % mix.size()]
		var y := GROUND_Y
		if tipo == "bat":
			y = 290.0
		elif tipo == "ghost":
			y = 365.0
		_spawn(tipo, spots[i], y)
	pickups = [
		{"tipo":"vida","pos":Vector2(880, 310 + float(dy[1]))},
		{"tipo":"municao","pos":Vector2(1880, 295 + float(dy[3]))},
		{"tipo":"vassoura","pos":Vector2(2620, 375 + float(dy[4]))},
		{"tipo":"vida","pos":Vector2(2960, 290 + float(dy[5]))},
		{"tipo":"municao","pos":Vector2(3740, 380 + float(dy[6]))},
	]
	# cristais: fileiras no caminho + arcos sobre buracos + altos nas plataformas
	crystals.clear()
	var crystal_spots := [
		Vector2(420, 470), Vector2(490, 470), Vector2(560, 470),
		Vector2(615, 385), Vector2(955, 305 + float(dy[1])),
		Vector2(1160, 455), Vector2(1195, 430), Vector2(1230, 455),
		Vector2(1595, 375 + float(dy[2])), Vector2(1905, 290 + float(dy[3])),
		Vector2(2230, 455), Vector2(2265, 430), Vector2(2300, 455),
		Vector2(2655, 370 + float(dy[4])), Vector2(2990, 285 + float(dy[5])),
		Vector2(3300, 470), Vector2(3370, 455), Vector2(3405, 430),
		Vector2(3770, 375 + float(dy[6])), Vector2(4140, 375 + float(dy[7])),
	]
	for pos in crystal_spots:
		crystals.append({"pos":pos, "grande":false, "t":randf() * 6.0})
	var segredo: Vector2 = Levels.MISSIONS[mission_idx]["segredo"]
	crystals.append({"pos":segredo, "grande":true, "t":0.0})
	crystals_total = crystals.size()
	crystals_got = 0
	secret_got = false
	var boss_hp: float = Levels.MISSIONS[mission_idx]["boss_hp"]
	boss = {"pos":Vector2(4120, GROUND_Y), "hp":boss_hp, "hp_max":boss_hp,
		"vel":Vector2.ZERO, "t":0.0, "dir":-1, "ground":true, "hit_t":0.0,
		"fase":"persegue", "ataque":"", "tele_t":0.0, "alvo_x":0.0, "enfureceu":false}
	boss_active = false
	boss_defeated = false

func _spawn(tipo: String, x: float, y: float) -> void:
	var base_hp: float = {"spider":40.0, "ghost":35.0, "bat":25.0, "knight":90.0}[tipo]
	var hp: float = base_hp * float(Levels.MISSIONS[mission_idx]["escala_hp"])
	enemies.append({"tipo":tipo, "pos":Vector2(x, y), "hp":hp, "hp_max":hp,
		"t":randf() * 10.0, "dir":-1, "flee":0.0, "slow":0.0, "base_y":y, "hit_t":0.0})

func start_game(missao: int = 0) -> void:
	mission_idx = clampi(missao, 0, Levels.MISSIONS.size() - 1)
	if mission_idx > unlocked:
		_show_msg("Missao bloqueada! Complete a anterior.")
		som.tocar("sem_municao")
		return
	state = "play"
	_apply_upgrades()
	score = 0
	lives = 3
	p_hp = p_hp_max
	mission_time = 0.0
	deaths = 0
	combo = 0
	combo_t = 0.0
	combo_best = 0
	checkpoint = Vector2(140, GROUND_Y)
	p_pos = checkpoint
	p_vel = Vector2.ZERO
	flying = 0.0
	special_meter = 35.0
	power_idx = 0
	ammo.clear()
	for p in Powers.LIST:
		ammo.append(p["municao"])
	shots.clear()
	enemy_shots.clear()
	particles.clear()
	popups.clear()
	corpses.clear()
	plat_state.clear()
	p_kb = Vector2.ZERO
	_build_level()
	_show_msg(Levels.MISSIONS[mission_idx]["nome"])

func _show_msg(t: String) -> void:
	msg = t
	msg_t = 3.2

func _popup(pos: Vector2, text: String, color: Color, size: int = 34) -> void:
	popups.append({"pos":pos, "text":text, "color":color, "t":0.9, "size":size})

func _burst(pos: Vector2, color: Color, n: int = 14, speed: float = 260.0) -> void:
	for i in n:
		var a := randf() * TAU
		particles.append({"pos":pos, "vel":Vector2(cos(a), sin(a)) * speed * randf_range(0.3, 1.0),
			"t":randf_range(0.3, 0.8), "color":color, "r":randf_range(2.0, 5.0)})

func _shake(mag: float, dur: float = 0.25) -> void:
	shake_mag = maxf(shake_mag, mag)
	shake_t = maxf(shake_t, dur)

func _hitstop(ms: int) -> void:
	hitstop_until = Time.get_ticks_msec() + ms
	Engine.time_scale = 0.08

func _combo_mult() -> float:
	return 1.0 + minf(float(combo) * 0.05, 2.0)

func _add_combo(n: int = 1) -> void:
	combo += n
	combo_t = 3.0
	combo_best = maxi(combo_best, combo)
	if combo in [10, 20, 30, 50]:
		_popup(p_pos + Vector2(0, -190), "COMBO x" + str(combo) + "!",
			Color(1, 0.75, 0.3), 42)
		som.tocar("desbloqueio", 1.0 + combo * 0.01)

# ---------------- entrada ----------------
func _mission_card_rect(i: int) -> Rect2:
	var col := i % 3
	var row := i / 3
	return Rect2(46 + col * 364, 118 + row * 248, 348, 228)

func _hotbar_rect(i: int) -> Rect2:
	var total := Powers.LIST.size() * 68.0
	return Rect2((VIEW_W - total) / 2.0 + i * 68.0, VIEW_H - 84.0, 62, 62)

func _hotbar_slot_at(m: Vector2) -> int:
	for i in Powers.LIST.size():
		if _hotbar_rect(i).has_point(m):
			return i
	return -1

func _select_power(i: int) -> void:
	if _power_unlocked(i):
		power_idx = i
		som.tocar("clique", 1.3, -6.0)
	else:
		var req: int = Powers.LIST[i]["desbloqueio"]
		_popup(p_pos + Vector2(0, -150),
			Powers.LIST[i]["nome"] + ": vença a Missao " + str(req + 1),
			Color(0.85, 0.85, 1), 22)
		som.tocar("sem_municao")

func _cycle_power(dir: int) -> void:
	for passo in Powers.LIST.size():
		power_idx = (power_idx + dir + Powers.LIST.size()) % Powers.LIST.size()
		if _power_unlocked(power_idx):
			return

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		som.ligar_musica()
		var k: int = event.keycode
		if k == KEY_M:
			som.alternar_mudo()
			_save()
			return
		if state == "title" and (k == KEY_ENTER or k == KEY_SPACE):
			state = "select"
			return
		if state == "select":
			if k >= KEY_1 and k <= KEY_6:
				start_game(k - KEY_1)
				return
			if k == KEY_ESCAPE:
				state = "title"
				return
		if state == "win" and k == KEY_ENTER:
			_after_win()
			return
		if state == "over":
			if k == KEY_R or k == KEY_ENTER:
				start_game(mission_idx)
				return
			if k == KEY_ESCAPE:
				state = "select"
				return
		if state == "upgrade" and k >= KEY_1 and k <= KEY_3:
			_pick_upgrade(k - KEY_1)
			return
		if k == KEY_ESCAPE or k == KEY_P:
			if state == "play":
				state = "pause"
			elif state == "pause":
				state = "play"
			return
		if state == "play":
			if k >= KEY_1 and k <= KEY_8:
				_select_power(k - KEY_1)
			if k == KEY_Q:
				_cycle_power(-1)
			if k == KEY_E:
				_cycle_power(1)
			if k == KEY_SPACE or k == KEY_W or k == KEY_UP:
				p_jump_buffer = 0.14
	if event is InputEventMouseButton and event.pressed:
		som.ligar_musica()
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and state == "play":
			_cycle_power(-1)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and state == "play":
			_cycle_power(1)
		if event.button_index == MOUSE_BUTTON_LEFT and not touch_mode:
			_tap(get_global_mouse_position())
	if event is InputEventScreenTouch:
		som.ligar_musica()
		touch_mode = true
		_handle_touch(event)
	if event is InputEventScreenDrag:
		_handle_drag(event)

func _tap(m: Vector2) -> void:
	# clique/toque em menus e botoes (coordenadas de tela)
	if _mute_rect().has_point(m) and state in ["title", "play", "pause", "select"]:
		som.alternar_mudo()
		_save()
		return
	match state:
		"title":
			if show_help:
				show_help = false
				return
			if Rect2(426, 400, 300, 58).has_point(m):
				som.tocar("clique")
				state = "select"
			elif Rect2(426, 472, 300, 50).has_point(m):
				som.tocar("clique")
				show_help = true
		"select":
			for i in Levels.MISSIONS.size():
				if _mission_card_rect(i).has_point(m):
					if i <= unlocked:
						som.tocar("clique")
						start_game(i)
					else:
						som.tocar("sem_municao")
						_show_msg("Bloqueada! Complete a missao anterior.")
					return
		"play":
			var slot := _hotbar_slot_at(m)
			if slot >= 0:
				_select_power(slot)
			elif _pause_rect().has_point(m):
				state = "pause"
		"pause":
			if Rect2(426, 300, 300, 54).has_point(m):
				state = "play"
			elif Rect2(426, 366, 300, 54).has_point(m):
				state = "select"
		"win":
			if Rect2(426, 470, 300, 56).has_point(m):
				_after_win()
		"over":
			if Rect2(426, 400, 300, 56).has_point(m):
				start_game(mission_idx)
			elif Rect2(426, 468, 300, 50).has_point(m):
				state = "select"
		"upgrade":
			for i in upgrade_choices.size():
				if _upgrade_card_rect(i).has_point(m):
					_pick_upgrade(i)
					return

func _mute_rect() -> Rect2:
	return Rect2(VIEW_W - 64, 16, 52, 52) if state == "title" or state == "select" \
		else Rect2(VIEW_W - 64, 48, 52, 40)

func _pause_rect() -> Rect2:
	return Rect2(VIEW_W - 64, 96, 52, 40)

func _upgrade_card_rect(i: int) -> Rect2:
	return Rect2(126 + i * 310, 250, 290, 210)

# ---------------- toque ----------------
func _handle_touch(event: InputEventScreenTouch) -> void:
	var pos := event.position
	if event.pressed:
		if state != "play":
			_tap(pos)
			return
		# durante o jogo: barrinha, pausa e mudo primeiro
		var slot := _hotbar_slot_at(pos)
		if slot >= 0:
			_select_power(slot)
			return
		if _pause_rect().has_point(pos):
			state = "pause"
			return
		if _mute_rect().has_point(pos):
			som.alternar_mudo()
			_save()
			return
		if pos.distance_to(jump_btn) < 62.0:
			touch_jump_held = true
			p_jump_buffer = 0.14
			return
		if pos.x < VIEW_W * 0.42 and joy_id == -1:
			joy_id = event.index
			joy_center = pos
			joy_knob = Vector2.ZERO
		elif pos.x >= VIEW_W * 0.42 and aim_id == -1:
			aim_id = event.index
			aim_center = pos
			aim_knob = Vector2.ZERO
	else:
		if event.index == joy_id:
			joy_id = -1
			touch_move = 0.0
			joy_knob = Vector2.ZERO
			joy_center = Vector2(150, VIEW_H - 140)
		if event.index == aim_id:
			aim_id = -1
			touch_firing = false
			aim_knob = Vector2.ZERO
			aim_center = Vector2(VIEW_W - 150, VIEW_H - 140)
		if pos.distance_to(jump_btn) < 80.0:
			touch_jump_held = false

func _handle_drag(event: InputEventScreenDrag) -> void:
	if state != "play":
		return
	if event.index == joy_id:
		var d: Vector2 = event.position - joy_center
		joy_knob = d.limit_length(58.0)
		touch_move = clampf(d.x / 58.0, -1.0, 1.0)
		if absf(touch_move) < 0.18:
			touch_move = 0.0
	elif event.index == aim_id:
		var d2: Vector2 = event.position - aim_center
		aim_knob = d2.limit_length(58.0)
		if d2.length() > 16.0:
			touch_aim = d2.normalized()
			touch_firing = d2.length() > 26.0
		else:
			touch_firing = false

# ---------------- atualizacao ----------------
func _process(delta: float) -> void:
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= hitstop_until:
		Engine.time_scale = 1.0
	time += delta
	if msg_t > 0.0:
		msg_t -= delta
	if shake_t > 0.0:
		shake_t -= delta
		var m: float = shake_mag * clampf(shake_t / 0.25, 0.0, 1.0)
		shake_off = Vector2(randf_range(-m, m), randf_range(-m, m) * 0.7)
		if shake_t <= 0.0:
			shake_mag = 0.0
			shake_off = Vector2.ZERO
	if state == "play":
		mission_time += delta
		if combo_t > 0.0:
			combo_t -= delta
			if combo_t <= 0.0:
				combo = 0
		_update_player(delta)
		_update_enemies(delta)
		_update_shots(delta)
		_update_boss(delta)
		_update_pickups()
	camera_x = clamp(p_pos.x - VIEW_W * 0.42, 0.0, WORLD_W - VIEW_W)
	for arr in [particles, popups, beams]:
		for i in range(arr.size() - 1, -1, -1):
			arr[i]["t"] -= delta
			if arr[i]["t"] <= 0.0:
				arr.remove_at(i)
	for pt in particles:
		pt["vel"].y += 1150.0 * delta
		pt["pos"] += pt["vel"] * delta
		if pt["pos"].y > GROUND_Y - 2.0 and pt["vel"].y > 0.0:
			pt["pos"].y = GROUND_Y - 2.0
			pt["vel"].y *= -0.42
			pt["vel"].x *= 0.7
	for i in range(corpses.size() - 1, -1, -1):
		var c: Dictionary = corpses[i]
		c["t"] -= delta
		c["vel"].y += 1900.0 * delta
		c["pos"] += c["vel"] * delta
		c["rot"] += c["spin"] * delta
		if c["pos"].y >= GROUND_Y and c["vel"].y > 0.0:
			c["pos"].y = GROUND_Y
			c["vel"].y *= -0.35
			c["vel"].x *= 0.55
			c["spin"] *= 0.4
		if c["t"] <= 0.0:
			corpses.remove_at(i)
	for pp in popups:
		pp["pos"].y -= 55.0 * delta
	queue_redraw()

func _jump_held() -> bool:
	return Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) \
		or Input.is_key_pressed(KEY_UP) or touch_jump_held

func _update_player(delta: float) -> void:
	p_anim += delta
	p_shoot_cd -= delta
	p_invuln -= delta
	p_coyote -= delta
	p_jump_buffer -= delta
	if _up("regen") > 0 and p_hp > 0.0:
		p_hp = minf(p_hp_max, p_hp + 1.4 * _up("regen") * delta)
	var move := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move += 1.0
	if touch_mode and touch_move != 0.0:
		move = touch_move
	p_crouch = (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
		and p_ground and flying <= 0.0
	var speed: float = (340.0 if not p_crouch else 0.0) * (1.0 + 0.12 * _up("velocidade"))
	var gelo: bool = mission_idx == 4 and p_ground and flying <= 0.0
	var accel: float = 520.0 if gelo else (2700.0 if p_ground else 1700.0)
	var fric: float = 320.0 if gelo else (3200.0 if p_ground else 260.0)
	if move != 0.0:
		p_vel.x = move_toward(p_vel.x, move * speed, accel * delta)
	else:
		p_vel.x = move_toward(p_vel.x, 0.0, fric * delta)
	if mission_idx == 4:
		var vento: float = sin(time * 0.7) * 130.0 + sin(time * 2.3) * 45.0
		p_vel.x += vento * (0.35 if p_ground else 1.0) * delta
		if int(time * 14.0) % 3 == 0:
			particles.append({"pos":p_pos + Vector2(-sign(vento) * randf_range(80, 320), -randf_range(10, 190)),
				"vel":Vector2(vento * 2.4, randf_range(-14, 26)), "t":0.7,
				"color":Color(0.9, 0.96, 1.0, 0.8), "r":2.4})
	if move != 0.0:
		p_facing = int(sign(move))
	if flying > 0.0:
		flying -= delta
		var vy := 0.0
		if _jump_held():
			vy -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) \
				or (touch_mode and joy_knob.y > 30.0):
			vy += 1.0
		if touch_mode and joy_knob.y < -30.0:
			vy -= 1.0
		p_vel.y = vy * 300.0
		p_vel.x = move * 400.0
		if int(time * 20.0) % 2 == 0:
			particles.append({"pos":p_pos + Vector2(-p_facing * 40, -46), "vel":Vector2(-p_facing * 60, 30),
				"t":0.5, "color":Color(1, 0.85, 0.4), "r":3.0})
	else:
		var grav: float = GRAVITY
		if p_vel.y > 60.0:
			grav = GRAVITY * 1.45
		elif abs(p_vel.y) <= 130.0 and not p_ground:
			grav = GRAVITY * 0.55
		p_vel.y = min(p_vel.y + grav * delta, 1250.0)
		if not _jump_held() and p_vel.y < -360.0:
			p_vel.y = -360.0
		if p_jump_buffer > 0.0:
			if p_ground or p_coyote > 0.0:
				p_vel.y = -905.0
				p_jump_buffer = 0.0
				p_coyote = 0.0
				p_ground = false
				p_jumps = 1
				som.tocar("pulo", 1.0, -4.0)
				_burst(p_pos, Color(0.85, 0.88, 1.0, 0.8), 7, 130.0)
			elif _up("pulo_duplo") > 0 and p_jumps < 2:
				p_vel.y = -820.0
				p_jump_buffer = 0.0
				p_jumps = 2
				som.tocar("pulo_duplo", 1.0, -4.0)
				_burst(p_pos + Vector2(0, -6), Color(0.7, 0.9, 1.0), 16, 220.0)
	var old_feet := p_pos.y
	var fall_speed: float = p_vel.y
	p_pos += (p_vel + p_kb) * delta
	p_kb = p_kb.move_toward(Vector2.ZERO, 2400.0 * delta)
	p_pos.x = clamp(p_pos.x, 40.0, WORLD_W - 40.0)
	p_pos.y = min(p_pos.y, VIEW_H + 200.0)
	var was_ground := p_ground
	p_ground = false
	if p_vel.y >= 0.0:
		for gi in grounds.size():
			var r: Rect2 = grounds[gi]
			if p_pos.x > r.position.x + 6 and p_pos.x < r.position.x + r.size.x - 6:
				if old_feet <= r.position.y + 14.0 and p_pos.y >= r.position.y:
					p_pos.y = r.position.y
					p_vel.y = 0.0
					p_ground = true
		for pi in platforms.size():
			var r: Rect2 = platforms[pi]
			var st: Dictionary = plat_state.get(pi, {"t":0.0, "quebrada":false, "volta":0.0})
			if st["quebrada"]:
				continue
			if p_pos.x > r.position.x + 6 and p_pos.x < r.position.x + r.size.x - 6:
				if old_feet <= r.position.y + 14.0 and p_pos.y >= r.position.y:
					p_pos.y = r.position.y
					p_vel.y = 0.0
					p_ground = true
					if r.position.y < GROUND_Y - 40.0:
						st["t"] += delta
						if st["t"] > 1.1:
							st["quebrada"] = true
							st["volta"] = 3.5
							st["t"] = 0.0
							p_ground = false
							som.tocar("quebrou")
							_burst(Vector2(r.get_center().x, r.position.y + 8),
								Color(0.75, 0.65, 0.55), 22, 300.0)
							_popup(p_pos + Vector2(0, -150), "QUEBROU!", Color(1, 0.75, 0.45), 28)
					plat_state[pi] = st
	for pi in plat_state.keys():
		var st2: Dictionary = plat_state[pi]
		if st2["quebrada"]:
			st2["volta"] -= delta
			if st2["volta"] <= 0.0:
				st2["quebrada"] = false
				st2["t"] = 0.0
			plat_state[pi] = st2
	if p_ground:
		p_jumps = 0
		if not was_ground and fall_speed > 520.0:
			_burst(p_pos, Color(0.85, 0.86, 0.95, 0.85), 12, 190.0)
	if was_ground and not p_ground and p_vel.y >= 0.0:
		p_coyote = 0.12
	if p_pos.y > VIEW_H + 120.0:
		_hurt(25.0, true)
		if state == "play":
			p_pos = checkpoint
			p_vel = Vector2.ZERO
	for cx in [1500.0, 3000.0, 3550.0]:
		if p_pos.x > cx and checkpoint.x < cx:
			checkpoint = Vector2(cx, GROUND_Y)
			p_hp = minf(p_hp_max, p_hp + 20.0)
			som.tocar("checkpoint")
			_show_msg("Checkpoint! +20 de vida")
			_burst(p_pos + Vector2(0, -70), Color(0.55, 1, 0.7), 18, 240.0)
	# atirar
	if p_shoot_cd <= 0.0 and not p_crouch:
		if touch_mode:
			if touch_firing:
				_shoot(touch_aim)
		else:
			var mouse := get_global_mouse_position()
			var want_shoot := (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
				and _hotbar_slot_at(mouse) < 0 and not _mute_rect().has_point(mouse) \
				and not _pause_rect().has_point(mouse)) or Input.is_key_pressed(KEY_J)
			if want_shoot:
				var origin := p_pos + Vector2(p_facing * 36.0, -88.0)
				var dir: Vector2 = (mouse + Vector2(camera_x, 0)) - origin
				if dir.length() < 8.0:
					dir = Vector2(p_facing, 0)
				_shoot(dir.normalized())
	if p_pos.x > 3620.0 and not boss_active and not boss_defeated:
		boss_active = true
		som.tocar("chefao")
		_shake(7.0, 0.4)
		_show_msg(Levels.MISSIONS[mission_idx]["boss"].to_upper() + "!")

func _shoot(dir: Vector2) -> void:
	var pw: Dictionary = Powers.LIST[power_idx]
	if not _power_unlocked(power_idx):
		_select_power(power_idx)
		p_shoot_cd = 0.3
		return
	if ammo[power_idx] == 0:
		_popup(p_pos + Vector2(0, -130), "SEM MUNICAO", Color(1, 0.6, 0.4), 22)
		som.tocar("sem_municao")
		p_shoot_cd = 0.3
		return
	if pw["id"] == "nova" and special_meter < 100.0:
		_popup(p_pos + Vector2(0, -130), "NOVA " + str(int(special_meter)) + "%", Color(1, 0.85, 0.3), 22)
		som.tocar("sem_municao")
		p_shoot_cd = 0.3
		return
	p_shoot_cd = pw["cd"]
	if ammo[power_idx] > 0:
		ammo[power_idx] -= 1
	var origin := p_pos + Vector2(p_facing * 36.0, -88.0)
	p_facing = 1 if dir.x >= 0.0 else -1
	var dano: float = float(pw["dano"]) * _dano_mult()
	match pw["id"]:
		"luz":
			som.tocar("luz")
			var end := origin + dir * 620.0
			beams.append({"a":origin, "b":end, "t":0.22})
			_burst(end, pw["cor"], 10, 180.0)
			for e in enemies:
				var c: Vector2 = e["pos"] + Vector2(0, -34)
				if _dist_to_segment(c, origin, end) < 70.0:
					_damage_enemy(e, dano, dir)
					if e["tipo"] in ["spider", "ghost"]:
						e["flee"] = 3.0 # luz espanta aranhas e fantasmas!
			if boss_active and _dist_to_segment(boss["pos"] + Vector2(0, -70), origin, end) < 110.0:
				_damage_boss(dano)
		"nova":
			special_meter = 0.0
			som.tocar("nova")
			_shake(11.0, 0.4)
			_hitstop(70)
			var raio_nova: float = 520.0 * (1.0 + 0.25 * _up("nova"))
			_burst(p_pos + Vector2(0, -60), pw["cor"], 80, 640.0)
			_popup(p_pos + Vector2(0, -170), "NOVA ARCANA!", pw["cor"], 44)
			for e in enemies:
				if e["pos"].distance_to(p_pos) < raio_nova:
					_damage_enemy(e, dano * (1.0 + 0.5 * _up("nova")), (e["pos"] - p_pos).normalized())
			if boss_active and boss["pos"].distance_to(p_pos) < raio_nova + 40.0:
				_damage_boss(dano * (1.0 + 0.5 * _up("nova")))
		"granada":
			som.tocar("tiro", 0.7)
			shots.append({"pos":origin, "vel":dir * pw["vel"] + Vector2(0, -330),
				"tipo":"granada", "dano":dano, "cor":pw["cor"], "t":2.6,
				"grav":1250.0, "quiques":1})
		_:
			som.tocar(pw["id"] if pw["id"] in ["fogo", "raio", "gelo"] else "tiro",
				1.0, -3.0 if pw["id"] == "varinha" else 0.0)
			shots.append({"pos":origin, "vel":dir * pw["vel"], "tipo":pw["id"],
				"dano":dano, "cor":pw["cor"], "t":1.4, "grav":0.0})

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 1.0), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _roll_crit(dano: float) -> Array:
	if _up("critico") > 0 and randf() < 0.15:
		return [dano * 2.0, true]
	return [dano, false]

func _damage_enemy(e: Dictionary, dano_base: float, dir: Vector2) -> void:
	if e.get("morto", false):
		return
	var roll := _roll_crit(dano_base)
	var dano: float = roll[0]
	var crit: bool = roll[1]
	e["hp"] -= dano
	e["hit_t"] = 0.12
	var peso: float = 0.3 if e["tipo"] == "knight" else 1.0
	e["kb"] = e.get("kb", Vector2.ZERO) + dir * 300.0 * peso + Vector2(0, -70.0 * peso)
	special_meter = min(100.0, special_meter + 4.0 * (1.0 + 0.4 * _up("nova")))
	_add_combo(1)
	som.tocar("acerto", 1.0 + minf(combo * 0.012, 0.5), -5.0)
	_popup(e["pos"] + Vector2(randf_range(-18, 18), -105),
		("CRIT " if crit else "") + str(int(round(dano))),
		Color(1, 0.85, 0.25) if crit else Color(1, 1, 1), 30 if crit else 21)
	_burst(e["pos"] + Vector2(0, -34), Color(1, 0.8, 0.4), 6, 200.0)
	if e["hp"] <= 0.0:
		e["morto"] = true
		corpses.append({"tipo":e["tipo"], "pos":e["pos"],
			"vel":dir * 460.0 + Vector2(0, -430.0), "rot":0.0,
			"spin":randf_range(-7.0, 7.0), "t":1.5, "dir":e["dir"]})
		var pontos := int(round(100.0 * _combo_mult()))
		score += pontos
		special_meter = min(100.0, special_meter + 10.0)
		som.tocar("morte_inimigo", 1.0, -3.0)
		_shake(2.5, 0.14)
		_burst(e["pos"] + Vector2(0, -34), Color(0.8, 0.6, 1.0), 26, 340.0)
		_popup(e["pos"] + Vector2(0, -140), "+" + str(pontos), Color(1, 0.9, 0.4), 24)

func _damage_boss(dano_base: float) -> void:
	if not boss_active or boss_defeated:
		return
	var roll := _roll_crit(dano_base)
	var dano: float = roll[0]
	boss["hp"] -= dano
	boss["hit_t"] = 0.12
	_add_combo(1)
	som.tocar("acerto", 0.8, -5.0)
	_popup(boss["pos"] + Vector2(randf_range(-50, 50), -215),
		("CRIT " if roll[1] else "") + str(int(round(dano))),
		Color(1, 0.85, 0.25) if roll[1] else Color(1, 1, 1), 30 if roll[1] else 21)
	if boss["ground"]:
		boss["pos"].x += sign(boss["pos"].x - p_pos.x) * 3.0
	special_meter = min(100.0, special_meter + 3.0 * (1.0 + 0.4 * _up("nova")))
	_burst(boss["pos"] + Vector2(randf_range(-60, 60), -70), Color(1, 0.6, 0.3), 8, 260.0)
	if boss["hp"] <= boss["hp_max"] * 0.5 and not boss["enfureceu"] and boss["hp"] > 0.0:
		boss["enfureceu"] = true
		som.tocar("chefao", 1.25)
		_shake(8.0, 0.4)
		_popup(boss["pos"] + Vector2(0, -250), "O CHEFAO ENFURECEU!", Color(1, 0.45, 0.45), 36)
		_burst(boss["pos"] + Vector2(0, -80), Color(1, 0.4, 0.4), 40, 420.0)
	if boss["hp"] <= 0.0:
		_win_mission()

func _win_mission() -> void:
	boss_defeated = true
	boss_active = false
	score += int(round(2000.0 * _combo_mult()))
	som.tocar("explosao")
	som.tocar("vitoria")
	_shake(13.0, 0.55)
	_hitstop(110)
	_burst(boss["pos"] + Vector2(0, -70), Color(1, 0.85, 0.3), 110, 580.0)
	_burst(boss["pos"] + Vector2(0, -70), Color(0.8, 0.6, 1), 60, 420.0)
	# estrelas: 1 por vencer, +1 rapido/sem morrer muito, +1 coletando bem
	win_stars = 1
	var par: float = Levels.MISSIONS[mission_idx]["tempo_par"]
	if mission_time <= par and deaths <= 1:
		win_stars += 1
	if crystals_total > 0 and float(crystals_got) / float(crystals_total) >= 0.7:
		win_stars += 1
	first_clear = stars[mission_idx] == 0
	stars[mission_idx] = maxi(stars[mission_idx], win_stars)
	best_score[mission_idx] = maxi(best_score[mission_idx], score)
	unlocked_now = ""
	if mission_idx == unlocked and mission_idx < 5:
		unlocked = mission_idx + 1
		unlocked_now = "Nova missao liberada: " + Levels.MISSIONS[unlocked]["nome"].split(" - ")[1]
		for i in Powers.LIST.size():
			if int(Powers.LIST[i]["desbloqueio"]) == mission_idx:
				unlocked_now += "\nNovo poder: " + Powers.LIST[i]["nome"] + " (tecla " + Powers.LIST[i]["tecla"] + ")"
		som.tocar("desbloqueio")
	_save()
	msg_t = 0.0
	state = "win"

func _after_win() -> void:
	som.tocar("clique")
	if first_clear:
		# escolha 1 entre 3 melhorias (so na primeira vez que vence a missao)
		var pool: Array = UPGRADE_POOL.duplicate()
		pool.shuffle()
		upgrade_choices = pool.slice(0, 3)
		state = "upgrade"
	else:
		state = "select"

func _pick_upgrade(i: int) -> void:
	if i < 0 or i >= upgrade_choices.size():
		return
	var id: String = upgrade_choices[i]["id"]
	upgrades[id] = _up(id) + 1
	_apply_upgrades()
	_save()
	som.tocar("desbloqueio")
	_show_msg("Melhoria adquirida: " + upgrade_choices[i]["nome"])
	state = "select"

func _hurt(dano: float, ignore_invuln: bool = false) -> void:
	if state != "play":
		return
	if p_invuln > 0.0 and not ignore_invuln:
		return
	p_hp -= dano
	p_invuln = 1.0
	combo = 0
	combo_t = 0.0
	som.tocar("dano")
	_shake(5.0, 0.25)
	if not ignore_invuln:
		p_kb = Vector2(-p_facing * 340.0, -230.0)
	_burst(p_pos + Vector2(0, -60), Color(1, 0.35, 0.35), 12, 260.0)
	if p_hp <= 0.0:
		lives -= 1
		deaths += 1
		if lives < 0:
			som.tocar("derrota")
			state = "over"
		else:
			p_hp = p_hp_max
			p_pos = checkpoint
			p_vel = Vector2.ZERO
			_show_msg("Voce caiu! Vidas restantes: " + str(lives))

func _update_enemies(delta: float) -> void:
	var vel_mult: float = Levels.MISSIONS[mission_idx]["escala_vel"]
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if e.get("morto", false):
			enemies.remove_at(i)
			continue
		e["t"] += delta
		e["hit_t"] -= delta
		e["flee"] -= delta
		e["slow"] -= delta
		var to_player: float = p_pos.x - e["pos"].x
		var dist: float = abs(to_player)
		var dir_sign := 1 if to_player > 0 else -1
		if e["flee"] > 0.0:
			dir_sign = -dir_sign
		e["dir"] = dir_sign
		var sp: float = vel_mult
		if e["slow"] > 0.0:
			sp *= 0.35
		match e["tipo"]:
			"spider":
				if dist < 620.0 or e["flee"] > 0.0:
					e["pos"].x += dir_sign * (150.0 if e["flee"] > 0.0 else 105.0) * sp * delta
				e["pos"].y = GROUND_Y
			"knight":
				if dist < 560.0 and dist > 90.0:
					e["pos"].x += dir_sign * 78.0 * sp * delta
				e["pos"].y = GROUND_Y
			"ghost":
				var target := p_pos + Vector2(0, -70)
				var d: Vector2 = target - (e["pos"] + Vector2(0, -40))
				if d.length() < 640.0:
					var v: Vector2 = d.normalized() * (-150.0 if e["flee"] > 0.0 else 82.0) * sp
					e["pos"] += v * delta
				e["pos"].y += sin(e["t"] * 3.0) * 22.0 * delta
			"bat":
				if dist < 640.0:
					e["pos"].x += dir_sign * 150.0 * sp * delta
					e["pos"].y = e["base_y"] + sin(e["t"] * 5.0) * 46.0
		var kb: Vector2 = e.get("kb", Vector2.ZERO)
		if kb.length() > 4.0:
			e["pos"] += kb * delta
			e["kb"] = kb.move_toward(Vector2.ZERO, 1500.0 * delta)
			if e["tipo"] in ["spider", "knight"]:
				e["pos"].y = min(e["pos"].y, GROUND_Y)
		e["pos"].x = clamp(e["pos"].x, 60.0, WORLD_W - 60.0)
		if (e["pos"] + Vector2(0, -34)).distance_to(p_pos + Vector2(0, -50)) < 58.0:
			_hurt(14.0)

func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s["t"] -= delta
		s["vel"].y += s["grav"] * delta
		s["pos"] += s["vel"] * delta
		var dead: bool = s["t"] <= 0.0 or s["pos"].y > GROUND_Y + 30.0
		if s["tipo"] == "granada" and s["pos"].y >= GROUND_Y - 6.0 and s["vel"].y > 0.0:
			if int(s.get("quiques", 0)) > 0 and not dead:
				s["quiques"] = int(s["quiques"]) - 1
				s["pos"].y = GROUND_Y - 6.0
				s["vel"].y *= -0.45
				s["vel"].x *= 0.65
				_burst(s["pos"], Color(0.9, 0.8, 0.6), 5, 130.0)
			else:
				_explode(s["pos"], s["dano"], 130.0)
				dead = true
		elif s["tipo"] == "granada" and dead:
			_explode(s["pos"], s["dano"], 130.0)
		if not dead:
			for e in enemies:
				if e.get("morto", false):
					continue
				var c: Vector2 = e["pos"] + Vector2(0, -38)
				var radius: float = 52.0 if e["tipo"] == "knight" else 44.0
				if s["pos"].distance_to(c) < radius:
					# escudo do cavaleiro barra tiro vindo da frente: BLOQUEIO!
					if e["tipo"] == "knight" and s["vel"].x * e["dir"] < 0.0 and abs(s["vel"].y) < 420.0:
						_popup(e["pos"] + Vector2(0, -150), "BLOQUEIO", Color(0.65, 0.9, 1.0), 40)
						som.tocar("bloqueio")
						_burst(s["pos"], Color(0.8, 0.92, 1.0), 12, 300.0)
					else:
						if s["tipo"] == "gelo":
							e["slow"] = 2.5
						if s["tipo"] == "explosao":
							_explode(s["pos"], s["dano"], 110.0)
						else:
							_damage_enemy(e, s["dano"], s["vel"].normalized())
					dead = s["tipo"] != "raio"
					break
			if not dead and boss_active:
				if s["pos"].distance_to(boss["pos"] + Vector2(0, -70)) < 105.0:
					if s["tipo"] == "explosao":
						_explode(s["pos"], s["dano"], 110.0)
					else:
						_damage_boss(s["dano"])
					dead = s["tipo"] != "raio"
		if dead:
			shots.remove_at(i)
	for i in range(enemy_shots.size() - 1, -1, -1):
		var s: Dictionary = enemy_shots[i]
		s["t"] -= delta
		s["vel"].y += 500.0 * delta
		s["pos"] += s["vel"] * delta
		if s["pos"].distance_to(p_pos + Vector2(0, -55)) < 42.0:
			_hurt(16.0)
			enemy_shots.remove_at(i)
		elif s["t"] <= 0.0 or s["pos"].y > GROUND_Y + 20.0:
			enemy_shots.remove_at(i)

func _explode(pos: Vector2, dano: float, radius: float) -> void:
	som.tocar("explosao", 1.0, -2.0)
	_shake(6.0, 0.3)
	_hitstop(45)
	_burst(pos, Color(1, 0.55, 0.2), 34, 460.0)
	_burst(pos, Color(1, 0.85, 0.4), 18, 300.0)
	for e in enemies:
		if (e["pos"] + Vector2(0, -34)).distance_to(pos) < radius:
			_damage_enemy(e, dano, (e["pos"] - pos).normalized())
	if boss_active and (boss["pos"] + Vector2(0, -70)).distance_to(pos) < radius + 60.0:
		_damage_boss(dano)

func _update_boss(delta: float) -> void:
	if not boss_active:
		return
	boss["hit_t"] -= delta
	var enfurecido: bool = boss["enfureceu"]
	boss["dir"] = 1 if p_pos.x > boss["pos"].x else -1
	match boss["fase"]:
		"persegue":
			if boss["ground"]:
				boss["pos"].x += boss["dir"] * (118.0 if enfurecido else 78.0) * delta
				boss["t"] += delta
				if boss["t"] > (1.7 if enfurecido else 2.6):
					boss["t"] = 0.0
					# escolhe o ataque e AVISA antes (telegrafo)
					var opcoes := ["salto", "cuspe", "reforcos", "investida"]
					boss["ataque"] = opcoes[randi() % opcoes.size()]
					boss["fase"] = "telegrafo"
					boss["tele_t"] = 0.75 if enfurecido else 0.95
					boss["alvo_x"] = p_pos.x
					som.tocar("telegrafo")
			else:
				_boss_air(delta)
		"telegrafo":
			# parado, tremendo e mostrando onde vai bater: da pra fugir!
			boss["tele_t"] -= delta
			if boss["ataque"] == "salto":
				boss["alvo_x"] = lerpf(boss["alvo_x"], p_pos.x, delta * 1.6)
			if boss["tele_t"] <= 0.0:
				_boss_attack()
		"ataque":
			if boss["ground"]:
				boss["fase"] = "persegue"
				boss["t"] = 0.0
			else:
				_boss_air(delta)
	boss["pos"].x = clamp(boss["pos"].x, 3560.0, WORLD_W - 120.0)
	if (boss["pos"] + Vector2(0, -60)).distance_to(p_pos + Vector2(0, -50)) < 105.0:
		_hurt(20.0)

func _boss_air(delta: float) -> void:
	boss["vel"].y += GRAVITY * delta
	boss["pos"] += boss["vel"] * delta
	if boss["pos"].y >= GROUND_Y:
		boss["pos"].y = GROUND_Y
		boss["ground"] = true
		som.tocar("explosao", 0.7, -4.0)
		_shake(7.0, 0.3)
		_burst(boss["pos"], Color(0.7, 0.6, 0.9), 26, 340.0)
		if abs(p_pos.x - boss["pos"].x) < 160.0 and p_ground:
			_hurt(20.0)

func _boss_attack() -> void:
	var enfurecido: bool = boss["enfureceu"]
	boss["fase"] = "ataque"
	match boss["ataque"]:
		"salto":
			var dx: float = clampf(boss["alvo_x"] - boss["pos"].x, -520.0, 520.0)
			boss["vel"] = Vector2(dx * 1.15, -800.0)
			boss["ground"] = false
		"investida":
			boss["vel"] = Vector2(boss["dir"] * (620.0 if enfurecido else 500.0), -260.0)
			boss["ground"] = false
			som.tocar("chefao", 1.5, -6.0)
		"cuspe":
			var n := 5 if enfurecido else 3
			for k in range(-(n / 2), n / 2 + 1):
				var d: Vector2 = (p_pos + Vector2(0, -60) - (boss["pos"] + Vector2(0, -90))).normalized()
				enemy_shots.append({"pos":boss["pos"] + Vector2(boss["dir"] * 70, -90),
					"vel":d.rotated(k * 0.2) * 450.0, "t":3.0})
			som.tocar("fogo", 0.8)
			boss["fase"] = "persegue"
			boss["t"] = 0.4
		"reforcos":
			var quantos := 2 if enfurecido else 1
			for k in quantos:
				_spawn("spider", boss["pos"].x - 180.0 - k * 90.0, GROUND_Y)
			_popup(boss["pos"] + Vector2(0, -210), "CHAMOU REFORCOS!", Color(1, 0.6, 0.6), 26)
			som.tocar("chefao", 1.3, -6.0)
			boss["fase"] = "persegue"
			boss["t"] = 0.4

func _update_pickups() -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Dictionary = pickups[i]
		if pk["pos"].distance_to(p_pos + Vector2(0, -55)) < 62.0:
			match pk["tipo"]:
				"vida":
					p_hp = minf(p_hp_max, p_hp + 45.0)
					som.tocar("vida")
					_popup(p_pos + Vector2(0, -140), "+VIDA", Color(0.5, 1, 0.6), 28)
				"municao":
					for j in ammo.size():
						if ammo[j] >= 0 and _power_unlocked(j):
							ammo[j] += 15
					som.tocar("coleta", 0.9)
					_popup(p_pos + Vector2(0, -140), "+MUNICAO", Color(1, 0.9, 0.4), 28)
				"vassoura":
					flying = 14.0
					som.tocar("vassoura")
					_popup(p_pos + Vector2(0, -150), "VASSOURA VOADORA!", Color(1, 0.85, 0.3), 34)
					_show_msg("Voando! " + ("Joystick sobe e desce, mire e atire" if touch_mode
						else "W/S sobe e desce, mouse mira e atira"))
			_burst(pk["pos"], Color(1, 0.9, 0.5), 14, 220.0)
			pickups.remove_at(i)
	for i in range(crystals.size() - 1, -1, -1):
		var c: Dictionary = crystals[i]
		c["t"] += 0.016
		if c["pos"].distance_to(p_pos + Vector2(0, -55)) < 58.0:
			crystals_got += 1
			total_crystals += 1
			special_meter = min(100.0, special_meter + (14.0 if c["grande"] else 4.0))
			var pontos := int(round((150.0 if c["grande"] else 25.0) * _combo_mult()))
			score += pontos
			_add_combo(1)
			if c["grande"]:
				secret_got = true
				som.tocar("cristal_grande")
				_popup(c["pos"] + Vector2(0, -60), "SEGREDO! +" + str(pontos), Color(0.65, 0.95, 1), 34)
				_burst(c["pos"], Color(0.65, 0.95, 1), 34, 360.0)
			else:
				som.tocar("coleta", 1.0 + minf(combo * 0.02, 0.6), -4.0)
				_popup(c["pos"] + Vector2(0, -36), "+" + str(pontos), Color(0.65, 0.95, 1), 20)
				_burst(c["pos"], Color(0.65, 0.95, 1), 10, 200.0)
			crystals.remove_at(i)

# ---------------- desenho ----------------
func _draw() -> void:
	draw_set_transform(shake_off, 0, Vector2.ONE)
	_draw_background()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if state == "title":
		_draw_title()
		_draw_mute_btn()
		_draw_portrait_hint()
		return
	if state == "select":
		_draw_select()
		_draw_mute_btn()
		_draw_portrait_hint()
		return
	draw_set_transform(shake_off, 0, Vector2.ONE)
	_draw_world()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_draw_hud()
	if touch_mode and state in ["play", "pause"]:
		_draw_touch_controls()
	if state == "pause":
		_draw_pause()
	elif state == "win":
		_draw_win()
	elif state == "over":
		_draw_over()
	elif state == "upgrade":
		_draw_upgrade()
	if msg_t > 0.0 and state == "play":
		_center_text(msg, 36, Color(1, 0.92, 0.6), -178)
	_draw_portrait_hint()

func _center_text(t: String, size: int, color: Color, dy: float = 0.0) -> void:
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2((VIEW_W - w) / 2.0 + 2, VIEW_H / 2.0 + dy + 2), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.75))
	draw_string(font, Vector2((VIEW_W - w) / 2.0, VIEW_H / 2.0 + dy), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _text_at(t: String, pos: Vector2, size: int, color: Color) -> void:
	draw_string(font, pos + Vector2(2, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		Color(0, 0, 0, 0.75))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _button(r: Rect2, label: String, size: int = 30) -> void:
	var hover := r.has_point(get_global_mouse_position()) and not touch_mode
	draw_rect(r, Color(0.16, 0.12, 0.34, 0.95) if hover else Color(0.09, 0.08, 0.22, 0.95))
	draw_rect(r, Color(1, 0.84, 0.32), false, 3.0)
	var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(r.get_center().x - w / 2.0, r.get_center().y + size * 0.36),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)

func _draw_mute_btn() -> void:
	var r := _mute_rect()
	draw_rect(r, Color(0.09, 0.08, 0.22, 0.9))
	draw_rect(r, Color(0.95, 0.78, 0.35), false, 2.0)
	_text_at("SOM", r.position + Vector2(7, 20), 15, Color.WHITE)
	_text_at("OFF" if som.mudo else "ON", r.position + Vector2(10, 38), 15,
		Color(1, 0.55, 0.55) if som.mudo else Color(0.55, 1, 0.65))

func _draw_portrait_hint() -> void:
	if not touch_mode:
		return
	var win := DisplayServer.window_get_size()
	if win.y > win.x and win.x > 0:
		draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.03, 0.02, 0.1, 0.88))
		_center_text("VIRE O CELULAR", 64, Color(1, 0.84, 0.32), -30)
		_center_text("O jogo e em paisagem (deitado)", 30, Color.WHITE, 30)

func _draw_background() -> void:
	var fundo: String = "academia"
	if state in ["play", "pause", "win", "over", "upgrade"]:
		fundo = Levels.MISSIONS[mission_idx]["fundo"]
	var bg: Texture2D = tex["bg_" + fundo]
	var bw: float = VIEW_H * bg.get_width() / bg.get_height()
	var off: float = -fmod(camera_x * 0.35, bw)
	if state == "title" or state == "select":
		off = -fmod(time * 14.0, bw)
	for k in range(-1, 3):
		var tx: float = off + k * bw
		if k % 2 == 0:
			draw_texture_rect(bg, Rect2(tx, 0, bw, VIEW_H), false)
		else:
			draw_set_transform(Vector2(tx + bw, 0) + shake_off, 0, Vector2(-1, 1))
			draw_texture_rect(bg, Rect2(0, 0, bw, VIEW_H), false)
			draw_set_transform(shake_off, 0, Vector2.ONE)
	draw_rect(Rect2(0, GROUND_Y - 30, VIEW_W, VIEW_H - GROUND_Y + 30),
		Color(0.03, 0.02, 0.09, 0.45))

func _draw_star(center: Vector2, r: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad: float = r if i % 2 == 0 else r * 0.45
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	if filled:
		draw_colored_polygon(pts, Color(1, 0.84, 0.25))
	else:
		draw_colored_polygon(pts, Color(0.25, 0.25, 0.38, 0.9))

func _draw_lock(center: Vector2, s: float) -> void:
	# cadeado desenhado: arco + corpo + buraco da chave
	draw_arc(center + Vector2(0, -s * 0.28), s * 0.42, PI, TAU, 24, Color(0.92, 0.94, 1), s * 0.18)
	draw_rect(Rect2(center - Vector2(s * 0.55, s * 0.3), Vector2(s * 1.1, s * 0.95)),
		Color(0.95, 0.78, 0.3))
	draw_rect(Rect2(center - Vector2(s * 0.55, s * 0.3), Vector2(s * 1.1, s * 0.95)),
		Color(0.45, 0.32, 0.1), false, 3.0)
	draw_circle(center + Vector2(0, s * 0.08), s * 0.16, Color(0.25, 0.18, 0.08))
	draw_rect(Rect2(center + Vector2(-s * 0.07, s * 0.08), Vector2(s * 0.14, s * 0.3)),
		Color(0.25, 0.18, 0.08))

func _draw_select() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.04, 0.03, 0.12, 0.55))
	_center_text("ESCOLHA A MISSAO", 54, Color(1, 0.84, 0.32), -268)
	var total_stars := 0
	for s in stars:
		total_stars += int(s)
	_text_at("Cristais: " + str(total_crystals) + "   Estrelas: " + str(total_stars) + "/18",
		Vector2(46, 92), 22, Color(0.75, 0.95, 1))
	for i in Levels.MISSIONS.size():
		var m: Dictionary = Levels.MISSIONS[i]
		var r := _mission_card_rect(i)
		var locked := i > unlocked
		var hover := r.has_point(get_global_mouse_position()) and not touch_mode and not locked
		draw_texture_rect(tex["bg_" + m["fundo"]], r, false,
			Color(0.32, 0.32, 0.42) if locked else Color.WHITE)
		draw_rect(r, Color(1, 0.84, 0.32) if hover else Color(0.55, 0.5, 0.75),
			false, 4.0 if hover else 2.0)
		if locked:
			draw_rect(r, Color(0.03, 0.02, 0.1, 0.45))
			_draw_lock(r.get_center() + Vector2(0, -34), 52.0)
			var aviso := "Complete a missao anterior"
			var aw: float = font.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string(font, Vector2(r.get_center().x - aw / 2.0, r.get_center().y + 44),
				aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.92, 0.94, 1))
		else:
			for s in 3:
				_draw_star(r.position + Vector2(30 + s * 40, 30), 16.0, s < int(stars[i]))
			if int(best_score[i]) > 0:
				var rec := "Recorde: " + str(int(best_score[i]))
				var rw: float = font.get_string_size(rec, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
				_text_at(rec, Vector2(r.position.x + r.size.x - rw - 12, r.position.y + 36),
					19, Color(1, 0.92, 0.6))
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 58, r.size.x, 58),
			Color(0.05, 0.04, 0.14, 0.88))
		var nome: String = str(i + 1) + ". " + m["nome"].split(" - ")[1]
		draw_string(font, r.position + Vector2(14, r.size.y - 32), nome,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.92, 0.6))
		draw_string(font, r.position + Vector2(14, r.size.y - 8),
			"Chefao: " + m["boss"].split(",")[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
			Color(0.88, 0.9, 1))
	_center_text("Toque num cenario para jogar - missoes com cadeado abrem vencendo a anterior"
		if touch_mode else "Clique num cenario ou aperte 1 a 6 - Esc volta", 23,
		Color(0.88, 0.9, 1), 292)
	if msg_t > 0.0:
		_center_text(msg, 26, Color(1, 0.75, 0.55), -228)

func _sprite(name: String, center_bottom: Vector2, w: float, h: float,
		flip: bool = false, modulate: Color = Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var r := Rect2(center_bottom.x - camera_x - w / 2.0, center_bottom.y - h, w, h)
	if flip:
		draw_set_transform(Vector2(r.position.x + w, r.position.y) + shake_off, 0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(0, 0, w, h), false, modulate)
		draw_set_transform(shake_off, 0, Vector2.ONE)
	else:
		draw_texture_rect(t, r, false, modulate)

func _draw_world() -> void:
	var m: Dictionary = Levels.MISSIONS[mission_idx]
	var topo: Color = m["solo_topo"]
	var corpo: Color = m["solo_corpo"]
	var linha: Color = m["solo_linha"]
	for r in grounds:
		var gr := Rect2(r.position.x - camera_x, r.position.y, r.size.x, r.size.y)
		draw_rect(gr, corpo)
		draw_rect(Rect2(gr.position, Vector2(gr.size.x, 16)), topo)
		draw_rect(Rect2(gr.position, Vector2(gr.size.x, 5)), topo.lightened(0.25))
		var wy: float = r.position.y + 40.0
		while wy < r.position.y + r.size.y:
			draw_line(Vector2(gr.position.x, wy), Vector2(gr.position.x + gr.size.x, wy), linha, 3.0)
			wy += 34.0
		var wx: float = floor(r.position.x / 72.0) * 72.0
		while wx < r.position.x + r.size.x:
			var row: int = int(wx / 72.0) % 2
			draw_line(Vector2(wx - camera_x, r.position.y + 18 + row * 34),
				Vector2(wx - camera_x, r.position.y + 52 + row * 34), linha, 3.0)
			var sx: float = wx + fmod(wx * 0.37, 50.0)
			draw_rect(Rect2(sx - camera_x, r.position.y + 6, 10, 4), topo.lightened(0.35))
			wx += 72.0
	for pi in platforms.size():
		var r: Rect2 = platforms[pi]
		var st: Dictionary = plat_state.get(pi, {"t":0.0, "quebrada":false, "volta":0.0})
		if st["quebrada"]:
			continue
		var treme: float = sin(time * 46.0) * 2.2 * clamp(float(st["t"]), 0.0, 1.0)
		var pr := Rect2(r.position.x - camera_x + treme, r.position.y, r.size.x, 20)
		if r.position.y < GROUND_Y - 40.0:
			for px in [r.position.x + 12.0, r.position.x + r.size.x - 30.0]:
				var pil := Rect2(px - camera_x + treme, r.position.y + 16, 18,
					GROUND_Y - r.position.y - 16)
				draw_rect(pil, corpo.darkened(0.12))
				draw_rect(Rect2(pil.position - Vector2(4, 0), Vector2(26, 10)), corpo.lightened(0.12))
				var ly: float = pil.position.y + 26.0
				while ly < pil.position.y + pil.size.y:
					draw_line(Vector2(pil.position.x, ly),
						Vector2(pil.position.x + pil.size.x, ly), linha, 3.0)
					ly += 30.0
		draw_rect(Rect2(pr.position + Vector2(0, 6), Vector2(pr.size.x, 14)), corpo)
		draw_rect(Rect2(pr.position, Vector2(pr.size.x, 9)), topo)
		draw_rect(Rect2(pr.position, Vector2(pr.size.x, 3)), topo.lightened(0.25))
		draw_rect(Rect2(pr.position + Vector2(0, 17), Vector2(pr.size.x, 3)), linha)
	# cristais (diamantes girando, com brilho)
	for c in crystals:
		var bob := sin(time * 3.4 + c["t"]) * 5.0
		var pos: Vector2 = c["pos"] + Vector2(-camera_x, bob)
		var s: float = 26.0 if c["grande"] else 14.0
		var pulso: float = 0.75 + 0.25 * sin(time * 5.0 + c["t"])
		draw_circle(pos, s * 1.5, Color(0.45, 0.85, 1, 0.20 * pulso))
		var pts := PackedVector2Array([pos + Vector2(0, -s), pos + Vector2(s * 0.62, 0),
			pos + Vector2(0, s), pos + Vector2(-s * 0.62, 0)])
		draw_colored_polygon(pts, Color(0.55, 0.92, 1))
		var pts2 := PackedVector2Array([pos + Vector2(0, -s), pos + Vector2(s * 0.62, 0),
			pos, pos + Vector2(-s * 0.62, 0)])
		draw_colored_polygon(pts2, Color(0.85, 0.98, 1))
		if c["grande"]:
			draw_arc(pos, s * 1.35, time * 2.0, time * 2.0 + TAU * 0.75, 28,
				Color(1, 0.88, 0.4), 3.0)
	# itens
	for pk in pickups:
		var bob := sin(time * 4.0) * 6.0
		var pos: Vector2 = pk["pos"] + Vector2(0, bob)
		if pk["tipo"] == "vassoura":
			_sprite("broom", pos + Vector2(0, 24), 130, 50)
		else:
			var c: Color = Color(0.45, 1, 0.55) if pk["tipo"] == "vida" else Color(1, 0.85, 0.3)
			draw_circle(pos - Vector2(camera_x, 0), 17, c)
			draw_circle(pos - Vector2(camera_x, 0), 12, Color(0.12, 0.1, 0.22))
			var letter: String = "+" if pk["tipo"] == "vida" else "M"
			draw_string(font, pos - Vector2(camera_x + 7, -8), letter,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
	# telegrafo do chefao: mostra onde o ataque vai bater
	if boss_active and boss["fase"] == "telegrafo":
		var pisca: float = 0.45 + 0.4 * sin(time * 22.0)
		_popup_telegrafo(pisca)
	# inimigos
	for e in enemies:
		var flash: Color = Color(2.2, 1.4, 1.4) if e["hit_t"] > 0.0 else Color.WHITE
		var flip: bool = e["dir"] < 0
		match e["tipo"]:
			"spider": _sprite("spider", e["pos"], 142, 96, flip, flash)
			"ghost": _sprite("ghost", e["pos"] + Vector2(0, 8), 110, 134, flip,
				Color(flash.r, flash.g, flash.b, 0.88))
			"bat":
				var fr: String = "bat1" if int(e["t"] * 9.0) % 2 == 0 else "bat2"
				_sprite(fr, e["pos"] + Vector2(0, 30), 124, 74, flip, flash)
			"knight": _sprite("knight", e["pos"], 132, 168, flip, flash)
		if e["hp"] < e["hp_max"]:
			var bw := 64.0
			var bp: Vector2 = e["pos"] - Vector2(camera_x + bw / 2.0, 128 if e["tipo"] == "knight" else 104)
			draw_rect(Rect2(bp, Vector2(bw, 7)), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(bp, Vector2(bw * clamp(e["hp"] / e["hp_max"], 0, 1), 7)),
				Color(0.95, 0.35, 0.4))
	for c in corpses:
		var nome_c: String = {"spider":"spider", "ghost":"ghost", "bat":"bat1", "knight":"knight"}[c["tipo"]]
		var tam: Vector2 = {"spider":Vector2(142, 96), "ghost":Vector2(110, 134),
			"bat":Vector2(124, 74), "knight":Vector2(132, 168)}[c["tipo"]]
		var centro: Vector2 = c["pos"] - Vector2(camera_x, tam.y / 2.0)
		draw_set_transform(centro + shake_off, c["rot"], Vector2.ONE)
		draw_texture_rect(tex[nome_c], Rect2(-tam.x / 2.0, -tam.y / 2.0, tam.x, tam.y),
			false, Color(1, 1, 1, clamp(float(c["t"]), 0.0, 1.0)))
		draw_set_transform(shake_off, 0, Vector2.ONE)
	# boss (flash branco ao apanhar; treme no telegrafo)
	if not boss_defeated:
		var bs: String = Levels.MISSIONS[mission_idx]["boss_sprite"]
		var bpos: Vector2 = boss["pos"]
		if boss_active and boss["fase"] == "telegrafo":
			bpos += Vector2(randf_range(-3, 3), 0)
		var bflash: Color = Color(2.0, 1.5, 1.5) if boss["hit_t"] > 0.0 else Color.WHITE
		if boss["enfureceu"]:
			bflash = Color(bflash.r, bflash.g * 0.82, bflash.b * 0.82)
		_sprite(bs, bpos, 345, 238, boss["dir"] < 0, bflash)
	# jogador
	var blink := p_invuln > 0.0 and int(time * 16.0) % 2 == 0
	if not blink:
		var frame := "mage_idle"
		if flying > 0.0:
			_sprite("broom", p_pos + Vector2(0, 6), 168, 65, p_facing < 0)
			frame = "mage_shoot"
		elif not p_ground:
			frame = "mage_jump"
		elif abs(p_vel.x) > 20.0:
			frame = "mage_run1" if int(p_anim * 10.0) % 2 == 0 else "mage_run2"
		if p_shoot_cd > 0.05:
			frame = "mage_shoot"
		var h: float = 116.0 if p_crouch else 154.0
		_sprite(frame, p_pos, 132, h, p_facing < 0)
	for b in beams:
		draw_line(b["a"] - Vector2(camera_x, 0), b["b"] - Vector2(camera_x, 0),
			Color(1, 0.95, 0.6, 0.9), 13.0)
		draw_line(b["a"] - Vector2(camera_x, 0), b["b"] - Vector2(camera_x, 0),
			Color(1, 1, 1, 0.95), 5.0)
	for s in shots:
		var pos: Vector2 = s["pos"] - Vector2(camera_x, 0)
		draw_circle(pos, 11, Color(s["cor"].r, s["cor"].g, s["cor"].b, 0.35))
		draw_circle(pos, 6, s["cor"])
		draw_circle(pos, 2.5, Color.WHITE)
	for s in enemy_shots:
		var pos: Vector2 = s["pos"] - Vector2(camera_x, 0)
		draw_circle(pos, 9, Color(0.55, 1, 0.45, 0.4))
		draw_circle(pos, 5, Color(0.6, 1, 0.5))
	for pt in particles:
		draw_circle(pt["pos"] - Vector2(camera_x, 0), pt["r"], pt["color"])
	for pp in popups:
		var w: float = font.get_string_size(pp["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, pp["size"]).x
		var pos: Vector2 = pp["pos"] - Vector2(camera_x + w / 2.0, 0)
		draw_string(font, pos + Vector2(2, 2), pp["text"], HORIZONTAL_ALIGNMENT_LEFT, -1,
			pp["size"], Color(0, 0, 0, 0.8))
		draw_string(font, pos, pp["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, pp["size"], pp["color"])
	# mira (ponto que o Hiago gostou): cursor no PC, direcao do joystick no celular
	if state == "play":
		var mira_pos: Vector2
		if touch_mode:
			var origem := p_pos + Vector2(p_facing * 36.0, -88.0)
			mira_pos = origem - Vector2(camera_x, 0) + touch_aim * 150.0
		else:
			mira_pos = get_global_mouse_position()
		draw_arc(mira_pos, 15, 0, TAU, 32, Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(-22, 0), mira_pos + Vector2(-7, 0), Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(7, 0), mira_pos + Vector2(22, 0), Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(0, -22), mira_pos + Vector2(0, -7), Color(1, 0.9, 0.4), 2.5)
		draw_line(mira_pos + Vector2(0, 7), mira_pos + Vector2(0, 22), Color(1, 0.9, 0.4), 2.5)
		draw_circle(mira_pos, 2.5, Color(1, 0.9, 0.4))

func _popup_telegrafo(pisca: float) -> void:
	var cor := Color(1, 0.3, 0.3, pisca)
	match boss["ataque"]:
		"salto":
			var alvo := Vector2(boss["alvo_x"] - camera_x, GROUND_Y)
			draw_circle(alvo, 95, Color(1, 0.25, 0.25, pisca * 0.4))
			draw_arc(alvo, 95, 0, TAU, 40, cor, 4.0)
			_text_at("!", alvo + Vector2(-6, -110), 52, Color(1, 0.4, 0.4))
		"investida":
			var ini: Vector2 = boss["pos"] - Vector2(camera_x, 60)
			var fim: Vector2 = ini + Vector2(boss["dir"] * 560.0, 0)
			draw_line(ini, fim, cor, 26.0)
			_text_at("!", ini + Vector2(-6, -150), 52, Color(1, 0.4, 0.4))
		"cuspe":
			var boca: Vector2 = boss["pos"] - Vector2(camera_x - boss["dir"] * 70, 90)
			draw_circle(boca, 26 + 8 * sin(time * 20.0), Color(0.55, 1, 0.45, pisca))
			_text_at("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(1, 0.4, 0.4))
		"reforcos":
			_text_at("!", boss["pos"] - Vector2(camera_x + 6, 250), 52, Color(1, 0.4, 0.4))

func _fmt_time(seg: float) -> String:
	var s := int(seg)
	return str(s / 60) + ":" + ("%02d" % (s % 60))

func _draw_hud() -> void:
	draw_rect(Rect2(18, 16, 264, 30), Color(0, 0, 0, 0.62))
	draw_rect(Rect2(18, 16, 264, 30), Color(0.95, 0.78, 0.35), false, 2.5)
	draw_rect(Rect2(22, 20, 256 * clamp(p_hp / p_hp_max, 0, 1), 22), Color(0.92, 0.3, 0.38))
	draw_string(font, Vector2(28, 38), "VIDA " + str(int(p_hp)) + "/" + str(int(p_hp_max)),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(font, Vector2(18, 74),
		"Vidas: " + str(max(lives, 0)) + "   Pontos: " + str(score) + "   " + _fmt_time(mission_time),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(font, Vector2(18, 102), Levels.MISSIONS[mission_idx]["nome"],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.9, 1))
	# cristais da missao
	var cpos := Vector2(34, 128)
	var pts := PackedVector2Array([cpos + Vector2(0, -13), cpos + Vector2(8, 0),
		cpos + Vector2(0, 13), cpos + Vector2(-8, 0)])
	draw_colored_polygon(pts, Color(0.55, 0.92, 1))
	draw_string(font, Vector2(50, 136),
		str(crystals_got) + "/" + str(crystals_total) + ("  SEGREDO!" if secret_got else ""),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75, 0.95, 1))
	if flying > 0.0:
		draw_string(font, Vector2(18, 162), "Vassoura: " + str(int(ceil(flying))) + "s",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.88, 0.4))
	# medidor do golpe especial
	draw_rect(Rect2(VIEW_W - 282, 16, 264, 24), Color(0, 0, 0, 0.62))
	draw_rect(Rect2(VIEW_W - 282, 16, 264, 24), Color(0.95, 0.78, 0.35), false, 2.5)
	draw_rect(Rect2(VIEW_W - 278, 20, 256 * special_meter / 100.0, 16), Color(1, 0.82, 0.25))
	draw_string(font, Vector2(VIEW_W - 274, 36), "NOVA " + str(int(special_meter)) + "%",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.15, 0.1, 0.05))
	_draw_mute_btn()
	# botao de pausa (toque e clique)
	var pr := _pause_rect()
	draw_rect(pr, Color(0.09, 0.08, 0.22, 0.9))
	draw_rect(pr, Color(0.95, 0.78, 0.35), false, 2.0)
	draw_rect(Rect2(pr.position + Vector2(15, 9), Vector2(7, 22)), Color.WHITE)
	draw_rect(Rect2(pr.position + Vector2(29, 9), Vector2(7, 22)), Color.WHITE)
	# combo
	if combo >= 3 and state == "play":
		var ct := "COMBO x" + str(combo)
		var cw: float = font.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		var cx := VIEW_W - cw - 24
		_text_at(ct, Vector2(cx, 176), 34, Color(1, 0.78, 0.3))
		draw_rect(Rect2(cx, 186, cw, 7), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(cx, 186, cw * clampf(combo_t / 3.0, 0, 1), 7), Color(1, 0.78, 0.3))
		var mt := "pontos x" + ("%.1f" % _combo_mult())
		var mw: float = font.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_text_at(mt, Vector2(VIEW_W - mw - 24, 216), 19, Color(1, 0.92, 0.65))
	# barra do chefao
	if boss_active:
		var bw := 620.0
		var bp := Vector2((VIEW_W - bw) / 2.0, 52)
		_center_text(Levels.MISSIONS[mission_idx]["boss"].to_upper(), 26, Color(1, 0.6, 0.6), -282)
		draw_rect(Rect2(bp, Vector2(bw, 20)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bp, Vector2(bw, 20)), Color(0.95, 0.78, 0.35), false, 2.5)
		draw_rect(Rect2(bp + Vector2(3, 3), Vector2((bw - 6) * clamp(boss["hp"] / boss["hp_max"], 0, 1), 14)),
			Color(0.85, 0.25, 0.35))
	# barrinha de poderes (bloqueados com cadeado)
	for i in Powers.LIST.size():
		var pw: Dictionary = Powers.LIST[i]
		var r := _hotbar_rect(i)
		var sel := i == power_idx
		var locked := not _power_unlocked(i)
		draw_rect(r, Color(0.08, 0.07, 0.18, 0.88))
		draw_rect(r, Color(1, 0.85, 0.3) if sel else Color(0.55, 0.5, 0.75), false, 3.5 if sel else 2.0)
		if locked:
			_draw_lock(r.get_center() + Vector2(0, -12), 17.0)
		else:
			draw_circle(r.get_center() + Vector2(0, -8), 13, pw["cor"])
			draw_circle(r.get_center() + Vector2(0, -8), 5, Color.WHITE)
		var nome: String = pw["nome"]
		var nw: float = font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, Vector2(r.get_center().x - nw / 2.0, r.position.y + 46), nome,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(0.55, 0.57, 0.7) if locked else (Color.WHITE if sel else Color(0.8, 0.82, 0.95)))
		var ammo_text: String = "inf" if ammo[i] < 0 else str(ammo[i])
		if pw["id"] == "nova":
			ammo_text = str(int(special_meter)) + "%"
		if locked:
			ammo_text = "M" + str(int(pw["desbloqueio"]) + 1)
		var aw: float = font.get_string_size(ammo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, Vector2(r.get_center().x - aw / 2.0, r.position.y + 60), ammo_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.5))
		draw_string(font, r.position + Vector2(5, 16), pw["tecla"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.8, 1))
	# dicas do tutorial na Missao 1
	if mission_idx == 0 and state == "play" and stars[0] == 0:
		var dica := ""
		if p_pos.x < 620.0:
			dica = "Joystick esquerdo anda - botao PULO pula" if touch_mode \
				else "A/D anda - Espaco pula"
		elif p_pos.x < 1150.0:
			dica = "Joystick direito: arraste para mirar e atirar" if touch_mode \
				else "Mouse mira - segure o botao esquerdo para atirar"
		elif p_pos.x < 1750.0:
			dica = "Toque na barrinha para trocar de poder" if touch_mode \
				else "Teclas 1 a 8 (ou roda do mouse) trocam de poder"
		elif p_pos.x < 2400.0:
			dica = "Magia de LUZ espanta aranhas e fantasmas!"
		elif p_pos.x < 3100.0:
			dica = "Pegue cristais e explore as plataformas: tem segredo escondido..."
		if dica != "":
			var dw: float = font.get_string_size(dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_rect(Rect2((VIEW_W - dw) / 2.0 - 16, VIEW_H - 152, dw + 32, 40), Color(0.04, 0.03, 0.12, 0.78))
			draw_rect(Rect2((VIEW_W - dw) / 2.0 - 16, VIEW_H - 152, dw + 32, 40), Color(0.95, 0.78, 0.35), false, 2.0)
			draw_string(font, Vector2((VIEW_W - dw) / 2.0, VIEW_H - 124), dica,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.95, 0.8))

func _draw_touch_controls() -> void:
	# joystick esquerdo (andar)
	draw_circle(joy_center, 72, Color(0.08, 0.08, 0.2, 0.42))
	draw_arc(joy_center, 72, 0, TAU, 40, Color(1, 1, 1, 0.5), 3.0)
	draw_circle(joy_center + joy_knob, 34, Color(0.92, 0.94, 1, 0.55))
	_text_at("ANDAR", joy_center + Vector2(-30, 96), 17, Color(1, 1, 1, 0.85))
	# joystick direito (mirar e atirar)
	draw_circle(aim_center, 72, Color(0.2, 0.08, 0.08, 0.42))
	draw_arc(aim_center, 72, 0, TAU, 40, Color(1, 0.75, 0.45, 0.65), 3.0)
	draw_circle(aim_center + aim_knob, 34,
		Color(1, 0.55, 0.35, 0.75) if touch_firing else Color(1, 0.8, 0.6, 0.55))
	_text_at("MIRAR E ATIRAR", aim_center + Vector2(-62, 96), 17, Color(1, 0.9, 0.8, 0.9))
	# botao de pulo rotulado
	draw_circle(jump_btn, 52, Color(0.1, 0.2, 0.12, 0.5))
	draw_arc(jump_btn, 52, 0, TAU, 40, Color(0.6, 1, 0.7, 0.7), 3.0)
	var pw: float = font.get_string_size("PULO", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_string(font, jump_btn + Vector2(-pw / 2.0, 8), "PULO",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)

func _panel() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.03, 0.02, 0.1, 0.62))

func _draw_pause() -> void:
	_panel()
	_center_text("PAUSA", 64, Color.WHITE, -150)
	_button(Rect2(426, 300, 300, 54), "CONTINUAR")
	_button(Rect2(426, 366, 300, 54), "MISSOES")
	var linhas := [
		"PC: A/D anda - Espaco pula - Mouse mira - Botao esquerdo atira",
		"1 a 8 / Q / E / roda do mouse: troca de poder - M: som - Esc/P: pausa",
		"Celular: joystick esquerdo anda - direito mira e atira - PULO pula",
		"Toque na barrinha para trocar de poder. Luz espanta aranha e fantasma!",
	]
	for i in linhas.size():
		_center_text(linhas[i], 22, Color(0.88, 0.9, 1), 130 + i * 32)

func _draw_win() -> void:
	_panel()
	_center_text("MISSAO COMPLETA!", 62, Color(1, 0.88, 0.35), -190)
	for s in 3:
		_draw_star(Vector2(VIEW_W / 2.0 - 70 + s * 70, 205), 30.0, s < win_stars)
	_center_text("Pontos: " + str(score) + "   Tempo: " + _fmt_time(mission_time)
		+ "   Cristais: " + str(crystals_got) + "/" + str(crystals_total)
		+ ("   Segredo achado!" if secret_got else ""), 27, Color.WHITE, -52)
	_center_text("Combo maximo: x" + str(combo_best) + "   Mortes: " + str(deaths),
		24, Color(0.88, 0.9, 1), -12)
	if unlocked_now != "":
		var linhas := unlocked_now.split("\n")
		for i in linhas.size():
			_center_text(linhas[i], 28, Color(0.6, 1, 0.7), 34 + i * 36)
	if first_clear:
		_center_text("Voce ganhou uma melhoria!", 26, Color(1, 0.92, 0.6), 116)
	_button(Rect2(426, 470, 300, 56), "CONTINUAR")
	_center_text("Enter continua", 20, Color(0.8, 0.84, 1), 222)

func _draw_over() -> void:
	_panel()
	_center_text("GAME OVER", 68, Color(1, 0.45, 0.45), -130)
	_center_text("Pontos: " + str(score) + "   Cristais: " + str(crystals_got)
		+ "/" + str(crystals_total), 27, Color.WHITE, -60)
	_button(Rect2(426, 400, 300, 56), "TENTAR DE NOVO")
	_button(Rect2(426, 468, 300, 50), "MISSOES", 26)
	_center_text("R tenta de novo na hora", 20, Color(0.8, 0.84, 1), 222)

func _draw_upgrade() -> void:
	_panel()
	_center_text("ESCOLHA UMA MELHORIA", 50, Color(1, 0.88, 0.35), -215)
	_center_text("Ela fica salva e vale para todas as missoes", 24, Color(0.88, 0.9, 1), -172)
	for i in upgrade_choices.size():
		var u: Dictionary = upgrade_choices[i]
		var r := _upgrade_card_rect(i)
		var hover := r.has_point(get_global_mouse_position()) and not touch_mode
		draw_rect(r, Color(0.15, 0.12, 0.34, 0.97) if hover else Color(0.09, 0.08, 0.22, 0.97))
		draw_rect(r, Color(1, 0.84, 0.32), false, 3.5 if hover else 2.5)
		_draw_star(r.get_center() + Vector2(0, -58), 26.0, true)
		var nome: String = u["nome"]
		var nw: float = font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		draw_string(font, Vector2(r.get_center().x - nw / 2.0, r.position.y + 128), nome,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(1, 0.92, 0.6))
		var desc: String = u["desc"]
		var dw: float = font.get_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		if dw > r.size.x - 24:
			desc = desc.replace(" ", "\n")
			var linhas := desc.split("\n")
			var metade := ""
			var resto := ""
			for li in linhas.size():
				if li < linhas.size() / 2:
					metade += linhas[li] + " "
				else:
					resto += linhas[li] + " "
			var mw: float = font.get_string_size(metade, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var rw: float = font.get_string_size(resto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(font, Vector2(r.get_center().x - mw / 2.0, r.position.y + 160), metade,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
			draw_string(font, Vector2(r.get_center().x - rw / 2.0, r.position.y + 186), resto,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		else:
			draw_string(font, Vector2(r.get_center().x - dw / 2.0, r.position.y + 164), desc,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		if _up(u["id"]) > 0:
			_text_at("Voce ja tem x" + str(_up(u["id"])), r.position + Vector2(14, 28),
				18, Color(0.75, 0.95, 1))
	_center_text("Toque numa carta ou aperte 1, 2 ou 3", 22, Color(0.88, 0.9, 1), 252)

func _draw_title() -> void:
	for k in 3:
		var x := fmod(time * (55.0 + k * 18.0) + k * 420.0, VIEW_W + 260.0) - 130.0
		var y := 105.0 + k * 44.0 + sin(time * 2.0 + k) * 9.0
		draw_texture_rect(tex["broom"], Rect2(x, y, 96, 37), false, Color(0.05, 0.04, 0.12, 0.92))
		draw_texture_rect(tex["mage_idle"], Rect2(x + 22, y - 52, 52, 60), false,
			Color(0.05, 0.04, 0.12, 0.92))
	for k in 26:
		var x := fmod(k * 173.0 + time * 24.0, VIEW_W)
		var y := fmod(k * 97.0 - time * 17.0, VIEW_H)
		draw_circle(Vector2(x, y), 2.2, Color(1, 0.88, 0.45, 0.75))
	_center_text("ARCANE WAR", 96, Color(1, 0.84, 0.32), -128)
	_center_text("- A GUERRA DOS MAGOS -", 34, Color(0.92, 0.9, 1), -72)
	if unlocked > 0 or total_crystals > 0:
		var total_stars := 0
		for s in stars:
			total_stars += int(s)
		_center_text("Progresso: " + str(unlocked + 1) + "/6 missoes liberadas - "
			+ str(total_stars) + "/18 estrelas - " + str(total_crystals) + " cristais",
			23, Color(0.8, 0.95, 1), -28)
	_button(Rect2(426, 400, 300, 58), "JOGAR", 32)
	_button(Rect2(426, 472, 300, 50), "COMO JOGAR", 28)
	draw_string(font, Vector2(18, VIEW_H - 16), "v2.0.0 - Godot", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
		Color(0.8, 0.84, 1))
	var frase := "A magia nunca se apaga..."
	var fw: float = font.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(font, Vector2(VIEW_W - fw - 18, VIEW_H - 16), frase,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.84, 1))
	if show_help:
		_panel()
		_center_text("COMO JOGAR", 48, Color(1, 0.84, 0.32), -215)
		var linhas := [
			"PC: A/D anda - Espaco pula - Mouse mira - Botao esquerdo atira",
			"1 a 8 / Q / E / roda do mouse trocam de poder - Esc pausa - M som",
			"",
			"Celular: joystick esquerdo anda, direito mira e atira, PULO pula.",
			"Toque na barrinha para trocar de poder.",
			"",
			"Venca a missao para liberar a proxima, um poder novo e uma melhoria.",
			"Pegue cristais, faca combos e ache o segredo de cada missao!",
			"Magia de LUZ espanta aranhas e fantasmas. O escudo do cavaleiro",
			"barra tiro de frente (BLOQUEIO): acerte por tras ou por cima!",
			"",
			"Toque ou clique para fechar",
		]
		for i in linhas.size():
			_center_text(linhas[i], 24, Color.WHITE, -150 + i * 34)
	if msg_t > 0.0:
		_center_text(msg, 24, Color(1, 0.92, 0.6), 196)
