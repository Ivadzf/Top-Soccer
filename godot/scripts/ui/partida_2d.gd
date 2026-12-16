class_name Partida2D
extends Control

# Partida visual 2D: campo desenhado, 22 jogadores nas cores dos clubes
# se movendo em formação com a bola circulando, relógio e placar.
# Os gols são os já sorteados pela simulação (autor + minuto): quando o
# relógio chega no minuto do gol, a bola vai p/ o autor e sai o banner.
# Velocidades 1x/2x/4x e botão de pular. Emite `terminou` no apito final.

signal terminou

const MINUTOS_POR_SEGUNDO := 1.5 # 90' em ~60s no 1x

# posição base normalizada (x: 0=defesa mandante, 1=ataque; y: 0..1)
const BASE_POSICAO: Dictionary = {
	"GL": [Vector2(0.04, 0.50)],
	"LD": [Vector2(0.18, 0.82)],
	"ZG": [Vector2(0.15, 0.38), Vector2(0.15, 0.62)],
	"LE": [Vector2(0.18, 0.18)],
	"VL": [Vector2(0.34, 0.38), Vector2(0.34, 0.62)],
	"MO": [Vector2(0.48, 0.50)],
	"PD": [Vector2(0.66, 0.82)],
	"AT": [Vector2(0.72, 0.50)],
	"PE": [Vector2(0.66, 0.18)],
}

var _partida: Dictionary = {}
var _gols: Array = []
var _cartoes: Array = []
var _proximo_cartao: int = 0
var _expulsos: Dictionary = {}
var _mandante: Dictionary = {}
var _visitante: Dictionary = {}
var _jogadores: Array = [] # {dados, casa: bool, base: Vector2, pos: Vector2, fase: float}
var _minuto: float = 0.0
var _velocidade: float = 1.0
var _placar_m: int = 0
var _placar_v: int = 0
var _proximo_gol: int = 0
var _bola_pos: Vector2 = Vector2(0.5, 0.5)
var _bola_alvo: Vector2 = Vector2(0.5, 0.5)
var _dono_bola: int = -1
var _tempo_troca_bola: float = 0.0
var _banner_tempo: float = 0.0
var _rng := RandomNumberGenerator.new()
var _encerrada: bool = false

var _rotulo_placar: Label
var _rotulo_relogio: Label
var _rotulo_banner: Label
var _botoes_velocidade: Array = []


func configurar(detalhe: Dictionary, carreira: Dictionary) -> void:
	_partida = detalhe["partida"]
	_gols = detalhe["gols"]
	_cartoes = detalhe.get("cartoes", [])
	var mundo: Dictionary = carreira["mundo"]
	_mandante = GeradorMundo.clube_do_mundo(mundo, str(_partida["mandanteId"]))
	_visitante = GeradorMundo.clube_do_mundo(mundo, str(_partida["visitanteId"]))
	_rng.seed = GeradorMundo.hash_seed(
		str(carreira["seedCarreira"]) + ":visual:" + str(_partida["rodada"]))
	# clube do jogador entra com a escalação/formação dele (Lote 3);
	# o adversário, com os melhores na formação padrão
	var formacao_m := Gestao.FORMACAO_PADRAO
	var formacao_v := Gestao.FORMACAO_PADRAO
	if str(_partida["mandanteId"]) == str(carreira.get("clubeId", "")):
		formacao_m = str(carreira["escalacao"]["formacao"])
	if str(_partida["visitanteId"]) == str(carreira.get("clubeId", "")):
		formacao_v = str(carreira["escalacao"]["formacao"])
	_montar_time(Temporada.titulares(mundo, str(_partida["mandanteId"]), carreira),
		true, formacao_m)
	_montar_time(Temporada.titulares(mundo, str(_partida["visitanteId"]), carreira),
		false, formacao_v)


func _montar_time(titulares: Array, casa: bool, formacao: String) -> void:
	var lista_slots := Gestao.slots(formacao)
	for i in titulares.size():
		var j: Dictionary = titulares[i]
		var slot: Dictionary = lista_slots[mini(i, lista_slots.size() - 1)]
		var base := Vector2(float(slot["x"]), float(slot["y"]))
		if not casa:
			base = Vector2(1.0 - base.x, 1.0 - base.y)
		_jogadores.append({
			"dados": j, "casa": casa, "base": base, "pos": base,
			"fase": _rng.randf() * TAU,
			"numero": int(j.get("_numero", i + 1)),
		})


func _ready() -> void:
	# set_anchors_and_offsets_preset (não set_anchors_preset): só âncoras
	# preservam o retângulo atual via offsets — um Control criado em
	# código nasce 0x0 e continuaria 0x0 mesmo full rect (bug visto no
	# celular em 2026-12-16: só o HUD superior, campo/botões fora).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_construir_hud()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _construir_hud() -> void:
	var topo := HBoxContainer.new()
	topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	topo.offset_left = 16
	topo.offset_right = -16
	topo.offset_top = 10
	topo.offset_bottom = 64
	topo.add_theme_constant_override("separation", 14)
	add_child(topo)

	topo.add_child(Tema.Escudo.new(_mandante, 48))
	_rotulo_placar = Tema.titulo("", 26)
	_rotulo_placar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rotulo_placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topo.add_child(_rotulo_placar)
	topo.add_child(Tema.Escudo.new(_visitante, 48))

	_rotulo_relogio = Tema.titulo("0'", 26)
	_rotulo_relogio.add_theme_color_override("font_color", Tema.ACENTO_CLARO)
	topo.add_child(_rotulo_relogio)

	_rotulo_banner = Tema.titulo("", 40)
	_rotulo_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_rotulo_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_banner.add_theme_color_override("font_color", Tema.OURO)
	_rotulo_banner.modulate.a = 0.0
	add_child(_rotulo_banner)

	var baixo := HBoxContainer.new()
	baixo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	baixo.offset_left = 16
	baixo.offset_right = -16
	baixo.offset_top = -76
	baixo.offset_bottom = -12
	baixo.add_theme_constant_override("separation", 10)
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(baixo)

	for v in [1.0, 2.0, 4.0]:
		var b := Tema.botao(str(int(v)) + "x", v == 1.0)
		b.custom_minimum_size = Vector2(84, 56)
		b.pressed.connect(_definir_velocidade.bind(v))
		baixo.add_child(b)
		_botoes_velocidade.append(b)
	var pular := Tema.botao("Pular ⏭")
	pular.custom_minimum_size = Vector2(140, 56)
	pular.pressed.connect(_pular)
	baixo.add_child(pular)

	_atualizar_placar()


func _definir_velocidade(v: float) -> void:
	_velocidade = v
	for i in _botoes_velocidade.size():
		var ativo: bool = [1.0, 2.0, 4.0][i] == v
		var b: Button = _botoes_velocidade[i]
		b.add_theme_stylebox_override("normal", Tema.estilo_caixa(
			Tema.ACENTO if ativo else Tema.CARTAO_CLARO, 14,
			Tema.ACENTO if ativo else Tema.BORDA))
		b.add_theme_color_override("font_color",
			Tema.ACENTO_TEXTO if ativo else Tema.TEXTO)


func _pular() -> void:
	# aplica os gols restantes no placar e encerra
	while _proximo_gol < _gols.size():
		_aplicar_gol(_gols[_proximo_gol], false)
		_proximo_gol += 1
	while _proximo_cartao < _cartoes.size():
		_aplicar_cartao(_cartoes[_proximo_cartao], false)
		_proximo_cartao += 1
	_minuto = 90.0
	_encerrar()


func _atualizar_placar() -> void:
	_rotulo_placar.text = "%s  %d x %d  %s" % [
		str(_mandante.get("nome", "?")), _placar_m, _placar_v,
		str(_visitante.get("nome", "?"))]


func _aplicar_gol(gol: Dictionary, mostrar_banner: bool) -> void:
	if str(gol["clubeId"]) == str(_partida["mandanteId"]):
		_placar_m += 1
	else:
		_placar_v += 1
	_atualizar_placar()
	if mostrar_banner:
		var texto := "GOL! %s %d'" % [str(gol["nome"]), int(gol["minuto"])]
		if str(gol.get("assistenteNome", "")) != "":
			texto += "\nassistência de " + str(gol["assistenteNome"])
		_rotulo_banner.text = texto
		_rotulo_banner.add_theme_color_override("font_color", Tema.OURO)
		_banner_tempo = 2.6


func _aplicar_cartao(cartao: Dictionary, mostrar_banner: bool) -> void:
	if str(cartao.get("tipo", "")) == "vermelho":
		_expulsos[str(cartao["jogadorId"])] = true
	if mostrar_banner:
		var icone := "CARTÃO VERMELHO" if str(cartao.get("tipo", "")) == "vermelho" else "Cartão amarelo"
		_rotulo_banner.text = "%s %s %d'" % [icone, str(cartao["nome"]),
			int(cartao["minuto"])]
		_rotulo_banner.add_theme_color_override("font_color",
			Tema.PERIGO if icone == "CARTÃO VERMELHO" else Tema.OURO)
		_banner_tempo = 2.0


func _encerrar() -> void:
	if _encerrada:
		return
	_encerrada = true
	_rotulo_relogio.text = "90'"
	_rotulo_banner.text = "Fim de jogo!"
	_banner_tempo = 1.6
	await get_tree().create_timer(1.7).timeout
	terminou.emit()


func _process(delta: float) -> void:
	if _encerrada:
		_atualizar_banner(delta)
		queue_redraw()
		return
	_minuto += delta * _velocidade * MINUTOS_POR_SEGUNDO
	_rotulo_relogio.text = str(mini(90, int(_minuto))) + "'"

	while _proximo_cartao < _cartoes.size() and \
			float(_cartoes[_proximo_cartao]["minuto"]) <= _minuto:
		_aplicar_cartao(_cartoes[_proximo_cartao], true)
		_proximo_cartao += 1

	while _proximo_gol < _gols.size() and \
			float(_gols[_proximo_gol]["minuto"]) <= _minuto:
		_aplicar_gol(_gols[_proximo_gol], true)
		# bola vai p/ o gol do time que sofreu
		var gol_casa: bool = str(_gols[_proximo_gol]["clubeId"]) == str(_partida["mandanteId"])
		_bola_alvo = Vector2(0.99 if gol_casa else 0.01, 0.5)
		_dono_bola = -1
		_tempo_troca_bola = 1.2
		_proximo_gol += 1

	if _minuto >= 90.0:
		_pular()
		return

	_atualizar_bola(delta)
	_atualizar_jogadores(delta)
	_atualizar_banner(delta)
	queue_redraw()


func _atualizar_banner(delta: float) -> void:
	if _banner_tempo > 0.0:
		_banner_tempo -= delta
		_rotulo_banner.modulate.a = clampf(_banner_tempo, 0.0, 1.0)
		# centraliza (o preset CENTER ancora no meio; ajusta pelo tamanho)
		_rotulo_banner.position = (size - _rotulo_banner.size) / 2.0
	else:
		_rotulo_banner.modulate.a = 0.0


func _atualizar_bola(delta: float) -> void:
	_tempo_troca_bola -= delta
	if _tempo_troca_bola <= 0.0:
		# passe p/ um jogador (mais chance de quem está com a posse manter)
		var manter_posse: bool = _dono_bola >= 0 and _rng.randf() < 0.72
		var casa_posse: bool = bool(_jogadores[_dono_bola]["casa"]) if _dono_bola >= 0 \
			else _rng.randf() < 0.5
		var candidatos: Array = []
		for i in _jogadores.size():
			if i == _dono_bola:
				continue
			if _expulsos.has(str(_jogadores[i]["dados"]["id"])):
				continue
			if manter_posse and bool(_jogadores[i]["casa"]) != casa_posse:
				continue
			if str(_jogadores[i]["dados"]["posicao"]) == "GL" and _rng.randf() < 0.8:
				continue
			candidatos.append(i)
		if not candidatos.is_empty():
			_dono_bola = int(candidatos[_rng.randi_range(0, candidatos.size() - 1)])
		_tempo_troca_bola = _rng.randf_range(0.7, 1.6) / _velocidade
	if _dono_bola >= 0:
		_bola_alvo = _jogadores[_dono_bola]["pos"]
	_bola_pos = _bola_pos.lerp(_bola_alvo, clampf(delta * 3.2 * _velocidade, 0.0, 1.0))


func _atualizar_jogadores(delta: float) -> void:
	var tempo := Time.get_ticks_msec() / 1000.0
	for j in _jogadores:
		var base: Vector2 = j["base"]
		# time inteiro desliza na direção da bola; dono da posse avança
		var deslize_x: float = (_bola_pos.x - 0.5) * 0.22
		var alvo := Vector2(
			clampf(base.x + deslize_x, 0.02, 0.98),
			clampf(base.y + (_bola_pos.y - base.y) * 0.18, 0.05, 0.95))
		alvo += Vector2(sin(tempo * 0.9 + float(j["fase"])),
			cos(tempo * 0.7 + float(j["fase"]))) * 0.012
		j["pos"] = (j["pos"] as Vector2).lerp(alvo, clampf(delta * 1.8, 0.0, 1.0))


func _retangulo_campo() -> Rect2:
	var margem_x := 24.0
	var topo := 76.0
	var baixo := 88.0
	return Rect2(margem_x, topo, size.x - margem_x * 2.0, size.y - topo - baixo)


func _para_tela(p: Vector2, campo: Rect2) -> Vector2:
	return campo.position + Vector2(p.x * campo.size.x, p.y * campo.size.y)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Tema.FUNDO)
	# faixa azul-marinho do placar (tema novo, Lote 4.5)
	draw_rect(Rect2(0, 0, size.x, 72), Tema.CABECALHO_TABELA)
	draw_rect(Rect2(0, 72, size.x, 3), Tema.ACENTO)
	var campo := _retangulo_campo()
	# gramado com faixas verticais alternadas
	var faixas := 12
	for i in faixas:
		var cor := Color("1e6b34") if i % 2 == 0 else Color("1a5f2e")
		draw_rect(Rect2(
			campo.position.x + campo.size.x * float(i) / float(faixas), campo.position.y,
			campo.size.x / float(faixas) + 1.0, campo.size.y), cor)
	var linha := Color(1, 1, 1, 0.85)
	draw_rect(campo, linha, false, 3.0)
	# meio-campo e círculo central
	var meio_x := campo.position.x + campo.size.x / 2.0
	draw_line(Vector2(meio_x, campo.position.y),
		Vector2(meio_x, campo.position.y + campo.size.y), linha, 2.5)
	draw_arc(campo.get_center(), campo.size.y * 0.16, 0, TAU, 48, linha, 2.5)
	draw_circle(campo.get_center(), 4.0, linha)
	# áreas
	for lado in [0, 1]:
		var largura_area := campo.size.x * 0.14
		var altura_area := campo.size.y * 0.52
		var x := campo.position.x if lado == 0 else campo.position.x + campo.size.x - largura_area
		draw_rect(Rect2(x, campo.position.y + (campo.size.y - altura_area) / 2.0,
			largura_area, altura_area), linha, false, 2.5)
		var largura_pequena := campo.size.x * 0.055
		var altura_pequena := campo.size.y * 0.26
		var x2 := campo.position.x if lado == 0 else campo.position.x + campo.size.x - largura_pequena
		draw_rect(Rect2(x2, campo.position.y + (campo.size.y - altura_pequena) / 2.0,
			largura_pequena, altura_pequena), linha, false, 2.5)

	# jogadores: círculo na cor do clube, contorno escuro forte e número
	# da camisa — time verde não pode sumir no gramado (screenshot Davi)
	var raio := clampf(campo.size.y * 0.032, 13.0, 22.0)
	var fonte := ThemeDB.fallback_font
	for j in _jogadores:
		if _expulsos.has(str(j["dados"]["id"])):
			continue # expulso já saiu do campo
		var clube: Dictionary = _mandante if bool(j["casa"]) else _visitante
		var centro := _para_tela(j["pos"], campo)
		var cor_clube := Color(str(clube.get("corPrincipal", "#888888")))
		draw_circle(centro + Vector2(0, 3), raio, Color(0, 0, 0, 0.35))
		draw_circle(centro, raio, cor_clube)
		draw_arc(centro, raio - 3.0, 0, TAU, 32,
			Color(str(clube.get("corSecundaria", "#ffffff"))), 2.5)
		draw_arc(centro, raio, 0, TAU, 32, Color("06182e"), 4.0)
		var numero := str(int(j.get("numero", 0)))
		var tamanho_fonte := int(raio * 1.05)
		var largura_texto := fonte.get_string_size(
			numero, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
		var cor_numero := Color.WHITE if cor_clube.get_luminance() < 0.55 \
			else Color("10233c")
		draw_string(fonte,
			centro + Vector2(-largura_texto / 2.0, tamanho_fonte * 0.36),
			numero, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte, cor_numero)
	# bola
	var bola_tela := _para_tela(_bola_pos, campo)
	draw_circle(bola_tela + Vector2(0, 2), raio * 0.42, Color(0, 0, 0, 0.35))
	draw_circle(bola_tela, raio * 0.42, Color.WHITE)
	draw_arc(bola_tela, raio * 0.42, 0, TAU, 24, Color(0.15, 0.15, 0.15), 1.5)
