extends Node
## Som 100% procedural do Arcane War: efeitos e musica gerados em codigo
## (AudioStreamWAV montado em runtime). Nenhum arquivo de audio, nenhuma
## musica de terceiros: a trilha e um arpejo original em clima magico.
## Uso: som.tocar("tiro") / som.tocar("coleta", 1.2) (segundo = pitch).

const TAXA := 22050

var mudo := false
var _streams := {}
var _players: Array = []
var _musica: AudioStreamPlayer
var _musica_ligada := false

func _ready() -> void:
	_gerar_efeitos()
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = -17.0
	add_child(_musica)

func tocar(nome: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if mudo or not _streams.has(nome):
		return
	for p in _players:
		var player: AudioStreamPlayer = p
		if not player.playing:
			player.stream = _streams[nome]
			player.pitch_scale = pitch * randf_range(0.96, 1.04)
			player.volume_db = volume_db
			player.play()
			return

func ligar_musica() -> void:
	# navegador so libera audio depois do primeiro clique/tecla do jogador
	if _musica_ligada:
		return
	_musica_ligada = true
	if _musica.stream == null:
		_musica.stream = _gerar_musica()
	if not mudo:
		_musica.play()

func alternar_mudo() -> bool:
	mudo = not mudo
	if mudo:
		_musica.stop()
	elif _musica_ligada:
		_musica.play()
	return mudo

# ---------------- sintese ----------------
func _wav(amostras: PackedFloat32Array, taxa: int = TAXA, loop: bool = false) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i in amostras.size():
		var v: int = clampi(int(amostras[i] * 30000.0), -32767, 32767)
		if v < 0:
			v += 65536
		dados[i * 2] = v & 0xFF
		dados[i * 2 + 1] = (v >> 8) & 0xFF
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = taxa
	s.stereo = false
	s.data = dados
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = amostras.size()
	return s

func _tom(freq_ini: float, freq_fim: float, dur: float, volume: float,
		forma: String = "seno") -> PackedFloat32Array:
	var n := int(dur * TAXA)
	var out := PackedFloat32Array()
	out.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var k := float(i) / maxf(float(n), 1.0)
		var freq: float = lerpf(freq_ini, freq_fim, k)
		fase += freq / TAXA
		var onda := 0.0
		match forma:
			"quadrada":
				onda = 0.55 if fmod(fase, 1.0) < 0.5 else -0.55
			"serra":
				onda = fmod(fase, 1.0) * 2.0 - 1.0
			"triangulo":
				onda = 1.0 - absf(fmod(fase, 1.0) * 4.0 - 2.0)
			_:
				onda = sin(fase * TAU)
		var env: float = minf(t / 0.008, 1.0) * pow(1.0 - k, 1.6)
		out[i] = onda * env * volume
	return out

func _ruido(dur: float, volume: float, grave: float = 0.5) -> PackedFloat32Array:
	# ruido com passa-baixa simples: grave alto = explosao abafada
	var n := int(dur * TAXA)
	var out := PackedFloat32Array()
	out.resize(n)
	var ultimo := 0.0
	for i in n:
		var k := float(i) / maxf(float(n), 1.0)
		ultimo = lerpf(randf_range(-1.0, 1.0), ultimo, grave)
		out[i] = ultimo * pow(1.0 - k, 1.8) * volume
	return out

func _misturar(a: PackedFloat32Array, b: PackedFloat32Array, atraso: float = 0.0) -> PackedFloat32Array:
	var ini := int(atraso * TAXA)
	var total: int = maxi(a.size(), ini + b.size())
	var out := PackedFloat32Array()
	out.resize(total)
	for i in a.size():
		out[i] += a[i]
	for i in b.size():
		out[ini + i] = clampf(out[ini + i] + b[i], -1.0, 1.0)
	return out

func _gerar_efeitos() -> void:
	_streams["tiro"] = _wav(_tom(920.0, 340.0, 0.11, 0.32, "quadrada"))
	_streams["fogo"] = _wav(_misturar(_ruido(0.22, 0.5, 0.72), _tom(300.0, 90.0, 0.22, 0.3, "serra")))
	_streams["luz"] = _wav(_misturar(_tom(1560.0, 2100.0, 0.28, 0.26), _tom(2340.0, 3150.0, 0.28, 0.12)))
	_streams["raio"] = _wav(_misturar(_ruido(0.16, 0.4, 0.15), _tom(1800.0, 500.0, 0.16, 0.2, "serra")))
	_streams["gelo"] = _wav(_tom(1250.0, 1900.0, 0.18, 0.24, "triangulo"))
	_streams["explosao"] = _wav(_misturar(_ruido(0.55, 0.85, 0.86), _tom(160.0, 42.0, 0.55, 0.6, "seno")))
	_streams["nova"] = _wav(_misturar(
		_misturar(_ruido(0.8, 0.7, 0.8), _tom(90.0, 36.0, 0.8, 0.7)),
		_tom(520.0, 1560.0, 0.5, 0.22, "triangulo")))
	_streams["acerto"] = _wav(_tom(620.0, 420.0, 0.07, 0.3, "quadrada"))
	_streams["morte_inimigo"] = _wav(_misturar(_tom(480.0, 70.0, 0.3, 0.4, "serra"), _ruido(0.25, 0.35, 0.6)))
	_streams["dano"] = _wav(_tom(220.0, 110.0, 0.2, 0.5, "serra"))
	_streams["pulo"] = _wav(_tom(320.0, 640.0, 0.16, 0.28, "triangulo"))
	_streams["pulo_duplo"] = _wav(_misturar(_tom(520.0, 980.0, 0.16, 0.26, "triangulo"), _ruido(0.12, 0.12, 0.4)))
	_streams["coleta"] = _wav(_misturar(_tom(1046.0, 1046.0, 0.12, 0.3), _tom(1568.0, 1568.0, 0.16, 0.26), 0.07))
	_streams["cristal_grande"] = _wav(_misturar(
		_misturar(_tom(784.0, 784.0, 0.16, 0.3), _tom(1046.0, 1046.0, 0.16, 0.3), 0.09),
		_tom(1568.0, 1568.0, 0.3, 0.3), 0.18))
	_streams["vida"] = _wav(_misturar(_tom(659.0, 659.0, 0.14, 0.3), _tom(988.0, 988.0, 0.2, 0.3), 0.1))
	_streams["bloqueio"] = _wav(_misturar(_tom(1900.0, 1700.0, 0.14, 0.32), _ruido(0.08, 0.2, 0.1)))
	_streams["sem_municao"] = _wav(_tom(180.0, 140.0, 0.09, 0.3, "quadrada"))
	_streams["checkpoint"] = _wav(_misturar(_tom(587.0, 587.0, 0.14, 0.3), _tom(880.0, 880.0, 0.24, 0.3), 0.11))
	_streams["chefao"] = _wav(_misturar(_tom(98.0, 73.0, 0.9, 0.65, "serra"), _tom(147.0, 110.0, 0.9, 0.4, "serra")))
	_streams["telegrafo"] = _wav(_tom(1244.0, 1244.0, 0.09, 0.22, "quadrada"))
	_streams["vitoria"] = _wav(_misturar(
		_misturar(_tom(523.0, 523.0, 0.18, 0.32), _tom(659.0, 659.0, 0.18, 0.32), 0.14),
		_misturar(_tom(784.0, 784.0, 0.18, 0.32), _tom(1046.0, 1046.0, 0.42, 0.36), 0.14), 0.28))
	_streams["derrota"] = _wav(_misturar(_tom(392.0, 392.0, 0.25, 0.34, "triangulo"),
		_tom(311.0, 233.0, 0.5, 0.34, "triangulo"), 0.22))
	_streams["desbloqueio"] = _wav(_misturar(
		_misturar(_tom(880.0, 880.0, 0.14, 0.3), _tom(1174.0, 1174.0, 0.14, 0.3), 0.1),
		_tom(1760.0, 1760.0, 0.34, 0.3), 0.2))
	_streams["clique"] = _wav(_tom(740.0, 660.0, 0.06, 0.24, "triangulo"))
	_streams["quebrou"] = _wav(_ruido(0.3, 0.5, 0.55))
	_streams["vassoura"] = _wav(_tom(440.0, 1180.0, 0.4, 0.3, "triangulo"))

func _gerar_musica() -> AudioStreamWAV:
	# Loop original de 16s: arpejo de caixinha de musica sobre Am - F - C - G
	# (progressao comum, melodia propria) + baixo suave. Clima magico.
	var taxa := 11025
	var dur := 16.0
	var n := int(dur * taxa)
	var out := PackedFloat32Array()
	out.resize(n)
	# acordes (frequencias base): Am, F, C, G
	var acordes := [
		[220.0, 261.63, 329.63, 440.0],
		[174.61, 220.0, 261.63, 349.23],
		[196.0, 261.63, 329.63, 392.0],
		[196.0, 246.94, 293.66, 392.0],
	]
	var padrao := [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 3, 2, 1]
	var passo := 0.25 # colcheia a 120bpm -> 64 notas em 16s
	for s in 64:
		var acorde: Array = acordes[(s / 16) % 4]
		var freq: float = acorde[padrao[s % 16]] * 2.0
		var ini := int(s * passo * taxa)
		var comp := int(0.9 * taxa)
		for i in comp:
			var idx := ini + i
			if idx >= n:
				break
			var t := float(i) / taxa
			var env: float = exp(-t * 5.5)
			out[idx] += (sin(freq * TAU * t) + 0.35 * sin(freq * 2.0 * TAU * t)) * env * 0.16
		# baixo na cabeca de cada compasso (a cada 4 passos)
		if s % 4 == 0:
			var bf: float = acorde[0] * 0.5
			var bcomp := int(1.0 * taxa)
			for i in bcomp:
				var idx2 := ini + i
				if idx2 >= n:
					break
				var t2 := float(i) / taxa
				out[idx2] += sin(bf * TAU * t2) * exp(-t2 * 2.6) * 0.20
	for i in n:
		out[i] = clampf(out[i], -0.92, 0.92)
	return _wav(out, taxa, true)
