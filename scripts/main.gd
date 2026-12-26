extends Node2D
## ARCANE WAR - A Guerra dos Magos (Godot 4)
## Run-and-gun 2D: ande, pule, mire com o mouse e atire com o botao esquerdo.
## Sem trava de matar todos: avance livre; so o chefao fecha a arena no final.

const Powers = preload("res://scripts/powers.gd")
const Levels = preload("res://scripts/level_data.gd")

const VIEW_W := 1152.0
const VIEW_H := 648.0
const WORLD_W := 4400.0
const GROUND_Y := 540.0
const GRAVITY := 1900.0

var tex := {}
var font: Font
var state := "title" # title | select | play | pause | win | over
var mission_idx := 0 # missao atual (ver scripts/level_data.gd)
var time := 0.0
var camera_x := 0.0
var score := 0
var lives := 3
var checkpoint := Vector2(140, GROUND_Y)

# jogador (pos = centro dos pes)
var p_pos := Vector2(140, GROUND_Y)
var p_vel := Vector2.ZERO
var p_hp := 100.0
var p_facing := 1
var p_ground := true
var p_coyote := 0.0
var p_jump_buffer := 0.0
var p_invuln := 0.0
var p_shoot_cd := 0.0
var p_anim := 0.0
var p_crouch := false
var flying := 0.0 # segundos restantes na vassoura
var special_meter := 35.0

var power_idx := 0
var ammo: Array = []

var platforms: Array = []   # Rect2 (topo pisavel)
var grounds: Array = []     # Rect2 de chao (com buracos pequenos e pontes)
var enemies: Array = []     # Dictionary
var shots: Array = []       # projeteis do jogador
var enemy_shots: Array = []
var particles: Array = []
var popups: Array = []      # textos na tela, ex.: BLOQUEIO
var pickups: Array = []
var beams: Array = []       # feixes de luz recentes

var p_kb := Vector2.ZERO # empurrao (knockback) sofrido, decai com atrito
var corpses: Array = []   # inimigos mortos voando/caindo com fisica
var plat_state := {}      # indice da plataforma -> {"t":tempo em cima,"quebrada":bool,"volta":timer}
var boss := {}
var boss_active := false
var boss_defeated := false
var msg := ""
var msg_t := 0.0

func _ready() -> void:
	randomize()
	var lbl := Label.new()
	add_child(lbl)
	font = lbl.get_theme_default_font()
	lbl.queue_free()
	var names := ["mage_idle","mage_run1","mage_run2","mage_jump","mage_shoot",
		"spider","boss_spider","boss_knight","boss_guardian","boss_sorcerer",
		"boss_serpent","boss_nyxaroth","ghost","bat1","bat2","knight","broom","ground","platform"]
	for n in names:
		tex[n] = load("res://assets/sprites/" + n + ".png")
	tex["bg_far"] = load("res://assets/backgrounds/bg_far.png")
	tex["bg_near"] = load("res://assets/backgrounds/bg_near.png")
	# cenarios recortados da imagem de referencia do Hiago
	for bg in ["academia", "vila", "floresta", "ruinas", "montanhas", "fortaleza"]:
		tex["bg_" + bg] = load("res://assets/backgrounds/" + bg + ".png")
	for p in Powers.LIST:
		ammo.append(p["municao"])
	_build_level()

func _build_level() -> void:
	# chao com buracos PEQUENOS (passaveis com folga) e pontes
	grounds = [
		Rect2(-100, GROUND_Y, 1250, 140),
		Rect2(1240, GROUND_Y, 980, 140),   # buraco de 90px
		Rect2(2310, GROUND_Y, 1050, 140),  # buraco de 90px
		Rect2(3450, GROUND_Y, 1100, 140),  # buraco de 90px -> arena do boss
	]
	platforms = [
		Rect2(1130, GROUND_Y - 6, 130, 18),  # ponte sobre o buraco 1
		Rect2(2200, GROUND_Y - 6, 130, 18),  # ponte 2
		Rect2(3340, GROUND_Y - 6, 130, 18),  # ponte 3
		Rect2(520, 430, 190, 18), Rect2(820, 350, 170, 18),
		Rect2(1500, 420, 190, 18), Rect2(1820, 335, 170, 18),
		Rect2(2560, 415, 190, 18), Rect2(2900, 330, 180, 18),
		Rect2(3680, 420, 180, 18), Rect2(4050, 420, 180, 18),
	]
	enemies.clear()
	# mistura de inimigos da missao (level_data.gd), nas mesmas posicoes
	var mix: Array = Levels.MISSIONS[mission_idx]["inimigos"]
	var spots := [700.0, 1050.0, 1400.0, 1700.0, 1980.0, 2450.0,
		2750.0, 3050.0, 3250.0, 3400.0, 900.0, 2150.0]
	for i in spots.size():
		var tipo: String = mix[i % mix.size()]
		var y := GROUND_Y
		if tipo == "bat": y = 290.0
		elif tipo == "ghost": y = 365.0
		_spawn(tipo, spots[i], y)
	pickups = [
		{"tipo":"vida","pos":Vector2(880, 310)},
		{"tipo":"municao","pos":Vector2(1880, 295)},
		{"tipo":"vassoura","pos":Vector2(2620, 375)},
		{"tipo":"vida","pos":Vector2(2960, 290)},
		{"tipo":"municao","pos":Vector2(3740, 380)},
	]
	var boss_hp: float = Levels.MISSIONS[mission_idx]["boss_hp"]
	boss = {"pos":Vector2(4120, GROUND_Y), "hp":boss_hp, "hp_max":boss_hp,
		"vel":Vector2.ZERO, "t":0.0, "dir":-1, "ground":true}
	boss_active = false
	boss_defeated = false

func _spawn(tipo: String, x: float, y: float) -> void:
	var hp: float = {"spider":40.0, "ghost":35.0, "bat":25.0, "knight":90.0}[tipo]
	enemies.append({"tipo":tipo, "pos":Vector2(x, y), "hp":hp, "hp_max":hp,
		"t":randf() * 10.0, "dir":-1, "flee":0.0, "slow":0.0, "base_y":y, "hit_t":0.0})

func start_game(missao: int = 0) -> void:
	mission_idx = clampi(missao, 0, Levels.MISSIONS.size() - 1)
	state = "play"
	score = 0; lives = 3; p_hp = 100.0
	checkpoint = Vector2(140, GROUND_Y)
	p_pos = checkpoint; p_vel = Vector2.ZERO; flying = 0.0
	special_meter = 35.0; power_idx = 0
	ammo.clear()
	for p in Powers.LIST:
		ammo.append(p["municao"])
	shots.clear(); enemy_shots.clear(); particles.clear(); popups.clear()
	corpses.clear(); plat_state.clear(); p_kb = Vector2.ZERO
	_build_level()
	_show_msg(Levels.MISSIONS[mission_idx]["nome"])

func _show_msg(t: String) -> void:
	msg = t; msg_t = 3.2

func _popup(pos: Vector2, text: String, color: Color, size: int = 34) -> void:
	popups.append({"pos":pos, "text":text, "color":color, "t":0.9, "size":size})

func _burst(pos: Vector2, color: Color, n: int = 14, speed: float = 260.0) -> void:
	for i in n:
		var a := randf() * TAU
		particles.append({"pos":pos, "vel":Vector2(cos(a), sin(a)) * speed * randf_range(0.3, 1.0),
			"t":randf_range(0.3, 0.8), "color":color, "r":randf_range(2.0, 5.0)})

# ---------------- entrada ----------------
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if state == "title" and (k == KEY_ENTER or k == KEY_SPACE):
			state = "select"; return
		if state == "select":
			if k >= KEY_1 and k <= KEY_6:
				start_game(k - KEY_1); return
			if k == KEY_ESCAPE:
				state = "title"; return
		if (state == "win" or state == "over") and k == KEY_ENTER:
			state = "select"; return
		if k == KEY_ESCAPE or k == KEY_P:
			if state == "play": state = "pause"
			elif state == "pause": state = "play"
			return
		if state == "play":
			if k >= KEY_1 and k <= KEY_8:
				power_idx = mini(k - KEY_1, Powers.LIST.size() - 1)
			if k == KEY_Q:
				power_idx = (power_idx + Powers.LIST.size() - 1) % Powers.LIST.size()
			if k == KEY_E:
				power_idx = (power_idx + 1) % Powers.LIST.size()
			if k == KEY_SPACE or k == KEY_W or k == KEY_UP:
				p_jump_buffer = 0.14
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and state == "play":
			power_idx = (power_idx + Powers.LIST.size() - 1) % Powers.LIST.size()
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and state == "play":
			power_idx = (power_idx + 1) % Powers.LIST.size()
		if event.button_index == MOUSE_BUTTON_LEFT:
			var m := get_global_mouse_position()
			if state == "select":
				for i in Levels.MISSIONS.size():
					if _mission_card_rect(i).has_point(m):
						start_game(i); return
			elif state == "title":
				if Rect2(426, 400, 300, 58).has_point(m): state = "select"
				elif Rect2(426, 472, 300, 50).has_point(m):
					_show_msg("A/D anda - Espaco pula - Mouse mira - Botao esquerdo atira - 1 a 8 poderes")
			elif state == "play":
				var slot := _hotbar_slot_at(m)
				if slot >= 0:
					power_idx = slot

func _mission_card_rect(i: int) -> Rect2:
	# grade 3x2 de cenarios na tela de selecao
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

# ---------------- atualizacao ----------------
func _process(delta: float) -> void:
	time += delta
	if msg_t > 0.0: msg_t -= delta
	if state == "play":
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
		pt["vel"].y += 1150.0 * delta # detritos caem com gravidade
		pt["pos"] += pt["vel"] * delta
		if pt["pos"].y > GROUND_Y - 2.0 and pt["vel"].y > 0.0:
			pt["pos"].y = GROUND_Y - 2.0
			pt["vel"].y *= -0.42 # ricochete perdendo energia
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

func _update_player(delta: float) -> void:
	p_anim += delta
	p_shoot_cd -= delta
	p_invuln -= delta
	p_coyote -= delta
	p_jump_buffer -= delta
	var move := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move += 1.0
	p_crouch = (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) and p_ground and flying <= 0.0
	var speed: float = 340.0 if not p_crouch else 0.0
	# FISICA: aceleracao e atrito (no gelo da Missao 5 escorrega muito)
	var gelo: bool = mission_idx == 4 and p_ground and flying <= 0.0
	var accel: float = 520.0 if gelo else (2700.0 if p_ground else 1700.0)
	var fric: float = 320.0 if gelo else (3200.0 if p_ground else 260.0)
	if move != 0.0:
		p_vel.x = move_toward(p_vel.x, move * speed, accel * delta)
	else:
		p_vel.x = move_toward(p_vel.x, 0.0, fric * delta)
	# vento das Montanhas empurra (mais forte no ar), com rajadas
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
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE): vy -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): vy += 1.0
		p_vel.y = vy * 300.0
		p_vel.x = move * 400.0
		if int(time * 20.0) % 2 == 0:
			particles.append({"pos":p_pos + Vector2(-p_facing * 40, -46), "vel":Vector2(-p_facing * 60, 30),
				"t":0.5, "color":Color(1, 0.85, 0.4), "r":3.0})
	else:
		# gravidade com sensacao: sobe leve, paira no topo, cai rapido
		var grav: float = GRAVITY
		if p_vel.y > 60.0:
			grav = GRAVITY * 1.45 # queda mais rapida que a subida
		elif abs(p_vel.y) <= 130.0 and not p_ground:
			grav = GRAVITY * 0.55 # hang time no topo do pulo
		p_vel.y = min(p_vel.y + grav * delta, 1250.0)
		# pulo variavel: soltar o botao corta a subida
		var segurando_pulo: bool = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
		if not segurando_pulo and p_vel.y < -360.0:
			p_vel.y = -360.0
		if p_jump_buffer > 0.0 and (p_ground or p_coyote > 0.0):
			p_vel.y = -905.0
			p_jump_buffer = 0.0
			p_coyote = 0.0
			p_ground = false
			_burst(p_pos, Color(0.85, 0.88, 1.0, 0.8), 7, 130.0) # poeira do impulso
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
					# plataforma alta CEDE: treme e quebra apos ~1,1s em cima
					if r.position.y < GROUND_Y - 40.0:
						st["t"] += delta
						if st["t"] > 1.1:
							st["quebrada"] = true
							st["volta"] = 3.5
							st["t"] = 0.0
							p_ground = false
							_burst(Vector2(r.get_center().x, r.position.y + 8),
								Color(0.75, 0.65, 0.55), 22, 300.0)
							_popup(p_pos + Vector2(0, -150), "QUEBROU!", Color(1, 0.75, 0.45), 28)
					plat_state[pi] = st
	# plataformas quebradas voltam depois de um tempo
	for pi in plat_state.keys():
		var st2: Dictionary = plat_state[pi]
		if st2["quebrada"]:
			st2["volta"] -= delta
			if st2["volta"] <= 0.0:
				st2["quebrada"] = false
				st2["t"] = 0.0
			plat_state[pi] = st2
	if p_ground and not was_ground and fall_speed > 520.0:
		_burst(p_pos, Color(0.85, 0.86, 0.95, 0.85), 12, 190.0) # poeira do pouso
	if was_ground and not p_ground and p_vel.y >= 0.0:
		p_coyote = 0.12
	if p_pos.y > VIEW_H + 120.0:
		_hurt(25.0, true)
		p_pos = checkpoint
		p_vel = Vector2.ZERO
	# checkpoints
	for cx in [1500.0, 3000.0, 3550.0]:
		if p_pos.x > cx and checkpoint.x < cx:
			checkpoint = Vector2(cx, GROUND_Y)
			_show_msg("Checkpoint!")
	# atirar: botao esquerdo do mouse (segurar) ou tecla J
	var mouse := get_global_mouse_position()
	var want_shoot := (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _hotbar_slot_at(mouse) < 0) \
		or Input.is_key_pressed(KEY_J)
	if want_shoot and p_shoot_cd <= 0.0 and not p_crouch:
		_shoot(mouse)
	if p_pos.x > 3620.0 and not boss_active and not boss_defeated:
		boss_active = true
		_show_msg(Levels.MISSIONS[mission_idx]["boss"].to_upper() + "!")

func _shoot(mouse: Vector2) -> void:
	var pw: Dictionary = Powers.LIST[power_idx]
	if ammo[power_idx] == 0:
		_popup(p_pos + Vector2(0, -130), "SEM MUNICAO", Color(1, 0.6, 0.4), 22)
		p_shoot_cd = 0.3
		return
	if pw["id"] == "nova" and special_meter < 100.0:
		_popup(p_pos + Vector2(0, -130), "NOVA " + str(int(special_meter)) + "%", Color(1, 0.85, 0.3), 22)
		p_shoot_cd = 0.3
		return
	p_shoot_cd = pw["cd"]
	if ammo[power_idx] > 0:
		ammo[power_idx] -= 1
	var origin := p_pos + Vector2(p_facing * 36.0, -88.0)
	var target := mouse + Vector2(camera_x, 0)
	var dir := (target - origin)
	if dir.length() < 8.0:
		dir = Vector2(p_facing, 0)
	dir = dir.normalized()
	p_facing = 1 if dir.x >= 0.0 else -1
	match pw["id"]:
		"luz":
			var end := origin + dir * 620.0
			beams.append({"a":origin, "b":end, "t":0.22})
			_burst(end, pw["cor"], 10, 180.0)
			for e in enemies:
				var c: Vector2 = e["pos"] + Vector2(0, -34)
				if _dist_to_segment(c, origin, end) < 70.0:
					_damage_enemy(e, pw["dano"], dir)
					if e["tipo"] in ["spider", "ghost"]:
						e["flee"] = 3.0 # luz espanta aranhas e fantasmas!
			if boss_active and _dist_to_segment(boss["pos"] + Vector2(0, -70), origin, end) < 110.0:
				_damage_boss(pw["dano"])
		"nova":
			special_meter = 0.0
			_burst(p_pos + Vector2(0, -60), pw["cor"], 70, 620.0)
			_popup(p_pos + Vector2(0, -170), "NOVA ARCANA!", pw["cor"], 44)
			for e in enemies:
				if e["pos"].distance_to(p_pos) < 520.0:
					_damage_enemy(e, pw["dano"], (e["pos"] - p_pos).normalized())
			if boss_active and boss["pos"].distance_to(p_pos) < 560.0:
				_damage_boss(pw["dano"])
		"granada":
			shots.append({"pos":origin, "vel":dir * pw["vel"] + Vector2(0, -330),
				"tipo":"granada", "dano":pw["dano"], "cor":pw["cor"], "t":2.6,
				"grav":1250.0, "quiques":1})
		_:
			shots.append({"pos":origin, "vel":dir * pw["vel"], "tipo":pw["id"],
				"dano":pw["dano"], "cor":pw["cor"], "t":1.4, "grav":0.0})

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 1.0), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _damage_enemy(e: Dictionary, dano: float, dir: Vector2) -> void:
	e["hp"] -= dano
	e["hit_t"] = 0.12
	# knockback: o acerto empurra o inimigo (cavaleiro pesado empurra pouco)
	var peso: float = 0.3 if e["tipo"] == "knight" else 1.0
	e["kb"] = e.get("kb", Vector2.ZERO) + dir * 300.0 * peso + Vector2(0, -70.0 * peso)
	special_meter = min(100.0, special_meter + 4.0)
	_burst(e["pos"] + Vector2(0, -34), Color(1, 0.8, 0.4), 6, 200.0)
	if e["hp"] <= 0.0 and not e.get("morto", false):
		e["morto"] = true
		# corpo sai voando girando, cai e quica no chao
		corpses.append({"tipo":e["tipo"], "pos":e["pos"],
			"vel":dir * 460.0 + Vector2(0, -430.0), "rot":0.0,
			"spin":randf_range(-7.0, 7.0), "t":1.5, "dir":e["dir"]})
		score += 100
		special_meter = min(100.0, special_meter + 10.0)
		_burst(e["pos"] + Vector2(0, -34), Color(0.8, 0.6, 1.0), 26, 340.0)
		_popup(e["pos"] + Vector2(0, -90), "+100", Color(1, 0.9, 0.4), 24)

func _damage_boss(dano: float) -> void:
	if not boss_active:
		return
	boss["hp"] -= dano
	if boss["ground"]:
		boss["pos"].x += sign(boss["pos"].x - p_pos.x) * 3.0 # recua um tiquinho
	special_meter = min(100.0, special_meter + 3.0)
	_burst(boss["pos"] + Vector2(randf_range(-60, 60), -70), Color(1, 0.6, 0.3), 8, 260.0)
	if boss["hp"] <= 0.0 and not boss_defeated:
		boss_defeated = true
		boss_active = false
		score += 2000
		_burst(boss["pos"] + Vector2(0, -70), Color(1, 0.85, 0.3), 90, 560.0)
		state = "win"

func _hurt(dano: float, ignore_invuln: bool = false) -> void:
	if p_invuln > 0.0 and not ignore_invuln:
		return
	p_hp -= dano
	p_invuln = 1.0
	if not ignore_invuln:
		p_kb = Vector2(-p_facing * 340.0, -230.0) # empurrado para tras e para cima
	_burst(p_pos + Vector2(0, -60), Color(1, 0.35, 0.35), 12, 260.0)
	if p_hp <= 0.0:
		lives -= 1
		if lives < 0:
			state = "over"
		else:
			p_hp = 100.0
			p_pos = checkpoint
			p_vel = Vector2.ZERO
			_show_msg("Voce caiu! Vidas restantes: " + str(lives))

func _update_enemies(delta: float) -> void:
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
		var sp := 1.0
		if e["slow"] > 0.0:
			sp = 0.35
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
				# fantasma flutua e atravessa obstaculos, perseguindo devagar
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
		# contato machuca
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
				s["vel"].y *= -0.45 # quica perdendo energia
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
						_burst(s["pos"], Color(0.8, 0.92, 1.0), 12, 300.0)
					else:
						if s["tipo"] == "gelo":
							e["slow"] = 2.5
						if s["tipo"] == "explosao":
							_explode(s["pos"], s["dano"], 110.0)
						else:
							_damage_enemy(e, s["dano"], s["vel"].normalized())
					dead = s["tipo"] != "raio" # raio atravessa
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
	boss["t"] += delta
	var enraged: bool = boss["hp"] < boss["hp_max"] * 0.4
	boss["dir"] = 1 if p_pos.x > boss["pos"].x else -1
	if boss["ground"]:
		boss["pos"].x += boss["dir"] * (95.0 if enraged else 62.0) * delta
		if boss["t"] > (2.2 if enraged else 3.2):
			boss["t"] = 0.0
			var act := randi() % 3
			if act == 0: # salto em direcao ao jogador
				boss["vel"] = Vector2(boss["dir"] * 330.0, -760.0)
				boss["ground"] = false
			elif act == 1: # cuspe venenoso
				for k in range(-1, 2):
					var d: Vector2 = (p_pos + Vector2(0, -60) - (boss["pos"] + Vector2(0, -90))).normalized()
					enemy_shots.append({"pos":boss["pos"] + Vector2(boss["dir"] * 70, -90),
						"vel":d.rotated(k * 0.22) * 430.0, "t":3.0})
			else: # chama aranhinhas
				_spawn("spider", boss["pos"].x - 160.0, GROUND_Y)
				_popup(boss["pos"] + Vector2(0, -190), "CHAMOU REFORCOS!", Color(1, 0.6, 0.6), 26)
	else:
		boss["vel"].y += GRAVITY * delta
		boss["pos"] += boss["vel"] * delta
		if boss["pos"].y >= GROUND_Y:
			boss["pos"].y = GROUND_Y
			boss["ground"] = true
			_burst(boss["pos"], Color(0.7, 0.6, 0.9), 22, 320.0)
			if abs(p_pos.x - boss["pos"].x) < 150.0 and p_ground:
				_hurt(20.0)
	boss["pos"].x = clamp(boss["pos"].x, 3560.0, WORLD_W - 120.0)
	if (boss["pos"] + Vector2(0, -60)).distance_to(p_pos + Vector2(0, -50)) < 105.0:
		_hurt(20.0)

func _update_pickups() -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Dictionary = pickups[i]
		if pk["pos"].distance_to(p_pos + Vector2(0, -55)) < 62.0:
			match pk["tipo"]:
				"vida":
					p_hp = min(100.0, p_hp + 45.0)
					_popup(p_pos + Vector2(0, -140), "+VIDA", Color(0.5, 1, 0.6), 28)
				"municao":
					for j in ammo.size():
						if ammo[j] >= 0:
							ammo[j] += 15
					_popup(p_pos + Vector2(0, -140), "+MUNICAO", Color(1, 0.9, 0.4), 28)
				"vassoura":
					flying = 14.0
					_popup(p_pos + Vector2(0, -150), "VASSOURA VOADORA!", Color(1, 0.85, 0.3), 34)
					_show_msg("Voando! W/S sobe e desce, mouse mira e atira")
			pickups.remove_at(i)

# ---------------- desenho ----------------
func _draw() -> void:
	_draw_background()
	if state == "title":
		_draw_title()
		return
	if state == "select":
		_draw_select()
		return
	_draw_world()
	_draw_hud()
	if state == "pause":
		_center_text("PAUSA", 64, Color.WHITE)
		_center_text("Esc/P continua", 28, Color(0.85, 0.9, 1), 60)
	elif state == "win":
		_center_text("MISSAO COMPLETA!", 60, Color(1, 0.88, 0.35))
		_center_text("Pontos: " + str(score) + "  -  Enter escolhe outra missao", 30, Color.WHITE, 62)
	elif state == "over":
		_center_text("GAME OVER", 64, Color(1, 0.45, 0.45))
		_center_text("Enter escolhe outra missao", 30, Color.WHITE, 62)
	if msg_t > 0.0 and state == "play":
		_center_text(msg, 36, Color(1, 0.92, 0.6), -230)

func _center_text(t: String, size: int, color: Color, dy: float = 0.0) -> void:
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2((VIEW_W - w) / 2.0 + 2, VIEW_H / 2.0 + dy + 2), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.75))
	draw_string(font, Vector2((VIEW_W - w) / 2.0, VIEW_H / 2.0 + dy), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_background() -> void:
	# cenario pixel art da missao (titulo/selecao usam a Academia Arcana),
	# desenhado em parallax: anda mais devagar que o mundo e se repete
	var fundo: String = "academia"
	if state == "play" or state == "pause" or state == "win" or state == "over":
		fundo = Levels.MISSIONS[mission_idx]["fundo"]
	var bg: Texture2D = tex["bg_" + fundo]
	var bw: float = VIEW_H * bg.get_width() / bg.get_height() # mantem a proporcao
	var off: float = -fmod(camera_x * 0.35, bw)
	if state == "title" or state == "select":
		off = -fmod(time * 14.0, bw) # desliza devagar atras do menu
	for k in range(-1, 3):
		# tiles alternados ESPELHADOS: a borda de um casa com a do outro,
		# sem o corte vertical feio da repeticao simples
		var tx: float = off + k * bw
		if k % 2 == 0:
			draw_texture_rect(bg, Rect2(tx, 0, bw, VIEW_H), false)
		else:
			draw_set_transform(Vector2(tx + bw, 0), 0, Vector2(-1, 1))
			draw_texture_rect(bg, Rect2(0, 0, bw, VIEW_H), false)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# escurece um pouco a base para o chao/HUD se destacarem
	draw_rect(Rect2(0, GROUND_Y - 30, VIEW_W, VIEW_H - GROUND_Y + 30),
		Color(0.03, 0.02, 0.09, 0.45))

func _draw_select() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.04, 0.03, 0.12, 0.55))
	_center_text("ESCOLHA A MISSAO", 54, Color(1, 0.84, 0.32), -268)
	for i in Levels.MISSIONS.size():
		var m: Dictionary = Levels.MISSIONS[i]
		var r := _mission_card_rect(i)
		var hover := r.has_point(get_global_mouse_position())
		draw_texture_rect(tex["bg_" + m["fundo"]], r, false)
		draw_rect(r, Color(1, 0.84, 0.32) if hover else Color(0.55, 0.5, 0.75),
			false, 4.0 if hover else 2.0)
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 58, r.size.x, 58),
			Color(0.05, 0.04, 0.14, 0.88))
		var nome: String = str(i + 1) + ". " + m["nome"].split(" - ")[1]
		draw_string(font, r.position + Vector2(14, r.size.y - 32), nome,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.92, 0.6))
		draw_string(font, r.position + Vector2(14, r.size.y - 8),
			"Chefao: " + m["boss"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
			Color(0.88, 0.9, 1))
	_center_text("Clique num cenario ou aperte 1 a 6 - Esc volta", 24,
		Color(0.88, 0.9, 1), 292)

func _sprite(name: String, center_bottom: Vector2, w: float, h: float,
		flip: bool = false, modulate: Color = Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var r := Rect2(center_bottom.x - camera_x - w / 2.0, center_bottom.y - h, w, h)
	if flip:
		draw_set_transform(Vector2(r.position.x + w, r.position.y), 0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(0, 0, w, h), false, modulate)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		draw_texture_rect(t, r, false, modulate)

func _draw_world() -> void:
	# chao e plataformas nas cores da missao (neve na Montanha etc.),
	# desenhados por codigo para combinar com cada cenario
	var m: Dictionary = Levels.MISSIONS[mission_idx]
	var topo: Color = m["solo_topo"]
	var corpo: Color = m["solo_corpo"]
	var linha: Color = m["solo_linha"]
	for r in grounds:
		var gr := Rect2(r.position.x - camera_x, r.position.y, r.size.x, r.size.y)
		draw_rect(gr, corpo)
		draw_rect(Rect2(gr.position, Vector2(gr.size.x, 16)), topo)
		draw_rect(Rect2(gr.position, Vector2(gr.size.x, 5)), topo.lightened(0.25))
		# fiadas de pedra
		var wy: float = r.position.y + 40.0
		while wy < r.position.y + r.size.y:
			draw_line(Vector2(gr.position.x, wy), Vector2(gr.position.x + gr.size.x, wy), linha, 3.0)
			wy += 34.0
		var wx: float = floor(r.position.x / 72.0) * 72.0
		while wx < r.position.x + r.size.x:
			var row: int = int(wx / 72.0) % 2
			draw_line(Vector2(wx - camera_x, r.position.y + 18 + row * 34),
				Vector2(wx - camera_x, r.position.y + 52 + row * 34), linha, 3.0)
			# brilhinhos no topo (neve/musgo/pedra conforme a missao)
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
			# pilares de pedra segurando a plataforma (nada flutuando)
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
	# corpos de inimigos mortos voando/girando
	for c in corpses:
		var nome_c: String = {"spider":"spider", "ghost":"ghost", "bat":"bat1", "knight":"knight"}[c["tipo"]]
		var tam: Vector2 = {"spider":Vector2(142, 96), "ghost":Vector2(110, 134),
			"bat":Vector2(124, 74), "knight":Vector2(132, 168)}[c["tipo"]]
		var centro: Vector2 = c["pos"] - Vector2(camera_x, tam.y / 2.0)
		draw_set_transform(centro, c["rot"], Vector2.ONE)
		draw_texture_rect(tex[nome_c], Rect2(-tam.x / 2.0, -tam.y / 2.0, tam.x, tam.y),
			false, Color(1, 1, 1, clamp(float(c["t"]), 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# boss
	if not boss_defeated:
		# sprite proprio de cada chefao (level_data.gd: boss_sprite)
		var bs: String = Levels.MISSIONS[mission_idx]["boss_sprite"]
		_sprite(bs, boss["pos"], 345, 238, boss["dir"] < 0)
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
	# projeteis e feixes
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
	# mira no cursor (ponto que o Hiago gostou)
	var mira_pos := get_global_mouse_position()
	draw_arc(mira_pos, 15, 0, TAU, 32, Color(1, 0.9, 0.4), 2.5)
	draw_line(mira_pos + Vector2(-22, 0), mira_pos + Vector2(-7, 0), Color(1, 0.9, 0.4), 2.5)
	draw_line(mira_pos + Vector2(7, 0), mira_pos + Vector2(22, 0), Color(1, 0.9, 0.4), 2.5)
	draw_line(mira_pos + Vector2(0, -22), mira_pos + Vector2(0, -7), Color(1, 0.9, 0.4), 2.5)
	draw_line(mira_pos + Vector2(0, 7), mira_pos + Vector2(0, 22), Color(1, 0.9, 0.4), 2.5)
	draw_circle(mira_pos, 2.5, Color(1, 0.9, 0.4))

func _draw_hud() -> void:
	# vida / vidas / pontos / missao
	draw_rect(Rect2(18, 16, 264, 30), Color(0, 0, 0, 0.62))
	draw_rect(Rect2(18, 16, 264, 30), Color(0.95, 0.78, 0.35), false, 2.5)
	draw_rect(Rect2(22, 20, 256 * clamp(p_hp / 100.0, 0, 1), 22), Color(0.92, 0.3, 0.38))
	draw_string(font, Vector2(28, 38), "VIDA " + str(int(p_hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(font, Vector2(18, 74), "Vidas: " + str(max(lives, 0)) + "   Pontos: " + str(score),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(font, Vector2(18, 102), Levels.MISSIONS[mission_idx]["nome"],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.9, 1))
	if flying > 0.0:
		draw_string(font, Vector2(18, 130), "Vassoura: " + str(int(ceil(flying))) + "s",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.88, 0.4))
	# medidor do golpe especial
	draw_rect(Rect2(VIEW_W - 282, 16, 264, 24), Color(0, 0, 0, 0.62))
	draw_rect(Rect2(VIEW_W - 282, 16, 264, 24), Color(0.95, 0.78, 0.35), false, 2.5)
	draw_rect(Rect2(VIEW_W - 278, 20, 256 * special_meter / 100.0, 16), Color(1, 0.82, 0.25))
	draw_string(font, Vector2(VIEW_W - 274, 36), "NOVA " + str(int(special_meter)) + "%",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.15, 0.1, 0.05))
	# barra do chefao
	if boss_active:
		var bw := 620.0
		var bp := Vector2((VIEW_W - bw) / 2.0, 52)
		_center_text(Levels.MISSIONS[mission_idx]["boss"].to_upper(), 26, Color(1, 0.6, 0.6), -282)
		draw_rect(Rect2(bp, Vector2(bw, 20)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bp, Vector2(bw, 20)), Color(0.95, 0.78, 0.35), false, 2.5)
		draw_rect(Rect2(bp + Vector2(3, 3), Vector2((bw - 6) * clamp(boss["hp"] / boss["hp_max"], 0, 1), 14)),
			Color(0.85, 0.25, 0.35))
	# barrinha de poderes
	for i in Powers.LIST.size():
		var pw: Dictionary = Powers.LIST[i]
		var r := _hotbar_rect(i)
		var sel := i == power_idx
		draw_rect(r, Color(0.08, 0.07, 0.18, 0.88))
		draw_rect(r, Color(1, 0.85, 0.3) if sel else Color(0.55, 0.5, 0.75), false, 3.5 if sel else 2.0)
		draw_circle(r.get_center() + Vector2(0, -8), 13, pw["cor"])
		draw_circle(r.get_center() + Vector2(0, -8), 5, Color.WHITE)
		var nome: String = pw["nome"]
		var nw: float = font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, Vector2(r.get_center().x - nw / 2.0, r.position.y + 46), nome,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE if sel else Color(0.8, 0.82, 0.95))
		var ammo_text: String = "inf" if ammo[i] < 0 else str(ammo[i])
		if pw["id"] == "nova":
			ammo_text = str(int(special_meter)) + "%"
		var aw: float = font.get_string_size(ammo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, Vector2(r.get_center().x - aw / 2.0, r.position.y + 60), ammo_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.5))
		draw_string(font, r.position + Vector2(5, 16), pw["tecla"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.8, 1))

func _draw_title() -> void:
	# silhuetas voando de vassoura cruzando a lua
	for k in 3:
		var x := fmod(time * (55.0 + k * 18.0) + k * 420.0, VIEW_W + 260.0) - 130.0
		var y := 105.0 + k * 44.0 + sin(time * 2.0 + k) * 9.0
		draw_texture_rect(tex["broom"], Rect2(x, y, 96, 37), false, Color(0.05, 0.04, 0.12, 0.92))
		draw_texture_rect(tex["mage_idle"], Rect2(x + 22, y - 52, 52, 60), false,
			Color(0.05, 0.04, 0.12, 0.92))
	# particulas magicas
	for k in 26:
		var x := fmod(k * 173.0 + time * 24.0, VIEW_W)
		var y := fmod(k * 97.0 - time * 17.0, VIEW_H)
		draw_circle(Vector2(x, y), 2.2, Color(1, 0.88, 0.45, 0.75))
	_center_text("ARCANE WAR", 96, Color(1, 0.84, 0.32), -128)
	_center_text("- A GUERRA DOS MAGOS -", 34, Color(0.92, 0.9, 1), -72)
	# botoes
	for b in [{"r":Rect2(426, 400, 300, 58), "t":"JOGAR"},
			{"r":Rect2(426, 472, 300, 50), "t":"COMO JOGAR"}]:
		var r: Rect2 = b["r"]
		var hover := r.has_point(get_global_mouse_position())
		draw_rect(r, Color(0.16, 0.12, 0.34, 0.95) if hover else Color(0.09, 0.08, 0.22, 0.95))
		draw_rect(r, Color(1, 0.84, 0.32), false, 3.0)
		var w: float = font.get_string_size(b["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		draw_string(font, Vector2(r.get_center().x - w / 2.0, r.get_center().y + 11), b["t"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	draw_string(font, Vector2(18, VIEW_H - 16), "v1.0.0 - Godot", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
		Color(0.8, 0.84, 1))
	var frase := "A magia nunca se apaga..."
	var fw: float = font.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(font, Vector2(VIEW_W - fw - 18, VIEW_H - 16), frase,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.84, 1))
	if msg_t > 0.0:
		_center_text(msg, 24, Color(1, 0.92, 0.6), 196)
