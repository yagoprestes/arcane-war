extends Node
## Som 100% procedural do Arcane War: efeitos e musica gerados em codigo
## (AudioStreamWAV montado em runtime). Nenhum arquivo de audio, nenhuma
## musica de terceiros: trilhas e jingles sao composicoes originais.
##
## API publica (compativel com a v3, tudo aditivo):
##   som.tocar("tiro")                    -> bool (tocou ou nao)
##   som.tocar("coleta", 1.2, -4.0)       pitch e volume_db opcionais
##   som.ligar_musica()                   chamar no 1o clique/tecla (autoplay)
##   som.parar_musica()
##   som.alternar_mudo() -> bool          estado novo do mudo
##   som.definir_mudo(true/false) / som.mudo (leitura e escrita)
##   som.definir_intensidade(0|1|2)       0 exploracao, 1 combate, 2 chefao
##   som.definir_intensidade(-1)          volta ao modo automatico (padrao)
##   som.intensidade() -> int
##   som.definir_mundo(0..5)              tema musical do mundo (ver _tema)
##   som.mundo() -> int
##   som.definir_volume_musica(db) / som.definir_volume_efeitos(db)
##   som.tem_efeito(nome) / som.nomes_efeitos()
##
## Sem o main chamar definir_intensidade, a intensidade e automatica:
## efeitos de combate recentes sobem para 1, sons de chefao/telegrafo/furia
## sobem para 2, vitoria/derrota/menu voltam para 0. Crossfade suave entre
## as 3 camadas (mesmo loop de 16s, sincronizadas). Buffers sao gerados uma
## vez e cacheados por mundo; players sao reutilizados (pool com roubo da
## voz mais antiga). Limiter no barramento Master + soft-clip nos buffers.

const TAXA := 22050
const TAXA_MUSICA := 11025
const DUR_LOOP := 16.0
const VOL_MUSICA_DB := -15.0
const TAM_TABELA := 2048
# ganho linear de cada camada [exploracao, combate, chefao] por intensidade
const GANHOS_CAMADA := [[1.0, 0.0, 0.0], [0.38, 1.0, 0.0], [0.18, 0.5, 1.0]]
const PICO_CAMADA := [0.82, 0.88, 0.90]
# variacao aleatoria de pitch por efeito (anti-repeticao); 0 = identidade fixa
const VARIACAO_PITCH := {
	"tiro": 0.06, "fogo": 0.05, "raio": 0.06, "gelo": 0.04, "luz": 0.03,
	"explosao": 0.05, "nova": 0.02, "acerto": 0.045, "morte_inimigo": 0.07,
	"dano": 0.04, "pulo": 0.035, "pulo_duplo": 0.035, "coleta": 0.02,
	"moeda": 0.03, "bloqueio": 0.03, "quebrou": 0.08, "passo": 0.10,
	"dash": 0.06, "aterrissagem": 0.06, "clique": 0.015, "selecao": 0.01,
	"chefao": 0.015, "telegrafo": 0.0, "vitoria": 0.0, "derrota": 0.0,
	"chefao_derrotado": 0.0, "segredo": 0.0, "poder_novo": 0.0,
	"estrela": 0.0, "aberto": 0.0, "furia": 0.02, "cadeado": 0.02,
}
# maximo de vozes simultaneas do mesmo efeito (evita pilha que clipa)
const LIMITE_SIMULTANEO := {
	"tiro": 4, "acerto": 3, "coleta": 3, "moeda": 3, "clique": 2,
	"selecao": 2, "passo": 2, "explosao": 3, "morte_inimigo": 3,
	"telegrafo": 2, "bloqueio": 3, "dano": 2,
}
# quanto cada efeito "esquenta" a intensidade automatica
const CALOR := {
	"tiro": 0.55, "fogo": 0.7, "raio": 0.7, "gelo": 0.6, "luz": 0.6,
	"nova": 2.4, "acerto": 0.8, "morte_inimigo": 1.4, "dano": 1.6,
	"explosao": 2.2, "bloqueio": 0.9, "granada": 0.8, "quebrou": 0.5,
}
# efeitos que nao sao roubados do pool enquanto recentes
const PROTEGIDOS := ["vitoria", "derrota", "chefao_derrotado", "segredo",
	"poder_novo", "estrela", "aberto"]

var mudo := false:
	set(valor):
		mudo = valor
		_aplicar_mudo()

var _streams := {}
var _players: Array = []
var _player_nome: Array = []
var _player_inicio: Array = []
var _camada_players: Array = []
var _cache_mundos := {} # mundo -> [stream exploracao, combate, chefao]
var _musica_ligada := false
var _mundo := 0
var _intensidade := 0
var _intensidade_manual := false
var _ganhos_atuais := [1.0, 0.0, 0.0]
var _calor := 0.0
var _tempo_chefao := 0.0
var _pos_musica := 0.0
var _vol_musica_extra_db := 0.0
var _vol_efeitos_db := 0.0
var _ultimo_desvio := {}
var _tabela_seno := PackedFloat32Array()
var _env_cache := {}
var _fila_geracao: Array = [] # trabalhos de musica fatiados por frame
var _gerando := {} # mundo -> [camada0, camada1, camada2] em construcao
var orcamento_geracao_us := 4000 # teto de geracao por frame (main ajusta)
var _env_efeito_cache := {}

func _ready() -> void:
	_tabela_seno.resize(TAM_TABELA)
	for i in TAM_TABELA:
		_tabela_seno[i] = sin(TAU * float(i) / TAM_TABELA)
	_gerar_efeitos()
	for i in 18:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
		_player_nome.append("")
		_player_inicio.append(0.0)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -80.0
		add_child(p)
		_camada_players.append(p)
	_instalar_limiter()
	_atualizar_volumes_camada()
	# pre-gera os temas aos poucos (orcamento por frame), comecando pelo
	# mundo atual: quando o jogador trocar de mundo, ja esta em cache
	_enfileirar_mundo(_mundo, true)
	for m in 6:
		_enfileirar_mundo(m, false)

func _process(delta: float) -> void:
	_processar_fila_geracao()
	if _tempo_chefao > 0.0:
		_tempo_chefao = maxf(0.0, _tempo_chefao - delta)
	if _calor > 0.0:
		_calor = maxf(0.0, _calor - delta * 1.1)
	_atualizar_intensidade_auto()
	if not _musica_ligada:
		return
	# crossfade exponencial (~1,5s ate assentar), sem alocacao por frame
	var k := 1.0 - exp(-delta * 2.0)
	var alvo: Array = GANHOS_CAMADA[_intensidade]
	var mudou := false
	for i in 3:
		var g: float = lerpf(_ganhos_atuais[i], float(alvo[i]), k)
		if absf(g - float(alvo[i])) < 0.002:
			g = float(alvo[i])
		if g != _ganhos_atuais[i]:
			_ganhos_atuais[i] = g
			mudou = true
	if mudou:
		_atualizar_volumes_camada()

# ---------------- API de efeitos ----------------
func tocar(nome: String, pitch: float = 1.0, volume_db: float = 0.0) -> bool:
	if not _streams.has(nome):
		return false
	_registrar_evento(nome)
	if mudo:
		return false
	var idx := _escolher_player(nome)
	if idx < 0:
		return false
	var player: AudioStreamPlayer = _players[idx]
	player.stream = _streams[nome]
	player.pitch_scale = clampf(pitch * (1.0 + _desvio_pitch(nome)), 0.25, 4.0)
	player.volume_db = clampf(volume_db + _vol_efeitos_db, -40.0, 6.0)
	player.play()
	_player_nome[idx] = nome
	_player_inicio[idx] = Time.get_ticks_msec() / 1000.0
	return true

func tem_efeito(nome: String) -> bool:
	return _streams.has(nome)

func nomes_efeitos() -> Array:
	var nomes := _streams.keys()
	nomes.sort()
	return nomes

func definir_volume_efeitos(db: float) -> void:
	_vol_efeitos_db = clampf(db, -40.0, 6.0)

# ---------------- API de musica ----------------
func ligar_musica() -> void:
	# navegador so libera audio depois do primeiro clique/tecla do jogador;
	# chamar de novo e seguro (retoma se estiver parada e sem mudo)
	_musica_ligada = true
	if _cache_mundos.has(_mundo):
		if not mudo and not _camada_players[0].playing:
			_tocar_camadas(_pos_musica)
	else:
		_enfileirar_mundo(_mundo, true) # toca sozinho quando ficar pronto

func parar_musica() -> void:
	_musica_ligada = false
	_pos_musica = 0.0
	for p in _camada_players:
		p.stop()

func definir_intensidade(nivel: int) -> int:
	if nivel < 0:
		_intensidade_manual = false
		_atualizar_intensidade_auto()
	else:
		_intensidade_manual = true
		_intensidade = clampi(nivel, 0, 2)
	return _intensidade

func intensidade() -> int:
	return _intensidade

func intensidade_automatica() -> bool:
	return not _intensidade_manual

func definir_mundo(indice: int) -> int:
	var novo := clampi(indice, 0, 5)
	if novo == _mundo and _cache_mundos.has(novo):
		return _mundo
	_mundo = novo
	if _musica_ligada:
		if _cache_mundos.has(_mundo):
			# troca na hora mantendo a posicao do loop
			if not mudo:
				_tocar_camadas(_posicao_atual())
		else:
			# gera fatiado entre frames; a musica atual segue tocando
			# ate o tema novo ficar pronto (sem congelar o jogo)
			_enfileirar_mundo(_mundo, true)
	return _mundo

func mundo() -> int:
	return _mundo

func definir_volume_musica(db: float) -> void:
	_vol_musica_extra_db = clampf(db, -40.0, 6.0)
	_atualizar_volumes_camada()

# ---------------- mudo ----------------
func alternar_mudo() -> bool:
	mudo = not mudo
	return mudo

func definir_mudo(valor: bool) -> void:
	mudo = valor

func esta_mudo() -> bool:
	return mudo

func _aplicar_mudo() -> void:
	if _camada_players.is_empty():
		return # ainda no _ready; o estado fica guardado na variavel
	if mudo:
		if _camada_players[0].playing:
			_pos_musica = _posicao_atual()
		for p in _camada_players:
			p.stop()
		for p in _players:
			p.stop()
	elif _musica_ligada:
		if _cache_mundos.has(_mundo):
			_tocar_camadas(_pos_musica)
		else:
			_enfileirar_mundo(_mundo, true)

# ---------------- intensidade automatica ----------------
func _registrar_evento(nome: String) -> void:
	match nome:
		"chefao", "furia":
			_tempo_chefao = 28.0
			_calor = maxf(_calor, 8.0)
		"telegrafo", "aberto":
			_tempo_chefao = maxf(_tempo_chefao, 12.0)
			_calor = maxf(_calor, 8.0)
		"vitoria", "derrota", "chefao_derrotado", "menu_abrir", "voltar":
			_tempo_chefao = 0.0
			_calor = 0.0
		_:
			_calor = minf(_calor + float(CALOR.get(nome, 0.0)), 14.0)
	_atualizar_intensidade_auto()

func _atualizar_intensidade_auto() -> void:
	if _intensidade_manual:
		return
	if _tempo_chefao > 0.0:
		_intensidade = 2
	elif _calor >= 4.5:
		_intensidade = 1
	elif _calor < 1.8:
		_intensidade = 0
	# entre 1.8 e 4.5 mantem o nivel atual (histerese, sem piscar)

# ---------------- pool de players ----------------
func _escolher_player(nome: String) -> int:
	var limite := int(LIMITE_SIMULTANEO.get(nome, 99))
	var iguais := 0
	var mais_antigo_igual := -1
	var livre := -1
	var mais_antigo := -1
	var agora := Time.get_ticks_msec() / 1000.0
	for i in _players.size():
		var p: AudioStreamPlayer = _players[i]
		if not p.playing:
			if livre < 0:
				livre = i
			continue
		if _player_nome[i] == nome:
			iguais += 1
			if mais_antigo_igual < 0 or _player_inicio[i] < _player_inicio[mais_antigo_igual]:
				mais_antigo_igual = i
		var protegido: bool = _player_nome[i] in PROTEGIDOS \
			and agora - _player_inicio[i] < 0.6
		if not protegido and (mais_antigo < 0 \
				or _player_inicio[i] < _player_inicio[mais_antigo]):
			mais_antigo = i
	if iguais >= limite and mais_antigo_igual >= 0:
		return mais_antigo_igual # rouba a voz mais antiga do mesmo efeito
	if livre >= 0:
		return livre
	return mais_antigo # pool cheio: rouba a voz mais antiga nao protegida

func _desvio_pitch(nome: String) -> float:
	var amp := float(VARIACAO_PITCH.get(nome, 0.03))
	if amp <= 0.0:
		return 0.0
	var desvio := randf_range(-amp, amp)
	var anterior := float(_ultimo_desvio.get(nome, 0.0))
	# nunca repete quase o mesmo desvio duas vezes seguidas
	if absf(desvio - anterior) < amp * 0.35:
		desvio = -desvio if absf(desvio) > amp * 0.2 else amp * (1.0 if anterior <= 0.0 else -1.0)
	_ultimo_desvio[nome] = desvio
	return desvio

func _instalar_limiter() -> void:
	if AudioServer.bus_count == 0:
		return
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectLimiter:
			return
	var lim := AudioEffectLimiter.new()
	lim.ceiling_db = -1.0
	lim.threshold_db = -5.0
	AudioServer.add_bus_effect(0, lim)

# ---------------- camadas musicais ----------------
func _garantir_camadas(mundo_idx: int) -> void:
	# versao sincrona (testes/uso pontual); o jogo usa a fila fatiada
	if _cache_mundos.has(mundo_idx):
		return
	var camadas: Array = []
	for camada in 3:
		camadas.append(_gerar_camada(mundo_idx, camada))
	_cache_mundos[mundo_idx] = camadas

func _enfileirar_mundo(mundo_idx: int, prioridade: bool) -> void:
	if _cache_mundos.has(mundo_idx) or _gerando.has(mundo_idx):
		if prioridade and _gerando.has(mundo_idx):
			# move os trabalhos desse mundo para a frente da fila
			var frente: Array = []
			var resto: Array = []
			for job in _fila_geracao:
				if int(job["mundo"]) == mundo_idx:
					frente.append(job)
				else:
					resto.append(job)
			_fila_geracao = frente + resto
		return
	_gerando[mundo_idx] = [null, null, null]
	var jobs: Array = []
	for camada in 3:
		var out := PackedFloat32Array()
		out.resize(int(DUR_LOOP * TAXA_MUSICA))
		jobs.append({"mundo": mundo_idx, "camada": camada, "out": out,
			"tarefas": _tarefas_camada(mundo_idx, camada, out), "idx": 0})
	if prioridade:
		_fila_geracao = jobs + _fila_geracao
	else:
		_fila_geracao += jobs

func _processar_fila_geracao() -> void:
	# orcamento de ~4ms por frame: a musica nasce sem travar o jogo
	if _fila_geracao.is_empty():
		return
	var limite := Time.get_ticks_usec() + orcamento_geracao_us
	while not _fila_geracao.is_empty():
		var job: Dictionary = _fila_geracao[0]
		var tarefas: Array = job["tarefas"]
		if int(job["idx"]) < tarefas.size():
			tarefas[int(job["idx"])].call()
			job["idx"] = int(job["idx"]) + 1
		if int(job["idx"]) >= tarefas.size():
			_fila_geracao.pop_front()
			var mundo_idx := int(job["mundo"])
			var camada := int(job["camada"])
			var out: PackedFloat32Array = job["out"]
			_gerando[mundo_idx][camada] = _wav(out, TAXA_MUSICA, true,
				_ganho_normalizacao(out, float(PICO_CAMADA[camada])))
			if _gerando[mundo_idx][0] != null and _gerando[mundo_idx][1] != null \
					and _gerando[mundo_idx][2] != null:
				_cache_mundos[mundo_idx] = _gerando[mundo_idx]
				_gerando.erase(mundo_idx)
				if mundo_idx == _mundo and _musica_ligada and not mudo:
					_tocar_camadas(_posicao_atual())
		if Time.get_ticks_usec() >= limite:
			break

func _tocar_camadas(pos: float) -> void:
	var camadas: Array = _cache_mundos[_mundo]
	for i in 3:
		var p: AudioStreamPlayer = _camada_players[i]
		p.stream = camadas[i]
		p.play(fmod(pos, DUR_LOOP))
	_atualizar_volumes_camada()

func _posicao_atual() -> float:
	if _camada_players.is_empty() or not _camada_players[0].playing:
		return _pos_musica
	return _camada_players[0].get_playback_position()

func _atualizar_volumes_camada() -> void:
	for i in _camada_players.size():
		var g := float(_ganhos_atuais[i])
		var p: AudioStreamPlayer = _camada_players[i]
		p.volume_db = -80.0 if g < 0.001 else \
			VOL_MUSICA_DB + _vol_musica_extra_db + linear_to_db(g)

## Temas dos 6 mundos: raiz, progressao (semitons a partir da raiz + terca
## do acorde), padrao do arpejo (16 passos, -1 = pausa), timbre (amplitudes
## dos harmonicos 2/3/4), forca da percussao e detalhes. Tudo no mesmo loop
## de 16s para as camadas e trocas de mundo ficarem sincronizadas.
func _tema(mundo_idx: int) -> Dictionary:
	match mundo_idx:
		1: # Vila de Eldoria: maior, quente, saltitante
			return {"raiz": 261.63, "prog": [[0, 4], [-5, 4], [-3, 3], [-7, 4]],
				"padrao": [0, 1, 2, 4, 3, 2, 1, 2, 0, 1, 2, 4, 5, 4, 3, 2],
				"harm": [0.12, 0.05, 0.0], "harm_pad": [0.18, 0.04, 0.0],
				"perc": 0.5, "oitava": 1.0, "eco": false, "vento": 0.0,
				"esparso": false}
		2: # Academia Arcana: menor harmonico, brilhante, arpejo rapido
			return {"raiz": 293.66, "prog": [[0, 3], [5, 3], [-4, 4], [-5, 4]],
				"padrao": [0, 2, 4, 5, 4, 2, 1, 2, 0, 2, 4, 5, 3, 4, 2, 1],
				"harm": [0.5, 0.25, 0.1], "harm_pad": [0.3, 0.1, 0.0],
				"perc": 0.7, "oitava": 1.0, "eco": true, "vento": 0.0,
				"esparso": false}
		3: # Ruinas Antigas: frigio, oco, esparso, drone grave
			return {"raiz": 164.81, "prog": [[0, 3], [1, 4], [0, 3], [-5, 4]],
				"padrao": [0, -1, 2, -1, 3, -1, 2, -1, 0, -1, -1, 2, 1, -1, 2, -1],
				"harm": [0.05, 0.3, 0.0], "harm_pad": [0.04, 0.2, 0.0],
				"perc": 0.45, "oitava": 1.0, "eco": false, "vento": 0.0,
				"esparso": true}
		4: # Montanhas de Drakmor: menor frio, baixo dirigido, vento
			return {"raiz": 196.0, "prog": [[0, 3], [-4, 4], [3, 4], [-2, 4]],
				"padrao": [0, 0, 2, 4, 3, 3, 2, 1, 0, 0, 2, 4, 5, 4, 3, 2],
				"harm": [0.45, 0.22, 0.1], "harm_pad": [0.28, 0.08, 0.0],
				"perc": 0.9, "oitava": 1.0, "eco": false, "vento": 0.10,
				"esparso": false}
		5: # Fortaleza do Eclipse: menor sombrio, grave, percussao pesada
			return {"raiz": 185.0, "prog": [[0, 3], [-4, 4], [5, 3], [-5, 4]],
				"padrao": [0, 1, 0, 2, 0, 1, 3, 2, 0, 1, 0, 2, 4, 3, 2, 1],
				"harm": [0.6, 0.15, 0.05], "harm_pad": [0.35, 0.1, 0.0],
				"perc": 1.0, "oitava": 0.5, "eco": false, "vento": 0.0,
				"esparso": false}
		_: # 0 Floresta dos Sussurros: menor dorico, caixinha de musica
			return {"raiz": 220.0, "prog": [[0, 3], [-4, 4], [3, 4], [-2, 4]],
				"padrao": [0, 2, 4, 3, 2, 4, 5, 4, 0, 2, 4, 3, 2, 3, 2, 1],
				"harm": [0.35, 0.08, 0.0], "harm_pad": [0.25, 0.05, 0.0],
				"perc": 0.35, "oitava": 1.0, "eco": false, "vento": 0.0,
				"esparso": false}

## Voz longa vira varias tarefas (fatias de amostras) para nenhuma
## tarefa sozinha estourar o orcamento do frame.
func _tarefas_voz(out: PackedFloat32Array, inicio: float, freq: float,
		freq_fim: float, dur: float, vol: float, harm: Array,
		decaimento: float, ataque: float = 0.01, modo_env: int = 0) -> Array:
	var comp := int(dur * TAXA_MUSICA)
	var fatias := clampi(int(dur / 0.4), 1, 6)
	var lista: Array = []
	for k in fatias:
		lista.append(Callable(self, "_voz").bind(out, inicio, freq, freq_fim,
			dur, vol, harm, decaimento, ataque, modo_env,
			comp * k / fatias, comp * (k + 1) / fatias))
	return lista

func _tarefas_pad(out: PackedFloat32Array, inicio: float, freqs: Array,
		dur: float, vol: float, harm: Array) -> Array:
	var comp := int(dur * TAXA_MUSICA)
	var lista: Array = []
	for k in 6:
		lista.append(Callable(self, "_voz_acorde").bind(out, inicio, freqs,
			dur, vol, harm, comp * k / 6, comp * (k + 1) / 6))
	return lista

## Monta a lista de tarefas (uma voz por tarefa) de uma camada musical.
## Executar tudo de uma vez = geracao sincrona; executar aos poucos com
## orcamento por frame = sem congelar o jogo ao trocar de mundo.
func _tarefas_camada(mundo_idx: int, camada: int,
		out: PackedFloat32Array) -> Array:
	var tarefas: Array = []
	var tema := _tema(mundo_idx)
	var raiz := float(tema["raiz"])
	var prog: Array = tema["prog"]
	var padrao: Array = tema["padrao"]
	var harm: Array = tema["harm"]
	var harm_pad: Array = tema["harm_pad"]
	var perc := float(tema["perc"])
	var pad_vol: float = [0.065, 0.048, 0.055][camada]
	for compasso in 4:
		var acorde: Array = prog[compasso]
		var base: float = raiz * pow(2.0, float(acorde[0]) / 12.0)
		var terca := float(acorde[1])
		# tons do acorde: fundamental, terca, quinta, oitava e extensoes
		var tons: Array = []
		for semi in [0.0, terca, 7.0, 12.0, terca + 12.0, 19.0]:
			tons.append(base * pow(2.0, semi / 12.0))
		var ini := compasso * 4.0
		# pad do acorde inteiro (cola as camadas no crossfade)
		var freqs_pad := [tons[0], tons[1], tons[2]]
		if camada == 2:
			freqs_pad[0] = tons[0] * 0.5
		tarefas += _tarefas_pad(out, ini, freqs_pad, 4.0, pad_vol, harm_pad)
		# baixo + percussao conforme a intensidade
		match camada:
			0:
				tarefas += _tarefas_voz(out, ini, base * 0.5, base * 0.5, 3.0, 0.20,
					[0.25, 0.0, 0.0], 0.55, 0.02)
				tarefas += _tarefas_voz(out, ini + 2.0, tons[2] * 0.5, tons[2] * 0.5, 1.8, 0.10,
					[0.2, 0.0, 0.0], 0.8, 0.02)
			1:
				for s in 8:
					var mult := 2.0 if s % 4 == 3 else 1.0
					tarefas += _tarefas_voz(out, ini + s * 0.5, base * 0.5 * mult,
						base * 0.5 * mult, 0.24, 0.24, [0.35, 0.1, 0.0], 6.0, 0.005)
				for s in [0, 4, 8, 12]:
					tarefas += _tarefas_voz(out, ini + s * 0.25, 125.0, 44.0, 0.18,
						0.5 * perc + 0.15, [0.0, 0.0, 0.0], 9.0, 0.002)
				for s in [2, 6, 10, 14]:
					tarefas.append(Callable(self, "_percussao").bind(out, ini + s * 0.25, 0.05, 0.16 * perc, 0.1, true))
			2:
				var ostinato := [1.0, 1.0, 2.0, 1.0, 1.5, 1.0, 2.0, 1.0,
					1.0, 1.0, 2.0, 1.0, 1.189, 1.0, 1.5, 2.0]
				for s in 16:
					var f2: float = base * 0.5 * float(ostinato[s])
					tarefas += _tarefas_voz(out, ini + s * 0.25, f2, f2, 0.17, 0.22,
						[0.55, 0.25, 0.1], 7.0, 0.004)
				tarefas += _tarefas_voz(out, ini, base * 0.25, base * 0.25, 4.0, 0.13,
					[0.3, 0.0, 0.0], 0.3, 0.4, 1)
				for s in [0, 4, 8, 12, 14]:
					tarefas += _tarefas_voz(out, ini + s * 0.25, 130.0, 40.0, 0.2,
						0.55 * perc + 0.2, [0.0, 0.0, 0.0], 9.0, 0.002)
				for s in [4, 12]:
					tarefas.append(Callable(self, "_percussao").bind(out, ini + s * 0.25, 0.16, 0.30 * perc, 0.45, false))
				for s in 16:
					if s % 2 == 1:
						tarefas.append(Callable(self, "_percussao").bind(out, ini + s * 0.25, 0.04, 0.10 * perc, 0.1, true))
				if compasso % 2 == 0:
					# sino de tritono: assinatura sombria do chefao
					tarefas += _tarefas_voz(out, ini, base * 1.4142, base * 1.4142, 1.4, 0.05,
						[0.4, 0.15, 0.0], 2.5, 0.005)
		# arpejo (melodia original gerada pelo padrao sobre o acorde)
		for s in 16:
			var idx := int(padrao[s])
			if idx < 0:
				continue
			if camada == 0 and s % 2 == 1 and not bool(tema["esparso"]):
				continue
			var freq: float = tons[idx] * 2.0 * float(tema["oitava"])
			match camada:
				0:
					tarefas += _tarefas_voz(out, ini + s * 0.25, freq, freq, 0.8, 0.13, harm, 3.2)
				1:
					tarefas += _tarefas_voz(out, ini + s * 0.25, freq, freq, 0.42, 0.14, harm, 5.5)
					if bool(tema["eco"]):
						var eco_f: float = tons[(idx + 2) % 6] * 2.0
						tarefas += _tarefas_voz(out, ini + s * 0.25 + 0.125, eco_f, eco_f, 0.22,
							0.055, harm, 7.0)
				2:
					if s % 4 == 2:
						freq *= 2.0
					tarefas += _tarefas_voz(out, ini + s * 0.25, freq, freq, 0.32, 0.11, harm, 7.0)
	if camada == 0 and float(tema["vento"]) > 0.0:
		tarefas.append(Callable(self, "_vento").bind(out, float(tema["vento"])))
	return tarefas

func _gerar_camada(mundo_idx: int, camada: int) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(DUR_LOOP * TAXA_MUSICA))
	for tarefa in _tarefas_camada(mundo_idx, camada, out):
		tarefa.call()
	return _wav(out, TAXA_MUSICA, true,
		_ganho_normalizacao(out, float(PICO_CAMADA[camada])))

## Voz aditiva com tabela de seno (rapida, sem sin() por amostra).
## modo_env: 0 = decaimento exponencial, 1 = pad (ataque/release longos).
func _voz(out: PackedFloat32Array, inicio: float, freq: float, freq_fim: float,
		dur: float, vol: float, harm: Array, decaimento: float,
		ataque: float = 0.01, modo_env: int = 0,
		faixa_ini: int = 0, faixa_fim: int = -1) -> void:
	var n := out.size()
	var ini := int(inicio * TAXA_MUSICA) % n
	var comp := int(dur * TAXA_MUSICA)
	var env := _envelope(comp, decaimento, ataque, modo_env)
	var h2 := float(harm[0])
	var h3 := float(harm[1])
	var h4 := float(harm[2])
	var tab := _tabela_seno
	var inc := freq * TAM_TABELA / TAXA_MUSICA
	var dinc := (freq_fim - freq) * TAM_TABELA / TAXA_MUSICA / maxf(float(comp), 1.0)
	if faixa_fim < 0:
		faixa_fim = comp
	var fase := fmod(inc * faixa_ini, TAM_TABELA)
	inc += dinc * faixa_ini
	var primeiro := mini(comp, n - ini)
	for trecho in 2:
		var i_ini := maxi(0 if trecho == 0 else primeiro, faixa_ini)
		var i_fim := mini(primeiro if trecho == 0 else comp, faixa_fim)
		if i_ini >= i_fim:
			# avanca a fase pelo trecho pulado para a fatia seguinte
			var pulados := (primeiro if trecho == 0 else comp) \
				- (0 if trecho == 0 else primeiro)
			fase = fmod(fase + inc * pulados, TAM_TABELA)
			inc += dinc * pulados
			continue
		var destino := (ini if trecho == 0 else 0) - i_ini
		for i in range(i_ini, i_fim):
			var amostra := tab[int(fase)]
			if h2 != 0.0:
				amostra += h2 * tab[int(fase * 2.0) & (TAM_TABELA - 1)]
			if h3 != 0.0:
				amostra += h3 * tab[int(fase * 3.0) & (TAM_TABELA - 1)]
			if h4 != 0.0:
				amostra += h4 * tab[int(fase * 4.0) & (TAM_TABELA - 1)]
			out[destino + i] += amostra * env[i] * vol
			fase += inc
			if fase >= TAM_TABELA:
				fase -= TAM_TABELA
			inc += dinc

## Pad de acorde: 3 tons num loop so (envelope de pad, ataque/release longos).
func _voz_acorde(out: PackedFloat32Array, inicio: float, freqs: Array,
		dur: float, vol: float, harm: Array,
		faixa_ini: int = 0, faixa_fim: int = -1) -> void:
	var n := out.size()
	var ini := int(inicio * TAXA_MUSICA) % n
	var comp := int(dur * TAXA_MUSICA)
	var env := _envelope(comp, 0.4, 0.7, 1)
	var h2 := float(harm[0])
	var h3 := float(harm[1])
	var tab := _tabela_seno
	var inc_a: float = float(freqs[0]) * TAM_TABELA / TAXA_MUSICA
	var inc_b: float = float(freqs[1]) * TAM_TABELA / TAXA_MUSICA
	var inc_c: float = float(freqs[2]) * TAM_TABELA / TAXA_MUSICA
	if faixa_fim < 0:
		faixa_fim = comp
	var pa := fmod(inc_a * faixa_ini, TAM_TABELA)
	var pb := fmod(inc_b * faixa_ini, TAM_TABELA)
	var pc := fmod(inc_c * faixa_ini, TAM_TABELA)
	var primeiro := mini(comp, n - ini)
	for trecho in 2:
		var i_ini := maxi(0 if trecho == 0 else primeiro, faixa_ini)
		var i_fim := mini(primeiro if trecho == 0 else comp, faixa_fim)
		if i_ini >= i_fim:
			var pulados := (primeiro if trecho == 0 else comp) \
				- (0 if trecho == 0 else primeiro)
			pa = fmod(pa + inc_a * pulados, TAM_TABELA)
			pb = fmod(pb + inc_b * pulados, TAM_TABELA)
			pc = fmod(pc + inc_c * pulados, TAM_TABELA)
			continue
		var destino := (ini if trecho == 0 else 0) - i_ini
		for i in range(i_ini, i_fim):
			var amostra := tab[int(pa)] + tab[int(pb)] + tab[int(pc)]
			if h2 != 0.0:
				amostra += h2 * (tab[int(pa * 2.0) & (TAM_TABELA - 1)]
					+ tab[int(pb * 2.0) & (TAM_TABELA - 1)]
					+ tab[int(pc * 2.0) & (TAM_TABELA - 1)])
			if h3 != 0.0:
				amostra += h3 * (tab[int(pa * 3.0) & (TAM_TABELA - 1)]
					+ tab[int(pb * 3.0) & (TAM_TABELA - 1)]
					+ tab[int(pc * 3.0) & (TAM_TABELA - 1)])
			out[destino + i] += amostra * env[i] * vol
			pa += inc_a
			if pa >= TAM_TABELA:
				pa -= TAM_TABELA
			pb += inc_b
			if pb >= TAM_TABELA:
				pb -= TAM_TABELA
			pc += inc_c
			if pc >= TAM_TABELA:
				pc -= TAM_TABELA

func _percussao(out: PackedFloat32Array, inicio: float, dur: float,
		vol: float, grave: float, agudo: bool) -> void:
	var n := out.size()
	var ini := int(inicio * TAXA_MUSICA) % n
	var comp := int(dur * TAXA_MUSICA)
	var env := _envelope(comp, 16.0 if agudo else 11.0, 0.001, 0)
	var ultimo := 0.0
	var estado := randi() | 1
	for i in comp:
		estado = (estado * 1103515245 + 12345) & 0x7FFFFFFF
		var bruto := float(estado) / 1073741824.0 - 1.0
		ultimo = lerpf(bruto, ultimo, grave)
		var amostra := (bruto - ultimo) if agudo else ultimo
		var idx := ini + i
		if idx >= n:
			idx -= n
		out[idx] += amostra * env[i] * vol

func _vento(out: PackedFloat32Array, vol: float) -> void:
	# ruido grave com swell de 2 ciclos por loop: zero nas pontas, sem clique
	var n := out.size()
	var ultimo := 0.0
	var swell := 0.0
	var estado := randi() | 1
	for i in n:
		if i % 64 == 0:
			swell = 0.5 - 0.5 * cos(TAU * 2.0 * float(i) / float(n))
		estado = (estado * 1103515245 + 12345) & 0x7FFFFFFF
		ultimo = lerpf(float(estado) / 1073741824.0 - 1.0, ultimo, 0.997)
		out[i] += ultimo * swell * vol

func _envelope(comp: int, decaimento: float, ataque: float,
		modo: int) -> PackedFloat32Array:
	var chave := "%d|%.2f|%.3f|%d" % [comp, decaimento, ataque, modo]
	if _env_cache.has(chave):
		return _env_cache[chave]
	var env := PackedFloat32Array()
	env.resize(comp)
	var dur := float(comp) / TAXA_MUSICA
	for i in comp:
		var t := float(i) / TAXA_MUSICA
		var a := clampf(t / maxf(ataque, 0.0005), 0.0, 1.0)
		a = a * a * (3.0 - 2.0 * a)
		var e: float
		if modo == 1:
			var release := clampf((dur - t) / 0.6, 0.0, 1.0)
			e = a * release * (0.85 + 0.15 * exp(-decaimento * t))
		else:
			var fim := clampf((dur - t) / 0.008, 0.0, 1.0)
			e = a * exp(-decaimento * t) * fim
		env[i] = e
	_env_cache[chave] = env
	return env

func _ganho_normalizacao(out: PackedFloat32Array, pico_alvo: float) -> float:
	var pico := 0.0
	for i in range(0, out.size(), 2):
		pico = maxf(pico, absf(out[i]))
	return pico_alvo / pico if pico > 0.0001 else 1.0

# ---------------- sintese de efeitos ----------------
func _wav(amostras: PackedFloat32Array, taxa: int = TAXA,
		loop: bool = false, ganho: float = 1.0) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i in amostras.size():
		var x := amostras[i] * ganho
		var ax := absf(x)
		if ax > 0.88: # soft-clip: nunca estoura o buffer
			x = signf(x) * (0.88 + 0.12 * tanh((ax - 0.88) * 3.0))
		var v: int = clampi(int(x * 30000.0), -32767, 32767)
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

## Envelope de efeito cacheado por duracao (ataque curto + queda pow).
func _env_efeito(n: int, expoente: float) -> PackedFloat32Array:
	var chave := "%d|%.2f" % [n, expoente]
	if _env_efeito_cache.has(chave):
		return _env_efeito_cache[chave]
	var env := PackedFloat32Array()
	env.resize(n)
	for i in n:
		var k := float(i) / maxf(float(n), 1.0)
		env[i] = minf(float(i) / (0.008 * TAXA), 1.0) * pow(1.0 - k, expoente)
	_env_efeito_cache[chave] = env
	return env

func _tom(freq_ini: float, freq_fim: float, dur: float, volume: float,
		forma: String = "seno") -> PackedFloat32Array:
	var n := int(dur * TAXA)
	var out := PackedFloat32Array()
	out.resize(n)
	var env := _env_efeito(n, 1.6)
	var tab := _tabela_seno
	var fase := 0.0
	var inc := freq_ini / TAXA
	var dinc := (freq_fim - freq_ini) / TAXA / maxf(float(n), 1.0)
	match forma:
		"quadrada":
			for i in n:
				out[i] = (0.55 if fase < 0.5 else -0.55) * env[i] * volume
				fase += inc
				if fase >= 1.0:
					fase -= 1.0
				inc += dinc
		"serra":
			for i in n:
				out[i] = (fase * 2.0 - 1.0) * env[i] * volume
				fase += inc
				if fase >= 1.0:
					fase -= 1.0
				inc += dinc
		"triangulo":
			for i in n:
				out[i] = (1.0 - absf(fase * 4.0 - 2.0)) * env[i] * volume
				fase += inc
				if fase >= 1.0:
					fase -= 1.0
				inc += dinc
		_:
			for i in n:
				out[i] = tab[int(fase * TAM_TABELA) & (TAM_TABELA - 1)] \
					* env[i] * volume
				fase += inc
				if fase >= 1.0:
					fase -= 1.0
				inc += dinc
	return out

func _ruido(dur: float, volume: float, grave: float = 0.5) -> PackedFloat32Array:
	# ruido com passa-baixa simples: grave alto = explosao abafada
	var n := int(dur * TAXA)
	var out := PackedFloat32Array()
	out.resize(n)
	var env := _env_efeito(n, 1.8)
	var ultimo := 0.0
	var estado := randi() | 1
	for i in n:
		estado = (estado * 1103515245 + 12345) & 0x7FFFFFFF
		ultimo = lerpf(float(estado) / 1073741824.0 - 1.0, ultimo, grave)
		out[i] = ultimo * env[i] * volume
	return out

func _misturar(a: PackedFloat32Array, b: PackedFloat32Array,
		atraso: float = 0.0) -> PackedFloat32Array:
	var ini := int(atraso * TAXA)
	var total: int = maxi(a.size(), ini + b.size())
	var out := PackedFloat32Array()
	out.resize(total)
	for i in a.size():
		out[i] += a[i]
	for i in b.size():
		out[ini + i] += b[i] # soft-clip acontece no _wav
	return out

## Sino/metal: parciais inarmonicos com decaimentos diferentes.
func _sino(freq: float, dur: float, volume: float) -> PackedFloat32Array:
	return _misturar(
		_misturar(_tom(freq, freq, dur, volume),
			_tom(freq * 2.76, freq * 2.76, dur * 0.6, volume * 0.35)),
		_tom(freq * 5.4, freq * 5.4, dur * 0.3, volume * 0.12))

## Sequencia de notas: [[freq, atraso, dur, volume, forma?], ...]
func _sequencia(notas: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for nota in notas:
		var forma := String(nota[4]) if nota.size() > 4 else "seno"
		out = _misturar(out, _tom(float(nota[0]), float(nota[0]),
			float(nota[2]), float(nota[3]), forma), float(nota[1]))
	return out

func _gerar_efeitos() -> void:
	# trovao do relampago: estalo + rumble grave longo (pre-gerado)
	_streams["trovao"] = _wav(_misturar(
		_misturar(_ruido(0.35, 0.55, 0.35), _ruido(1.9, 0.85, 0.94), 0.06),
		_tom(64.0, 30.0, 1.9, 0.5), 0.06))
	# --- combate / poderes (nomes da v3 mantidos) ---
	_streams["tiro"] = _wav(_misturar(
		_tom(920.0, 340.0, 0.11, 0.32, "quadrada"), _ruido(0.03, 0.12, 0.1)))
	_streams["fogo"] = _wav(_misturar(_ruido(0.22, 0.5, 0.72),
		_tom(300.0, 90.0, 0.22, 0.3, "serra")))
	_streams["luz"] = _wav(_misturar(_tom(1560.0, 2100.0, 0.28, 0.26),
		_tom(2340.0, 3150.0, 0.28, 0.12)))
	_streams["raio"] = _wav(_misturar(_ruido(0.16, 0.4, 0.15),
		_tom(1800.0, 500.0, 0.16, 0.2, "serra")))
	_streams["gelo"] = _wav(_misturar(_tom(1250.0, 1900.0, 0.18, 0.24, "triangulo"),
		_sino(2637.0, 0.14, 0.08)))
	_streams["explosao"] = _wav(_misturar(_ruido(0.55, 0.85, 0.86),
		_tom(160.0, 42.0, 0.55, 0.6, "seno")))
	_streams["nova"] = _wav(_misturar(
		_misturar(_ruido(0.8, 0.7, 0.8), _tom(90.0, 36.0, 0.8, 0.7)),
		_tom(520.0, 1560.0, 0.5, 0.22, "triangulo")))
	_streams["acerto"] = _wav(_tom(620.0, 420.0, 0.07, 0.3, "quadrada"))
	_streams["morte_inimigo"] = _wav(_misturar(_tom(480.0, 70.0, 0.3, 0.4, "serra"),
		_ruido(0.25, 0.35, 0.6)))
	_streams["dano"] = _wav(_tom(220.0, 110.0, 0.2, 0.5, "serra"))
	_streams["pulo"] = _wav(_tom(320.0, 640.0, 0.16, 0.28, "triangulo"))
	_streams["pulo_duplo"] = _wav(_misturar(_tom(520.0, 980.0, 0.16, 0.26, "triangulo"),
		_ruido(0.12, 0.12, 0.4)))
	_streams["bloqueio"] = _wav(_misturar(_sino(1900.0, 0.16, 0.3),
		_ruido(0.08, 0.2, 0.1)))
	_streams["sem_municao"] = _wav(_tom(180.0, 140.0, 0.09, 0.3, "quadrada"))
	_streams["quebrou"] = _wav(_ruido(0.3, 0.5, 0.55))
	_streams["vassoura"] = _wav(_tom(440.0, 1180.0, 0.4, 0.3, "triangulo"))
	_streams["dash"] = _wav(_misturar(_ruido(0.18, 0.34, 0.35),
		_tom(900.0, 300.0, 0.18, 0.14, "triangulo")))
	_streams["granada"] = _wav(_misturar(_ruido(0.04, 0.22, 0.1),
		_tom(500.0, 1100.0, 0.28, 0.16, "triangulo"), 0.03))
	_streams["aterrissagem"] = _wav(_misturar(_ruido(0.14, 0.4, 0.8),
		_tom(110.0, 60.0, 0.14, 0.35)))
	_streams["passo"] = _wav(_ruido(0.05, 0.13, 0.7))
	_streams["escudo"] = _wav(_misturar(_tom(500.0, 920.0, 0.22, 0.26),
		_tom(1000.0, 1840.0, 0.22, 0.1)))
	_streams["portal"] = _wav(_misturar(_tom(300.0, 1250.0, 0.55, 0.24),
		_tom(450.0, 1875.0, 0.55, 0.12, "triangulo")))
	# --- coleta / progresso ---
	_streams["coleta"] = _wav(_misturar(_tom(1046.0, 1046.0, 0.12, 0.3),
		_tom(1568.0, 1568.0, 0.16, 0.26), 0.07))
	_streams["moeda"] = _wav(_sino(2093.0, 0.18, 0.24))
	_streams["cristal_grande"] = _wav(_misturar(_sequencia([
		[784.0, 0.0, 0.16, 0.3], [1046.0, 0.09, 0.16, 0.3],
		[1568.0, 0.18, 0.3, 0.3]]), _sino(3136.0, 0.35, 0.1), 0.18))
	_streams["vida"] = _wav(_misturar(_tom(659.0, 659.0, 0.14, 0.3),
		_tom(988.0, 988.0, 0.2, 0.3), 0.1))
	_streams["cura"] = _wav(_sequencia([
		[523.0, 0.0, 0.22, 0.26], [659.0, 0.1, 0.22, 0.26],
		[784.0, 0.2, 0.34, 0.28]]))
	_streams["checkpoint"] = _wav(_misturar(_sequencia([
		[587.0, 0.0, 0.14, 0.3], [880.0, 0.11, 0.24, 0.3]]),
		_sino(1760.0, 0.4, 0.12), 0.11))
	_streams["desbloqueio"] = _wav(_sequencia([
		[880.0, 0.0, 0.14, 0.3], [1174.0, 0.1, 0.14, 0.3],
		[1760.0, 0.2, 0.34, 0.3]]))
	_streams["segredo"] = _wav(_misturar(_sequencia([
		[440.0, 0.0, 0.3, 0.26], [523.0, 0.13, 0.3, 0.26],
		[659.0, 0.26, 0.3, 0.26], [880.0, 0.39, 0.55, 0.3]]),
		_sino(1760.0, 0.6, 0.1), 0.39))
	_streams["poder_novo"] = _wav(_misturar(
		_misturar(_tom(392.0, 1568.0, 0.45, 0.2, "triangulo"),
			_sequencia([[784.0, 0.3, 0.3, 0.26], [1046.0, 0.42, 0.3, 0.26],
				[1568.0, 0.54, 0.5, 0.3]])),
		_sino(2093.0, 0.55, 0.12), 0.54))
	_streams["estrela"] = _wav(_misturar(_sequencia([
		[1318.0, 0.0, 0.2, 0.28], [1568.0, 0.09, 0.2, 0.28],
		[2093.0, 0.18, 0.42, 0.32]]), _sino(2637.0, 0.45, 0.1), 0.18))
	# --- chefao ---
	_streams["chefao"] = _wav(_misturar(
		_misturar(_tom(98.0, 73.0, 0.9, 0.65, "serra"),
			_tom(147.0, 110.0, 0.9, 0.4, "serra")),
		_sino(196.0, 0.9, 0.18)))
	_streams["telegrafo"] = _wav(_tom(1244.0, 1244.0, 0.09, 0.22, "quadrada"))
	_streams["aberto"] = _wav(_misturar(_sequencia([
		[1174.0, 0.0, 0.1, 0.26, "quadrada"],
		[1568.0, 0.09, 0.22, 0.3, "quadrada"]]), _sino(2349.0, 0.3, 0.12), 0.09))
	_streams["furia"] = _wav(_misturar(
		_misturar(_tom(82.0, 55.0, 1.0, 0.65, "serra"),
			_tom(116.0, 78.0, 1.0, 0.45, "serra")),
		_ruido(0.9, 0.4, 0.75)))
	_streams["chefao_derrotado"] = _wav(_misturar(
		_misturar(_ruido(0.9, 0.8, 0.85), _tom(140.0, 36.0, 0.9, 0.65)),
		_misturar(_sino(392.0, 1.1, 0.22),
			_sequencia([[523.0, 0.55, 0.25, 0.28], [659.0, 0.72, 0.25, 0.28],
				[784.0, 0.89, 0.5, 0.32]]))))
	# --- jingles de identidade (motivos originais, sem variacao de pitch) ---
	# vitoria: subida Mi-Sol-Si-Mi com harmonia e brilho final (~1,5s)
	_streams["vitoria"] = _wav(_misturar(_sequencia([
		[659.0, 0.0, 0.22, 0.32, "triangulo"], [784.0, 0.16, 0.22, 0.32, "triangulo"],
		[988.0, 0.32, 0.22, 0.34, "triangulo"], [1318.0, 0.48, 0.7, 0.36, "triangulo"],
		[988.0, 0.48, 0.7, 0.18, "triangulo"], [659.0, 0.48, 0.7, 0.18, "triangulo"]]),
		_sino(2637.0, 0.7, 0.1), 0.48))
	# derrota: descida Si-Sol-Mi grave com sino abafado (~1,4s)
	_streams["derrota"] = _wav(_misturar(_sequencia([
		[494.0, 0.0, 0.3, 0.32, "triangulo"], [392.0, 0.26, 0.3, 0.32, "triangulo"],
		[330.0, 0.52, 0.85, 0.34, "triangulo"], [165.0, 0.52, 0.85, 0.22, "triangulo"]]),
		_sino(330.0, 0.9, 0.14), 0.52))
	# --- interface ---
	_streams["clique"] = _wav(_tom(740.0, 660.0, 0.06, 0.24, "triangulo"))
	_streams["selecao"] = _wav(_tom(880.0, 880.0, 0.05, 0.17))
	_streams["confirmar"] = _wav(_sequencia([
		[784.0, 0.0, 0.12, 0.28, "triangulo"],
		[1174.0, 0.08, 0.22, 0.3, "triangulo"]]))
	_streams["voltar"] = _wav(_sequencia([
		[587.0, 0.0, 0.12, 0.26, "triangulo"],
		[440.0, 0.09, 0.2, 0.26, "triangulo"]]))
	_streams["menu_abrir"] = _wav(_misturar(_sequencia([
		[659.0, 0.0, 0.16, 0.24, "triangulo"],
		[988.0, 0.09, 0.26, 0.26, "triangulo"]]), _ruido(0.15, 0.06, 0.3)))
	_streams["menu_fechar"] = _wav(_sequencia([
		[988.0, 0.0, 0.14, 0.24, "triangulo"],
		[659.0, 0.08, 0.24, 0.24, "triangulo"]]))
	_streams["pausa"] = _wav(_sequencia([
		[659.0, 0.0, 0.16, 0.24, "triangulo"],
		[523.0, 0.12, 0.3, 0.24, "triangulo"]]))
	_streams["retomar"] = _wav(_sequencia([
		[523.0, 0.0, 0.14, 0.24, "triangulo"],
		[784.0, 0.1, 0.26, 0.26, "triangulo"]]))
	_streams["cadeado"] = _wav(_misturar(
		_misturar(_sino(1560.0, 0.14, 0.26), _ruido(0.05, 0.25, 0.15)),
		_tom(147.0, 131.0, 0.16, 0.3, "quadrada"), 0.07))
	_streams["carta"] = _wav(_misturar(_ruido(0.22, 0.3, 0.25),
		_tom(1046.0, 1318.0, 0.12, 0.14, "triangulo"), 0.1))
	_streams["carta_rara"] = _wav(_misturar(
		_misturar(_ruido(0.22, 0.28, 0.25), _sequencia([
			[1046.0, 0.1, 0.18, 0.26], [1318.0, 0.2, 0.18, 0.26],
			[1568.0, 0.3, 0.4, 0.3]])),
		_sino(2093.0, 0.5, 0.12), 0.3))
	# --- criaturas/veiculo v4.4 ---
	_streams["motor"] = _wav(_misturar(
		_tom(72.0, 118.0, 0.85, 0.42, "quadrada"),
		_ruido(0.85, 0.30, 0.12)))
	_streams["risada"] = _wav(_sequencia([
		[1180.0, 0.0, 0.09, 0.26, "triangulo"], [980.0, 0.10, 0.09, 0.26, "triangulo"],
		[1240.0, 0.20, 0.09, 0.26, "triangulo"], [860.0, 0.30, 0.16, 0.26, "triangulo"]]))
	_streams["uivo"] = _wav(_tom(420.0, 760.0, 0.65, 0.30, "triangulo"))
	_streams["baforada"] = _wav(_misturar(
		_ruido(0.7, 0.5, 0.06), _tom(160.0, 70.0, 0.7, 0.34, "quadrada")))
	_streams["relincho"] = _wav(_sequencia([
		[880.0, 0.0, 0.10, 0.30, "triangulo"], [1174.0, 0.09, 0.10, 0.30, "triangulo"],
		[880.0, 0.18, 0.10, 0.28, "triangulo"], [1318.0, 0.27, 0.22, 0.30, "triangulo"]]))
	_streams["asas"] = _wav(_misturar(_ruido(0.55, 0.34, 0.10),
		_tom(300.0, 180.0, 0.55, 0.16, "triangulo")))
	# --- aliases obvios (mesmo buffer, custo zero) ---
	_streams["menu"] = _streams["menu_abrir"]
	_streams["segredo_encontrado"] = _streams["segredo"]
	_streams["poder_desbloqueado"] = _streams["poder_novo"]
	_streams["missao_desbloqueada"] = _streams["desbloqueio"]
	_streams["mundo_desbloqueado"] = _streams["desbloqueio"]
