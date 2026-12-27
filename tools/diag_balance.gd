extends SceneTree
## Diagnostico numerico do loop (antes/depois do rebalanceamento):
##   Godot --headless --path . --script tools/diag_balance.gd
## Modelo explicito: DPS perfeito = dano/cooldown; DPS realista assume
## 55% dos tiros acertando e, no chefao, 65% do tempo em janela util
## (desviar/telegrafo/ABERTO). Tempo de travessia = largura / 340 px/s
## (velocidade base do mago), sem contar combate.

const Levels = preload("res://scripts/level_data.gd")
const Powers = preload("res://scripts/powers.gd")

func _init() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.som.mudo = true
	g.unlocked = 75
	print("DIAG versao=", g.VERSAO)
	for p in Powers.LIST:
		if float(p["cd"]) > 0.0 and str(p["id"]) not in ["luz", "nova"]:
			print("DIAG poder %s dano=%s cd=%.2f dps_perfeito=%.1f municao=%s" % [
				p["id"], p["dano"], p["cd"], float(p["dano"]) / float(p["cd"]), p["municao"]])
	var dps_varinha: float = float(Powers.LIST[0]["dano"]) / float(Powers.LIST[0]["cd"])
	var dps_realista_chefao := dps_varinha * 0.55 * 0.65
	var amostras := [0, 11, 23, 36, 49, 62, 75]
	var soma_inimigos := 0.0
	var soma_cura := 0.0
	var fases_com_vassoura := 0
	for i in 76:
		g.som_mundo_atual = int(g.fases[i]["mundo"])
		g.start_game(i)
		var n_ondas := 0
		for o in g.ondas:
			n_ondas += int(o["quantos"])
		soma_inimigos += g.enemies.size() + n_ondas
		var cura := 0.0
		var tem_vassoura := false
		for pk in g.pickups:
			if pk["tipo"] == "vida":
				cura += 45.0
			if pk["tipo"] in ["vassoura", "moto"]:
				tem_vassoura = true
		if tem_vassoura:
			fases_com_vassoura += 1
		# checkpoints: 20 cada + 45 no respiro (valores atuais do codigo;
		# apos o rebalanceamento o script le as constantes do jogo se existirem)
		var cura_cp: float = float(g.get("CURA_CHECKPOINT")) if g.get("CURA_CHECKPOINT") != null else 20.0
		var cura_resp: float = float(g.get("CURA_RESPIRO")) if g.get("CURA_RESPIRO") != null else 45.0
		var cura_item: float = float(g.get("CURA_ITEM")) if g.get("CURA_ITEM") != null else 45.0
		cura = 0.0
		for pk in g.pickups:
			if pk["tipo"] in ["vida", "pocao"]:
				cura += cura_item
		cura += cura_cp * float(maxi(g.checkpoints_fase.size() - 1, 0)) + cura_resp
		soma_cura += cura
		if i in amostras:
			var f: Dictionary = g.fases[i]
			var hps: Array = []
			for e in g.enemies:
				if not bool(e.get("mini_chefe", false)):
					hps.append(float(e["hp"]))
			hps.sort()
			var hp_medio: float = hps[hps.size() / 2] if not hps.is_empty() else 0.0
			var pos_vassoura := -1.0
			for pk in g.pickups:
				if pk["tipo"] in ["vassoura", "moto"]:
					pos_vassoura = float(pk["pos"].x) / float(f["largura"])
			print("DIAG fase=%d mundo=%d largura=%.0f travessia_min=%.1fs inimigos=%d (iniciais=%d ondas=%d) hp_medio=%.0f tempo_matar_medio=%.1fs chefao_hp=%.0f ttk_perfeito=%.1fs ttk_realista=%.1fs vassoura_em=%.0f%% cura_total=%.0f tempo_par=%.0fs" % [
				i + 1, int(f["mundo"]) + 1, float(f["largura"]),
				float(f["largura"]) / 340.0, g.enemies.size() + n_ondas,
				g.enemies.size(), n_ondas, hp_medio,
				hp_medio / (dps_varinha * 0.55), float(f["boss_hp"]),
				float(f["boss_hp"]) / dps_varinha,
				float(f["boss_hp"]) / dps_realista_chefao,
				pos_vassoura * 100.0, cura, float(f["tempo_par"])])
	print("DIAG media_inimigos_por_fase=%.1f media_cura_por_fase=%.0f fases_com_vassoura=%d/76 medidor_nova_inicial=%.0f" % [
		soma_inimigos / 76.0, soma_cura / 76.0, fases_com_vassoura, g.special_meter])
	quit(0)
