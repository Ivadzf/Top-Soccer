extends Control

# Top Soccer — telas de gestão. Uma tela por vez, construída em código
# sobre um ScrollContainer; transição suave por fade. A partida visual
# 2D entra como overlay. Lote 4.5: tema azul-marinho com hub da
# carreira em cartões, pré-jogo/pós-jogo e notícias/eventos.

var carreira: Dictionary = {}
var _slot_pendente: int = 0
var _ordenacao_elenco: String = "posicao"
var _ordem_crescente: bool = true
var _titular_selecionado: int = -1
var _origem_ficha: String = "elenco"
var _filtro_mercado: Dictionary = {
	"nome": "", "posicao": "", "idadeMax": 99, "gerMin": 0,
	"valorMax": 999999.0, "paisId": "", "ordenacao": "ger",
	"apenasAVenda": false, "apenasObservados": false,
}
var _aba_transferencias: String = "todas"
# datapacks (Lote 7)
var _pack_pendente_id: String = "padrao"
var _pack_pendente_nome: String = "Padrão do Top Soccer"
var _mundo_pendente: Dictionary = {}
var _editor_pack: Dictionary = {}
var _editor_sobrescrever: bool = false
var _editor_pais_id: String = ""
var _editor_clube_id: String = ""
var _temporada_transferencias: int = 0 # 0 = temporada atual

var _raiz: VBoxContainer
var _overlay: Control
# arrasto horizontal livre do hub (qualquer parte da tela)
var _hub_rolagem: ScrollContainer
var _rolagem_vertical: ScrollContainer
var _rolagem_overlay: ScrollContainer
var _arrasto_pressionado: bool = false
var _arrasto_movendo: bool = false
var _arrasto_ignorar: bool = false
var _arrasto_inicio := Vector2.ZERO
var _arrasto_scroll_inicial: int = 0
var _arrasto_alvo: ScrollContainer
var _arrasto_horizontal: bool = true
var _botoes_bloqueados: Array = []
# filtros da tela de estatísticas (Lote 5)
var _filtro_stats: Dictionary = {
	"nome": "", "posicao": "", "escopo": "mundo",
	"ordenacao": "pontos", "carreiraInteira": false,
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mostrar_inicio()


func _draw() -> void:
	# fundo próprio (Lote 4.5): gradiente azul-marinho, faixas diagonais
	# discretas e círculo central de campo estilizado no canto
	var faixas := 24
	for i in faixas:
		var t := float(i) / float(faixas - 1)
		draw_rect(Rect2(0, size.y * t, size.x, size.y / float(faixas) + 1.0),
			Tema.FUNDO.lerp(Tema.FUNDO_2, t))
	for i in 7:
		var x := size.x * (0.55 + 0.09 * float(i))
		draw_line(Vector2(x, size.y), Vector2(x + size.y * 0.55, 0),
			Color(1, 1, 1, 0.035), 26.0)
	var centro_campo := Vector2(size.x * 0.92, size.y * 1.02)
	draw_arc(centro_campo, size.y * 0.42, 0, TAU, 72,
		Color(Tema.ACENTO_CLARO, 0.13), 5.0)
	draw_arc(centro_campo, size.y * 0.30, 0, TAU, 72,
		Color(1, 1, 1, 0.07), 3.0)
	draw_circle(centro_campo, 6.0, Color(Tema.ACENTO_CLARO, 0.18))
	draw_arc(Vector2(size.x * 0.03, size.y * -0.05), size.y * 0.24, 0, TAU, 56,
		Color(Tema.OURO, 0.08), 18.0)


# ---------- Infra de telas ----------

## Rolagem por arrasto próprio (toque ou mouse) em qualquer parte da
## tela: o ScrollContainer nativo não rola quando o dedo começa sobre
## botão/cartão (mouse_filter STOP dos filhos), então quem rola é o
## _input daqui, com limiar e bloqueio de clique durante o arrasto.
## Barras sempre ocultas; roda do mouse também rola.
func _configurar_rolagem(rolagem: ScrollContainer, horizontal: bool) -> void:
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER \
		if horizontal else ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED \
		if horizontal else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	rolagem.scroll_deadzone = 10000.0 # arrasto é nosso (_input)
	rolagem.follow_focus = false


func _limpar_arrasto() -> void:
	_arrasto_pressionado = false
	_arrasto_movendo = false
	_arrasto_ignorar = false
	_arrasto_alvo = null


func _nova_tela() -> VBoxContainer:
	for filho in get_children():
		filho.queue_free()
	_overlay = null
	_hub_rolagem = null
	_rolagem_vertical = null
	_rolagem_overlay = null
	_limpar_arrasto()
	_botoes_bloqueados.clear()
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 16)
	margem.add_theme_constant_override("margin_bottom", 16)
	add_child(margem)
	var rolagem := ScrollContainer.new()
	_configurar_rolagem(rolagem, false)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margem.add_child(rolagem)
	_rolagem_vertical = rolagem
	_raiz = VBoxContainer.new()
	_raiz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_raiz.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_raiz.add_theme_constant_override("separation", 12)
	rolagem.add_child(_raiz)
	# fade de entrada
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.22)
	return _raiz


## Tela do hub: sem rolagem vertical (a grade rola p/ o lado).
func _nova_tela_hub() -> VBoxContainer:
	for filho in get_children():
		filho.queue_free()
	_overlay = null
	_hub_rolagem = null
	_rolagem_vertical = null
	_rolagem_overlay = null
	_limpar_arrasto()
	_botoes_bloqueados.clear()
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 20)
	margem.add_theme_constant_override("margin_right", 20)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	add_child(margem)
	_raiz = VBoxContainer.new()
	_raiz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_raiz.add_theme_constant_override("separation", 10)
	margem.add_child(_raiz)
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.22)
	return _raiz


## Arrasto de rolagem em qualquer parte da tela (hub p/ o lado,
## demais telas p/ baixo, ficha em overlay idem): toque/clique e
## arraste revela o resto do conteúdo. Arrastar não dispara clique
## (botões são bloqueados durante o arrasto); toque curto nos botões
## continua funcionando. Começar sobre slider/campo de texto/seletor
## não rola (o controle fica com o gesto).
func _alvo_do_arrasto(posicao: Vector2) -> ScrollContainer:
	if _overlay != null and is_instance_valid(_overlay):
		if _rolagem_overlay != null and is_instance_valid(_rolagem_overlay) \
				and _rolagem_overlay.get_global_rect().has_point(posicao):
			return _rolagem_overlay
		return null
	if _hub_rolagem != null and is_instance_valid(_hub_rolagem) \
			and _hub_rolagem.get_global_rect().has_point(posicao):
		return _hub_rolagem
	if _rolagem_vertical != null and is_instance_valid(_rolagem_vertical) \
			and _rolagem_vertical.get_global_rect().has_point(posicao):
		return _rolagem_vertical
	return null


func _gesto_e_do_controle(no: Node, posicao: Vector2) -> bool:
	# slider, campo de texto e seletor ficam com o próprio gesto
	if no is Control and (no as Control).visible and \
			(no as Control).get_global_rect().has_point(posicao):
		if no is HSlider or no is VSlider or no is LineEdit or \
				no is TextEdit or no is OptionButton or no is SpinBox:
			return true
	for filho in no.get_children():
		if _gesto_e_do_controle(filho, posicao):
			return true
	return false


func _input(evento: InputEvent) -> void:
	var posicao := Vector2.ZERO
	var pressionou := false
	var soltou := false
	var moveu := false
	if evento is InputEventScreenTouch:
		posicao = evento.position
		pressionou = evento.pressed
		soltou = not evento.pressed
	elif evento is InputEventScreenDrag:
		posicao = evento.position
		moveu = true
	elif evento is InputEventMouseButton:
		posicao = evento.position
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP or \
				evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if evento.pressed:
				var alvo_roda := _alvo_do_arrasto(posicao)
				if alvo_roda != null:
					var passo := int(90.0 * evento.factor) * \
						(-1 if evento.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
					if alvo_roda == _hub_rolagem:
						alvo_roda.scroll_horizontal += passo
					else:
						alvo_roda.scroll_vertical += passo
			return
		if evento.button_index != MOUSE_BUTTON_LEFT:
			return
		pressionou = evento.pressed
		soltou = not evento.pressed
	elif evento is InputEventMouseMotion and \
			(evento.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		posicao = evento.position
		moveu = true
	else:
		return
	if pressionou:
		_arrasto_alvo = _alvo_do_arrasto(posicao)
		_arrasto_horizontal = _arrasto_alvo != null and \
			_arrasto_alvo == _hub_rolagem
		_arrasto_pressionado = _arrasto_alvo != null
		_arrasto_movendo = false
		_arrasto_ignorar = _arrasto_alvo != null and \
			_gesto_e_do_controle(_arrasto_alvo, posicao)
		_arrasto_inicio = posicao
		if _arrasto_alvo != null:
			_arrasto_scroll_inicial = _arrasto_alvo.scroll_horizontal \
				if _arrasto_horizontal else _arrasto_alvo.scroll_vertical
	elif moveu and _arrasto_pressionado and not _arrasto_ignorar:
		if _arrasto_alvo == null or not is_instance_valid(_arrasto_alvo):
			_limpar_arrasto()
			return
		var delta := posicao - _arrasto_inicio
		var principal := delta.x if _arrasto_horizontal else delta.y
		var transversal := delta.y if _arrasto_horizontal else delta.x
		if not _arrasto_movendo and absf(principal) > 14.0 and \
				absf(principal) > absf(transversal):
			_arrasto_movendo = true
			_bloquear_botoes_arrasto(true)
		if _arrasto_movendo:
			if _arrasto_horizontal:
				_arrasto_alvo.scroll_horizontal = int(
					_arrasto_scroll_inicial - delta.x)
			else:
				_arrasto_alvo.scroll_vertical = int(
					_arrasto_scroll_inicial - delta.y)
	elif soltou:
		var estava_movendo := _arrasto_movendo
		_limpar_arrasto()
		if estava_movendo:
			# libera no próximo quadro: o clique do soltar não dispara
			call_deferred("_bloquear_botoes_arrasto", false)


func _bloquear_botoes_arrasto(bloquear: bool) -> void:
	if bloquear:
		_botoes_bloqueados.clear()
		if _arrasto_alvo != null and is_instance_valid(_arrasto_alvo):
			_coletar_botoes(_arrasto_alvo, _botoes_bloqueados)
		for b in _botoes_bloqueados:
			(b as Button).mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		for b in _botoes_bloqueados:
			if is_instance_valid(b):
				(b as Button).mouse_filter = Control.MOUSE_FILTER_STOP
		_botoes_bloqueados.clear()


func _coletar_botoes(no: Node, lista: Array) -> void:
	if no is Button:
		lista.append(no)
	for filho in no.get_children():
		_coletar_botoes(filho, lista)


func _linha(separacao: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separacao)
	return h


func _expandir(controle: Control) -> Control:
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return controle


## Cartão do hub: ícone + título em caixa alta + selo de notificação
## opcional (bolinha com número) + conteúdo.
func _cartao_hub(icone: String, titulo_texto: String, selo: String = "",
		cor_selo: Color = Tema.PERIGO) -> VBoxContainer:
	var painel := Tema.cartao()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 4)
	painel.add_child(coluna)
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new(icone, 30, Tema.TEXTO_SUAVE))
	var rotulo := Tema.titulo(titulo_texto, 18)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(rotulo)
	if selo != "":
		cabecalho.add_child(Tema.selo_notificacao(selo, cor_selo))
	coluna.add_child(cabecalho)
	# guarda o painel p/ quem chama adicionar na linha de cartões
	coluna.set_meta("painel", painel)
	return coluna


func _painel_do_cartao(coluna_cartao: VBoxContainer) -> PanelContainer:
	return coluna_cartao.get_meta("painel")


## Linha "rótulo .... valor" dentro de cartão.
func _linha_info(rotulo: String, valor: String,
		cor_valor: Color = Tema.TEXTO) -> HBoxContainer:
	var linha := _linha(8)
	var l := Tema.rotulo(rotulo, 16)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(0, 0)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	linha.add_child(l)
	var v := Tema.rotulo(valor, 16, cor_valor, true)
	v.size_flags_horizontal = Control.SIZE_SHRINK_END
	linha.add_child(v)
	return linha


func _botao_voltar(acao: Callable) -> Button:
	var b := Tema.botao("‹ Voltar")
	b.custom_minimum_size = Vector2(150, 52)
	b.pressed.connect(acao)
	return b


func _confirmar(titulo_texto: String, mensagem: String, ao_confirmar: Callable) -> void:
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(520, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	painel.add_child(coluna)
	coluna.add_child(Tema.titulo(titulo_texto, 24))
	var msg := Tema.rotulo(mensagem, 17)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(msg)
	var botoes := _linha()
	var cancelar := Tema.botao("Cancelar")
	cancelar.pressed.connect(_fechar_overlay)
	botoes.add_child(_expandir(cancelar))
	var ok := Tema.botao("Confirmar", true)
	ok.pressed.connect(func() -> void:
		_fechar_overlay()
		ao_confirmar.call())
	botoes.add_child(_expandir(ok))
	coluna.add_child(botoes)


func _fechar_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_rolagem_overlay = null
	_limpar_arrasto()


func _aviso(mensagem: String) -> void:
	var rotulo := Tema.rotulo(mensagem, 18, Tema.ACENTO_CLARO, true)
	rotulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	rotulo.position.y -= 90
	add_child(rotulo)
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(rotulo, "modulate:a", 0.0, 0.4)
	tween.tween_callback(rotulo.queue_free)


func _formatar_data(iso: String) -> String:
	# 2026-12-16T20:00:00Z -> 16/12/2026
	if iso.length() >= 10:
		return iso.substr(8, 2) + "/" + iso.substr(5, 2) + "/" + iso.substr(0, 4)
	return iso


# ---------- Tela inicial / slots ----------

func mostrar_inicio() -> void:
	carreira = {}
	var coluna := _nova_tela()
	var cabecalho := _linha(16)
	cabecalho.alignment = BoxContainer.ALIGNMENT_CENTER
	cabecalho.add_child(Tema.Icone.new("bola", 64, Tema.ACENTO))
	var titulos := VBoxContainer.new()
	titulos.add_child(Tema.titulo("Top Soccer", 46))
	titulos.add_child(Tema.rotulo("Manager de futebol — mundo todo, sua carreira", 17))
	cabecalho.add_child(titulos)
	coluna.add_child(cabecalho)

	for info in SaveManager.listar_slots():
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var linha := _linha(14)
		painel.add_child(linha)
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(textos)
		if bool(info["vazio"]):
			textos.add_child(Tema.titulo("Slot " + str(info["slot"]), 21))
			textos.add_child(Tema.rotulo("Vazio — comece uma carreira nova"))
			var novo := Tema.botao("Nova carreira", true)
			novo.custom_minimum_size = Vector2(210, 56)
			novo.pressed.connect(_iniciar_nova_carreira.bind(int(info["slot"])))
			linha.add_child(novo)
		else:
			textos.add_child(Tema.titulo(str(info["clubeNome"]), 21))
			textos.add_child(Tema.rotulo("Slot %d · Temporada %d · Semana %d · %s · salvo em %s" % [
				int(info["slot"]), int(info["temporada"]), int(info["semana"]),
				str(info.get("packNome", "Padrão do Top Soccer")),
				_formatar_data(str(info["atualizadoEm"]))]))
			var continuar := Tema.botao("Continuar", true)
			continuar.custom_minimum_size = Vector2(170, 56)
			continuar.pressed.connect(_abrir_slot.bind(int(info["slot"])))
			linha.add_child(continuar)
			var apagar := Tema.botao("Apagar", false, true)
			apagar.custom_minimum_size = Vector2(120, 56)
			apagar.pressed.connect(_confirmar_apagar.bind(int(info["slot"]),
				str(info["clubeNome"])))
			linha.add_child(apagar)


	var packs := Tema.botao("Datapacks — packs instalados, editor e importar")
	packs.custom_minimum_size = Vector2(0, 58)
	packs.pressed.connect(mostrar_datapacks)
	coluna.add_child(packs)
	coluna.add_child(Tema.rotulo(
		"Pack ativo p/ nova carreira: " + _nome_pack_ativo(), 15))


func _nome_pack_ativo() -> String:
	var pack := Datapacks.carregar(Datapacks.pack_ativo())
	return str(pack.get("nome", "Padrão do Top Soccer"))


func _confirmar_apagar(slot: int, clube_nome: String) -> void:
	_confirmar("Apagar carreira?",
		"Isso apaga o save do slot %d (%s) definitivamente." % [slot, clube_nome],
		func() -> void:
			SaveManager.apagar(slot)
			mostrar_inicio())


func _abrir_slot(slot: int) -> void:
	var carregada := SaveManager.carregar(slot)
	if carregada.is_empty():
		_aviso("Save não encontrado ou corrompido.")
		mostrar_inicio()
		return
	carreira = carregada
	mostrar_carreira()


func _iniciar_nova_carreira(slot: int) -> void:
	_slot_pendente = slot
	mostrar_escolha_pack()


# ---------- Escolha de país e clube ----------

func mostrar_paises() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_escolha_pack))
	coluna.add_child(Tema.titulo("Escolha o país", 30))
	coluna.add_child(Tema.rotulo("Datapack: " + _pack_pendente_nome
		+ " · A liga do país escolhido é onde sua carreira começa."))
	var mundo := _mundo_pendente
	var continente_atual := ""
	for pais in mundo["paises"]:
		if str(pais["continente"]) != continente_atual:
			continente_atual = str(pais["continente"])
			coluna.add_child(Tema.titulo(continente_atual, 21))
		var clubes := GeradorMundo.clubes_do_pais(mundo, str(pais["id"]))
		var b := Tema.botao("%s   ·   %d clubes" % [str(pais["nome"]), clubes.size()])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(mostrar_clubes.bind(str(pais["id"])))
		coluna.add_child(b)


func mostrar_clubes(pais_id: String) -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_paises))
	var mundo := _mundo_pendente
	var pais := GeradorMundo.pais_do_mundo(mundo, pais_id)
	coluna.add_child(Tema.titulo("Escolha o clube — " + str(pais.get("nome", "")), 30))
	for clube in GeradorMundo.clubes_do_pais(mundo, pais_id):
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var linha := _linha(14)
		painel.add_child(linha)
		linha.add_child(Tema.Escudo.new(clube, 58))
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_child(Tema.titulo(str(clube["nome"]), 21))
		textos.add_child(Tema.rotulo("GER médio %s · Orçamento %s" % [
			Tema.formatar_ger_medio(float(clube["gerMedio"])),
			Tema.formatar_dinheiro(float(clube["orcamento"]))]))
		linha.add_child(textos)
		var escolher := Tema.botao("Assumir", true)
		escolher.custom_minimum_size = Vector2(150, 56)
		escolher.pressed.connect(_confirmar_clube.bind(clube))
		linha.add_child(escolher)


func _confirmar_clube(clube: Dictionary) -> void:
	_confirmar("Assumir o " + str(clube["nome"]) + "?",
		"GER médio %s, orçamento de %s. A carreira será salva no slot %d." % [
			Tema.formatar_ger_medio(float(clube["gerMedio"])),
			Tema.formatar_dinheiro(float(clube["orcamento"])), _slot_pendente],
		func() -> void:
			carreira = Carreiras.criar(_mundo_pendente, str(clube["id"]),
				_slot_pendente, _pack_pendente_id, _pack_pendente_nome)
			SaveManager.salvar(carreira)
			mostrar_carreira())


# ---------- Tela da carreira ----------

func _meu_clube() -> Dictionary:
	if carreira.is_empty():
		return {}
	return GeradorMundo.clube_do_mundo(carreira["mundo"], str(carreira["clubeId"]))


## Forma recente do clube (últimos jogos da liga): ["V","E","D",...]
## derivado das partidas já jogadas; só os jogos que houver.
func _forma_recente(clube_id: String, maximo: int = 5) -> Array:
	var jogadas: Array = []
	for p in carreira.get("partidas", []):
		if int(p.get("golsMandante", -1)) < 0:
			continue
		if p["mandanteId"] != clube_id and p["visitanteId"] != clube_id:
			continue
		jogadas.append(p)
	jogadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["rodada"]) < int(b["rodada"]))
	var forma: Array = []
	for p in jogadas.slice(maxi(0, jogadas.size() - maximo)):
		var meus := int(p["golsMandante"]) if p["mandanteId"] == clube_id \
			else int(p["golsVisitante"])
		var deles := int(p["golsVisitante"]) if p["mandanteId"] == clube_id \
			else int(p["golsMandante"])
		forma.append("V" if meus > deles else "E" if meus == deles else "D")
	return forma


## Contagem regressiva da janela: {texto, urgente, aberta}.
func _contagem_janela() -> Dictionary:
	if bool(carreira.get("temporadaEncerrada", false)):
		return {"texto": "Janela aberta · fim de temporada",
			"urgente": false, "aberta": true}
	var semana := int(carreira.get("semana", 1))
	if Mercado.SEMANAS_JANELA_INICIAL.has(semana) or \
			Mercado.SEMANAS_JANELA_MEIO.has(semana):
		var fecha := 4 if Mercado.SEMANAS_JANELA_INICIAL.has(semana) else 10
		var faltam := fecha - semana
		if faltam <= 0:
			return {"texto": "Fecha esta semana!",
				"urgente": true, "aberta": true}
		return {"texto": "Fecha em %d semana%s (semana %d)" % [
			faltam, "s" if faltam > 1 else "", fecha],
			"urgente": faltam <= 1, "aberta": true}
	if semana < 8:
		return {"texto": "Fechada · reabre na semana 8 (só consulta)",
			"urgente": false, "aberta": false}
	return {"texto": "Fechada · reabre na próxima temporada (só consulta)",
		"urgente": false, "aberta": false}


## Linha de comparação por setor: escudo | DEF 81,0 [barra] 80,3 |
## delta com seta (▲ +1,2 verde / ▼ −3,7 vermelho; o número é seu,
## sem escudo do adversário nessa coluna). Escala relativa 60–100.
func _linha_comparacao(rotulo: String, meu: float, dele: float,
		meu_clube: Dictionary = {}, _clube_adv: Dictionary = {}) -> HBoxContainer:
	var linha := _linha(7)
	if not meu_clube.is_empty():
		linha.add_child(Tema.Escudo.new(meu_clube, 24))
	var l := Tema.rotulo(rotulo, 15, Tema.TEXTO, true)
	l.custom_minimum_size = Vector2(40, 0)
	linha.add_child(l)
	var v_meu := Tema.rotulo(Tema.formatar_ger_medio(meu), 15, Tema.TEXTO, true)
	v_meu.custom_minimum_size = Vector2(44, 0)
	v_meu.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(v_meu)
	linha.add_child(Tema.BarraComparacao.new(meu, dele))
	var v_dele := Tema.rotulo(Tema.formatar_ger_medio(dele), 15,
		Tema.TEXTO_SUAVE, true)
	v_dele.custom_minimum_size = Vector2(44, 0)
	linha.add_child(v_dele)
	var delta := meu - dele
	# tolerância: diferença menor que 1 ponto é empate (cinza);
	# só diferença relevante pinta de verde/vermelho
	var seta := "▲ " if delta > 0.05 else "▼ " if delta < -0.05 else "— "
	var texto_delta := seta + ("+" if delta > 0.05 else "") + \
		Tema.formatar_ger_medio(delta)
	var cor_delta := Tema.ACENTO_CLARO if delta >= 1.0 else \
		Tema.PERIGO.lightened(0.2) if delta <= -1.0 else Tema.TEXTO_SUAVE
	var rotulo_delta := Tema.rotulo(texto_delta, 15, cor_delta, true)
	rotulo_delta.custom_minimum_size = Vector2(66, 0)
	rotulo_delta.size_flags_horizontal = Control.SIZE_SHRINK_END
	linha.add_child(rotulo_delta)
	return linha


## Menu do hub (ícone no cabeçalho): salvar, atalhos do Lote 5 e sair
## p/ o menu inicial com confirmação — nada de botões no rodapé.
func _abrir_menu_hub() -> void:
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(460, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(Tema.titulo("Menu", 24))
	coluna.add_child(Tema.rotulo("Carreira · slot %d · Temporada %d · Semana %d" % [
		int(carreira["slot"]), int(carreira["temporada"]),
		int(carreira["semana"])], 15))
	# regra dos selos, legível
	var linha_selos := _linha(8)
	linha_selos.add_child(Tema.selo_notificacao("!", Tema.PERIGO))
	linha_selos.add_child(Tema.rotulo("vermelho = ação urgente", 14))
	linha_selos.add_child(Tema.selo_notificacao("!", Tema.ALERTA))
	linha_selos.add_child(Tema.rotulo("amarelo = atenção", 14))
	coluna.add_child(linha_selos)
	var salvar := Tema.botao("Salvar agora")
	salvar.pressed.connect(func() -> void:
		SaveManager.salvar(carreira)
		_fechar_overlay()
		_aviso("Carreira salva"))
	coluna.add_child(salvar)
	for item in [["Competições e chaveamentos", mostrar_competicoes],
			["Olheiros e missões", mostrar_olheiros],
			["Academia juvenil", mostrar_academia],
			["Treinamento do clube", mostrar_treinamento],
			["Estatísticas de jogadores", mostrar_estatisticas],
			["Prêmios e seleção do campeonato", mostrar_premios],
			["Coeficientes de países", mostrar_coeficientes],
			["Sala de troféus e dominação", mostrar_trofeus]]:
		var b := Tema.botao(str(item[0]))
		var acao: Callable = item[1]
		b.pressed.connect(func() -> void:
			_fechar_overlay()
			acao.call())
		coluna.add_child(b)
	var menu_inicial := Tema.botao("Menu inicial", false, true)
	menu_inicial.pressed.connect(func() -> void:
		_confirmar("Voltar ao menu inicial?",
			"A carreira está salva no slot %d. Você pode continuar depois." %
				int(carreira["slot"]),
			func() -> void:
				SaveManager.salvar(carreira)
				mostrar_inicio()))
	coluna.add_child(menu_inicial)
	var fechar := Tema.botao("Fechar")
	fechar.pressed.connect(_fechar_overlay)
	coluna.add_child(fechar)


## Linha de estrelas desenhadas (nível/rede): cheias em ouro,
## vazias em cinza-azulado.
func _linha_estrelas(cheias: int, total: int = 5) -> HBoxContainer:
	var linha := _linha(2)
	linha.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.size_flags_horizontal = Control.SIZE_SHRINK_END
	for i in total:
		linha.add_child(Tema.Icone.new("estrela", 18,
			Tema.OURO if i < cheias else Color("44586e")))
	return linha


## Hub da carreira (Lote 5, feedback do Davi): grade única alinhada
## de cartões maiores em rolagem horizontal por arrasto livre (em
## qualquer parte da tela, como no WSC) — Próximo jogo | Gestão |
## Treinamento | Elenco, depois Calendário | Mercado | Notícias |
## Prêmios. Sem rolagem vertical nem barra visível; cabeçalho fixo
## com menu. Verde = ação principal, amarelo = atenção, vermelho =
## ação urgente, azul = navegação.
func mostrar_carreira() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Vida.reparar(carreira)
	Gestao.reparar(carreira)
	Premios.reparar(carreira)
	Estrutura.reparar(carreira)
	var coluna := _nova_tela_hub()
	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	var elenco := GeradorMundo.elenco_do_mundo(carreira["mundo"], str(clube["id"]))
	var craque: Dictionary = {}
	for j in elenco:
		if craque.is_empty() or int(j["ger"]) > int(craque["ger"]):
			craque = j
	var resumo := Gestao.resumo_escalacao(carreira)
	var indisponiveis := Vida.indisponiveis(elenco)
	var propostas: Array = carreira.get("propostasRecebidas", [])
	var noticias: Array = carreira.get("noticias", [])
	var treinos: Dictionary = carreira.get("treinos", {})

	# ---- barra do topo fixa: menu, clube, pílulas, orçamento
	var painel_cabecalho := PanelContainer.new()
	painel_cabecalho.add_theme_stylebox_override("panel",
		Tema.estilo_caixa(Tema.CABECALHO_TABELA, 16, Tema.BORDA, 1))
	coluna.add_child(painel_cabecalho)
	var cabecalho := _linha(14)
	painel_cabecalho.add_child(cabecalho)
	var botao_menu := Tema.botao_icone("menu", "")
	botao_menu.custom_minimum_size = Vector2(56, 56)
	botao_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_menu.pressed.connect(_abrir_menu_hub)
	cabecalho.add_child(botao_menu)
	cabecalho.add_child(Tema.Escudo.new(clube, 54))
	var cab_info := VBoxContainer.new()
	cab_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_info.add_theme_constant_override("separation", 5)
	cab_info.add_child(Tema.titulo(str(clube["nome"]), 27))
	var linha_pilulas := _linha(8)
	linha_pilulas.add_child(Tema.pilula("%s · Temporada %d · Semana %d" % [
		str(pais.get("nome", "")), int(carreira["temporada"]),
		int(carreira["semana"])]))
	var posicao := Temporada.posicao_na_liga(carreira, str(clube["id"]))
	var total_liga := GeradorMundo.clubes_do_pais(
		carreira["mundo"], str(clube["paisId"])).size()
	if posicao > 0:
		linha_pilulas.add_child(Tema.pilula("%dº/%d" % [posicao, total_liga],
			Tema.ACENTO.darkened(0.15), Color.WHITE))
	var forma := _forma_recente(str(clube["id"]))
	if not forma.is_empty():
		linha_pilulas.add_child(Tema.rotulo("Forma", 14, Tema.TEXTO))
		for letra in forma:
			linha_pilulas.add_child(Tema.pilula_forma(str(letra)))
	var moral := int(carreira.get("moral", 0))
	var pilula_moral := Tema.pilula("", Tema.NAVEGACAO.darkened(0.1))
	var linha_moral := _linha(6)
	linha_moral.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_moral.add_child(Tema.Icone.new("moral", 22,
		Tema.ACENTO_CLARO if moral >= 2 else Tema.OURO if moral >= -1
		else Tema.PERIGO))
	linha_moral.add_child(Tema.rotulo("Moral: " + (
		"Em alta" if moral >= 2 else "Neutra" if moral >= -1 else "Em baixa"),
		15, Tema.TEXTO, true))
	pilula_moral.get_child(0).queue_free()
	pilula_moral.add_child(linha_moral)
	linha_pilulas.add_child(pilula_moral)
	cab_info.add_child(linha_pilulas)
	cabecalho.add_child(cab_info)
	var cab_direita := VBoxContainer.new()
	cab_direita.alignment = BoxContainer.ALIGNMENT_CENTER
	var rotulo_orc := Tema.rotulo("Orçamento", 14, Tema.TEXTO)
	rotulo_orc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cab_direita.add_child(rotulo_orc)
	var valor_orc := Tema.titulo(
		Tema.formatar_dinheiro(float(carreira["orcamento"])), 25)
	valor_orc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cab_direita.add_child(valor_orc)
	cabecalho.add_child(cab_direita)

	# ---- grade única 4 colunas × 2 linhas, arrasto horizontal livre
	var rolagem := ScrollContainer.new()
	_configurar_rolagem(rolagem, true)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)
	_hub_rolagem = rolagem
	# cartões com tamanhos variados pela importância (como no WSC):
	# Próximo jogo e Gestão bem maiores, secundários menores; duas
	# faixas horizontais rolando p/ o lado com arrasto livre
	var grade := VBoxContainer.new()
	grade.add_theme_constant_override("separation", 16)
	grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.add_child(grade)
	var faixa1 := _linha(16)
	faixa1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grade.add_child(faixa1)
	var faixa2 := _linha(16)
	faixa2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grade.add_child(faixa2)
	var adicionar_cartao := func(coluna_cartao: VBoxContainer,
			faixa: int, largura: float, altura: float) -> void:
		var painel := _painel_do_cartao(coluna_cartao)
		painel.custom_minimum_size = Vector2(largura, altura)
		painel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		(faixa1 if faixa == 1 else faixa2).add_child(painel)

	# ===== linha 1: Próximo jogo | Gestão | Treinamento | Elenco
	var cartao_jogo := _cartao_hub("bola", "PRÓXIMO JOGO")
	adicionar_cartao.call(cartao_jogo, 1, 620.0, 285.0)
	if bool(carreira["temporadaEncerrada"]):
		cartao_jogo.add_child(Tema.titulo("Temporada encerrada", 24))
		cartao_jogo.add_child(Tema.rotulo(
			"Veja a cerimônia de prêmios e inicie a temporada %d." %
			(int(carreira["temporada"]) + 1), 16, Tema.TEXTO))
		var resumo_botao := Tema.botao("Cerimônia de prêmios", true)
		resumo_botao.custom_minimum_size = Vector2(0, 64)
		resumo_botao.add_theme_font_size_override("font_size", 21)
		resumo_botao.pressed.connect(mostrar_fim_temporada)
		cartao_jogo.add_child(resumo_botao)
	else:
		var proxima := Temporada.proxima_partida(carreira)
		if not proxima.is_empty():
			var mandante := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(proxima["mandanteId"]))
			var visitante := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(proxima["visitanteId"]))
			var adversario := visitante if \
				proxima["mandanteId"] == clube["id"] else mandante
			var em_casa: bool = proxima["mandanteId"] == clube["id"]
			var linha_confronto := _linha(16)
			linha_confronto.alignment = BoxContainer.ALIGNMENT_CENTER
			for lado in [mandante, visitante]:
				var coluna_lado := VBoxContainer.new()
				coluna_lado.add_theme_constant_override("separation", 2)
				var escudo := Tema.Escudo.new(lado, 44)
				escudo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				coluna_lado.add_child(escudo)
				var nome_lado := Tema.rotulo(str(lado.get("nome", "?")),
					16, Tema.TEXTO, true)
				nome_lado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				coluna_lado.add_child(nome_lado)
				linha_confronto.add_child(coluna_lado)
				if lado == mandante:
					var xis := Tema.titulo("×", 30)
					xis.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					linha_confronto.add_child(xis)
			cartao_jogo.add_child(linha_confronto)
			var linha_contexto := _linha(8)
			linha_contexto.alignment = BoxContainer.ALIGNMENT_CENTER
			linha_contexto.add_child(Tema.pilula("Semana %d · %s · %s" % [
				int(proxima["rodada"]), "em casa" if em_casa else "fora",
				_rotulo_competicao(proxima)]))
			cartao_jogo.add_child(linha_contexto)
			var forca_adv := Temporada.resumo_forca(
				carreira, str(adversario["id"]))
			cartao_jogo.add_child(_linha_comparacao("DEF",
				float(resumo["defesa"]), float(forca_adv["defesa"]),
				clube, adversario))
			cartao_jogo.add_child(_linha_comparacao("MEI",
				float(resumo["meio"]), float(forca_adv["meio"]),
				clube, adversario))
			cartao_jogo.add_child(_linha_comparacao("ATA",
				float(resumo["ataque"]), float(forca_adv["ataque"]),
				clube, adversario))
			var legenda := _linha(6)
			legenda.alignment = BoxContainer.ALIGNMENT_CENTER
			var amostra_meu := ColorRect.new()
			amostra_meu.color = Tema.ACENTO_CLARO
			amostra_meu.custom_minimum_size = Vector2(22, 10)
			amostra_meu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			legenda.add_child(amostra_meu)
			legenda.add_child(Tema.rotulo("você", 13, Tema.TEXTO_SUAVE, true))
			var amostra_dele := ColorRect.new()
			amostra_dele.color = Color("7d94ab")
			amostra_dele.custom_minimum_size = Vector2(22, 10)
			amostra_dele.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			legenda.add_child(amostra_dele)
			legenda.add_child(Tema.rotulo("adversário", 13,
				Tema.TEXTO_SUAVE, true))
			cartao_jogo.add_child(legenda)
		else:
			cartao_jogo.add_child(Tema.rotulo(
				"Sua liga já acabou; simule as rodadas restantes do mundo.",
				16, Tema.TEXTO))
		var linha_jogar := _linha(10)
		var jogar := Tema.botao(_rotulo_jogar_rodada(), true)
		jogar.custom_minimum_size = Vector2(0, 52)
		jogar.add_theme_font_size_override("font_size", 22)
		jogar.pressed.connect(_jogar_rodada)
		linha_jogar.add_child(_expandir(jogar))
		if not carreira.get("ultimoPosJogo", {}).is_empty():
			var pos_jogo := Tema.botao("Último jogo")
			pos_jogo.custom_minimum_size = Vector2(160, 52)
			pos_jogo.add_theme_font_size_override("font_size", 16)
			pos_jogo.pressed.connect(mostrar_pos_jogo)
			linha_jogar.add_child(pos_jogo)
		cartao_jogo.add_child(linha_jogar)

	var cartao_gestao := _cartao_hub("gestao", "GESTÃO DO TIME",
		"!" if not indisponiveis.is_empty() else "", Tema.ALERTA)
	adicionar_cartao.call(cartao_gestao, 1, 540.0, 285.0)
	cartao_gestao.add_child(_linha_info("Formação",
		str(carreira["escalacao"]["formacao"])))
	cartao_gestao.add_child(_linha_info("Mentalidade / pressão", "%s / %s" % [
		str(carreira["mentalidade"]).capitalize(),
		{"baixa": "Baixa", "media": "Média", "alta": "Alta"}.get(
			str(carreira["pressao"]), str(carreira["pressao"]))]))
	# gerais separados em caixinhas, como no WSC
	var caixinhas := _linha(8)
	for setor in [["DEF", resumo["defesa"]], ["MEI", resumo["meio"]],
			["ATA", resumo["ataque"]]]:
		var caixinha := PanelContainer.new()
		caixinha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixinha.add_theme_stylebox_override("panel", Tema.estilo_caixa(
			Tema.CABECALHO_TABELA, 10, Tema.BORDA, 1))
		var textos_caixa := VBoxContainer.new()
		textos_caixa.add_theme_constant_override("separation", 0)
		var rotulo_setor := Tema.rotulo(str(setor[0]), 13, Tema.TEXTO_SUAVE, true)
		rotulo_setor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		textos_caixa.add_child(rotulo_setor)
		var valor_setor := Tema.titulo(
			Tema.formatar_ger_medio(float(setor[1])), 22)
		valor_setor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		textos_caixa.add_child(valor_setor)
		caixinha.add_child(textos_caixa)
		caixinhas.add_child(caixinha)
	cartao_gestao.add_child(caixinhas)
	var linha_energia := _linha(8)
	var rotulo_energia := Tema.rotulo("Energia dos titulares", 16, Tema.TEXTO)
	linha_energia.add_child(rotulo_energia)
	linha_energia.add_child(Tema.barra_energia(
		int(roundf(float(resumo["energia"]))), 16))
	linha_energia.add_child(Tema.rotulo(
		"%d%%" % int(roundf(float(resumo["energia"]))), 16,
		Tema.cor_energia(int(roundf(float(resumo["energia"])))), true))
	cartao_gestao.add_child(linha_energia)
	if not indisponiveis.is_empty():
		var aviso := PanelContainer.new()
		aviso.add_theme_stylebox_override("panel", Tema.estilo_caixa(
			Color("3d3420"), 12, Tema.ALERTA, 2))
		var linha_aviso := _linha(10)
		aviso.add_child(linha_aviso)
		linha_aviso.add_child(Tema.Icone.new("lesao", 30))
		var texto_aviso := VBoxContainer.new()
		texto_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texto_aviso.add_child(Tema.rotulo("Desfalques (%d)" %
			indisponiveis.size(), 15, Color("f0d9a0"), true))
		var nomes_fora: Array = []
		for j in indisponiveis:
			nomes_fora.append("%s (%s)" % [str(j["nome"]),
				"lesionado, %d sem." % int(j.get("lesaoSemanas", 0))
				if Vida.esta_lesionado(j) else "suspenso"])
		var rotulo_fora := Tema.rotulo(", ".join(nomes_fora), 15, Tema.TEXTO)
		rotulo_fora.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto_aviso.add_child(rotulo_fora)
		linha_aviso.add_child(texto_aviso)
		cartao_gestao.add_child(aviso)
	var escalacao_botao := Tema.botao("Escalação e tática")
	escalacao_botao.custom_minimum_size = Vector2(0, 52)
	escalacao_botao.pressed.connect(mostrar_escalacao)
	cartao_gestao.add_child(escalacao_botao)

	var cartao_treino := _cartao_hub("treino", "TREINAMENTO",
		"!" if treinos.is_empty() else "", Tema.ALERTA)
	adicionar_cartao.call(cartao_treino, 1, 430.0, 285.0)
	var linha_nivel_treino := _linha(8)
	var rotulo_nivel := Tema.rotulo("Nível do treinamento", 16)
	rotulo_nivel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo_nivel.custom_minimum_size = Vector2(0, 0)
	rotulo_nivel.clip_text = true
	rotulo_nivel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	linha_nivel_treino.add_child(rotulo_nivel)
	linha_nivel_treino.add_child(_linha_estrelas(
		Estrutura.estrelas_de_nivel(Estrutura.nivel_treinamento(carreira))))
	var valor_nivel_treino := Tema.rotulo("%d/20" %
		Estrutura.nivel_treinamento(carreira), 16, Tema.TEXTO, true)
	valor_nivel_treino.size_flags_horizontal = Control.SIZE_SHRINK_END
	linha_nivel_treino.add_child(valor_nivel_treino)
	cartao_treino.add_child(linha_nivel_treino)
	cartao_treino.add_child(_linha_info("Focos ativos",
		"%d/%d" % [treinos.size(), Gestao.MAX_TREINOS_SIMULTANEOS]))
	if treinos.is_empty():
		cartao_treino.add_child(Tema.rotulo(
			"Maior margem p/ evoluir:", 14, Tema.TEXTO_SUAVE, true))
		var sugestoes: Array = elenco.duplicate()
		sugestoes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return (int(x["potencial"]) - int(x["ger"])) > \
				(int(y["potencial"]) - int(y["ger"])))
		for i in mini(3, sugestoes.size()):
			var sug: Dictionary = sugestoes[i]
			cartao_treino.add_child(_linha_info(
				"%s (%s, %d anos)" % [str(sug["nome"]),
					str(sug["posicao"]), int(sug["idade"])],
				"GER %d → %d" % [int(sug["ger"]), int(sug["potencial"])]))
		var definir := Tema.botao("Definir focos", true)
		definir.custom_minimum_size = Vector2(0, 52)
		definir.pressed.connect(mostrar_elenco)
		cartao_treino.add_child(definir)
	else:
		var mostrados := 0
		for jogador_id in treinos.keys():
			if mostrados >= 3:
				break
			var jogador := Gestao.jogador_do_elenco(elenco, str(jogador_id))
			if jogador.is_empty():
				continue
			var treino: Dictionary = treinos[jogador_id]
			var alvo := str(treino.get("alvo", ""))
			var rotulo_alvo := alvo if str(treino.get("tipo", "")) == "atributo" \
				else "→ " + alvo
			cartao_treino.add_child(_linha_info(
				str(jogador["nome"]), rotulo_alvo))
			var progresso := float(treino.get("progresso", 0.0))
			var pct := int(roundf(progresso * 100.0)) if \
				str(treino.get("tipo", "")) == "atributo" else \
				int(roundf(progresso))
			cartao_treino.add_child(Tema.barra_progresso(pct, Tema.ACENTO_CLARO, 10))
			mostrados += 1
		if treinos.size() > mostrados:
			cartao_treino.add_child(Tema.rotulo(
				"+ %d foco(s) no elenco" % (treinos.size() - mostrados), 14,
				Tema.TEXTO))
		var treino_botao := Tema.botao("Elenco e focos")
		treino_botao.custom_minimum_size = Vector2(0, 52)
		treino_botao.pressed.connect(mostrar_elenco)
		cartao_treino.add_child(treino_botao)

	var cartao_elenco := _cartao_hub("elenco", "ELENCO",
		"!" if not indisponiveis.is_empty() else "", Tema.ALERTA)
	adicionar_cartao.call(cartao_elenco, 2, 400.0, 235.0)
	cartao_elenco.add_child(_linha_info("Jogadores", str(elenco.size())))
	cartao_elenco.add_child(_linha_info("Craque do time",
		"%s (%d)" % [str(craque.get("nome", "—")), int(craque.get("ger", 0))]))
	var stats_craque := Premios.stats_de(carreira, str(craque.get("id", "")))
	cartao_elenco.add_child(_linha_info("Nota média do craque",
		Tema.formatar_ger_medio(Premios.nota_media(stats_craque))
		if int(stats_craque["jogos"]) > 0 else "—"))
	cartao_elenco.add_child(_linha_info("Energia do elenco",
		"%d%%" % int(roundf(Vida.energia_media(elenco)))))
	var valor_elenco := 0.0
	var idade_soma := 0
	for j in elenco:
		valor_elenco += float(j.get("valor", 0.0))
		idade_soma += int(j["idade"])
	cartao_elenco.add_child(_linha_info("Valor / idade média",
		Tema.formatar_dinheiro(valor_elenco) + " · " +
		Tema.formatar_ger_medio(float(idade_soma) /
			float(maxi(1, elenco.size()))) + " anos"))
	var elenco_botao := Tema.botao("Ver elenco")
	elenco_botao.custom_minimum_size = Vector2(0, 52)
	elenco_botao.pressed.connect(mostrar_elenco)
	cartao_elenco.add_child(elenco_botao)

	# ===== linha 2: Calendário | Mercado | Notícias | Prêmios
	var cartao_calendario := _cartao_hub("calendario",
		"CALENDÁRIO · TODAS AS COMPETIÇÕES")
	adicionar_cartao.call(cartao_calendario, 2, 470.0, 235.0)
	var proximos: Array = []
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) < 0 and \
				(p["mandanteId"] == carreira["clubeId"] or
				p["visitanteId"] == carreira["clubeId"]):
			proximos.append(p)
	proximos.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["rodada"]) < int(y["rodada"]))
	if proximos.size() <= 1:
		cartao_calendario.add_child(Tema.rotulo(
			"Sem jogos depois do próximo nesta temporada.", 15, Tema.TEXTO))
	# começa no jogo seguinte ao próximo (o próximo já está no
	# cartão PRÓXIMO JOGO); casa é o padrão, selo só p/ "Fora".
	# Cinco jogos p/ o cartão não ficar com vazio no fundo.
	for i in range(1, mini(6, proximos.size())):
		var p: Dictionary = proximos[i]
		var em_casa_p: bool = p["mandanteId"] == clube["id"]
		var adv := GeradorMundo.clube_do_mundo(carreira["mundo"],
			str(p["visitanteId"] if em_casa_p else p["mandanteId"]))
		var linha_jogo := _linha(8)
		var rotulo_semana := Tema.rotulo("S%d" % int(p["rodada"]), 15,
			Tema.TEXTO_SUAVE, true)
		rotulo_semana.custom_minimum_size = Vector2(38, 0)
		linha_jogo.add_child(rotulo_semana)
		linha_jogo.add_child(Tema.Escudo.new(adv, 24))
		var nome_adv := Tema.rotulo(str(adv.get("nome", "?")), 15,
			Tema.TEXTO, true)
		nome_adv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome_adv.custom_minimum_size = Vector2(0, 0)
		nome_adv.clip_text = true
		nome_adv.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		linha_jogo.add_child(nome_adv)
		linha_jogo.add_child(Tema.pilula(str(p.get("competicaoNome", "Liga")).left(18),
			Tema.NAVEGACAO.darkened(0.1), Tema.TEXTO, 12))
		if not em_casa_p:
			linha_jogo.add_child(Tema.pilula("Fora",
				Tema.NAVEGACAO.darkened(0.1), Tema.TEXTO, 13))
		cartao_calendario.add_child(linha_jogo)
	var atalhos := _linha(8)
	for item in [["trofeu", "Copas", mostrar_competicoes],
			["tabela", "Tabela", mostrar_tabela],
			["resultados", "Resultados", mostrar_resultados],
			["artilharia", "Artilharia", mostrar_artilharia]]:
		var b := Tema.botao_icone(str(item[0]), str(item[1]))
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(item[2])
		atalhos.add_child(_expandir(b))
	cartao_calendario.add_child(atalhos)

	var contagem := _contagem_janela()
	var cartao_mercado := _cartao_hub("mercado", "MERCADO",
		str(propostas.size()) if not propostas.is_empty() else "",
		Tema.PERIGO)
	adicionar_cartao.call(cartao_mercado, 2, 510.0, 235.0)
	var linha_janela := _linha(8)
	linha_janela.add_child(Tema.Icone.new("relogio", 24,
		Tema.OURO if bool(contagem["urgente"]) else Tema.TEXTO_SUAVE))
	linha_janela.add_child(Tema.pilula(str(contagem["texto"]),
		Tema.ALERTA if bool(contagem["urgente"]) else
		Tema.ACENTO.darkened(0.15) if bool(contagem["aberta"]) else
		Tema.NAVEGACAO.darkened(0.1),
		Color("2a2008") if bool(contagem["urgente"]) else Color.WHITE, 15))
	cartao_mercado.add_child(linha_janela)
	var observados: Array = carreira.get("observados", [])
	var a_venda := 0
	for j in elenco:
		if bool(j.get("aVenda", false)):
			a_venda += 1
	cartao_mercado.add_child(_linha_info("Propostas esperando",
		str(propostas.size())))
	cartao_mercado.add_child(_linha_info("Observados / seus à venda",
		"%d / %d" % [observados.size(), a_venda]))
	if not propostas.is_empty():
		var botao_propostas := Tema.botao_icone("carta",
			"%d proposta(s) — responder" % propostas.size(), true)
		botao_propostas.custom_minimum_size = Vector2(0, 46)
		botao_propostas.pressed.connect(mostrar_propostas)
		cartao_mercado.add_child(botao_propostas)
	var botoes_mercado := _linha(8)
	var mercado_botao := Tema.botao("Buscar jogadores")
	mercado_botao.custom_minimum_size = Vector2(0, 44)
	mercado_botao.add_theme_font_size_override("font_size", 16)
	mercado_botao.pressed.connect(mostrar_mercado)
	botoes_mercado.add_child(_expandir(mercado_botao))
	var transferencias_botao := Tema.botao("Propostas e histórico")
	transferencias_botao.custom_minimum_size = Vector2(0, 44)
	transferencias_botao.add_theme_font_size_override("font_size", 16)
	transferencias_botao.pressed.connect(mostrar_transferencias)
	botoes_mercado.add_child(_expandir(transferencias_botao))
	cartao_mercado.add_child(botoes_mercado)

	var eventos: Array = carreira.get("eventosSemana", [])
	var noticias_vazias: bool = noticias.is_empty() and eventos.is_empty()
	var cartao_noticias := _cartao_hub("noticias", "NOTÍCIAS & EVENTOS")
	# vazia vira cartão estreito e baixo (não desperdiça a faixa);
	# com notícia, tamanho normal
	adicionar_cartao.call(cartao_noticias, 2,
		330.0 if noticias_vazias else 400.0,
		120.0 if noticias_vazias else 235.0)
	if noticias_vazias:
		_painel_do_cartao(cartao_noticias).size_flags_vertical = \
			Control.SIZE_SHRINK_BEGIN
	if not eventos.is_empty():
		var titulo_evento := Tema.rotulo(str(eventos[0].get("titulo", "Evento")),
			16, Tema.ACENTO_CLARO, true)
		titulo_evento.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao_noticias.add_child(titulo_evento)
		var efeito_evento := Tema.rotulo(str(eventos[0].get("efeito", "")),
			14, Tema.TEXTO)
		efeito_evento.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao_noticias.add_child(efeito_evento)
	if noticias_vazias:
		cartao_noticias.add_child(Tema.rotulo(
			"Sem notícias ainda.", 15, Tema.TEXTO))
	else:
		for i in mini(3, noticias.size()):
			var manchete := Tema.rotulo(str(noticias[i]["titulo"]),
				15, Tema.TEXTO, true)
			manchete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cartao_noticias.add_child(manchete)
	var noticias_botao := Tema.botao("Ver notícias")
	noticias_botao.custom_minimum_size = Vector2(0, 50)
	noticias_botao.pressed.connect(mostrar_noticias)
	cartao_noticias.add_child(noticias_botao)

	var cartao_premios := _cartao_hub("trofeu", "PRÊMIOS & ESTATÍSTICAS")
	adicionar_cartao.call(cartao_premios, 2, 430.0, 235.0)
	var destaques_liga := Premios.destaques(carreira, str(clube["paisId"]))
	if destaques_liga.has("artilheiro"):
		var art: Dictionary = destaques_liga["artilheiro"]
		cartao_premios.add_child(_linha_info("Artilheiro da liga",
			"%s · %d gols" % [str(art["jogador"]["nome"]),
				int(art["stats"]["gols"])]))
	if destaques_liga.has("craque"):
		var craque_liga: Dictionary = destaques_liga["craque"]
		cartao_premios.add_child(_linha_info("Craque da liga (MVPs)",
			"%s · %d" % [str(craque_liga["jogador"]["nome"]),
				int(craque_liga["stats"]["mvps"])]))
	if destaques_liga.is_empty():
		cartao_premios.add_child(Tema.rotulo(
			"Jogue rodadas p/ ver artilheiro, craque e a seleção do campeonato.",
			15, Tema.TEXTO))
	var botoes_premios := _linha(8)
	var premios_botao := Tema.botao("Prêmios e seleção")
	premios_botao.custom_minimum_size = Vector2(0, 50)
	premios_botao.add_theme_font_size_override("font_size", 15)
	premios_botao.pressed.connect(mostrar_premios)
	botoes_premios.add_child(_expandir(premios_botao))
	var stats_botao := Tema.botao("Estatísticas")
	stats_botao.custom_minimum_size = Vector2(0, 50)
	stats_botao.add_theme_font_size_override("font_size", 15)
	stats_botao.pressed.connect(mostrar_estatisticas)
	botoes_premios.add_child(_expandir(stats_botao))
	cartao_premios.add_child(botoes_premios)
	var botoes_premios2 := _linha(8)
	var coef_botao := Tema.botao("Coeficientes")
	coef_botao.custom_minimum_size = Vector2(0, 50)
	coef_botao.add_theme_font_size_override("font_size", 15)
	coef_botao.pressed.connect(mostrar_coeficientes)
	botoes_premios2.add_child(_expandir(coef_botao))
	var trofeus_botao := Tema.botao("Troféus")
	trofeus_botao.custom_minimum_size = Vector2(0, 50)
	trofeus_botao.add_theme_font_size_override("font_size", 15)
	trofeus_botao.pressed.connect(mostrar_trofeus)
	botoes_premios2.add_child(_expandir(trofeus_botao))
	cartao_premios.add_child(botoes_premios2)

	# ===== cartões do Lote 6: Olheiros e Academia (faixa 1)
	var rede := Estrutura.rede_observacao(carreira)
	var olheiros: Array = carreira.get("olheiros", [])
	var missoes_ativas := 0
	var ultimo_destaque := ""
	for olheiro in olheiros:
		if not (olheiro.get("missao", {}) as Dictionary).is_empty():
			missoes_ativas += 1
		var relatorio: Array = olheiro.get("ultimoRelatorio", [])
		if not relatorio.is_empty():
			ultimo_destaque = "%s (%s, GER %d)" % [
				str(relatorio[0]["nome"]), str(relatorio[0]["posicao"]),
				int(relatorio[0]["ger"])]
	var cartao_olheiros := _cartao_hub("olheiro", "OLHEIROS",
		"!" if olheiros.is_empty() or missoes_ativas == 0 else "",
		Tema.ALERTA)
	adicionar_cartao.call(cartao_olheiros, 1, 430.0, 285.0)
	var linha_rede := _linha(8)
	var rotulo_rede := Tema.rotulo("Rede de observação", 16)
	rotulo_rede.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo_rede.custom_minimum_size = Vector2(0, 0)
	rotulo_rede.clip_text = true
	rotulo_rede.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	linha_rede.add_child(rotulo_rede)
	linha_rede.add_child(_linha_estrelas(int(rede["estrelas"])))
	cartao_olheiros.add_child(linha_rede)
	cartao_olheiros.add_child(_linha_info("Olheiros contratados",
		"%d/%d" % [olheiros.size(), Estrutura.MAX_OLHEIROS]))
	cartao_olheiros.add_child(_linha_info("Missões ativas",
		str(missoes_ativas)))
	var salarios_olheiros := 0
	for olheiro in olheiros:
		salarios_olheiros += int(olheiro.get("salario", 0))
	cartao_olheiros.add_child(_linha_info("Salários por temporada",
		Tema.formatar_dinheiro(float(salarios_olheiros))))
	if ultimo_destaque != "":
		var rotulo_destaque := Tema.rotulo(
			"Último relatório: " + ultimo_destaque, 15, Tema.TEXTO)
		rotulo_destaque.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao_olheiros.add_child(rotulo_destaque)
	else:
		var rotulo_olheiros := Tema.rotulo(
			"Defina uma missão e receba relatórios semanais com " +
			"potencial em faixa.", 15, Tema.TEXTO)
		rotulo_olheiros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao_olheiros.add_child(rotulo_olheiros)
	var olheiros_botao := Tema.botao("Olheiros e missões")
	olheiros_botao.custom_minimum_size = Vector2(0, 52)
	olheiros_botao.pressed.connect(mostrar_olheiros)
	cartao_olheiros.add_child(olheiros_botao)

	var promessas_base := Estrutura.promessas(carreira)
	var fornada_liberada: bool = int(
		carreira["academia"].get("ultimaFornada", 0)) != \
		int(carreira["temporada"])
	var cartao_academia := _cartao_hub("academia", "ACADEMIA",
		"!" if fornada_liberada else "", Tema.ALERTA)
	adicionar_cartao.call(cartao_academia, 1, 430.0, 285.0)
	var linha_nivel_base := _linha(8)
	var rotulo_nivel_base := Tema.rotulo("Nível da base", 16)
	rotulo_nivel_base.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo_nivel_base.custom_minimum_size = Vector2(0, 0)
	rotulo_nivel_base.clip_text = true
	rotulo_nivel_base.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	linha_nivel_base.add_child(rotulo_nivel_base)
	linha_nivel_base.add_child(_linha_estrelas(
		Estrutura.estrelas_de_nivel(Estrutura.nivel_academia(carreira))))
	var valor_nivel_base := Tema.rotulo("%d/20" %
		Estrutura.nivel_academia(carreira), 16, Tema.TEXTO, true)
	valor_nivel_base.size_flags_horizontal = Control.SIZE_SHRINK_END
	linha_nivel_base.add_child(valor_nivel_base)
	cartao_academia.add_child(linha_nivel_base)
	cartao_academia.add_child(_linha_info("Promessas na base",
		"%d/%d vagas" % [promessas_base.size(),
			Estrutura.vagas_academia(carreira)]))
	if Estrutura.nivel_academia(carreira) < 20:
		cartao_academia.add_child(_linha_info("Melhorar p/ nível %d" %
			(Estrutura.nivel_academia(carreira) + 1),
			Tema.formatar_dinheiro(float(
				Estrutura.custo_melhorar_academia(
					Estrutura.nivel_academia(carreira))))))
	if promessas_base.is_empty():
		var rotulo_base_vazia := Tema.rotulo(
			"Base vazia: capte a fornada da temporada.", 15, Tema.TEXTO)
		rotulo_base_vazia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao_academia.add_child(rotulo_base_vazia)
	else:
		var melhor_promessa: Dictionary = promessas_base[0]
		for promessa in promessas_base:
			if int(promessa["potencial"]) > int(melhor_promessa["potencial"]):
				melhor_promessa = promessa
		var faixa_melhor := Estrutura.faixa_potencial_promessa(
			carreira, melhor_promessa)
		cartao_academia.add_child(_linha_info("Maior promessa",
			"%s (%s, %d anos)" % [str(melhor_promessa["nome"]),
				str(melhor_promessa["posicao"]),
				int(melhor_promessa["idade"])]))
		cartao_academia.add_child(_linha_info("GER / potencial",
			"%d · %d–%d" % [int(melhor_promessa["ger"]),
				int(faixa_melhor["min"]), int(faixa_melhor["max"])]))
	var academia_botao := Tema.botao("Academia juvenil")
	academia_botao.custom_minimum_size = Vector2(0, 52)
	academia_botao.pressed.connect(mostrar_academia)
	cartao_academia.add_child(academia_botao)

	# ordem da faixa 2: Calendário | Mercado | Notícias | Elenco | Prêmios
	faixa2.move_child(_painel_do_cartao(cartao_elenco), 3)


## Cartão do evento aleatório da semana (festa, prodígio, etc.).
func _cartao_evento(evento: Dictionary) -> PanelContainer:
	var painel := PanelContainer.new()
	var cor_borda := Tema.ACENTO if str(evento.get("tipo", "")) == "positivo" else \
		Tema.PERIGO if str(evento.get("tipo", "")) == "negativo" else Tema.OURO
	painel.add_theme_stylebox_override("panel",
		Tema.estilo_caixa(Tema.CARTAO_CLARO, 16, cor_borda, 2))
	var linha := _linha(14)
	painel.add_child(linha)
	var titulo_evento := Tema.titulo(str(evento.get("titulo", "Evento")), 18)
	titulo_evento.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(titulo_evento)
	var texto := Tema.rotulo(str(evento.get("texto", "")), 15, Tema.TEXTO)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(texto)
	var efeito := Tema.rotulo(str(evento.get("efeito", "")), 15,
		Tema.ACENTO_CLARO, true)
	efeito.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(efeito)
	return painel


func _rotulo_jogar_rodada() -> String:
	if Temporada.proxima_partida(carreira).is_empty():
		return "▶ Simular até o fim da temporada"
	return "▶ Jogar semana %d" % int(carreira["semana"])


func _jogar_rodada() -> void:
	# se o clube joga nesta semana, abre o pré-jogo (Lote 4.5);
	# senão simula o mundo direto
	var proxima := Temporada.proxima_partida(carreira)
	var joga_nesta_semana: bool = not proxima.is_empty() and \
		int(proxima["rodada"]) == int(carreira["semana"])
	if joga_nesta_semana:
		mostrar_pre_jogo()
	else:
		_executar_rodada(false)


func _executar_rodada(assistir: bool) -> void:
	var resultado := Temporada.jogar_semana(carreira)
	# liga pequena já acabou: simula o resto do mundo de uma vez
	while not bool(carreira["temporadaEncerrada"]) and \
			Temporada.proxima_partida(carreira).is_empty():
		Temporada.jogar_semana(carreira)
	SaveManager.salvar(carreira)

	var detalhe: Dictionary = resultado.get("detalhe_usuario", {})
	if assistir and not detalhe.is_empty():
		_mostrar_partida_2d(detalhe)
	elif not detalhe.is_empty():
		mostrar_pos_jogo()
	elif bool(carreira["temporadaEncerrada"]):
		mostrar_fim_temporada()
	else:
		mostrar_resultados()


func _mostrar_partida_2d(detalhe: Dictionary) -> void:
	for filho in get_children():
		filho.queue_free()
	_overlay = null
	var partida := Partida2D.new()
	partida.configurar(detalhe, carreira)
	# âncoras+offsets explícitos antes de entrar na árvore (só âncoras
	# manteriam o Control 0x0 — ver partida_2d.gd _ready)
	partida.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(partida)
	partida.terminou.connect(func() -> void:
		mostrar_pos_jogo())


# ---------- Pré-jogo / pós-jogo / notícias (Lote 4.5) ----------

func _coluna_time_pre_jogo(clube: Dictionary, eh_meu: bool) -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 6)
	var cabecalho := _linha(10)
	cabecalho.alignment = BoxContainer.ALIGNMENT_CENTER
	cabecalho.add_child(Tema.Escudo.new(clube, 54))
	cabecalho.add_child(Tema.titulo(str(clube["nome"]), 23))
	coluna.add_child(cabecalho)
	var tatica := Vida.tatica_clube(carreira, str(clube["id"]))
	var formacao := str(carreira["escalacao"]["formacao"]) if eh_meu \
		else Gestao.FORMACAO_PADRAO
	coluna.add_child(Tema.rotulo("%s · %s · pressão %s" % [
		formacao, str(tatica["mentalidade"]).capitalize(),
		{"baixa": "baixa", "media": "média", "alta": "alta"}.get(
			str(tatica["pressao"]), str(tatica["pressao"]))],
		16, Tema.TEXTO_SUAVE))
	var forca := Temporada.resumo_forca(carreira, str(clube["id"]))
	coluna.add_child(_linha_info("DEF / MEI / ATA", "%s / %s / %s" % [
		Tema.formatar_ger_medio(float(forca["defesa"])),
		Tema.formatar_ger_medio(float(forca["meio"])),
		Tema.formatar_ger_medio(float(forca["ataque"]))]))
	var linha_energia := _linha(8)
	var rotulo_energia := Tema.rotulo("Energia", 15)
	rotulo_energia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_energia.add_child(rotulo_energia)
	linha_energia.add_child(Tema.barra_energia(
		int(roundf(float(forca["energia"]))), 14))
	linha_energia.add_child(Tema.rotulo(
		"%d%%" % int(roundf(float(forca["energia"]))), 15, Tema.TEXTO, true))
	coluna.add_child(linha_energia)
	# escalação titular
	var titulares := Temporada.titulares(
		carreira["mundo"], str(clube["id"]), carreira)
	for i in titulares.size():
		var j: Dictionary = titulares[i]
		var painel := Tema.painel_faixa(i, eh_meu)
		coluna.add_child(painel)
		var linha := _linha(8)
		painel.add_child(linha)
		linha.add_child(_celula(str(int(j.get("_numero", i + 1))), 0.5,
			false, true, true))
		linha.add_child(_celula(str(j.get("_posicaoEscalada", j["posicao"])),
			0.8, true, true, true))
		linha.add_child(_celula(str(j["nome"]), 3.0, eh_meu, false, true))
		linha.add_child(_celula(str(int(j.get("_gerEfetivo", j["ger"]))),
			0.7, true, true, true))
		var energia := Vida.energia_de(j)
		var celula_energia := _celula("%d%%" % energia, 0.9, false, true, true)
		celula_energia.add_theme_color_override("font_color",
			Tema.cor_energia(energia).darkened(0.25))
		linha.add_child(celula_energia)
	var fora := Vida.indisponiveis(GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(clube["id"])))
	if not fora.is_empty():
		var nomes: Array = []
		for j in fora:
			nomes.append("%s (%s)" % [str(j["nome"]), Vida.texto_status(j)])
		var rotulo_fora := Tema.rotulo("Desfalques: " + ", ".join(nomes),
			15, Tema.OURO, true)
		rotulo_fora.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coluna.add_child(rotulo_fora)
	return coluna


func mostrar_pre_jogo() -> void:
	var proxima := Temporada.proxima_partida(carreira)
	if proxima.is_empty():
		_aviso("Sem próxima partida (temporada encerrada).")
		return
	var mandante := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(proxima["mandanteId"]))
	var visitante := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(proxima["visitanteId"]))
	# barra superior FIXA (feedback do Davi, como no WSC): Jogar e
	# Pular sempre visíveis no topo; as escalações rolam embaixo
	for filho in get_children():
		filho.queue_free()
	_overlay = null
	_hub_rolagem = null
	_rolagem_vertical = null
	_rolagem_overlay = null
	_limpar_arrasto()
	_botoes_bloqueados.clear()
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 20)
	margem.add_theme_constant_override("margin_right", 20)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	margem.add_child(coluna)

	var barra := Tema.cartao()
	coluna.add_child(barra)
	var linha_barra := _linha(10)
	barra.add_child(linha_barra)
	linha_barra.add_child(_botao_voltar(mostrar_carreira))
	var titulo_pre := Tema.titulo("Pré-jogo · " + _rotulo_competicao(proxima), 24)
	titulo_pre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo_pre.clip_text = true
	titulo_pre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titulo_pre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha_barra.add_child(titulo_pre)
	var ajustar := Tema.botao("Ajustar escalação")
	ajustar.custom_minimum_size = Vector2(200, 60)
	ajustar.pressed.connect(mostrar_escalacao)
	linha_barra.add_child(ajustar)
	var pular := Tema.botao("Pular")
	pular.custom_minimum_size = Vector2(130, 60)
	pular.pressed.connect(func() -> void: _executar_rodada(false))
	linha_barra.add_child(pular)
	var jogar := Tema.botao("Jogar", true)
	jogar.custom_minimum_size = Vector2(170, 60)
	jogar.add_theme_font_size_override("font_size", 20)
	jogar.pressed.connect(func() -> void: _executar_rodada(true))
	linha_barra.add_child(jogar)

	coluna.add_child(Tema.rotulo(
		"Confira titulares, energia e desfalques. Jogar assiste à " +
		"partida 2D; Pular simula direto e mostra o pós-jogo.", 15))

	var rolagem := ScrollContainer.new()
	_configurar_rolagem(rolagem, false)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)
	_rolagem_vertical = rolagem
	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 10)
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(conteudo)
	var confronto := _linha(16)
	conteudo.add_child(confronto)
	confronto.add_child(_coluna_time_pre_jogo(mandante,
		str(mandante["id"]) == str(carreira["clubeId"])))
	var versos := Tema.titulo("×", 34)
	versos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	confronto.add_child(versos)
	confronto.add_child(_coluna_time_pre_jogo(visitante,
		str(visitante["id"]) == str(carreira["clubeId"])))
	modulate = Color(1, 1, 1, 0)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.16)
func mostrar_pos_jogo() -> void:
	var clube := _meu_clube()
	var pos: Dictionary = carreira.get("ultimoPosJogo", {})
	if clube.is_empty() or pos.is_empty():
		mostrar_resultados()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var mandante := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(pos["mandanteId"]))
	var visitante := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(pos["visitanteId"]))
	coluna.add_child(Tema.titulo("Pós-jogo — " + _rotulo_competicao(pos), 28))
	if int(pos.get("penaltisMandante", -1)) >= 0:
		coluna.add_child(Tema.rotulo("Decidido nos pênaltis: %d x %d" % [int(pos["penaltisMandante"]), int(pos["penaltisVisitante"])], 16, Tema.OURO, true))
	if int(pos.get("agregadoMandante", -1)) >= 0:
		coluna.add_child(Tema.rotulo("Agregado do confronto: %d x %d" % [int(pos["agregadoMandante"]), int(pos["agregadoVisitante"])], 16, Tema.TEXTO, true))

	# placar grande
	var painel_placar := PanelContainer.new()
	painel_placar.add_theme_stylebox_override("panel",
		Tema.estilo_caixa(Tema.CABECALHO_TABELA, 16, Tema.ACENTO, 2))
	coluna.add_child(painel_placar)
	var linha_placar := _linha(16)
	linha_placar.alignment = BoxContainer.ALIGNMENT_CENTER
	painel_placar.add_child(linha_placar)
	linha_placar.add_child(Tema.Escudo.new(mandante, 64))
	linha_placar.add_child(Tema.titulo("%s  %d x %d  %s" % [
		str(mandante.get("nome", "?")), int(pos["golsMandante"]),
		int(pos["golsVisitante"]), str(visitante.get("nome", "?"))], 30))
	linha_placar.add_child(Tema.Escudo.new(visitante, 64))

	# evento da semana + vida do elenco (lesões/cartões/retornos)
	# jogos de copa/continental/supercopa da última semana jogada
	var ultima_semana := 0
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) >= 0:
			ultima_semana = maxi(ultima_semana, int(p["rodada"]))
	var jogos_comp: Array = []
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) >= 0 and int(p["rodada"]) == ultima_semana and str(p.get("tipo", "liga")) != "liga" and (p["mandanteId"] == carreira["clubeId"] or p["visitanteId"] == carreira["clubeId"]):
			jogos_comp.append(p)
	if not jogos_comp.is_empty():
		coluna.add_child(Tema.titulo("Seu jogo de copa/continental", 21))
		for p in jogos_comp:
			coluna.add_child(Tema.rotulo(_rotulo_competicao(p), 15, Tema.TEXTO_SUAVE, true))
			coluna.add_child(_linha_partida(p))
	var comp_botao := Tema.botao("Competições e chaveamentos")
	comp_botao.pressed.connect(mostrar_competicoes)
	coluna.add_child(comp_botao)
	var eventos: Array = carreira.get("eventosSemana", [])
	if not eventos.is_empty():
		coluna.add_child(_cartao_evento(eventos[0]))

	var colunas := _linha(16)
	coluna.add_child(colunas)
	# gols e cartões
	var coluna_eventos := VBoxContainer.new()
	coluna_eventos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna_eventos.add_theme_constant_override("separation", 6)
	colunas.add_child(coluna_eventos)
	coluna_eventos.add_child(Tema.titulo("Gols e cartões", 20))
	var linhas_partida: Array = []
	for gol in pos.get("gols", []):
		var texto_gol := "Gol · %d' %s (%s)" % [int(gol.get("minuto", 0)),
			str(gol["nome"]),
			str(GeradorMundo.clube_do_mundo(carreira["mundo"],
				str(gol["clubeId"])).get("nome", "?"))]
		if str(gol.get("assistenteNome", "")) != "":
			texto_gol += " · assistência de " + str(gol["assistenteNome"])
		linhas_partida.append([int(gol.get("minuto", 0)), texto_gol])
	for cartao in pos.get("cartoes", []):
		linhas_partida.append([int(cartao.get("minuto", 0)), "%s %d' %s (%s)" % [
			"Cartão vermelho ·" if str(cartao["tipo"]) == "vermelho" else "Cartão amarelo ·",
			int(cartao.get("minuto", 0)), str(cartao["nome"]),
			str(GeradorMundo.clube_do_mundo(carreira["mundo"],
				str(cartao["clubeId"])).get("nome", "?"))]])
	linhas_partida.sort_custom(func(x: Array, y: Array) -> bool:
		return int(x[0]) < int(y[0]))
	if linhas_partida.is_empty():
		coluna_eventos.add_child(Tema.rotulo("Jogo morno: sem gols nem cartões."))
	for item in linhas_partida:
		var painel := Tema.painel_faixa(linhas_partida.find(item))
		coluna_eventos.add_child(painel)
		var rotulo := Tema.rotulo(str(item[1]), 16, Tema.TEXTO_ESCURO, true)
		rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		painel.add_child(rotulo)

	# estatísticas da partida
	var coluna_stats := VBoxContainer.new()
	coluna_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna_stats.add_theme_constant_override("separation", 8)
	colunas.add_child(coluna_stats)
	coluna_stats.add_child(Tema.titulo("Estatísticas", 20))
	var posse_m := int(pos.get("posseMandante", 50))
	coluna_stats.add_child(_linha_info("Posse de bola",
		"%d%% x %d%%" % [posse_m, 100 - posse_m]))
	var barra_posse := ProgressBar.new()
	barra_posse.min_value = 0
	barra_posse.max_value = 100
	barra_posse.value = posse_m
	barra_posse.show_percentage = false
	barra_posse.custom_minimum_size = Vector2(0, 18)
	barra_posse.add_theme_stylebox_override("background",
		Tema.estilo_caixa(Color(str(visitante.get(
			"corPrincipal", "#888888"))), 6, Tema.BORDA))
	barra_posse.add_theme_stylebox_override("fill",
		Tema.estilo_caixa(Color(str(mandante.get(
			"corPrincipal", "#2fbf5a"))), 6, Tema.BORDA))
	coluna_stats.add_child(barra_posse)
	coluna_stats.add_child(_linha_info("Chutes",
		"%d x %d" % [int(pos.get("chutesMandante", 0)),
			int(pos.get("chutesVisitante", 0))]))
	coluna_stats.add_child(_linha_info("Chutes a gol",
		"%d x %d" % [int(pos.get("chutesGolMandante", 0)),
			int(pos.get("chutesGolVisitante", 0))]))
	var mvp_partida: Dictionary = pos.get("mvp", {})
	if not mvp_partida.is_empty():
		var linha_mvp := _linha(8)
		linha_mvp.add_child(Tema.Icone.new("estrela", 26))
		linha_mvp.add_child(Tema.rotulo("Craque do jogo: %s · nota %s" % [
			str(mvp_partida.get("nome", "?")),
			Tema.formatar_ger_medio(float(mvp_partida.get("nota", 0.0)))],
			16, Tema.OURO, true))
		coluna_stats.add_child(linha_mvp)
	var resumo_vida: Array = carreira.get("resumoVidaSemana", [])
	if not resumo_vida.is_empty():
		coluna_stats.add_child(Tema.titulo("Seu elenco", 18))
		for linha_vida in resumo_vida:
			var rotulo := Tema.rotulo(str(linha_vida), 16, Tema.TEXTO)
			rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			coluna_stats.add_child(rotulo)

	var acoes := _linha(12)
	if bool(carreira["temporadaEncerrada"]):
		var resumo_botao := Tema.botao("Resumo da temporada", true)
		resumo_botao.pressed.connect(mostrar_fim_temporada)
		acoes.add_child(_expandir(resumo_botao))
	else:
		var continuar := Tema.botao("Continuar", true)
		continuar.pressed.connect(mostrar_carreira)
		acoes.add_child(_expandir(continuar))
	var resultados_botao := Tema.botao("Resultados da rodada")
	resultados_botao.pressed.connect(mostrar_resultados)
	acoes.add_child(_expandir(resultados_botao))
	var tabela_botao := Tema.botao("Tabela")
	tabela_botao.pressed.connect(mostrar_tabela)
	acoes.add_child(_expandir(tabela_botao))
	coluna.add_child(acoes)


## Rótulo curto da competição de uma partida (Lote 8).
func _rotulo_competicao(partida: Dictionary) -> String:
	var nome := str(partida.get("competicaoNome", ""))
	if nome == "":
		return "Liga"
	var fase := str(partida.get("fase", ""))
	if str(partida.get("tipo", "liga")) == "liga":
		return nome + " · Rodada " + str(int(partida.get("rodadaLiga", partida.get("rodada", 0))))
	var texto := nome
	if fase != "":
		texto += " · " + fase
	if str(partida.get("grupo", "")) != "":
		texto += " · Grupo " + str(partida["grupo"])
	if int(partida.get("perna", 0)) == 1:
		texto += " · ida"
	elif int(partida.get("perna", 0)) == 2:
		texto += " · volta"
	return texto


## Tela Competições (Lote 8): minhas copas/continental/supercopa
## primeiro, depois o resto do mundo; tocar abre o chaveamento.
func mostrar_competicoes() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	coluna.add_child(Tema.titulo("Competições — temporada %d" % int(carreira["temporada"]), 28))
	coluna.add_child(Tema.rotulo("Copa nacional, continental (vagas pelo coeficiente do país) e supercopa, intercaladas com a liga em %d semanas." % int(carreira.get("totalSemanas", 26)), 15))
	var minhas := Competicoes.do_clube(carreira, str(clube["id"]))
	var ids_minhas := {}
	for comp in minhas:
		ids_minhas[str(comp["id"])] = true
	coluna.add_child(Tema.titulo("Do seu clube", 21))
	if minhas.is_empty():
		coluna.add_child(Tema.rotulo("Seu clube não está em copa/continental nesta temporada."))
	for comp in minhas:
		coluna.add_child(_linha_competicao(comp, true))
	coluna.add_child(Tema.titulo("No mundo", 21))
	var mostradas := 0
	for tipo in ["continental", "copa", "supercopa"]:
		for comp in Competicoes.listar(carreira, tipo):
			if ids_minhas.has(str(comp["id"])):
				continue
			coluna.add_child(_linha_competicao(comp, false))
			mostradas += 1
			if mostradas >= 30:
				break
		if mostradas >= 30:
			break


func _linha_competicao(comp: Dictionary, minha: bool) -> PanelContainer:
	var painel := Tema.painel_faixa(0, minha)
	var linha := _linha(12)
	painel.add_child(linha)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 2)
	linha.add_child(textos)
	textos.add_child(Tema.rotulo(str(comp.get("nome", "?")), 18, Tema.TEXTO_ESCURO, true))
	var detalhe := str(comp.get("faseAtual", ""))
	if bool(comp.get("encerrada", false)):
		var camp := GeradorMundo.clube_do_mundo(carreira["mundo"], str(comp.get("campeaoId", "")))
		detalhe = "Campeão: " + str(camp.get("nome", "?"))
	elif detalhe == "":
		detalhe = "A começar"
	detalhe += " · %d clubes · prêmio %s" % [(comp.get("participantes", []) as Array).size(), Tema.formatar_dinheiro(float(comp.get("premioCampeao", 0)))]
	textos.add_child(Tema.rotulo(detalhe, 14, Tema.TEXTO_ESCURO_SUAVE))
	var ver := Tema.botao("Chaveamento")
	ver.custom_minimum_size = Vector2(190, 48)
	var comp_id := str(comp["id"])
	ver.pressed.connect(func() -> void: mostrar_chaveamento(comp_id))
	linha.add_child(ver)
	return painel


## Chaveamento/resultados de uma competição: grupos (se houver),
## confrontos por fase com agregado/pênaltis e artilharia.
func mostrar_chaveamento(comp_id: String) -> void:
	var comp := Competicoes.competicao_por_id(carreira, comp_id)
	if comp.is_empty():
		_aviso("Competição não encontrada.")
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_competicoes))
	coluna.add_child(Tema.titulo(str(comp.get("nome", "Competição")), 28))
	var sub := str(comp.get("faseAtual", ""))
	if bool(comp.get("encerrada", false)):
		var camp := GeradorMundo.clube_do_mundo(carreira["mundo"], str(comp.get("campeaoId", "")))
		sub = "Campeão: " + str(camp.get("nome", "?"))
	coluna.add_child(Tema.rotulo(sub + " · prêmio do campeão " + Tema.formatar_dinheiro(float(comp.get("premioCampeao", 0))), 15))
	for grupo in Competicoes.tabelas_grupos(carreira, comp_id):
		coluna.add_child(Tema.titulo("Grupo " + str(grupo.get("nome", "")), 20))
		for linha_grupo in grupo.get("linhas", []):
			var clube_g := GeradorMundo.clube_do_mundo(carreira["mundo"], str(linha_grupo["clubeId"]))
			var painel_g := Tema.painel_faixa(int(linha_grupo.get("posicao", 1)) - 1, str(linha_grupo["clubeId"]) == str(carreira["clubeId"]))
			var lg := _linha(10)
			painel_g.add_child(lg)
			lg.add_child(Tema.Escudo.new(clube_g, 30))
			lg.add_child(_expandir(Tema.rotulo("%dº %s%s" % [int(linha_grupo.get("posicao", 0)), str(clube_g.get("nome", "?")), " ✓" if bool(linha_grupo.get("classificado", false)) else ""], 16, Tema.TEXTO_ESCURO, true)))
			lg.add_child(Tema.rotulo("%d pts · %dJ %dV %dE %dD · saldo %+d" % [int(linha_grupo.get("pontos", 0)), int(linha_grupo.get("jogos", 0)), int(linha_grupo.get("vitorias", 0)), int(linha_grupo.get("empates", 0)), int(linha_grupo.get("derrotas", 0)), int(linha_grupo.get("saldo", 0))], 15, Tema.TEXTO_ESCURO))
			coluna.add_child(painel_g)
	var fase_vista := ""
	for confronto in Competicoes.chaveamento(carreira, comp_id):
		if str(confronto.get("fase", "")) != fase_vista:
			fase_vista = str(confronto.get("fase", ""))
			coluna.add_child(Tema.titulo(fase_vista, 20))
		var painel := Tema.painel_faixa(0, str(confronto.get("clubeAId", "")) == str(carreira["clubeId"]) or str(confronto.get("clubeBId", "")) == str(carreira["clubeId"]))
		var textos := VBoxContainer.new()
		textos.add_theme_constant_override("separation", 2)
		painel.add_child(textos)
		var titulo_conf := "%s × %s" % [str(confronto.get("clubeANome", "?")), str(confronto.get("clubeBnome", confronto.get("clubeBNome", "?")))]
		if int(confronto.get("agregadoA", -1)) >= 0:
			titulo_conf += " · agregado %d x %d" % [int(confronto["agregadoA"]), int(confronto["agregadoB"])]
		if str(confronto.get("vencedorId", "")) != "":
			titulo_conf += " · avança: " + str(confronto.get("vencedorNome", "?"))
		textos.add_child(Tema.rotulo(titulo_conf, 17, Tema.TEXTO_ESCURO, true))
		for partida in confronto.get("partidas", []):
			var placar := "a jogar · semana %d" % int(partida.get("rodada", 0))
			if int(partida.get("golsMandante", -1)) >= 0:
				placar = "%d x %d" % [int(partida["golsMandante"]), int(partida["golsVisitante"])]
				if int(partida.get("penaltisMandante", -1)) >= 0:
					placar += " · pênaltis %d x %d" % [int(partida["penaltisMandante"]), int(partida["penaltisVisitante"])]
			var mand := GeradorMundo.clube_do_mundo(carreira["mundo"], str(partida["mandanteId"]))
			var vis := GeradorMundo.clube_do_mundo(carreira["mundo"], str(partida["visitanteId"]))
			textos.add_child(Tema.rotulo("%s %s %s%s" % [str(mand.get("nome", "?")), placar, str(vis.get("nome", "?")), " (ida)" if int(partida.get("perna", 0)) == 1 else " (volta)" if int(partida.get("perna", 0)) == 2 else ""], 15, Tema.TEXTO_ESCURO_SUAVE))
		coluna.add_child(painel)
	var artilharia := Competicoes.artilharia_competicao(carreira, comp_id)
	if not artilharia.is_empty():
		coluna.add_child(Tema.titulo("Artilharia da competição", 20))
		for i in mini(8, artilharia.size()):
			var item: Dictionary = artilharia[i]
			var jog: Dictionary = item.get("jogador", {})
			var stats: Dictionary = item.get("stats", {})
			coluna.add_child(Tema.rotulo("%d. %s — %d gol(s), %d assistência(s)" % [i + 1, str(jog.get("nome", "?")), int(stats.get("gols", 0)), int(stats.get("assistencias", 0))], 15, Tema.TEXTO))



func mostrar_noticias() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("noticias", 36))
	cabecalho.add_child(Tema.titulo("Notícias & eventos", 28))
	coluna.add_child(cabecalho)
	var eventos: Array = carreira.get("eventosSemana", [])
	if not eventos.is_empty():
		coluna.add_child(_cartao_evento(eventos[0]))
	var resumo_vida: Array = carreira.get("resumoVidaSemana", [])
	if not resumo_vida.is_empty():
		coluna.add_child(Tema.titulo("Seu elenco nesta semana", 20))
		for linha_vida in resumo_vida:
			coluna.add_child(Tema.rotulo(str(linha_vida), 16, Tema.TEXTO))
	var noticias: Array = carreira.get("noticias", [])
	if noticias.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhuma notícia ainda. Avance as rodadas e a vida acontece."))
		return
	coluna.add_child(Tema.titulo("Últimas notícias", 20))
	for i in noticias.size():
		var noticia: Dictionary = noticias[i]
		var painel := Tema.painel_faixa(i)
		coluna.add_child(painel)
		var textos := VBoxContainer.new()
		textos.add_theme_constant_override("separation", 2)
		painel.add_child(textos)
		textos.add_child(Tema.rotulo("%s · T%d S%d" % [
			str(noticia["titulo"]), int(noticia["temporada"]),
			int(noticia["semana"])], 17, Tema.TEXTO_ESCURO, true))
		var texto := Tema.rotulo(str(noticia["texto"]), 15,
			Tema.TEXTO_ESCURO_SUAVE)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		textos.add_child(texto)


# ---------- Resultados / tabela / artilharia ----------

func _linha_partida(partida: Dictionary) -> PanelContainer:
	var mandante := GeradorMundo.clube_do_mundo(carreira["mundo"], str(partida["mandanteId"]))
	var visitante := GeradorMundo.clube_do_mundo(carreira["mundo"], str(partida["visitanteId"]))
	var meu_jogo: bool = partida["mandanteId"] == carreira["clubeId"] or \
		partida["visitanteId"] == carreira["clubeId"]
	var painel := Tema.painel_faixa(0, meu_jogo)
	var linha := _linha(12)
	painel.add_child(linha)
	linha.add_child(Tema.Escudo.new(mandante, 36))
	var nome_m := Tema.rotulo(str(mandante.get("nome", "?")), 17,
		Tema.TEXTO_ESCURO, meu_jogo)
	nome_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(_expandir(nome_m))
	var placar := "x"
	if int(partida["golsMandante"]) >= 0:
		placar = "%d x %d" % [int(partida["golsMandante"]), int(partida["golsVisitante"])]
	var rotulo_placar := Tema.rotulo(placar, 19, Tema.TEXTO_ESCURO, true)
	rotulo_placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(rotulo_placar)
	var nome_v := Tema.rotulo(str(visitante.get("nome", "?")), 17,
		Tema.TEXTO_ESCURO, meu_jogo)
	linha.add_child(_expandir(nome_v))
	linha.add_child(Tema.Escudo.new(visitante, 36))
	return painel


func mostrar_resultados() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var resultados := Temporada.ultimos_resultados_liga(carreira, str(clube["paisId"]))
	if resultados.is_empty():
		coluna.add_child(Tema.titulo("Resultados", 26))
		coluna.add_child(Tema.rotulo("Nenhuma rodada jogada ainda. Jogue a primeira rodada!"))
	else:
		coluna.add_child(Tema.titulo(
			"Resultados — Semana %d" % int(resultados[0]["rodada"]), 26))
		var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
		coluna.add_child(Tema.rotulo("Liga: " + str(pais.get("nome", ""))))
		for partida in resultados:
			coluna.add_child(_linha_partida(partida))

	var eventos: Array = carreira.get("eventosSemana", [])
	if not eventos.is_empty():
		coluna.add_child(_cartao_evento(eventos[0]))
	var resumo_vida: Array = carreira.get("resumoVidaSemana", [])
	if not resumo_vida.is_empty():
		coluna.add_child(Tema.titulo("Seu elenco", 21))
		for linha_vida in resumo_vida:
			coluna.add_child(Tema.rotulo(str(linha_vida), 16, Tema.TEXTO))
	if not carreira.get("ultimoPosJogo", {}).is_empty():
		var pos_botao := Tema.botao("Pós-jogo do seu time")
		pos_botao.pressed.connect(mostrar_pos_jogo)
		coluna.add_child(pos_botao)

	var resumo_mercado: Array = carreira.get("resumoMercadoSemana", [])
	if not resumo_mercado.is_empty():
		coluna.add_child(Tema.titulo("Mercado da semana", 21))
		for linha_mercado in resumo_mercado:
			coluna.add_child(Tema.rotulo(str(linha_mercado), 16, Tema.TEXTO))
		if not carreira.get("propostasRecebidas", []).is_empty():
			var responder := Tema.botao("Responder propostas", true)
			responder.pressed.connect(mostrar_propostas)
			coluna.add_child(responder)

	var resumo_treino: Array = carreira.get("resumoTreinoSemana", [])
	if not resumo_treino.is_empty():
		coluna.add_child(Tema.titulo("Treino da semana", 21))
		for linha_treino in resumo_treino:
			coluna.add_child(Tema.rotulo(str(linha_treino), 17, Tema.TEXTO))

	var proximas: Array = []
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) < 0 and \
				(p["mandanteId"] == carreira["clubeId"] or p["visitanteId"] == carreira["clubeId"]):
			proximas.append(p)
	proximas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["rodada"]) < int(y["rodada"]))
	if not proximas.is_empty():
		coluna.add_child(Tema.titulo("Próximos jogos", 21))
		for i in mini(5, proximas.size()):
			coluna.add_child(Tema.rotulo("Semana %d · %s" % [int(proximas[i]["rodada"]), _rotulo_competicao(proximas[i])], 15))
			coluna.add_child(_linha_partida(proximas[i]))

	if not bool(carreira["temporadaEncerrada"]):
		var jogar := Tema.botao(_rotulo_jogar_rodada(), true)
		jogar.pressed.connect(_jogar_rodada)
		coluna.add_child(jogar)
	var tabela_botao := Tema.botao("Tabela")
	tabela_botao.pressed.connect(mostrar_tabela)
	coluna.add_child(tabela_botao)


func mostrar_tabela() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	coluna.add_child(Tema.titulo("Tabela — " + str(pais.get("nome", "")), 26))

	var painel_cabecalho := Tema.painel_cabecalho_tabela()
	coluna.add_child(painel_cabecalho)
	var cabecalho := _linha(6)
	painel_cabecalho.add_child(cabecalho)
	cabecalho.add_child(_celula("#", 0.5, true))
	cabecalho.add_child(_celula("Clube", 3.4, true, false))
	for titulo_coluna in ["P", "J", "V", "E", "D", "GP", "GC", "SG"]:
		cabecalho.add_child(_celula(titulo_coluna, 0.7, true))

	var tab := Temporada.tabela(carreira, str(clube["paisId"]))
	for i in tab.size():
		var linha_tab: Dictionary = tab[i]
		var clube_linha := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(linha_tab["clubeId"]))
		var meu: bool = linha_tab["clubeId"] == carreira["clubeId"]
		var painel := Tema.painel_faixa(i, meu)
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(i + 1), 0.5, meu, true, true))
		linha.add_child(Tema.Escudo.new(clube_linha, 30))
		linha.add_child(_celula(str(clube_linha.get("nome", "?")), 3.4, meu, false, true))
		for chave in ["pontos", "jogos", "vitorias", "empates", "derrotas",
				"golsPro", "golsContra", "saldo"]:
			linha.add_child(_celula(str(int(linha_tab[chave])), 0.7,
				meu or chave == "pontos", true, true))


func _celula(texto: String, peso: float, negrito: bool = false,
		centralizar: bool = true, escura: bool = false) -> Label:
	var cor := Tema.TEXTO_ESCURO if escura and negrito else \
		Tema.TEXTO_ESCURO_SUAVE if escura else \
		Tema.TEXTO if negrito else Tema.TEXTO_SUAVE
	var l := Tema.rotulo(texto, 16, cor, negrito)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = peso
	if centralizar:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func mostrar_artilharia() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	coluna.add_child(Tema.titulo("Artilharia — " + str(pais.get("nome", "")), 26))
	var lista := Temporada.artilharia(carreira, str(clube["paisId"]))
	if lista.is_empty():
		coluna.add_child(Tema.rotulo("Ninguém marcou ainda nesta temporada."))
		return
	var painel_cabecalho := Tema.painel_cabecalho_tabela()
	coluna.add_child(painel_cabecalho)
	var cabecalho := _linha(6)
	painel_cabecalho.add_child(cabecalho)
	cabecalho.add_child(_celula("#", 0.5, true))
	cabecalho.add_child(_celula("Jogador", 3.2, true, false))
	cabecalho.add_child(_celula("Clube", 2.2, true, false))
	for titulo_coluna in ["J", "G", "A", "CA", "CV", "Nota", "MVP"]:
		cabecalho.add_child(_celula(titulo_coluna, 0.7, true))
	for i in mini(25, lista.size()):
		var jogador: Dictionary = lista[i]["jogador"]
		var stats: Dictionary = lista[i]["stats"]
		var clube_jogador := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(jogador["clubeId"]))
		var meu: bool = jogador["clubeId"] == carreira["clubeId"]
		var painel := Tema.painel_faixa(i, meu)
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(i + 1), 0.5, meu, true, true))
		linha.add_child(_celula(str(jogador["nome"]), 3.2, meu, false, true))
		linha.add_child(_celula(str(clube_jogador.get("nome", "?")), 2.2, meu, false, true))
		linha.add_child(_celula(str(int(stats["jogos"])), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats["gols"])), 0.7, true, true, true))
		linha.add_child(_celula(str(int(stats["assistencias"])), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats.get("amarelos", 0))), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats.get("vermelhos", 0))), 0.7, meu, true, true))
		linha.add_child(_celula(Tema.formatar_ger_medio(
			Premios.nota_media(stats)), 0.7, true, true, true))
		linha.add_child(_celula(str(int(stats.get("mvps", 0))), 0.7, meu, true, true))


# ---------- Fim de temporada ----------

func mostrar_fim_temporada() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Premios.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var resumo := Temporada.resumo_fim(carreira)
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("trofeu", 38))
	cabecalho.add_child(Tema.titulo("Cerimônia de prêmios — temporada %d" %
		int(resumo["temporada"]), 28))
	coluna.add_child(cabecalho)

	var campeao := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(resumo["campeaoLigaId"]))
	if not campeao.is_empty():
		var painel := PanelContainer.new()
		painel.add_theme_stylebox_override("panel",
			Tema.estilo_caixa(Tema.CARTAO_CLARO, 16, Tema.OURO, 2))
		coluna.add_child(painel)
		var linha := _linha(14)
		painel.add_child(linha)
		linha.add_child(Tema.Escudo.new(campeao, 68))
		var textos := VBoxContainer.new()
		textos.add_child(Tema.rotulo("Campeão da sua liga", 15, Tema.TEXTO))
		textos.add_child(Tema.titulo(str(campeao["nome"]), 26))
		textos.add_child(Tema.rotulo("Sua posição: %dº de %d · prêmio %s" % [
			int(resumo["posicaoJogador"]), int(resumo["totalClubesLiga"]),
			Tema.formatar_dinheiro(float(resumo["premio"]))],
			16, Tema.ACENTO_CLARO, true))
		linha.add_child(textos)

	# prêmios fechados no histórico (ou parciais, se algo faltar)
	var registro := Premios.registro_da_temporada(
		carreira, int(resumo["temporada"]))
	var dados_liga: Dictionary = registro.get("ligas", {}).get(clube["paisId"], {})
	var da_liga: Dictionary = dados_liga.get("premios", {})
	if da_liga.is_empty():
		da_liga = Premios.premios_da_liga(carreira, str(clube["paisId"]))
	var mundial: Dictionary = registro.get("mundial", {})
	if mundial.is_empty():
		mundial = Premios.premios_mundiais(carreira)
	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	var colunas := _linha(16)
	coluna.add_child(colunas)
	for caixa_def in [
			["Prêmios da Liga " + str(pais.get("nome", "")), [
				["MVP da liga", da_liga.get("mvp", {}),
					"nota %s" % Tema.formatar_ger_medio(
						float(da_liga.get("mvp", {}).get("notaMedia", 0.0)))],
				["Artilheiro", da_liga.get("artilheiro", {}),
					"%d gols" % int(da_liga.get("artilheiro", {}).get("valor", 0))],
				["Garçom", da_liga.get("garcom", {}),
					"%d assist." % int(da_liga.get("garcom", {}).get("valor", 0))],
				["Melhor goleiro", da_liga.get("goleiro", {}),
					"nota %s" % Tema.formatar_ger_medio(
						float(da_liga.get("goleiro", {}).get("notaMedia", 0.0)))],
				["Revelação", da_liga.get("revelacao", {}),
					"%d anos" % int(da_liga.get("revelacao", {}).get("idade", 0))],
			]],
			["Prêmios mundiais", [
				["Jogador do Ano", mundial.get("jogadorDoAno", {}),
					"nota %s" % Tema.formatar_ger_medio(
						float(mundial.get("jogadorDoAno", {}).get("notaMedia", 0.0)))],
				["Chuteira de Ouro", mundial.get("chuteiraDeOuro", {}),
					"%d gols" % int(mundial.get("chuteiraDeOuro", {}).get("valor", 0))],
				["Goleiro do Ano", mundial.get("goleiroDoAno", {}),
					"nota %s" % Tema.formatar_ger_medio(
						float(mundial.get("goleiroDoAno", {}).get("notaMedia", 0.0)))],
			]]]:
		var caixa := VBoxContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa.add_theme_constant_override("separation", 8)
		colunas.add_child(caixa)
		caixa.add_child(Tema.titulo(str(caixa_def[0]), 21))
		var painel_caixa := Tema.cartao()
		caixa.add_child(painel_caixa)
		var textos_caixa := VBoxContainer.new()
		textos_caixa.add_theme_constant_override("separation", 8)
		painel_caixa.add_child(textos_caixa)
		for item in caixa_def[1]:
			textos_caixa.add_child(_linha_premio(
				str(item[0]), item[1], str(item[2])))

	# seleção do campeonato da temporada
	coluna.add_child(Tema.titulo("Seleção do campeonato", 22))
	var selecao_registro: Array = dados_liga.get("selecao", [])
	if selecao_registro.is_empty():
		for entrada in Premios.selecao_do_campeonato(carreira, str(clube["paisId"])):
			selecao_registro.append({
				"posicaoSelecao": str(entrada["posicao"]),
				"nome": str(entrada["jogador"]["nome"]),
				"clubeNome": str(GeradorMundo.clube_do_mundo(carreira["mundo"],
					str(entrada["jogador"]["clubeId"])).get("nome", "?")),
				"notaMedia": float(entrada["notaMedia"]),
				"mvpSelecao": bool(entrada["mvp"]),
			})
	if selecao_registro.is_empty():
		coluna.add_child(Tema.rotulo("Sem seleção nesta temporada."))
	else:
		var linha_selecao := _linha(8)
		coluna.add_child(linha_selecao)
		for i in selecao_registro.size():
			var entrada: Dictionary = selecao_registro[i]
			var painel_sel := PanelContainer.new()
			painel_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			painel_sel.add_theme_stylebox_override("panel", Tema.estilo_caixa(
				Tema.CARTAO_CLARO if bool(entrada.get("mvpSelecao", false))
				else Tema.CARTAO, 12,
				Tema.OURO if bool(entrada.get("mvpSelecao", false))
				else Tema.BORDA, 2 if bool(entrada.get("mvpSelecao", false)) else 1))
			var textos_sel := VBoxContainer.new()
			textos_sel.add_theme_constant_override("separation", 1)
			painel_sel.add_child(textos_sel)
			var rotulo_pos := Tema.rotulo(str(entrada.get("posicaoSelecao", "")) +
				(" · MVP" if bool(entrada.get("mvpSelecao", false)) else ""),
				13, Tema.OURO if bool(entrada.get("mvpSelecao", false))
				else Tema.TEXTO_SUAVE, true)
			rotulo_pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			textos_sel.add_child(rotulo_pos)
			var nome_sel := Tema.rotulo(str(entrada.get("nome", "?")),
				14, Tema.TEXTO, true)
			nome_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nome_sel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			textos_sel.add_child(nome_sel)
			var nota_sel := Tema.rotulo(Tema.formatar_ger_medio(
				float(entrada.get("notaMedia", 0.0))), 15, Tema.ACENTO_CLARO, true)
			nota_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			textos_sel.add_child(nota_sel)
			linha_selecao.add_child(painel_sel)

	# coeficientes: meu país e o topo do ranking
	var ranking := Premios.ranking_coeficientes(carreira)
	for item in ranking:
		if str(item["pais"]["id"]) == str(clube["paisId"]):
			var variacao := int(item["variacao"])
			coluna.add_child(Tema.rotulo(
				"Coeficiente do %s: %s · %dº do mundo%s" % [
					str(pais.get("nome", "")),
					Tema.formatar_ger_medio(float(item["coeficiente"])),
					int(item["posicao"]),
					" (subiu %d)" % variacao if variacao > 0 else
					" (caiu %d)" % -variacao if variacao < 0 else ""],
				16, Tema.TEXTO, true))
			break

	var acoes := _linha(12)
	var nova := Tema.botao(
		"Iniciar temporada %d" % (int(carreira["temporada"]) + 1), true)
	nova.custom_minimum_size = Vector2(0, 60)
	nova.add_theme_font_size_override("font_size", 20)
	nova.pressed.connect(func() -> void:
		Temporada.iniciar_nova_temporada(carreira)
		SaveManager.salvar(carreira)
		mostrar_carreira())
	acoes.add_child(_expandir(nova))
	var historico_botao := Tema.botao("Premiações históricas")
	historico_botao.pressed.connect(mostrar_historico_premios)
	acoes.add_child(_expandir(historico_botao))
	var tabela_botao := Tema.botao("Tabela final")
	tabela_botao.pressed.connect(mostrar_tabela)
	acoes.add_child(_expandir(tabela_botao))
	coluna.add_child(acoes)


# ---------- Elenco e ficha ----------

func _elenco_ordenado(elenco: Array) -> Array:
	var lista := elenco.duplicate()
	var chave := _ordenacao_elenco
	var crescente := _ordem_crescente
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var resultado: int
		match chave:
			"posicao":
				var ox := int(GeradorMundo.ORDEM_POSICAO.get(x["posicao"], 9)) * 100 - int(x["ger"])
				var oy := int(GeradorMundo.ORDEM_POSICAO.get(y["posicao"], 9)) * 100 - int(y["ger"])
				resultado = signi(ox - oy)
			"nome":
				resultado = signi(str(x["nome"]).nocasecmp_to(str(y["nome"])))
			"valor":
				resultado = signi(int(signf(float(x["valor"]) - float(y["valor"]))))
			"energia":
				resultado = signi(Vida.energia_de(x) - Vida.energia_de(y))
			"nota", "mvps":
				var sx: Dictionary = carreira["stats"].get(x["id"], {})
				var sy: Dictionary = carreira["stats"].get(y["id"], {})
				var vx := Premios.nota_media(sx) if chave == "nota" \
					else float(int(sx.get("mvps", 0)))
				var vy := Premios.nota_media(sy) if chave == "nota" \
					else float(int(sy.get("mvps", 0)))
				resultado = signi(int(signf(vx - vy)))
			_:
				resultado = signi(int(x[chave]) - int(y[chave]))
		return resultado < 0 if crescente else resultado > 0)
	return lista


func mostrar_elenco() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	coluna.add_child(Tema.titulo("Elenco — " + str(clube["nome"]), 26))
	coluna.add_child(Tema.rotulo("Toque num jogador p/ ver a ficha. Toque no cabeçalho p/ ordenar."))

	var cabecalho := _linha(6)
	var colunas: Array = [
		["Pos", "posicao", 0.9], ["Nome", "nome", 3.2], ["Idade", "idade", 0.9],
		["GER", "ger", 0.9], ["Pot", "potencial", 0.9], ["Valor", "valor", 1.3],
		["Energia", "energia", 1.4], ["J/G/A", "", 1.2], ["CA/CV", "", 1.0],
		["Nota", "nota", 0.9], ["MVP", "mvps", 0.8],
	]
	for coluna_def in colunas:
		var b := Tema.botao(str(coluna_def[0]) +
			(" ▲" if _ordenacao_elenco == coluna_def[1] and _ordem_crescente else
			" ▼" if _ordenacao_elenco == coluna_def[1] else ""))
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override("font_size", 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = float(coluna_def[2])
		if str(coluna_def[1]) != "":
			var chave := str(coluna_def[1])
			b.pressed.connect(func() -> void:
				if _ordenacao_elenco == chave:
					_ordem_crescente = not _ordem_crescente
				else:
					_ordenacao_elenco = chave
					_ordem_crescente = chave in ["posicao", "nome", "idade", "energia"]
				mostrar_elenco())
		cabecalho.add_child(b)
	coluna.add_child(cabecalho)

	var elenco := _elenco_ordenado(
		GeradorMundo.elenco_do_mundo(carreira["mundo"], str(clube["id"])))
	var indice_elenco := 0
	for jogador in elenco:
		var stats: Dictionary = carreira["stats"].get(jogador["id"],
			{"jogos": 0, "gols": 0, "assistencias": 0,
			"amarelos": 0, "vermelhos": 0})
		var painel := Tema.painel_faixa(indice_elenco,
			not Vida.disponivel(jogador))
		indice_elenco += 1
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		var selo_pos := Tema.selo(str(jogador["posicao"]),
			Tema.cor_posicao(str(jogador["posicao"])))
		selo_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selo_pos.size_flags_stretch_ratio = 0.9
		linha.add_child(selo_pos)
		var nome_exibido := str(jogador["nome"])
		if not Gestao.treino_de(carreira, str(jogador["id"])).is_empty():
			nome_exibido += "  (treinando)"
		if bool(jogador.get("aVenda", false)):
			nome_exibido += "  (à venda)"
		if Mercado.esta_emprestado(carreira, str(jogador["id"])):
			nome_exibido += "  ↩ emprestado"
		var status := Vida.texto_status(jogador)
		if status != "":
			nome_exibido += "  " + status
		linha.add_child(_celula(nome_exibido, 3.2, true, false, true))
		linha.add_child(_celula(str(int(jogador["idade"])), 0.9, false, true, true))
		linha.add_child(_celula(str(int(jogador["ger"])), 0.9, true, true, true))
		linha.add_child(_celula(str(int(jogador["potencial"])), 0.9, false, true, true))
		linha.add_child(_celula(Tema.formatar_dinheiro(float(jogador["valor"])),
			1.3, false, true, true))
		var energia := Vida.energia_de(jogador)
		var caixa_energia := VBoxContainer.new()
		caixa_energia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa_energia.size_flags_stretch_ratio = 1.4
		caixa_energia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		caixa_energia.add_child(Tema.barra_energia(energia, 12))
		linha.add_child(caixa_energia)
		var celula_energia := _celula("%d%%" % energia, 0.0, true, true, true)
		celula_energia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		celula_energia.add_theme_color_override("font_color",
			Tema.cor_energia(energia).darkened(0.3))
		linha.add_child(celula_energia)
		linha.add_child(_celula("%d/%d/%d" % [int(stats["jogos"]),
			int(stats["gols"]), int(stats["assistencias"])], 1.2,
			false, true, true))
		linha.add_child(_celula("%d/%d" % [int(stats.get("amarelos", 0)),
			int(stats.get("vermelhos", 0))], 1.0, false, true, true))
		linha.add_child(_celula(Tema.formatar_ger_medio(
			Premios.nota_media(stats)) if int(stats["jogos"]) > 0 else "—",
			0.9, true, true, true))
		linha.add_child(_celula(str(int(stats.get("mvps", 0))),
			0.8, false, true, true))
		# linha inteira clicável
		var botao_linha := Button.new()
		botao_linha.flat = true
		botao_linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		botao_linha.focus_mode = Control.FOCUS_NONE
		var jogador_ref: Dictionary = jogador
		botao_linha.pressed.connect(func() -> void:
			_origem_ficha = "elenco"
			_mostrar_ficha(jogador_ref, clube))
		painel.add_child(botao_linha)

	# seus jogadores emprestados p/ outros clubes (função 5)
	var emprestados_fora: Array = []
	for jogador_id in carreira.get("emprestimos", {}):
		var emp: Dictionary = carreira["emprestimos"][jogador_id]
		if str(emp.get("clubeOrigemId", "")) == str(clube["id"]):
			var jogador_emp := Mercado.jogador_por_id(
				carreira["mundo"], str(jogador_id))
			if not jogador_emp.is_empty():
				emprestados_fora.append({"jogador": jogador_emp, "emp": emp})
	if not emprestados_fora.is_empty():
		coluna.add_child(Tema.titulo("Emprestados p/ outros clubes", 21))
		for item in emprestados_fora:
			var jogador_emp: Dictionary = item["jogador"]
			var destino := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(item["emp"]["clubeDestinoId"]))
			var painel_emp := Tema.cartao()
			coluna.add_child(painel_emp)
			var linha_emp := _linha(8)
			painel_emp.add_child(linha_emp)
			linha_emp.add_child(Tema.selo(str(jogador_emp["posicao"]),
				Tema.cor_posicao(str(jogador_emp["posicao"]))))
			linha_emp.add_child(_celula(
				"%s · GER %d · no %s · volta em %d" % [
					str(jogador_emp["nome"]), int(jogador_emp["ger"]),
					str(destino.get("nome", "?")),
					int(item["emp"]["temporadaRetorno"])], 3.2, true, false))
			var botao_emp := Button.new()
			botao_emp.flat = true
			botao_emp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			botao_emp.focus_mode = Control.FOCUS_NONE
			var jogador_ref_emp: Dictionary = jogador_emp
			var destino_ref: Dictionary = destino
			botao_emp.pressed.connect(func() -> void:
				_origem_ficha = "elenco"
				_mostrar_ficha(jogador_ref_emp, destino_ref))
			painel_emp.add_child(botao_emp)


func _mostrar_ficha(jogador: Dictionary, clube: Dictionary) -> void:
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(620, 0)
	centro.add_child(painel)
	# ficha rolável: a seção de treino (Lote 3) deixou o painel alto
	var rolagem := ScrollContainer.new()
	_configurar_rolagem(rolagem, false)
	rolagem.custom_minimum_size = Vector2(600, 540)
	painel.add_child(rolagem)
	_rolagem_overlay = rolagem
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 10)
	rolagem.add_child(coluna)

	var cabecalho := _linha(12)
	cabecalho.add_child(Tema.selo(str(jogador["posicao"]),
		Tema.cor_posicao(str(jogador["posicao"])), Tema.ACENTO_TEXTO, 18))
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_child(Tema.titulo(str(jogador["nome"]), 25))
	var subtitulo := "%s · %s" % [
		str(GeradorMundo.NOMES_POSICAO.get(jogador["posicao"], "")),
		str(clube["nome"])]
	if str(jogador.get("posicaoSecundaria", "")) != "":
		subtitulo += " · também " + str(GeradorMundo.NOMES_POSICAO.get(
			jogador["posicaoSecundaria"], jogador["posicaoSecundaria"]))
	textos.add_child(Tema.rotulo(subtitulo))
	cabecalho.add_child(textos)
	var selo_ger := Tema.selo(str(int(jogador["ger"])),
		Tema.cor_ger(int(jogador["ger"])), Tema.ACENTO_TEXTO, 22)
	cabecalho.add_child(selo_ger)
	coluna.add_child(cabecalho)

	var stats: Dictionary = carreira["stats"].get(jogador["id"],
		{"jogos": 0, "gols": 0, "assistencias": 0,
		"amarelos": 0, "vermelhos": 0})
	var status := Vida.texto_status(jogador)
	if status != "":
		coluna.add_child(Tema.rotulo(status, 17, Tema.OURO, true))
	var linha_energia_ficha := _linha(10)
	var rotulo_energia_ficha := Tema.rotulo("Energia", 16, Tema.TEXTO, true)
	rotulo_energia_ficha.custom_minimum_size = Vector2(110, 0)
	linha_energia_ficha.add_child(rotulo_energia_ficha)
	linha_energia_ficha.add_child(Tema.barra_energia(
		Vida.energia_de(jogador), 18))
	linha_energia_ficha.add_child(Tema.rotulo(
		"%d%%" % Vida.energia_de(jogador), 17,
		Tema.cor_energia(Vida.energia_de(jogador)), true))
	coluna.add_child(linha_energia_ficha)
	var fatos := _linha(10)
	for fato in [["Idade", str(int(jogador["idade"])) + " anos"],
			["Potencial", str(int(jogador["potencial"]))],
			["Valor", Tema.formatar_dinheiro(float(jogador["valor"]))],
			["Multa", Tema.formatar_dinheiro(Mercado.multa_de(jogador))],
			["Temporada", "%dJ · %dG · %dA" % [int(stats["jogos"]),
				int(stats["gols"]), int(stats["assistencias"])]],
			["Cartões", "%d amarelos · %d vermelhos" % [int(stats.get("amarelos", 0)),
				int(stats.get("vermelhos", 0))]],
			["Nota média", Tema.formatar_ger_medio(Premios.nota_media(stats))
				if int(stats["jogos"]) > 0 else "—"],
			["Craque do jogo", "%d vez(es)" % int(stats.get("mvps", 0))]]:
		var caixa := VBoxContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa.add_child(Tema.rotulo(str(fato[0]), 13))
		caixa.add_child(Tema.titulo(str(fato[1]), 18))
		fatos.add_child(caixa)
	coluna.add_child(fatos)
	var stats_carreira := Premios.stats_de(carreira, str(jogador["id"]), true)
	coluna.add_child(Tema.rotulo(
		"Carreira: %d jogos · %d gols · %d assistências · nota média %s · %d craque(s) do jogo" % [
			int(stats_carreira["jogos"]), int(stats_carreira["gols"]),
			int(stats_carreira["assistencias"]),
			Tema.formatar_ger_medio(Premios.nota_media(stats_carreira)),
			int(stats_carreira["mvps"])], 15, Tema.TEXTO))

	for chave in GeradorMundo.ATRIBUTOS:
		var valor: int = int(jogador["atributos"].get(chave, 0))
		var linha_attr := _linha(10)
		var nome_attr := Tema.rotulo("FÔL" if chave == "FOL" else chave, 15, Tema.TEXTO, true)
		nome_attr.custom_minimum_size = Vector2(56, 0)
		linha_attr.add_child(nome_attr)
		var barra := ProgressBar.new()
		barra.min_value = 0
		barra.max_value = 100
		barra.value = valor
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(0, 18)
		barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.add_theme_stylebox_override("background",
			Tema.estilo_caixa(Color("0a2440"), 6, Tema.BORDA))
		barra.add_theme_stylebox_override("fill",
			Tema.estilo_caixa(Tema.cor_ger(valor), 6, Tema.cor_ger(valor)))
		linha_attr.add_child(barra)
		var rotulo_valor := Tema.rotulo(str(valor), 16, Tema.TEXTO, true)
		rotulo_valor.custom_minimum_size = Vector2(40, 0)
		rotulo_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha_attr.add_child(rotulo_valor)
		coluna.add_child(linha_attr)

	_secao_treino_ficha(coluna, jogador, clube)
	_secao_mercado_ficha(coluna, jogador, clube)

	var fechar := Tema.botao("Fechar", true)
	fechar.pressed.connect(_fechar_overlay)
	coluna.add_child(fechar)


# ---------- Escalação (Lote 3) ----------

func mostrar_escalacao() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Gestao.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	coluna.add_child(Tema.titulo("Escalação — " + str(clube["nome"]), 26))

	# formações
	var linha_formacoes := _linha(8)
	for formacao in Gestao.NOMES_FORMACOES:
		var ativa: bool = str(carreira["escalacao"]["formacao"]) == formacao
		var b := Tema.botao(str(formacao), ativa)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(func() -> void:
			Gestao.mudar_formacao(carreira, str(formacao))
			_titular_selecionado = -1
			SaveManager.salvar(carreira)
			mostrar_escalacao())
		linha_formacoes.add_child(_expandir(b))
	coluna.add_child(linha_formacoes)

	var resumo := Gestao.resumo_escalacao(carreira)
	coluna.add_child(Tema.rotulo(
		"GER do time %s · Defesa %s · Meio %s · Ataque %s · Energia %d%%" % [
			Tema.formatar_ger_medio(float(resumo["ger"])),
			Tema.formatar_ger_medio(float(resumo["defesa"])),
			Tema.formatar_ger_medio(float(resumo["meio"])),
			Tema.formatar_ger_medio(float(resumo["ataque"])),
			int(roundf(float(resumo["energia"])))],
		18, Tema.TEXTO, true))

	# mentalidade e pressão (Lote 4.5): mexem na simulação, no gasto
	# de energia e nos cartões
	var linha_tatica := _linha(12)
	coluna.add_child(linha_tatica)
	var caixa_mentalidade := VBoxContainer.new()
	caixa_mentalidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_mentalidade.add_child(Tema.rotulo("Mentalidade", 15, Tema.TEXTO, true))
	var botoes_mentalidade := _linha(6)
	for mentalidade in Vida.MENTALIDADES:
		var ativa_m: bool = str(carreira["mentalidade"]) == mentalidade
		var bm := Tema.botao(str(mentalidade).capitalize(), ativa_m)
		bm.custom_minimum_size = Vector2(0, 50)
		var valor_m := str(mentalidade)
		bm.pressed.connect(func() -> void:
			Vida.definir_tatica(carreira, valor_m, str(carreira["pressao"]))
			SaveManager.salvar(carreira)
			mostrar_escalacao())
		botoes_mentalidade.add_child(_expandir(bm))
	caixa_mentalidade.add_child(botoes_mentalidade)
	linha_tatica.add_child(caixa_mentalidade)
	var caixa_pressao := VBoxContainer.new()
	caixa_pressao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_pressao.add_child(Tema.rotulo(
		"Pressão (alta cansa mais e rende mais cartões)", 15, Tema.TEXTO, true))
	var botoes_pressao := _linha(6)
	for pressao in Vida.PRESSOES:
		var ativa_p: bool = str(carreira["pressao"]) == pressao
		var bp := Tema.botao(
			{"baixa": "Baixa", "media": "Média", "alta": "Alta"}[pressao], ativa_p)
		bp.custom_minimum_size = Vector2(0, 50)
		var valor_p := str(pressao)
		bp.pressed.connect(func() -> void:
			Vida.definir_tatica(carreira, str(carreira["mentalidade"]), valor_p)
			SaveManager.salvar(carreira)
			mostrar_escalacao())
		botoes_pressao.add_child(_expandir(bp))
	caixa_pressao.add_child(botoes_pressao)
	linha_tatica.add_child(caixa_pressao)
	if _titular_selecionado >= 0:
		var titulares := Gestao.titulares_escalados(carreira)
		var sel: Dictionary = titulares[_titular_selecionado]
		coluna.add_child(Tema.rotulo(
			"Selecionado: %s (%s). Toque num reserva p/ trocar, ou de novo nele p/ cancelar." % [
				str(sel["nome"]), str(sel["_posicaoEscalada"])],
			16, Tema.ACENTO_CLARO, true))
	else:
		coluna.add_child(Tema.rotulo(
			"Toque num titular e depois num reserva p/ trocar. Jogar fora de posição penaliza o GER (já descontado)."))

	# campo tático + reservas lado a lado
	var area := _linha(12)
	coluna.add_child(area)
	var campo := CampoTatico.new()
	campo.custom_minimum_size = Vector2(0, 420)
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo.size_flags_stretch_ratio = 2.6
	campo.configurar(carreira, _titular_selecionado)
	campo.titular_tocado.connect(_ao_tocar_titular)
	area.add_child(campo)

	var painel_reservas := Tema.cartao()
	painel_reservas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_reservas.size_flags_stretch_ratio = 1.0
	area.add_child(painel_reservas)
	# sem rolagem interna (a barra aparecia e o gesto ficava preso
	# nela): reservas rolam junto com a tela, até as escalações A/B
	var coluna_reservas := VBoxContainer.new()
	coluna_reservas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna_reservas.add_theme_constant_override("separation", 6)
	painel_reservas.add_child(coluna_reservas)
	coluna_reservas.add_child(Tema.titulo("Reservas", 19))
	for reserva in Gestao.reservas(carreira):
		var texto_reserva := "%s  %s · %d · energia %d%%" % [
			str(reserva["posicao"]), str(reserva["nome"]),
			int(reserva["ger"]), Vida.energia_de(reserva)]
		var status_reserva := Vida.texto_status(reserva)
		if status_reserva != "":
			texto_reserva += "\n" + status_reserva
		var b := Tema.botao(texto_reserva, false,
			not Vida.disponivel(reserva))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 15)
		var reserva_id := str(reserva["id"])
		b.pressed.connect(func() -> void: _ao_tocar_reserva(reserva_id))
		coluna_reservas.add_child(b)

	# duas escalações salvas (função 12)
	coluna.add_child(Tema.titulo("Escalações salvas", 21))
	for chave in ["A", "B"]:
		coluna.add_child(_linha_escalacao_salva(chave))


func _linha_escalacao_salva(chave: String) -> HBoxContainer:
	var linha := _linha(8)
	var salva: Dictionary = carreira["escalacoesSalvas"].get(chave, {})
	var nome_atual := str(salva.get("nome", "Escalação " + chave))
	var rotulo := Tema.rotulo(
		"%s%s" % [nome_atual,
			" · " + str(salva["formacao"]) if not salva.is_empty() else " · vazia"],
		17, Tema.TEXTO, true)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo.size_flags_stretch_ratio = 1.6
	linha.add_child(rotulo)
	var campo_nome := LineEdit.new()
	campo_nome.placeholder_text = "Nome (opcional)"
	campo_nome.custom_minimum_size = Vector2(0, 52)
	campo_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo_nome.add_theme_font_size_override("font_size", 16)
	linha.add_child(campo_nome)
	var salvar := Tema.botao("Salvar " + chave)
	salvar.pressed.connect(func() -> void:
		Gestao.salvar_escalacao(carreira, chave, campo_nome.text)
		SaveManager.salvar(carreira)
		_aviso("Escalação " + chave + " salva.")
		mostrar_escalacao())
	linha.add_child(salvar)
	var aplicar := Tema.botao("Aplicar " + chave, not salva.is_empty())
	aplicar.disabled = salva.is_empty()
	aplicar.pressed.connect(func() -> void:
		if Gestao.aplicar_escalacao(carreira, chave):
			_titular_selecionado = -1
			SaveManager.salvar(carreira)
			mostrar_escalacao())
	linha.add_child(aplicar)
	return linha


func _ao_tocar_titular(indice: int) -> void:
	_titular_selecionado = -1 if indice == _titular_selecionado else indice
	mostrar_escalacao()


func _ao_tocar_reserva(reserva_id: String) -> void:
	if _titular_selecionado < 0:
		_aviso("Toque primeiro num titular no campo.")
		return
	var reserva := Mercado.jogador_por_id(carreira["mundo"], reserva_id)
	if not reserva.is_empty() and not Vida.disponivel(reserva):
		_aviso("%s está fora: %s." % [str(reserva["nome"]),
			Vida.texto_status(reserva)])
		return
	if Gestao.trocar(carreira, _titular_selecionado, reserva_id):
		_titular_selecionado = -1
		SaveManager.salvar(carreira)
		mostrar_escalacao()
	else:
		_aviso("Não deu p/ trocar esse jogador.")


# ---------- Treino na ficha (função 11) ----------

func _secao_treino_ficha(coluna: VBoxContainer, jogador: Dictionary,
		clube: Dictionary) -> void:
	if str(jogador["clubeId"]) != str(carreira.get("clubeId", "")):
		return
	coluna.add_child(Tema.titulo("Treino individual", 19))
	var treino := Gestao.treino_de(carreira, str(jogador["id"]))
	if treino.is_empty():
		coluna.add_child(Tema.rotulo(
			"Sem foco. Escolha um atributo ou uma posição p/ converter (máx. %d focos no elenco)." %
			Gestao.MAX_TREINOS_SIMULTANEOS, 15))
	elif str(treino["tipo"]) == "atributo":
		var atributo := str(treino["alvo"])
		coluna.add_child(Tema.rotulo("Foco: %s · progresso %d%% p/ o próximo +1" % [
			"FÔL" if atributo == "FOL" else atributo,
			int(float(treino["progresso"]) * 100.0)], 15, Tema.ACENTO_CLARO, true))
	else:
		coluna.add_child(Tema.rotulo(
			"Convertendo p/ %s · %d%% (estimativa %d semanas no total)" % [
				str(GeradorMundo.NOMES_POSICAO.get(treino["alvo"], treino["alvo"])),
				int(float(treino["progresso"])),
				Gestao.semanas_conversao(jogador, str(treino["alvo"]))],
			15, Tema.ACENTO_CLARO, true))

	var linha_atributos := _linha(6)
	for atributo in GeradorMundo.ATRIBUTOS:
		var ativo: bool = str(treino.get("tipo", "")) == "atributo" and \
			str(treino.get("alvo", "")) == atributo
		var b := Tema.botao("FÔL" if atributo == "FOL" else atributo, ativo)
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override("font_size", 15)
		var alvo := str(atributo)
		b.pressed.connect(func() -> void:
			_definir_treino_ficha(jogador, clube, "atributo", alvo))
		linha_atributos.add_child(_expandir(b))
	coluna.add_child(linha_atributos)

	coluna.add_child(Tema.rotulo("Converter posição:", 15, Tema.TEXTO, true))
	var linha_posicoes := _linha(6)
	var contador := 0
	for posicao in GeradorMundo.POSICOES:
		if posicao == str(jogador["posicao"]):
			continue
		if contador == 4:
			coluna.add_child(linha_posicoes)
			linha_posicoes = _linha(6)
		contador += 1
		var ativo: bool = str(treino.get("tipo", "")) == "posicao" and \
			str(treino.get("alvo", "")) == posicao
		var b := Tema.botao(str(posicao), ativo)
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override("font_size", 15)
		var alvo := str(posicao)
		b.pressed.connect(func() -> void:
			_definir_treino_ficha(jogador, clube, "posicao", alvo))
		linha_posicoes.add_child(_expandir(b))
	coluna.add_child(linha_posicoes)

	if not treino.is_empty():
		var limpar := Tema.botao("Tirar foco de treino")
		limpar.custom_minimum_size = Vector2(0, 48)
		limpar.pressed.connect(func() -> void:
			_definir_treino_ficha(jogador, clube, "", ""))
		coluna.add_child(limpar)


func _definir_treino_ficha(jogador: Dictionary, clube: Dictionary,
		tipo: String, alvo: String) -> void:
	var erro := Gestao.definir_treino(carreira, str(jogador["id"]), tipo, alvo)
	if erro != "":
		_aviso(erro)
		return
	SaveManager.salvar(carreira)
	_mostrar_ficha(jogador, clube)


# ---------- Mercado (Lote 4) ----------

func _apos_transacao(mensagem: String) -> void:
	SaveManager.salvar(carreira)
	_fechar_overlay()
	match _origem_ficha:
		"mercado":
			mostrar_mercado()
		"propostas":
			mostrar_propostas()
		"olheiros":
			mostrar_olheiros()
		"elenco":
			mostrar_elenco()
		_:
			mostrar_carreira()
	_aviso(mensagem)


func _secao_mercado_ficha(coluna: VBoxContainer, jogador: Dictionary,
		clube: Dictionary) -> void:
	var meu_id := str(carreira.get("clubeId", ""))
	var emp := Mercado.emprestimo_de(carreira, str(jogador["id"]))
	coluna.add_child(Tema.titulo("Mercado", 19))
	coluna.add_child(Tema.rotulo(Mercado.texto_janela(carreira), 15,
		Tema.ACENTO_CLARO if Mercado.janela_aberta(carreira) else Tema.TEXTO_SUAVE))
	if not emp.is_empty():
		var origem := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(emp["clubeOrigemId"]))
		var destino := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(emp["clubeDestinoId"]))
		coluna.add_child(Tema.rotulo(
			"↩ Emprestado do %s ao %s · volta em %d · taxa %s" % [
				str(origem.get("nome", "?")), str(destino.get("nome", "?")),
				int(emp["temporadaRetorno"]),
				Tema.formatar_dinheiro(float(emp["taxa"]))],
			15, Tema.OURO, true))
		coluna.add_child(Tema.rotulo(
			"Jogador emprestado não pode ser vendido nem emprestado de novo.", 14))
		return

	if str(jogador["clubeId"]) == meu_id:
		# vender / emprestar os próprios (funções 5 e 6)
		var linha_venda := _linha(8)
		var a_venda := bool(jogador.get("aVenda", false))
		var botao_listar := Tema.botao(
			"Retirar da venda" if a_venda else "Colocar à venda", a_venda)
		botao_listar.pressed.connect(func() -> void:
			var erro := Mercado.alternar_a_venda(carreira, str(jogador["id"]))
			if erro != "":
				_aviso(erro)
				return
			SaveManager.salvar(carreira)
			_mostrar_ficha(jogador, clube)
			_aviso("À venda: propostas chegam ao jogar rodadas." if
				bool(jogador.get("aVenda", false)) else "Retirado da venda."))
		linha_venda.add_child(_expandir(botao_listar))
		var botao_emprestar := Tema.botao("Emprestar…")
		botao_emprestar.pressed.connect(func() -> void:
			_escolher_destino_emprestimo(jogador))
		linha_venda.add_child(_expandir(botao_emprestar))
		coluna.add_child(linha_venda)
		var oferta := Mercado.oferta_venda_rapida(carreira, jogador)
		if not oferta.is_empty():
			var botao_rapida := Tema.botao("Venda rápida: %s oferece %s" % [
				str(oferta["clubeNome"]),
				Tema.formatar_dinheiro(float(oferta["valor"]))])
			botao_rapida.pressed.connect(func() -> void:
				_confirmar("Vender %s?" % str(jogador["nome"]),
					"O %s paga %s agora (valor de mercado %s, multa %s)." % [
						str(oferta["clubeNome"]),
						Tema.formatar_dinheiro(float(oferta["valor"])),
						Tema.formatar_dinheiro(float(jogador["valor"])),
						Tema.formatar_dinheiro(Mercado.multa_de(jogador))],
					func() -> void:
						var resultado := Mercado.vender_rapido(
							carreira, str(jogador["id"]))
						if str(resultado["status"]) == "erro":
							_aviso(str(resultado["mensagem"]))
						else:
							_apos_transacao(str(resultado["mensagem"]))))
			coluna.add_child(botao_rapida)
		return

	# alvo de outro clube: observar, propor, multa, empréstimo
	var observados: Array = carreira.get("observados", [])
	var observado: bool = observados.has(str(jogador["id"]))
	var botao_observar := Tema.botao(
		"Na minha lista · remover" if observado else "Observar jogador", observado)
	botao_observar.custom_minimum_size = Vector2(0, 48)
	botao_observar.pressed.connect(func() -> void:
		if observados.has(str(jogador["id"])):
			observados.erase(str(jogador["id"]))
		else:
			observados.append(str(jogador["id"]))
		SaveManager.salvar(carreira)
		_mostrar_ficha(jogador, clube))
	coluna.add_child(botao_observar)
	if not Mercado.janela_aberta(carreira):
		coluna.add_child(Tema.rotulo(
			"Fora da janela é só consulta — proposta, multa e empréstimo voltam quando ela abrir.", 14))
		return

	var multa := Mercado.multa_de(jogador)
	var pedido := Mercado.preco_pedido(carreira, jogador)
	coluna.add_child(Tema.rotulo(
		"Seu orçamento: %s · o clube pede ~%s · multa %s" % [
			Tema.formatar_dinheiro(float(carreira["orcamento"])),
			Tema.formatar_dinheiro(pedido),
			Tema.formatar_dinheiro(multa)], 15, Tema.TEXTO))
	var linha_oferta := _linha(10)
	var rotulo_oferta := Tema.titulo("", 19)
	rotulo_oferta.custom_minimum_size = Vector2(150, 0)
	var slider := HSlider.new()
	slider.min_value = 1
	slider.max_value = maxi(2, int(ceilf(multa)))
	slider.step = 1
	slider.value = clampi(int(roundf(pedido * 0.9)), 1, int(slider.max_value))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rotulo_oferta.text = "Oferta: " + Tema.formatar_dinheiro(slider.value)
	var rotulo_chances := Tema.titulo("", 19)
	rotulo_chances.custom_minimum_size = Vector2(170, 0)
	rotulo_chances.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var atualizar_chances := func(v: float) -> void:
		var chances := Mercado.chances_compra(carreira, jogador, int(v))
		rotulo_chances.text = "Chances: %d%%" % chances
		rotulo_chances.add_theme_color_override("font_color",
			Tema.ACENTO_CLARO if chances >= 70 else
			Tema.OURO if chances >= 35 else Tema.PERIGO.lightened(0.15))
	atualizar_chances.call(slider.value)
	slider.value_changed.connect(func(v: float) -> void:
		rotulo_oferta.text = "Oferta: " + Tema.formatar_dinheiro(v)
		atualizar_chances.call(v))
	linha_oferta.add_child(rotulo_oferta)
	linha_oferta.add_child(slider)
	linha_oferta.add_child(rotulo_chances)
	coluna.add_child(linha_oferta)
	coluna.add_child(Tema.rotulo(
		"Chances de o clube aceitar a oferta (100% na multa, sem negociar).",
		13, Tema.TEXTO_SUAVE))

	var linha_acoes := _linha(8)
	var botao_propor := Tema.botao("Fazer proposta", true)
	botao_propor.pressed.connect(func() -> void:
		_fazer_proposta(jogador, clube, int(slider.value)))
	linha_acoes.add_child(_expandir(botao_propor))
	var botao_multa := Tema.botao("Pagar multa (%s)" %
		Tema.formatar_dinheiro(multa))
	botao_multa.pressed.connect(func() -> void:
		_confirmar("Pagar a multa de %s?" % str(jogador["nome"]),
			"%s sai do seu orçamento e ele é seu na hora, sem negociação." %
			Tema.formatar_dinheiro(multa),
			func() -> void:
				var resultado := Mercado.pagar_multa(
					carreira, str(jogador["id"]))
				if str(resultado["status"]) == "erro":
					_aviso(str(resultado["mensagem"]))
				else:
					_apos_transacao(str(resultado["mensagem"]))))
	linha_acoes.add_child(_expandir(botao_multa))
	var botao_emprestimo := Tema.botao("Pedir empréstimo (taxa %s)" %
		Tema.formatar_dinheiro(float(Mercado.taxa_emprestimo(jogador, 1))))
	botao_emprestimo.pressed.connect(func() -> void:
		var resultado := Mercado.pedir_emprestimo(carreira, str(jogador["id"]))
		if str(resultado["status"]) == "erro":
			_aviso(str(resultado["mensagem"]))
		else:
			_apos_transacao(str(resultado["mensagem"])))
	linha_acoes.add_child(_expandir(botao_emprestimo))
	coluna.add_child(linha_acoes)


func _fazer_proposta(jogador: Dictionary, clube: Dictionary, oferta: int) -> void:
	var resultado := Mercado.propor_compra(carreira, str(jogador["id"]), oferta)
	match str(resultado["status"]):
		"aceita":
			_apos_transacao(str(resultado["mensagem"]))
		"contraproposta":
			var contra := int(resultado["contraproposta"])
			_confirmar("Contraproposta",
				"%s\nAceitar por %s?" % [str(resultado["mensagem"]),
					Tema.formatar_dinheiro(float(contra))],
				func() -> void:
					var segundo := Mercado.fechar_compra(
						carreira, str(jogador["id"]), contra)
					if str(segundo["status"]) == "aceita":
						_apos_transacao(str(segundo["mensagem"]))
					else:
						_aviso(str(segundo["mensagem"])))
		_:
			_aviso(str(resultado["mensagem"]))


func _escolher_destino_emprestimo(jogador: Dictionary) -> void:
	if not Mercado.janela_aberta(carreira):
		_aviso("Janela fechada: " + Mercado.texto_janela(carreira).to_lower() + ".")
		return
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(680, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel.add_child(coluna)
	coluna.add_child(Tema.titulo(
		"Emprestar %s p/ onde?" % str(jogador["nome"]), 23))
	coluna.add_child(Tema.rotulo(
		"Ele joga e evolui lá, a taxa entra no seu orçamento e ele volta no fim do prazo."))
	for interessado in Mercado.interessados_emprestimo(carreira, jogador):
		var linha := _linha(8)
		var rotulo := Tema.rotulo("%s · orçamento %s" % [
			str(interessado["clubeNome"]),
			Tema.formatar_dinheiro(float(interessado["orcamento"]))],
			16, Tema.TEXTO, true)
		rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(rotulo)
		for temporadas in [1, 2]:
			var taxa := Mercado.taxa_emprestimo(jogador, temporadas)
			var b := Tema.botao("%d temp. · %s" % [temporadas,
				Tema.formatar_dinheiro(float(taxa))], temporadas == 1)
			b.custom_minimum_size = Vector2(170, 50)
			var destino_id := str(interessado["clubeId"])
			b.pressed.connect(func() -> void:
				var erro := Mercado.emprestar(carreira, str(jogador["id"]),
					destino_id, temporadas, taxa)
				if erro != "":
					_aviso(erro)
				else:
					_apos_transacao("%s emprestado ao %s por %d temporada(s), taxa de %s." % [
						str(jogador["nome"]), str(interessado["clubeNome"]),
						temporadas, Tema.formatar_dinheiro(float(taxa))]))
			linha.add_child(b)
		coluna.add_child(linha)
	var cancelar := Tema.botao("Cancelar")
	cancelar.pressed.connect(_fechar_overlay)
	coluna.add_child(cancelar)


func _opcao_botao(rotulo: String, opcoes: Array, atual: String) -> OptionButton:
	var opcao := OptionButton.new()
	opcao.custom_minimum_size = Vector2(0, 52)
	opcao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opcao.add_theme_font_size_override("font_size", 16)
	for i in opcoes.size():
		opcao.add_item(rotulo + ": " + str(opcoes[i][0]), i)
		if str(opcoes[i][1]) == atual:
			opcao.select(i)
	return opcao


func mostrar_mercado() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	coluna.add_child(Tema.titulo("Mercado de transferências", 26))
	var janela_aberta := Mercado.janela_aberta(carreira)
	coluna.add_child(Tema.rotulo(
		"%s · Seu orçamento: %s" % [Mercado.texto_janela(carreira),
			Tema.formatar_dinheiro(float(carreira["orcamento"]))],
		16, Tema.ACENTO_CLARO if janela_aberta else Tema.TEXTO_SUAVE, janela_aberta))
	if not carreira.get("propostasRecebidas", []).is_empty():
		var responder := Tema.botao("%d proposta(s) recebida(s) — responder" %
			carreira["propostasRecebidas"].size(), true)
		responder.pressed.connect(mostrar_propostas)
		coluna.add_child(responder)

	# busca + filtros
	var linha_busca := _linha(8)
	var campo_nome := LineEdit.new()
	campo_nome.placeholder_text = "Buscar por nome…"
	campo_nome.text = str(_filtro_mercado.get("nome", ""))
	campo_nome.custom_minimum_size = Vector2(0, 52)
	campo_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo_nome.add_theme_font_size_override("font_size", 16)
	linha_busca.add_child(campo_nome)
	var buscar_botao := Tema.botao("Buscar", true)
	buscar_botao.custom_minimum_size = Vector2(140, 52)
	buscar_botao.pressed.connect(func() -> void:
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_busca.add_child(buscar_botao)
	campo_nome.text_submitted.connect(func(_texto: String) -> void:
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	coluna.add_child(linha_busca)

	var opcoes_posicao: Array = [["Todas", ""]]
	for posicao in GeradorMundo.POSICOES:
		opcoes_posicao.append([str(posicao), str(posicao)])
	var opcoes_pais: Array = [["Todos", ""]]
	for pais in carreira["mundo"]["paises"]:
		opcoes_pais.append([str(pais["nome"]), str(pais["id"])])
	var linha_filtros := _linha(8)
	var sel_posicao := _opcao_botao("Posição", opcoes_posicao,
		str(_filtro_mercado.get("posicao", "")))
	sel_posicao.item_selected.connect(func(i: int) -> void:
		_filtro_mercado["posicao"] = str(opcoes_posicao[i][1])
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_filtros.add_child(sel_posicao)
	var sel_pais := _opcao_botao("País", opcoes_pais,
		str(_filtro_mercado.get("paisId", "")))
	sel_pais.item_selected.connect(func(i: int) -> void:
		_filtro_mercado["paisId"] = str(opcoes_pais[i][1])
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_filtros.add_child(sel_pais)
	var opcoes_ordem: Array = [["GER", "ger"], ["Valor", "valor"],
		["Potencial", "potencial"], ["Idade", "idade"]]
	var sel_ordem := _opcao_botao("Ordenar", opcoes_ordem,
		str(_filtro_mercado.get("ordenacao", "ger")))
	sel_ordem.item_selected.connect(func(i: int) -> void:
		_filtro_mercado["ordenacao"] = str(opcoes_ordem[i][1])
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_filtros.add_child(sel_ordem)
	coluna.add_child(linha_filtros)

	var linha_filtros2 := _linha(8)
	linha_filtros2.add_child(_botao_ciclo_filtro("Idade máx.",
		[[21, "21"], [24, "24"], [27, "27"], [30, "30"], [99, "todas"]],
		"idadeMax", campo_nome))
	linha_filtros2.add_child(_botao_ciclo_filtro("GER mín.",
		[[0, "todos"], [65, "65"], [70, "70"], [75, "75"], [80, "80"]],
		"gerMin", campo_nome))
	linha_filtros2.add_child(_botao_ciclo_filtro("Valor máx.",
		[[5.0, "€ 5 mi"], [15.0, "€ 15 mi"], [30.0, "€ 30 mi"],
		[60.0, "€ 60 mi"], [999999.0, "todos"]],
		"valorMax", campo_nome))
	var botao_venda := Tema.botao("Só à venda",
		bool(_filtro_mercado.get("apenasAVenda", false)))
	botao_venda.pressed.connect(func() -> void:
		_filtro_mercado["apenasAVenda"] = \
			not bool(_filtro_mercado.get("apenasAVenda", false))
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_filtros2.add_child(_expandir(botao_venda))
	var botao_lista := Tema.botao("Minha lista",
		bool(_filtro_mercado.get("apenasObservados", false)))
	botao_lista.pressed.connect(func() -> void:
		_filtro_mercado["apenasObservados"] = \
			not bool(_filtro_mercado.get("apenasObservados", false))
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_filtros2.add_child(_expandir(botao_lista))
	coluna.add_child(linha_filtros2)

	var resultados := Mercado.buscar(carreira, _filtro_mercado)
	coluna.add_child(Tema.rotulo(
		"%d jogador(es)%s · toque p/ ver a ficha e negociar" % [
			resultados.size(),
			" (mostrando os 60 primeiros — refine os filtros)"
				if resultados.size() >= 60 else ""]))
	var painel_cabecalho := Tema.painel_cabecalho_tabela()
	coluna.add_child(painel_cabecalho)
	var cabecalho := _linha(6)
	painel_cabecalho.add_child(cabecalho)
	cabecalho.add_child(_celula("Pos", 0.8, true))
	cabecalho.add_child(_celula("Nome · Clube", 3.6, true, false))
	cabecalho.add_child(_celula("Idade", 0.8, true))
	cabecalho.add_child(_celula("GER", 0.8, true))
	cabecalho.add_child(_celula("Pot", 0.8, true))
	cabecalho.add_child(_celula("Valor", 1.2, true))
	cabecalho.add_child(_celula("Multa", 1.2, true))
	var indice_mercado := 0
	for jogador in resultados:
		coluna.add_child(_linha_mercado(jogador, indice_mercado))
		indice_mercado += 1


func _botao_ciclo_filtro(rotulo: String, opcoes: Array, chave: String,
		campo_nome: LineEdit) -> Button:
	var atual: Variant = _filtro_mercado.get(chave, opcoes[0][0])
	var indice := 0
	for i in opcoes.size():
		if str(opcoes[i][0]) == str(atual):
			indice = i
	var b := Tema.botao("%s: %s" % [rotulo, str(opcoes[indice][1])])
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(func() -> void:
		var proximo: Array = opcoes[(indice + 1) % opcoes.size()]
		_filtro_mercado[chave] = proximo[0]
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	return _expandir(b) as Button


func _linha_mercado(jogador: Dictionary, indice: int = 0) -> PanelContainer:
	var clube_jogador := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(jogador["clubeId"]))
	var painel := Tema.painel_faixa(indice)
	var linha := _linha(6)
	painel.add_child(linha)
	var selo_pos := Tema.selo(str(jogador["posicao"]),
		Tema.cor_posicao(str(jogador["posicao"])))
	selo_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selo_pos.size_flags_stretch_ratio = 0.8
	linha.add_child(selo_pos)
	var nome_exibido := "%s · %s" % [str(jogador["nome"]),
		str(clube_jogador.get("nome", "?"))]
	if bool(jogador.get("aVenda", false)):
		nome_exibido += "  (à venda)"
	if Mercado.esta_emprestado(carreira, str(jogador["id"])):
		nome_exibido += "  ↩ emprestado"
	if carreira.get("observados", []).has(str(jogador["id"])):
		nome_exibido += "  (observado)"
	linha.add_child(_celula(nome_exibido, 3.6, true, false, true))
	linha.add_child(_celula(str(int(jogador["idade"])), 0.8, false, true, true))
	linha.add_child(_celula(str(int(jogador["ger"])), 0.8, true, true, true))
	linha.add_child(_celula(str(int(jogador["potencial"])), 0.8, false, true, true))
	linha.add_child(_celula(Tema.formatar_dinheiro(float(jogador["valor"])),
		1.2, false, true, true))
	linha.add_child(_celula(Tema.formatar_dinheiro(Mercado.multa_de(jogador)),
		1.2, false, true, true))
	var botao_linha := Button.new()
	botao_linha.flat = true
	botao_linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	botao_linha.focus_mode = Control.FOCUS_NONE
	var jogador_ref: Dictionary = jogador
	var clube_ref: Dictionary = clube_jogador
	botao_linha.pressed.connect(func() -> void:
		_origem_ficha = "mercado"
		_mostrar_ficha(jogador_ref, clube_ref))
	painel.add_child(botao_linha)
	return painel


func mostrar_propostas() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	coluna.add_child(Tema.titulo("Propostas recebidas", 26))
	coluna.add_child(Tema.rotulo(Mercado.texto_janela(carreira)))
	var propostas: Array = carreira.get("propostasRecebidas", [])
	if propostas.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhuma proposta agora. Coloque jogadores à venda na ficha deles e jogue rodadas na janela."))
		return
	for proposta in propostas:
		var jogador := Mercado.jogador_por_id(
			carreira["mundo"], str(proposta["jogadorId"]))
		var comprador := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(proposta["clubeCompradorId"]))
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var linha := _linha(12)
		painel.add_child(linha)
		linha.add_child(Tema.Escudo.new(comprador, 52))
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_child(Tema.titulo("%s oferece %s" % [
			str(comprador.get("nome", "?")),
			Tema.formatar_dinheiro(float(proposta["valor"]))], 20))
		textos.add_child(Tema.rotulo("por %s (%s, GER %d, valor %s) · expira na semana %d" % [
			str(jogador.get("nome", "?")), str(jogador.get("posicao", "")),
			int(jogador.get("ger", 0)),
			Tema.formatar_dinheiro(float(jogador.get("valor", 0.0))),
			int(proposta["expiraSemana"])]))
		linha.add_child(textos)
		var proposta_id := str(proposta["id"])
		var aceitar := Tema.botao("Aceitar", true)
		aceitar.custom_minimum_size = Vector2(140, 56)
		aceitar.pressed.connect(func() -> void:
			var resultado := Mercado.aceitar_proposta(carreira, proposta_id)
			if str(resultado["status"]) == "erro":
				_aviso(str(resultado["mensagem"]))
			else:
				_origem_ficha = "propostas"
				_apos_transacao(str(resultado["mensagem"])))
		linha.add_child(aceitar)
		var negociar := Tema.botao("Negociar")
		negociar.custom_minimum_size = Vector2(150, 56)
		var proposta_ref: Dictionary = proposta
		negociar.pressed.connect(func() -> void:
			_negociar_proposta(proposta_ref,
				int(proposta_ref["valor"]) +
				Mercado.passo_negociacao(int(proposta_ref["valor"]))))
		linha.add_child(negociar)
		var recusar := Tema.botao("Recusar", false, true)
		recusar.custom_minimum_size = Vector2(130, 56)
		recusar.pressed.connect(func() -> void:
			Mercado.recusar_proposta(carreira, proposta_id)
			SaveManager.salvar(carreira)
			mostrar_propostas())
		linha.add_child(recusar)


# ---------- Histórico global de transferências (função 2) ----------

const ROTULOS_TIPO_TRANSFERENCIA: Dictionary = {
	"compra": "compra", "venda": "venda", "venda_rapida": "venda rápida",
	"multa": "multa paga", "ia": "entre clubes",
	"emprestimo": "empréstimo", "retorno_emprestimo": "retorno de empréstimo",
}


func mostrar_transferencias() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	coluna.add_child(Tema.titulo("Transferências de todos os times", 26))

	var temporadas := Mercado.temporadas_com_transferencias(carreira)
	var temporada_atual := int(carreira["temporada"])
	if _temporada_transferencias == 0:
		_temporada_transferencias = temporada_atual
	var linha_controles := _linha(8)
	for aba in [["todas", "Todas"], ["meu", "Meu clube"],
			["resumo", "Resumo por clube"]]:
		var b := Tema.botao(str(aba[1]), _aba_transferencias == str(aba[0]))
		var aba_id := str(aba[0])
		b.pressed.connect(func() -> void:
			_aba_transferencias = aba_id
			mostrar_transferencias())
		linha_controles.add_child(_expandir(b))
	var rotulo_temporada := "Temporada: todas" if _temporada_transferencias < 0 \
		else "Temporada: %d" % _temporada_transferencias
	var botao_temporada := Tema.botao(rotulo_temporada)
	botao_temporada.pressed.connect(func() -> void:
		var opcoes: Array = [temporada_atual]
		for t in temporadas:
			if int(t) != temporada_atual:
				opcoes.append(int(t))
		opcoes.append(-1)
		var indice := opcoes.find(_temporada_transferencias)
		_temporada_transferencias = int(opcoes[(indice + 1) % opcoes.size()])
		mostrar_transferencias())
	linha_controles.add_child(_expandir(botao_temporada))
	coluna.add_child(linha_controles)

	var temporada_filtro := 0 if _temporada_transferencias < 0 \
		else _temporada_transferencias
	if _aba_transferencias == "resumo":
		_tabela_resumo_transferencias(coluna, temporada_filtro)
		return
	var lista := Mercado.historico(carreira,
		"meu" if _aba_transferencias == "meu" else "todas", temporada_filtro)
	if lista.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhuma transferência registrada nesse recorte ainda. Jogue rodadas na janela p/ o mercado mexer."))
		return
	coluna.add_child(Tema.rotulo("%d movimentação(ões)%s" % [lista.size(),
		" (mostrando as 80 mais recentes)" if lista.size() > 80 else ""]))
	for i in mini(80, lista.size()):
		coluna.add_child(_linha_transferencia(lista[i], i))


func _linha_transferencia(item: Dictionary, indice: int = 0) -> PanelContainer:
	var meu: bool = str(item["deClubeId"]) == str(carreira["clubeId"]) or \
		str(item["paraClubeId"]) == str(carreira["clubeId"])
	var painel := Tema.painel_faixa(indice, meu)
	var linha := _linha(8)
	painel.add_child(linha)
	linha.add_child(_celula("T%d S%d" % [int(item["temporada"]),
		int(item["semana"])], 0.9, false, true, true))
	var selo_pos := Tema.selo(str(item["posicao"]),
		Tema.cor_posicao(str(item["posicao"])))
	selo_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selo_pos.size_flags_stretch_ratio = 0.7
	linha.add_child(selo_pos)
	linha.add_child(_celula(str(item["jogadorNome"]), 2.4, true, false, true))
	linha.add_child(_celula("%s → %s" % [str(item["deClubeNome"]),
		str(item["paraClubeNome"])], 3.2, meu, false, true))
	linha.add_child(_celula(Tema.formatar_dinheiro(float(item["valor"])),
		1.1, true, true, true))
	linha.add_child(_celula(str(ROTULOS_TIPO_TRANSFERENCIA.get(
		str(item["tipo"]), item["tipo"])), 1.6, false, true, true))
	return painel


func _tabela_resumo_transferencias(coluna: VBoxContainer,
		temporada_filtro: int) -> void:
	var lista := Mercado.resumo_por_clube(carreira, temporada_filtro)
	if lista.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhum clube movimentou nesse recorte ainda."))
		return
	coluna.add_child(Tema.rotulo(
		"Entradas/saídas e saldo (recebido − gasto) por clube."))
	var painel_cabecalho := Tema.painel_cabecalho_tabela()
	coluna.add_child(painel_cabecalho)
	var cabecalho := _linha(6)
	painel_cabecalho.add_child(cabecalho)
	cabecalho.add_child(_celula("Clube", 3.2, true, false))
	for titulo_coluna in ["Entradas", "Saídas", "Gasto", "Recebido", "Saldo"]:
		cabecalho.add_child(_celula(titulo_coluna, 1.2, true))
	var indice_resumo := 0
	for linha_resumo in lista:
		var meu: bool = str(linha_resumo["clubeId"]) == str(carreira["clubeId"])
		var painel := Tema.painel_faixa(indice_resumo, meu)
		indice_resumo += 1
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(linha_resumo["clubeNome"]), 3.2, meu, false, true))
		linha.add_child(_celula(str(int(linha_resumo["entradas"])), 1.2, meu, true, true))
		linha.add_child(_celula(str(int(linha_resumo["saidas"])), 1.2, meu, true, true))
		linha.add_child(_celula(
			Tema.formatar_dinheiro(float(linha_resumo["gasto"])), 1.2, meu, true, true))
		linha.add_child(_celula(
			Tema.formatar_dinheiro(float(linha_resumo["recebido"])), 1.2, meu, true, true))
		var saldo := float(linha_resumo["saldo"])
		var celula_saldo := _celula(Tema.formatar_dinheiro(absf(saldo)),
			1.2, true, true, true)
		celula_saldo.text = ("+" if saldo > 0 else "−" if saldo < 0 else "") + \
			celula_saldo.text
		celula_saldo.add_theme_color_override("font_color",
			Color("147a36") if saldo > 0 else
			Tema.PERIGO if saldo < 0 else Tema.TEXTO_ESCURO_SUAVE)
		linha.add_child(celula_saldo)

# ---------- Lote 5: prêmios, estatísticas, coeficientes, troféus ----------

func _texto_premio(premio: Dictionary) -> String:
	if premio.is_empty():
		return "—"
	return "%s (%s)" % [str(premio.get("nome", "?")),
		str(premio.get("clubeNome", "?"))]


func _cartao_destaque(titulo_texto: String, icone: String,
		linha: Dictionary, detalhe: String) -> PanelContainer:
	var painel := Tema.cartao()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 3)
	painel.add_child(coluna)
	var cabecalho := _linha(8)
	cabecalho.add_child(Tema.Icone.new(icone, 26))
	cabecalho.add_child(Tema.rotulo(titulo_texto.to_upper(), 14,
		Tema.TEXTO_SUAVE, true))
	coluna.add_child(cabecalho)
	if linha.is_empty():
		coluna.add_child(Tema.titulo("—", 20))
		coluna.add_child(Tema.rotulo("sem dados ainda", 14, Tema.TEXTO))
	else:
		var jogador: Dictionary = linha["jogador"]
		var nome := Tema.titulo(str(jogador["nome"]), 20)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coluna.add_child(nome)
		var clube_j := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(jogador["clubeId"]))
		coluna.add_child(Tema.rotulo("%s · %s · %s" % [
			str(jogador["posicao"]), str(clube_j.get("nome", "?")), detalhe],
			14, Tema.TEXTO))
	return painel


## Estatísticas de todos os jogadores (função 14): cartões de
## destaque + busca/filtros/ordenação + tabela J/G/A/CA/CV/MVP/nota.
func mostrar_estatisticas() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Premios.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("grafico", 36))
	cabecalho.add_child(Tema.titulo("Estatísticas de jogadores", 28))
	coluna.add_child(cabecalho)

	var escopo := str(_filtro_stats["escopo"])
	var liga_filtro := str(clube["paisId"]) if escopo == "liga" else ""
	var clube_filtro := str(clube["id"]) if escopo == "elenco" else ""
	var destaques := Premios.destaques(carreira, liga_filtro, clube_filtro)
	var linha_destaques := _linha(12)
	coluna.add_child(linha_destaques)
	var art: Dictionary = destaques.get("artilheiro", {})
	linha_destaques.add_child(_cartao_destaque("Artilheiro", "bola", art,
		"%d gols em %d jogos" % [int(art.get("stats", {}).get("gols", 0)),
			int(art.get("stats", {}).get("jogos", 0))] if not art.is_empty() else ""))
	var gar: Dictionary = destaques.get("garcom", {})
	linha_destaques.add_child(_cartao_destaque("Garçom", "gestao", gar,
		"%d assistências" % int(gar.get("stats", {}).get("assistencias", 0))
		if not gar.is_empty() else ""))
	var cra: Dictionary = destaques.get("craque", {})
	linha_destaques.add_child(_cartao_destaque("Craque do jogo", "estrela", cra,
		"%d prêmio(s)" % int(cra.get("stats", {}).get("mvps", 0))
		if not cra.is_empty() else ""))
	var med: Dictionary = destaques.get("maiorMedia", {})
	linha_destaques.add_child(_cartao_destaque("Maior média", "medalha", med,
		"nota %s" % Tema.formatar_ger_medio(float(med.get("notaMedia", 0.0)))
		if not med.is_empty() else ""))

	# filtros: busca, escopo, posição, ordenação, temporada/carreira
	var linha_filtros := _linha(8)
	coluna.add_child(linha_filtros)
	var busca := LineEdit.new()
	busca.placeholder_text = "Buscar jogador pelo nome..."
	busca.text = str(_filtro_stats["nome"])
	busca.custom_minimum_size = Vector2(200, 50)
	busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	busca.add_theme_font_size_override("font_size", 16)
	busca.text_submitted.connect(func(texto: String) -> void:
		_filtro_stats["nome"] = texto
		mostrar_estatisticas())
	linha_filtros.add_child(busca)
	var botao_buscar := Tema.botao("Buscar")
	botao_buscar.custom_minimum_size = Vector2(100, 50)
	botao_buscar.pressed.connect(func() -> void:
		_filtro_stats["nome"] = busca.text
		mostrar_estatisticas())
	linha_filtros.add_child(botao_buscar)
	var rotulos_escopo := {"mundo": "Mundo todo", "liga": "Minha liga",
		"elenco": "Meu elenco"}
	var botao_escopo := Tema.botao("Escopo: " + str(rotulos_escopo[escopo]))
	botao_escopo.custom_minimum_size = Vector2(185, 50)
	botao_escopo.pressed.connect(func() -> void:
		var ordem := ["mundo", "liga", "elenco"]
		_filtro_stats["escopo"] = ordem[
			(ordem.find(str(_filtro_stats["escopo"])) + 1) % ordem.size()]
		mostrar_estatisticas())
	linha_filtros.add_child(botao_escopo)
	var posicao_atual := str(_filtro_stats["posicao"])
	var botao_posicao := Tema.botao("Posição: " +
		(posicao_atual if posicao_atual != "" else "todas"))
	botao_posicao.custom_minimum_size = Vector2(165, 50)
	botao_posicao.pressed.connect(func() -> void:
		var ordem: Array = [""] + GeradorMundo.POSICOES
		_filtro_stats["posicao"] = ordem[
			(ordem.find(str(_filtro_stats["posicao"])) + 1) % ordem.size()]
		mostrar_estatisticas())
	linha_filtros.add_child(botao_posicao)
	var rotulos_ordem := {"pontos": "Desempenho", "nota": "Nota média",
		"gols": "Gols", "assistencias": "Assistências", "mvps": "Craques"}
	var botao_ordem := Tema.botao("Ordem: " +
		str(rotulos_ordem[str(_filtro_stats["ordenacao"])]))
	botao_ordem.custom_minimum_size = Vector2(195, 50)
	botao_ordem.pressed.connect(func() -> void:
		var ordem := ["pontos", "nota", "gols", "assistencias", "mvps"]
		_filtro_stats["ordenacao"] = ordem[
			(ordem.find(str(_filtro_stats["ordenacao"])) + 1) % ordem.size()]
		mostrar_estatisticas())
	linha_filtros.add_child(botao_ordem)
	var botao_periodo := Tema.botao("Carreira inteira" if
		bool(_filtro_stats["carreiraInteira"]) else "Só esta temporada")
	botao_periodo.custom_minimum_size = Vector2(195, 50)
	botao_periodo.pressed.connect(func() -> void:
		_filtro_stats["carreiraInteira"] = \
			not bool(_filtro_stats["carreiraInteira"])
		mostrar_estatisticas())
	linha_filtros.add_child(botao_periodo)

	var linhas := Premios.estatisticas(carreira, {
		"nome": str(_filtro_stats["nome"]),
		"posicao": posicao_atual,
		"ligaId": liga_filtro,
		"clubeId": clube_filtro,
		"ordenacao": str(_filtro_stats["ordenacao"]),
		"carreiraInteira": bool(_filtro_stats["carreiraInteira"]),
		"limite": 60,
	})
	coluna.add_child(Tema.rotulo(
		"%d jogador(es) · toque numa linha p/ abrir a ficha" % linhas.size(),
		15, Tema.TEXTO))
	if linhas.is_empty():
		coluna.add_child(Tema.rotulo(
			"Ninguém com esses filtros ainda. Jogue rodadas ou limpe a busca."))
		return
	var painel_cabecalho := Tema.painel_cabecalho_tabela()
	coluna.add_child(painel_cabecalho)
	var cab := _linha(6)
	painel_cabecalho.add_child(cab)
	cab.add_child(_celula("#", 0.5, true))
	cab.add_child(_celula("Jogador", 3.0, true, false))
	cab.add_child(_celula("Pos", 0.7, true))
	cab.add_child(_celula("Clube", 2.0, true, false))
	for titulo_coluna in ["J", "G", "A", "CA", "CV", "MVP", "Nota"]:
		cab.add_child(_celula(titulo_coluna, 0.7, true))
	for i in linhas.size():
		var jogador: Dictionary = linhas[i]["jogador"]
		var stats: Dictionary = linhas[i]["stats"]
		var clube_j := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(jogador["clubeId"]))
		var meu: bool = str(jogador["clubeId"]) == str(clube["id"])
		var painel := Tema.painel_faixa(i, meu)
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(i + 1), 0.5, meu, true, true))
		linha.add_child(_celula(str(jogador["nome"]), 3.0, meu, false, true))
		linha.add_child(_celula(str(jogador["posicao"]), 0.7, meu, true, true))
		linha.add_child(_celula(str(clube_j.get("nome", "?")), 2.0, meu, false, true))
		linha.add_child(_celula(str(int(stats["jogos"])), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats["gols"])), 0.7, true, true, true))
		linha.add_child(_celula(str(int(stats["assistencias"])), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats.get("amarelos", 0))), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats.get("vermelhos", 0))), 0.7, meu, true, true))
		linha.add_child(_celula(str(int(stats.get("mvps", 0))), 0.7, meu, true, true))
		linha.add_child(_celula(Tema.formatar_ger_medio(
			float(linhas[i]["notaMedia"])), 0.7, true, true, true))
		var botao_linha := Button.new()
		botao_linha.flat = true
		botao_linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		botao_linha.focus_mode = Control.FOCUS_NONE
		var jogador_ref: Dictionary = jogador
		var clube_ref: Dictionary = clube_j
		botao_linha.pressed.connect(func() -> void:
			_origem_ficha = "estatisticas"
			_mostrar_ficha(jogador_ref, clube_ref))
		painel.add_child(botao_linha)


func _linha_premio(rotulo: String, premio: Dictionary,
		detalhe: String = "") -> HBoxContainer:
	var linha := _linha(10)
	linha.add_child(Tema.Icone.new("medalha", 28))
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 0)
	textos.add_child(Tema.rotulo(rotulo.to_upper(), 13, Tema.TEXTO_SUAVE, true))
	textos.add_child(Tema.titulo(_texto_premio(premio), 19))
	linha.add_child(textos)
	if detalhe != "":
		linha.add_child(Tema.rotulo(detalhe, 16, Tema.OURO, true))
	return linha


## Prêmios da temporada (função 4) + seleção do campeonato (função 1),
## parciais durante a temporada e fechados na cerimônia.
func mostrar_premios() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Premios.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("trofeu", 36))
	cabecalho.add_child(Tema.titulo("Prêmios — temporada %d" %
		int(carreira["temporada"]), 28))
	coluna.add_child(cabecalho)
	coluna.add_child(Tema.rotulo(
		"Parcial até a semana %d; fecha na cerimônia do fim da temporada." %
			int(carreira["semana"]), 15, Tema.TEXTO))

	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	var colunas := _linha(16)
	coluna.add_child(colunas)
	# prêmios da minha liga
	var caixa_liga := VBoxContainer.new()
	caixa_liga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_liga.add_theme_constant_override("separation", 8)
	colunas.add_child(caixa_liga)
	caixa_liga.add_child(Tema.titulo("Liga %s" % str(pais.get("nome", "")), 21))
	var da_liga := Premios.premios_da_liga(carreira, str(clube["paisId"]))
	var painel_liga := Tema.cartao()
	caixa_liga.add_child(painel_liga)
	var textos_liga := VBoxContainer.new()
	textos_liga.add_theme_constant_override("separation", 8)
	painel_liga.add_child(textos_liga)
	textos_liga.add_child(_linha_premio("MVP da liga", da_liga["mvp"],
		"nota %s" % Tema.formatar_ger_medio(
			float(da_liga["mvp"].get("notaMedia", 0.0)))))
	textos_liga.add_child(_linha_premio("Artilheiro", da_liga["artilheiro"],
		"%d gols" % int(da_liga["artilheiro"].get("valor", 0))))
	textos_liga.add_child(_linha_premio("Garçom", da_liga["garcom"],
		"%d assist." % int(da_liga["garcom"].get("valor", 0))))
	textos_liga.add_child(_linha_premio("Melhor goleiro", da_liga["goleiro"],
		"nota %s" % Tema.formatar_ger_medio(
			float(da_liga["goleiro"].get("notaMedia", 0.0)))))
	textos_liga.add_child(_linha_premio("Revelação (até 21 anos)",
		da_liga["revelacao"],
		"%d anos" % int(da_liga["revelacao"].get("idade", 0))))
	# mundiais
	var caixa_mundo := VBoxContainer.new()
	caixa_mundo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_mundo.add_theme_constant_override("separation", 8)
	colunas.add_child(caixa_mundo)
	caixa_mundo.add_child(Tema.titulo("Mundiais", 21))
	var mundial := Premios.premios_mundiais(carreira)
	var painel_mundo := Tema.cartao()
	caixa_mundo.add_child(painel_mundo)
	var textos_mundo := VBoxContainer.new()
	textos_mundo.add_theme_constant_override("separation", 8)
	painel_mundo.add_child(textos_mundo)
	textos_mundo.add_child(_linha_premio("Jogador do Ano",
		mundial["jogadorDoAno"], "nota %s" % Tema.formatar_ger_medio(
			float(mundial["jogadorDoAno"].get("notaMedia", 0.0)))))
	textos_mundo.add_child(_linha_premio("Chuteira de Ouro",
		mundial["chuteiraDeOuro"],
		"%d gols" % int(mundial["chuteiraDeOuro"].get("valor", 0))))
	textos_mundo.add_child(_linha_premio("Goleiro do Ano",
		mundial["goleiroDoAno"], "nota %s" % Tema.formatar_ger_medio(
			float(mundial["goleiroDoAno"].get("notaMedia", 0.0)))))
	textos_mundo.add_child(_linha_premio("Garçom mundial",
		mundial["garcomMundial"],
		"%d assist." % int(mundial["garcomMundial"].get("valor", 0))))
	textos_mundo.add_child(_linha_premio("Revelação mundial",
		mundial["revelacaoMundial"],
		"%d anos" % int(mundial["revelacaoMundial"].get("idade", 0))))

	# seleção do campeonato
	coluna.add_child(Tema.titulo("Seleção do campeonato — Liga %s" %
		str(pais.get("nome", "")), 22))
	var selecao := Premios.selecao_do_campeonato(carreira, str(clube["paisId"]))
	if selecao.is_empty():
		coluna.add_child(Tema.rotulo(
			"Ainda sem jogos suficientes p/ montar a seleção."))
	else:
		var painel_cab := Tema.painel_cabecalho_tabela()
		coluna.add_child(painel_cab)
		var cab := _linha(6)
		painel_cab.add_child(cab)
		cab.add_child(_celula("Pos", 0.8, true))
		cab.add_child(_celula("Jogador", 3.0, true, false))
		cab.add_child(_celula("Clube", 2.0, true, false))
		for titulo_coluna in ["J", "G", "A", "MVP", "Nota"]:
			cab.add_child(_celula(titulo_coluna, 0.7, true))
		for i in selecao.size():
			var entrada: Dictionary = selecao[i]
			var jogador: Dictionary = entrada["jogador"]
			var stats: Dictionary = entrada["stats"]
			var clube_j := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(jogador["clubeId"]))
			var eh_mvp := bool(entrada["mvp"])
			var painel := Tema.painel_faixa(i, eh_mvp or
				str(jogador["clubeId"]) == str(clube["id"]))
			coluna.add_child(painel)
			var linha := _linha(6)
			painel.add_child(linha)
			linha.add_child(_celula(str(entrada["posicao"]), 0.8, true, true, true))
			linha.add_child(_celula(str(jogador["nome"]) +
				("  · MVP" if eh_mvp else ""), 3.0, true, false, true))
			linha.add_child(_celula(str(clube_j.get("nome", "?")), 2.0,
				false, false, true))
			linha.add_child(_celula(str(int(stats["jogos"])), 0.7, false, true, true))
			linha.add_child(_celula(str(int(stats["gols"])), 0.7, false, true, true))
			linha.add_child(_celula(str(int(stats["assistencias"])), 0.7, false, true, true))
			linha.add_child(_celula(str(int(stats.get("mvps", 0))), 0.7, false, true, true))
			linha.add_child(_celula(Tema.formatar_ger_medio(
				float(entrada["notaMedia"])), 0.7, true, true, true))

	var acoes := _linha(12)
	var historico_botao := Tema.botao("Premiações históricas")
	historico_botao.pressed.connect(mostrar_historico_premios)
	acoes.add_child(_expandir(historico_botao))
	var stats_botao := Tema.botao("Estatísticas de jogadores")
	stats_botao.pressed.connect(mostrar_estatisticas)
	acoes.add_child(_expandir(stats_botao))
	coluna.add_child(acoes)


## Premiações históricas (função 9): mundiais ano a ano + mais vezes,
## e os campeões/prêmios da minha liga temporada a temporada.
func mostrar_historico_premios() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Premios.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_premios))
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("medalha", 36))
	cabecalho.add_child(Tema.titulo("Premiações históricas", 28))
	coluna.add_child(cabecalho)
	var historico: Array = carreira.get("premiosHistorico", [])
	if historico.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhuma temporada fechada ainda. Os vencedores entram aqui a cada fim de temporada."))
		return
	var colunas := _linha(16)
	coluna.add_child(colunas)
	for par in [["Jogador do Ano", "jogadorDoAno"],
			["Chuteira de Ouro", "chuteiraDeOuro"],
			["Goleiro do Ano", "goleiroDoAno"]]:
		var caixa := VBoxContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa.add_theme_constant_override("separation", 6)
		colunas.add_child(caixa)
		var painel_titulo := PanelContainer.new()
		painel_titulo.add_theme_stylebox_override("panel",
			Tema.estilo_caixa(Tema.OURO.darkened(0.15), 12, Tema.OURO, 1))
		var rotulo_titulo := Tema.titulo(str(par[0]), 19)
		rotulo_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		painel_titulo.add_child(rotulo_titulo)
		caixa.add_child(painel_titulo)
		var registros := historico.duplicate()
		registros.reverse()
		for i in registros.size():
			var vencedor: Dictionary = registros[i].get("mundial", {}).get(par[1], {})
			var painel := Tema.painel_faixa(i)
			caixa.add_child(painel)
			var linha := _linha(8)
			painel.add_child(linha)
			linha.add_child(_celula(str(int(registros[i]["temporada"])),
				0.9, true, true, true))
			linha.add_child(_celula(_texto_premio(vencedor), 3.0,
				false, false, true))
		var mais := Premios.mais_vezes(carreira, str(par[1]))
		if not mais.is_empty():
			caixa.add_child(Tema.rotulo("Mais vezes: %s (x%d)" % [
				str(mais[0]["nome"]), int(mais[0]["vezes"])],
				15, Tema.OURO, true))

	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	coluna.add_child(Tema.titulo("Liga %s — campeões e prêmios" %
		str(pais.get("nome", "")), 22))
	var registros2 := historico.duplicate()
	registros2.reverse()
	for i in registros2.size():
		var registro: Dictionary = registros2[i]
		var campeao_id := str(registro.get("campeoes", {}).get(clube["paisId"], ""))
		var campeao := GeradorMundo.clube_do_mundo(carreira["mundo"], campeao_id)
		var dados_liga: Dictionary = registro.get("ligas", {}).get(clube["paisId"], {})
		var premios_liga: Dictionary = dados_liga.get("premios", {})
		var painel := Tema.painel_faixa(i, campeao_id == str(clube["id"]))
		coluna.add_child(painel)
		var textos := VBoxContainer.new()
		textos.add_theme_constant_override("separation", 2)
		painel.add_child(textos)
		textos.add_child(Tema.rotulo("%d · Campeão: %s" % [
			int(registro["temporada"]),
			str(campeao.get("nome", "—"))], 17, Tema.TEXTO_ESCURO, true))
		if not premios_liga.is_empty():
			textos.add_child(Tema.rotulo(
				"MVP: %s · Artilheiro: %s (%d) · Garçom: %s (%d) · Goleiro: %s · Revelação: %s" % [
					_texto_premio(premios_liga.get("mvp", {})),
					_texto_premio(premios_liga.get("artilheiro", {})),
					int(premios_liga.get("artilheiro", {}).get("valor", 0)),
					_texto_premio(premios_liga.get("garcom", {})),
					int(premios_liga.get("garcom", {}).get("valor", 0)),
					_texto_premio(premios_liga.get("goleiro", {})),
					_texto_premio(premios_liga.get("revelacao", {}))],
				14, Tema.TEXTO_ESCURO_SUAVE))


## Coeficientes de países (função 13): ranking, variação e prestígio.
func mostrar_coeficientes() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Premios.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("globo", 36))
	cabecalho.add_child(Tema.titulo("Coeficientes de países", 28))
	coluna.add_child(cabecalho)
	coluna.add_child(Tema.rotulo(
		"Desempenho dos clubes de cada país (GER da liga, campeão, gols e prêmios mundiais). Recalcula a cada fim de temporada; o prestígio resume a força da liga.",
		15, Tema.TEXTO))
	var painel_cab := Tema.painel_cabecalho_tabela()
	coluna.add_child(painel_cab)
	var cab := _linha(6)
	painel_cab.add_child(cab)
	cab.add_child(_celula("#", 0.5, true))
	cab.add_child(_celula("País", 2.6, true, false))
	cab.add_child(_celula("Continente", 2.2, true, false))
	cab.add_child(_celula("Clubes", 0.9, true))
	cab.add_child(_celula("Coeficiente", 1.3, true))
	cab.add_child(_celula("Variação", 1.1, true))
	cab.add_child(_celula("Prestígio", 1.4, true))
	var ranking := Premios.ranking_coeficientes(carreira)
	for i in ranking.size():
		var item: Dictionary = ranking[i]
		var pais_item: Dictionary = item["pais"]
		var meu_pais: bool = str(pais_item["id"]) == str(clube["paisId"])
		var painel := Tema.painel_faixa(i, meu_pais)
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(int(item["posicao"])), 0.5, meu_pais, true, true))
		linha.add_child(_celula(str(pais_item["nome"]), 2.6, meu_pais, false, true))
		linha.add_child(_celula(str(pais_item["continente"]), 2.2, false, false, true))
		linha.add_child(_celula(str(int(item["clubes"])), 0.9, false, true, true))
		linha.add_child(_celula(Tema.formatar_ger_medio(
			float(item["coeficiente"])), 1.3, true, true, true))
		var variacao := int(item["variacao"])
		var texto_variacao := "—" if variacao == 0 else \
			("subiu %d" % variacao if variacao > 0 else "caiu %d" % -variacao)
		var celula_variacao := _celula(texto_variacao, 1.1, variacao != 0, true, true)
		if variacao > 0:
			celula_variacao.add_theme_color_override("font_color",
				Tema.ACENTO.darkened(0.2))
		elif variacao < 0:
			celula_variacao.add_theme_color_override("font_color",
				Tema.PERIGO.darkened(0.15))
		linha.add_child(celula_variacao)
		var caixa_estrelas := _linha(2)
		caixa_estrelas.alignment = BoxContainer.ALIGNMENT_CENTER
		caixa_estrelas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa_estrelas.size_flags_stretch_ratio = 1.4
		for e in 5:
			var estrela := Tema.Icone.new("estrela", 20,
				Tema.OURO if e < int(item["prestigio"]) else Tema.TEXTO_SUAVE)
			if e >= int(item["prestigio"]):
				estrela.modulate.a = 0.3
			caixa_estrelas.add_child(estrela)
		linha.add_child(caixa_estrelas)


## Sala de troféus, dominação e perfil do técnico.
func mostrar_trofeus() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	Premios.reparar(carreira)
	var sala := Premios.sala_de_trofeus(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var cabecalho := _linha(10)
	cabecalho.add_child(Tema.Icone.new("trofeu", 36))
	cabecalho.add_child(Tema.titulo("Sala de troféus — " + str(clube["nome"]), 28))
	coluna.add_child(cabecalho)

	var colunas := _linha(16)
	coluna.add_child(colunas)
	var caixa_trofeus := VBoxContainer.new()
	caixa_trofeus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_trofeus.add_theme_constant_override("separation", 8)
	colunas.add_child(caixa_trofeus)
	caixa_trofeus.add_child(Tema.titulo("Troféus e conquistas", 21))
	var painel_t := Tema.cartao()
	caixa_trofeus.add_child(painel_t)
	var textos_t := VBoxContainer.new()
	textos_t.add_theme_constant_override("separation", 6)
	painel_t.add_child(textos_t)
	textos_t.add_child(_linha_info("Títulos de liga",
		"%d" % (sala["titulos"] as Array).size()))
	textos_t.add_child(_linha_info("Copas / continentais / supercopas",
		"%d / %d / %d" % [int(sala.get("trofeusCopa", 0)), int(sala.get("trofeusContinental", 0)), int(sala.get("trofeusSupercopa", 0))]))
	for titulo_comp in sala.get("titulosCompeticoes", []):
		textos_t.add_child(Tema.rotulo("Campeão: %s em %d" % [str(titulo_comp.get("nome", "?")), int(titulo_comp.get("temporada", 0))], 15, Tema.OURO, true))
	textos_t.add_child(_linha_info("Países conquistados",
		"%d de %d (%d%%)" % [int(sala["paisesVencidos"]),
			int(sala["totalPaises"]), int(sala["dominacaoPct"])]))
	textos_t.add_child(Tema.barra_progresso(int(sala["dominacaoPct"]),
		Tema.OURO, 14))
	textos_t.add_child(_linha_info("Prêmios individuais do elenco",
		"%d" % int(sala["premiosClube"])))
	textos_t.add_child(_linha_info("Jogadores em seleções do campeonato",
		"%d" % int(sala["selecoesClube"])))
	if (sala["titulos"] as Array).is_empty():
		textos_t.add_child(Tema.rotulo(
			"Nenhum título ainda. Vença sua liga p/ começar a coleção.",
			15, Tema.TEXTO))
	else:
		for titulo in sala["titulos"]:
			var pais_titulo := GeradorMundo.pais_do_mundo(
				carreira["mundo"], str(titulo["ligaId"]))
			textos_t.add_child(Tema.rotulo("Campeão da Liga %s em %d" % [
				str(pais_titulo.get("nome", titulo["ligaId"])),
				int(titulo["temporada"])], 15, Tema.OURO, true))

	var caixa_tecnico := VBoxContainer.new()
	caixa_tecnico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_tecnico.add_theme_constant_override("separation", 8)
	colunas.add_child(caixa_tecnico)
	caixa_tecnico.add_child(Tema.titulo("Perfil do técnico", 21))
	var painel_tec := Tema.cartao()
	caixa_tecnico.add_child(painel_tec)
	var textos_tec := VBoxContainer.new()
	textos_tec.add_theme_constant_override("separation", 6)
	painel_tec.add_child(textos_tec)
	var tecnico: Dictionary = sala["tecnico"]
	textos_tec.add_child(_linha_info("Temporadas", str(int(tecnico["temporadas"]))))
	textos_tec.add_child(_linha_info("Jogos", str(int(tecnico["jogos"]))))
	textos_tec.add_child(_linha_info("Vitórias / Empates / Derrotas",
		"%d / %d / %d" % [int(tecnico["vitorias"]), int(tecnico["empates"]),
			int(tecnico["derrotas"])]))
	textos_tec.add_child(_linha_info("Gols pró / contra",
		"%d / %d" % [int(tecnico["golsPro"]), int(tecnico["golsContra"])]))
	textos_tec.add_child(_linha_info("Títulos", str(int(tecnico["titulos"]))))
	var aproveitamento := 0
	if int(tecnico["jogos"]) > 0:
		aproveitamento = int(roundf(100.0 *
			float(int(tecnico["vitorias"]) * 3 + int(tecnico["empates"])) /
			float(int(tecnico["jogos"]) * 3)))
	textos_tec.add_child(_linha_info("Aproveitamento", "%d%%" % aproveitamento))

	coluna.add_child(Tema.titulo("Dominação mundial", 22))
	coluna.add_child(Tema.rotulo(
		"%d%% dos países já tiveram seu clube como campeão de liga." %
			int(sala["dominacaoPct"]), 16, Tema.TEXTO))
	var continentes: Dictionary = sala["continentes"]
	for continente in continentes:
		var dados: Dictionary = continentes[continente]
		var linha := _linha(10)
		var nome_cont := Tema.rotulo(str(continente), 16, Tema.TEXTO, true)
		nome_cont.custom_minimum_size = Vector2(220, 0)
		linha.add_child(nome_cont)
		var pct := int(roundf(100.0 * float(int(dados["vencidos"])) /
			float(maxi(1, int(dados["total"])))))
		linha.add_child(Tema.barra_progresso(pct, Tema.ACENTO_CLARO, 14))
		linha.add_child(Tema.rotulo("%d/%d países · %d%%" % [
			int(dados["vencidos"]), int(dados["total"]), pct],
			15, Tema.TEXTO, true))
		coluna.add_child(linha)


# ---------- Lote 6: negociar venda com chances % ----------

## Overlay de contraproposta: passos de valor com chances de aceite
## em verde/amarelo/vermelho (fotos do Davi). Se recusar, cai.
func _negociar_proposta(proposta: Dictionary, valor_pedido: int) -> void:
	var jogador := Mercado.jogador_por_id(
		carreira["mundo"], str(proposta["jogadorId"]))
	var comprador := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(proposta["clubeCompradorId"]))
	var oferta := int(proposta["valor"])
	var passo := Mercado.passo_negociacao(oferta)
	valor_pedido = maxi(oferta, valor_pedido)
	var chances := Mercado.chances_contraproposta(
		carreira, proposta, valor_pedido)
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(620, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(Tema.titulo("Negociar venda", 24))
	coluna.add_child(Tema.rotulo(
		"O %s oferece %s por %s (%s, GER %d, valor %s)." % [
			str(comprador.get("nome", "?")),
			Tema.formatar_dinheiro(float(oferta)),
			str(jogador.get("nome", "?")),
			str(jogador.get("posicao", "")),
			int(jogador.get("ger", 0)),
			Tema.formatar_dinheiro(float(jogador.get("valor", 0.0)))],
		16, Tema.TEXTO))
	coluna.add_child(Tema.rotulo(
		"Peça mais em passos de %s. Se o clube recusar, a proposta cai." %
		Tema.formatar_dinheiro(float(passo)), 14))
	var linha_valor := _linha(10)
	var menos := Tema.botao("− " + Tema.formatar_dinheiro(float(passo)))
	menos.custom_minimum_size = Vector2(150, 60)
	menos.disabled = valor_pedido <= oferta
	menos.pressed.connect(func() -> void:
		_negociar_proposta(proposta, valor_pedido - passo))
	linha_valor.add_child(menos)
	var caixa_valor := VBoxContainer.new()
	caixa_valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rotulo_valor := Tema.titulo(
		Tema.formatar_dinheiro(float(valor_pedido)), 30)
	rotulo_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa_valor.add_child(rotulo_valor)
	var rotulo_chances := Tema.titulo("Chances: %d%%" % chances, 22)
	rotulo_chances.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_chances.add_theme_color_override("font_color",
		Tema.ACENTO_CLARO if chances >= 70 else
		Tema.OURO if chances >= 35 else Tema.PERIGO.lightened(0.15))
	caixa_valor.add_child(rotulo_chances)
	linha_valor.add_child(caixa_valor)
	var mais := Tema.botao("+ " + Tema.formatar_dinheiro(float(passo)))
	mais.custom_minimum_size = Vector2(150, 60)
	mais.pressed.connect(func() -> void:
		_negociar_proposta(proposta, valor_pedido + passo))
	linha_valor.add_child(mais)
	coluna.add_child(linha_valor)
	var confirmar := Tema.botao(
		"Contrapropor por " + Tema.formatar_dinheiro(float(valor_pedido)), true)
	confirmar.custom_minimum_size = Vector2(0, 58)
	confirmar.pressed.connect(func() -> void:
		var resultado := Mercado.contrapropor_venda(
			carreira, str(proposta["id"]), valor_pedido)
		SaveManager.salvar(carreira)
		_fechar_overlay()
		mostrar_propostas()
		_aviso(str(resultado["mensagem"])))
	coluna.add_child(confirmar)
	var cancelar := Tema.botao("Cancelar")
	cancelar.pressed.connect(_fechar_overlay)
	coluna.add_child(cancelar)


# ---------- Lote 6: olheiros e academia ----------

func _linha_atributo_olheiro(rotulo: String, valor: int) -> HBoxContainer:
	var linha := _linha(8)
	var nome := Tema.rotulo(rotulo, 15)
	nome.custom_minimum_size = Vector2(210, 0)
	linha.add_child(nome)
	var barra := ProgressBar.new()
	barra.min_value = 0
	barra.max_value = 20
	barra.value = valor
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 16)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.add_theme_stylebox_override("background",
		Tema.estilo_caixa(Color("0a2440"), 6, Tema.BORDA))
	barra.add_theme_stylebox_override("fill",
		Tema.estilo_caixa(Tema.cor_ger(40 + valor * 3), 6,
			Tema.cor_ger(40 + valor * 3)))
	linha.add_child(barra)
	var numero := Tema.rotulo("%d/20" % valor, 15, Tema.TEXTO, true)
	numero.custom_minimum_size = Vector2(52, 0)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(numero)
	return linha


func mostrar_olheiros() -> void:
	Estrutura.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var linha_titulo := _linha(10)
	linha_titulo.add_child(Tema.Icone.new("olheiro", 34))
	linha_titulo.add_child(Tema.titulo("Olheiros e missões", 26))
	coluna.add_child(linha_titulo)
	var rede := Estrutura.rede_observacao(carreira)
	var linha_rede := _linha(10)
	linha_rede.add_child(Tema.rotulo("Rede de observação", 17, Tema.TEXTO, true))
	linha_rede.add_child(_linha_estrelas(int(rede["estrelas"])))
	linha_rede.add_child(Tema.rotulo(str(rede["texto"]) +
		" · orçamento %s" % Tema.formatar_dinheiro(
			float(carreira["orcamento"])), 15))
	coluna.add_child(linha_rede)
	coluna.add_child(Tema.rotulo(
		"Missões duram 1–4 semanas e renovam sozinhas; o relatório " +
		"chega ao jogar a rodada, com potencial em faixa (olheiro " +
		"melhor = faixa mais estreita). Salário é por temporada."))

	var olheiros: Array = carreira.get("olheiros", [])
	if olheiros.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhum olheiro contratado. Contrate abaixo p/ começar " +
			"a receber relatórios."))
	for olheiro in olheiros:
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 6)
		painel.add_child(caixa)
		var cabecalho := _linha(10)
		var nome_ol := Tema.titulo("%s · %d anos" % [
			str(olheiro["nome"]), int(olheiro["idade"])], 20)
		nome_ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cabecalho.add_child(nome_ol)
		cabecalho.add_child(Tema.pilula("Salário %s/temp." %
			Tema.formatar_dinheiro(float(olheiro["salario"])),
			Tema.NAVEGACAO.darkened(0.1), Tema.TEXTO, 14))
		caixa.add_child(cabecalho)
		caixa.add_child(_linha_atributo_olheiro("Avaliação de potencial",
			int(olheiro["avaliacaoPotencial"])))
		caixa.add_child(_linha_atributo_olheiro("Olho p/ jovens",
			int(olheiro["jovens"])))
		caixa.add_child(_linha_atributo_olheiro("Experiência",
			int(olheiro["experiencia"])))
		var missao: Dictionary = olheiro.get("missao", {})
		if missao.is_empty():
			caixa.add_child(Tema.rotulo("Sem missão no momento.",
				15, Tema.OURO, true))
		else:
			caixa.add_child(Tema.rotulo("Missão: %s · relatório em %d semana(s)" % [
				Estrutura.texto_missao(missao),
				int(missao.get("semanasRestantes", 0))], 15, Tema.TEXTO, true))
		var relatorio: Array = olheiro.get("ultimoRelatorio", [])
		if not relatorio.is_empty():
			caixa.add_child(Tema.titulo(
				"Último relatório (T%d S%d)" % [
					int(olheiro.get("relatorioTemporada", 0)),
					int(olheiro.get("relatorioSemana", 0))], 17))
			var indice_rel := 0
			for entrada in relatorio:
				var painel_entrada := Tema.painel_faixa(indice_rel, false)
				indice_rel += 1
				caixa.add_child(painel_entrada)
				var linha_entrada := _linha(8)
				painel_entrada.add_child(linha_entrada)
				var selo_pos := Tema.selo(str(entrada["posicao"]),
					Tema.cor_posicao(str(entrada["posicao"])))
				selo_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				selo_pos.size_flags_stretch_ratio = 0.7
				linha_entrada.add_child(selo_pos)
				linha_entrada.add_child(_celula(str(entrada["nome"]),
					2.6, true, false, true))
				linha_entrada.add_child(_celula(str(entrada["clubeNome"]),
					2.2, false, false, true))
				linha_entrada.add_child(_celula("%d anos" %
					int(entrada["idade"]), 1.0, false, true, true))
				linha_entrada.add_child(_celula("GER %d" %
					int(entrada["ger"]), 1.0, true, true, true))
				linha_entrada.add_child(_celula("pot. %d–%d" % [
					int(entrada["potencialMin"]),
					int(entrada["potencialMax"])], 1.3, true, true, true))
				linha_entrada.add_child(_celula(
					Tema.formatar_dinheiro(float(entrada["valor"])),
					1.1, false, true, true))
				var botao_entrada := Button.new()
				botao_entrada.flat = true
				botao_entrada.set_anchors_and_offsets_preset(
					Control.PRESET_FULL_RECT)
				botao_entrada.focus_mode = Control.FOCUS_NONE
				var jogador_id := str(entrada["jogadorId"])
				botao_entrada.pressed.connect(func() -> void:
					var jogador := Mercado.jogador_por_id(
						carreira["mundo"], jogador_id)
					if jogador.is_empty():
						_aviso("Jogador não encontrado (pode ter se aposentado).")
						return
					_origem_ficha = "olheiros"
					_mostrar_ficha(jogador, GeradorMundo.clube_do_mundo(
						carreira["mundo"], str(jogador["clubeId"]))))
				painel_entrada.add_child(botao_entrada)
		var linha_acoes := _linha(8)
		var definir := Tema.botao(
			"Definir missão" if missao.is_empty() else "Mudar missão", true)
		var olheiro_id := str(olheiro["id"])
		definir.pressed.connect(func() -> void:
			_definir_missao_overlay(olheiro_id))
		linha_acoes.add_child(_expandir(definir))
		if not missao.is_empty():
			var cancelar := Tema.botao("Cancelar missão")
			cancelar.pressed.connect(func() -> void:
				Estrutura.cancelar_missao(carreira, olheiro_id)
				SaveManager.salvar(carreira)
				mostrar_olheiros())
			linha_acoes.add_child(_expandir(cancelar))
		var demitir := Tema.botao("Demitir", false, true)
		var nome_demitir := str(olheiro["nome"])
		demitir.pressed.connect(func() -> void:
			_confirmar("Demitir %s?" % nome_demitir,
				"Ele sai da rede de observação na hora, sem multa.",
				func() -> void:
					Estrutura.demitir_olheiro(carreira, olheiro_id)
					SaveManager.salvar(carreira)
					mostrar_olheiros()))
		linha_acoes.add_child(_expandir(demitir))
		caixa.add_child(linha_acoes)

	coluna.add_child(Tema.titulo("Contratar olheiro (lista muda toda semana)", 21))
	if olheiros.size() >= Estrutura.MAX_OLHEIROS:
		coluna.add_child(Tema.rotulo(
			"Rede cheia: limite de %d olheiros." % Estrutura.MAX_OLHEIROS))
	for candidato in Estrutura.candidatos_olheiro(carreira):
		var painel_c := Tema.cartao()
		coluna.add_child(painel_c)
		var linha_c := _linha(12)
		painel_c.add_child(linha_c)
		var textos_c := VBoxContainer.new()
		textos_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos_c.add_theme_constant_override("separation", 3)
		textos_c.add_child(Tema.titulo("%s · %d anos · conhece %s" % [
			str(candidato["nome"]), int(candidato["idade"]),
			str(candidato["especialidade"])], 18))
		textos_c.add_child(Tema.rotulo(
			"Potencial %d/20 · Jovens %d/20 · Experiência %d/20" % [
				int(candidato["avaliacaoPotencial"]),
				int(candidato["jovens"]),
				int(candidato["experiencia"])], 15, Tema.TEXTO))
		textos_c.add_child(Tema.rotulo(
			"Contratação %s + salário %s/temporada" % [
				Tema.formatar_dinheiro(float(candidato["custoContratacao"])),
				Tema.formatar_dinheiro(float(candidato["salario"]))], 14))
		linha_c.add_child(textos_c)
		var contratar := Tema.botao("Contratar", true)
		contratar.custom_minimum_size = Vector2(170, 56)
		contratar.disabled = olheiros.size() >= Estrutura.MAX_OLHEIROS
		var candidato_id := str(candidato["id"])
		var nome_candidato := str(candidato["nome"])
		contratar.pressed.connect(func() -> void:
			var erro := Estrutura.contratar_olheiro(carreira, candidato_id)
			if erro != "":
				_aviso(erro)
				return
			SaveManager.salvar(carreira)
			mostrar_olheiros()
			_aviso("%s contratado. Defina a primeira missão dele." %
				nome_candidato))
		linha_c.add_child(contratar)


func _definir_missao_overlay(olheiro_id: String) -> void:
	var olheiro := Estrutura.olheiro_por_id(carreira, olheiro_id)
	if olheiro.is_empty():
		return
	var atual: Dictionary = olheiro.get("missao", {})
	if atual.is_empty():
		atual = Estrutura.missao_padrao()
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(760, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel.add_child(coluna)
	coluna.add_child(Tema.titulo("Missão de %s" % str(olheiro["nome"]), 23))
	var continentes: Array = [["Qualquer região", ""]]
	for pais in carreira["mundo"]["paises"]:
		var continente := str(pais["continente"])
		var ja_tem := false
		for item in continentes:
			if str(item[1]) == continente:
				ja_tem = true
		if not ja_tem:
			continentes.append([continente, continente])
	var opcoes_tipo: Array = []
	for tipo in Estrutura.TIPOS_MISSAO:
		opcoes_tipo.append([str(Estrutura.ROTULOS_TIPO_MISSAO[tipo]), tipo])
	var opcoes_posicao: Array = [["Qualquer posição", ""]]
	for posicao in GeradorMundo.POSICOES:
		opcoes_posicao.append([posicao, posicao])
	var opcoes_perfil: Array = []
	for perfil in Estrutura.PERFIS_MISSAO:
		opcoes_perfil.append([str(Estrutura.ROTULOS_PERFIL_MISSAO[perfil]),
			perfil])
	var opcoes_duracao: Array = [["1 semana", "1"], ["2 semanas", "2"],
		["3 semanas", "3"], ["4 semanas", "4"]]
	var opcoes_idade: Array = [["Sem limite", "99"], ["Até 18", "18"],
		["Até 21", "21"], ["Até 25", "25"], ["Até 30", "30"]]
	var opcoes_ger: Array = [["Sem mínimo", "0"], ["GER 65+", "65"],
		["GER 70+", "70"], ["GER 75+", "75"], ["GER 80+", "80"]]
	var opcoes_potencial: Array = [["Sem mínimo", "0"], ["Pot. 75+", "75"],
		["Pot. 80+", "80"], ["Pot. 85+", "85"], ["Pot. 90+", "90"]]
	var sel_tipo := _opcao_botao("Tipo", opcoes_tipo, str(atual["tipo"]))
	var sel_posicao := _opcao_botao("Posição", opcoes_posicao,
		str(atual["posicao"]))
	var sel_regiao := _opcao_botao("Região", continentes, str(atual["regiao"]))
	var sel_perfil := _opcao_botao("Perfil", opcoes_perfil, str(atual["perfil"]))
	var sel_duracao := _opcao_botao("Duração", opcoes_duracao,
		str(int(atual["duracao"])))
	var sel_idade := _opcao_botao("Idade máx.", opcoes_idade,
		str(int(atual["idadeMax"])))
	var sel_ger := _opcao_botao("GER mín.", opcoes_ger,
		str(int(atual["gerMin"])))
	var sel_potencial := _opcao_botao("Potencial mín.", opcoes_potencial,
		str(int(atual["potencialMin"])))
	for par in [[sel_tipo, sel_posicao], [sel_regiao, sel_perfil],
			[sel_duracao, sel_idade], [sel_ger, sel_potencial]]:
		var linha_sel := _linha(8)
		linha_sel.add_child(par[0])
		linha_sel.add_child(par[1])
		coluna.add_child(linha_sel)
	coluna.add_child(Tema.rotulo(
		"Caça-joias: até 21 anos com margem de potencial. Pechincha: " +
		"bom e barato. Substituto: posição mais carente do seu elenco " +
		"(se não escolher posição). Próximo adversário: relatório dos " +
		"titulares dele.", 13))
	var confirmar := Tema.botao("Confirmar missão", true)
	confirmar.custom_minimum_size = Vector2(0, 56)
	confirmar.pressed.connect(func() -> void:
		var erro := Estrutura.definir_missao(carreira, olheiro_id, {
			"tipo": str(opcoes_tipo[sel_tipo.selected][1]),
			"posicao": str(opcoes_posicao[sel_posicao.selected][1]),
			"regiao": str(continentes[sel_regiao.selected][1]),
			"perfil": str(opcoes_perfil[sel_perfil.selected][1]),
			"duracao": int(str(opcoes_duracao[sel_duracao.selected][1])),
			"idadeMax": int(str(opcoes_idade[sel_idade.selected][1])),
			"gerMin": int(str(opcoes_ger[sel_ger.selected][1])),
			"potencialMin": int(str(opcoes_potencial[sel_potencial.selected][1])),
		})
		if erro != "":
			_aviso(erro)
			return
		SaveManager.salvar(carreira)
		_fechar_overlay()
		mostrar_olheiros()
		_aviso("Missão definida. O relatório chega ao jogar as rodadas."))
	coluna.add_child(confirmar)
	var cancelar := Tema.botao("Cancelar")
	cancelar.pressed.connect(_fechar_overlay)
	coluna.add_child(cancelar)


func mostrar_academia() -> void:
	Estrutura.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var linha_titulo := _linha(10)
	linha_titulo.add_child(Tema.Icone.new("academia", 34))
	linha_titulo.add_child(Tema.titulo("Academia juvenil", 26))
	coluna.add_child(linha_titulo)
	var nivel := Estrutura.nivel_academia(carreira)
	var linha_nivel := _linha(10)
	linha_nivel.add_child(Tema.rotulo("Nível da base", 17, Tema.TEXTO, true))
	linha_nivel.add_child(_linha_estrelas(Estrutura.estrelas_de_nivel(nivel)))
	linha_nivel.add_child(Tema.rotulo("%d/20 · %d/%d vagas · orçamento %s" % [
		nivel, Estrutura.promessas(carreira).size(),
		Estrutura.vagas_academia(carreira),
		Tema.formatar_dinheiro(float(carreira["orcamento"]))], 15))
	coluna.add_child(linha_nivel)
	coluna.add_child(Tema.rotulo(
		"Base melhor = fornada mais forte, mais vagas, evolução mais " +
		"rápida e faixa de potencial mais estreita. Promessa com 20 " +
		"anos sem promover é dispensada na virada."))
	var linha_acoes_base := _linha(8)
	if nivel < Estrutura.NIVEL_MAXIMO:
		var custo_melhora := Estrutura.custo_melhorar_academia(nivel)
		var melhorar := Tema.botao("Melhorar p/ %d/20 (%s)" % [
			nivel + 1, Tema.formatar_dinheiro(float(custo_melhora))], true)
		melhorar.custom_minimum_size = Vector2(0, 54)
		melhorar.pressed.connect(func() -> void:
			var erro := Estrutura.melhorar_academia(carreira)
			if erro != "":
				_aviso(erro)
				return
			SaveManager.salvar(carreira)
			mostrar_academia()
			_aviso("Academia melhorada p/ o nível %d/20." %
				Estrutura.nivel_academia(carreira)))
		linha_acoes_base.add_child(_expandir(melhorar))
	var fornada_liberada: bool = int(
		carreira["academia"].get("ultimaFornada", 0)) != \
		int(carreira["temporada"])
	if fornada_liberada:
		var captar := Tema.botao("Captar fornada da temporada")
		captar.custom_minimum_size = Vector2(0, 54)
		captar.pressed.connect(func() -> void:
			var criadas := Estrutura.gerar_fornada(carreira)
			if criadas.is_empty():
				_aviso("Sem vagas livres na base. Promova ou dispense alguém.")
				return
			SaveManager.salvar(carreira)
			mostrar_academia()
			_aviso("%d promessa(s) chegaram à base." % criadas.size()))
		linha_acoes_base.add_child(_expandir(captar))
	coluna.add_child(linha_acoes_base)

	var promessas := Estrutura.promessas(carreira)
	if promessas.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhuma promessa na base agora. A fornada chega a cada " +
			"temporada (ou capte acima, se estiver liberada)."))
	for promessa in promessas:
		var faixa := Estrutura.faixa_potencial_promessa(carreira, promessa)
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 5)
		painel.add_child(caixa)
		var cabecalho := _linha(10)
		cabecalho.add_child(Tema.selo(str(promessa["posicao"]),
			Tema.cor_posicao(str(promessa["posicao"]))))
		var nome_pr := Tema.titulo("%s · %d anos" % [
			str(promessa["nome"]), int(promessa["idade"])], 19)
		nome_pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cabecalho.add_child(nome_pr)
		cabecalho.add_child(Tema.pilula("GER %d · pot. %d–%d" % [
			int(promessa["ger"]), int(faixa["min"]), int(faixa["max"])],
			Tema.NAVEGACAO.darkened(0.1), Tema.TEXTO, 14))
		caixa.add_child(cabecalho)
		var atributos_texto: Array = []
		for chave in GeradorMundo.ATRIBUTOS:
			atributos_texto.append("%s %d" % [
				"FÔL" if chave == "FOL" else chave,
				int(promessa["atributos"].get(chave, 0))])
		caixa.add_child(Tema.rotulo("  ·  ".join(atributos_texto) +
			"  ·  valor " + Tema.formatar_dinheiro(float(promessa["valor"])),
			14, Tema.TEXTO))
		var linha_acoes := _linha(8)
		var foco_atual := str(promessa.get("foco", ""))
		var botao_foco := Tema.botao("Foco: " +
			("nenhum" if foco_atual == "" else
			"FÔL" if foco_atual == "FOL" else foco_atual))
		var promessa_id := str(promessa["id"])
		botao_foco.pressed.connect(func() -> void:
			var opcoes_foco: Array = [""]
			for chave in GeradorMundo.ATRIBUTOS:
				opcoes_foco.append(chave)
			var indice := opcoes_foco.find(foco_atual)
			Estrutura.definir_foco_promessa(carreira, promessa_id,
				str(opcoes_foco[(indice + 1) % opcoes_foco.size()]))
			SaveManager.salvar(carreira)
			mostrar_academia())
		linha_acoes.add_child(_expandir(botao_foco))
		var custo_contrato := Estrutura.custo_contrato_promessa(promessa)
		var promover := Tema.botao("Promover (%s)" %
			Tema.formatar_dinheiro(float(custo_contrato)), true)
		var nome_promover := str(promessa["nome"])
		promover.pressed.connect(func() -> void:
			_confirmar("Promover %s?" % nome_promover,
				"Ele assina com o elenco principal por %s e já pode ser escalado." %
				Tema.formatar_dinheiro(float(custo_contrato)),
				func() -> void:
					var erro := Estrutura.promover_promessa(
						carreira, promessa_id)
					if erro != "":
						_aviso(erro)
						return
					SaveManager.salvar(carreira)
					mostrar_academia()
					_aviso("%s promovido ao elenco principal." %
						nome_promover)))
		linha_acoes.add_child(_expandir(promover))
		var dispensar := Tema.botao("Dispensar", false, true)
		dispensar.pressed.connect(func() -> void:
			_confirmar("Dispensar %s?" % nome_promover,
				"Ele sai da base e a vaga abre p/ a próxima fornada.",
				func() -> void:
					Estrutura.dispensar_promessa(carreira, promessa_id)
					SaveManager.salvar(carreira)
					mostrar_academia()))
		linha_acoes.add_child(_expandir(dispensar))
		caixa.add_child(linha_acoes)


func mostrar_treinamento() -> void:
	Estrutura.reparar(carreira)
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var linha_titulo := _linha(10)
	linha_titulo.add_child(Tema.Icone.new("treino", 34))
	linha_titulo.add_child(Tema.titulo("Treinamento do clube", 26))
	coluna.add_child(linha_titulo)
	var nivel := Estrutura.nivel_treinamento(carreira)
	var linha_nivel := _linha(10)
	linha_nivel.add_child(Tema.rotulo("Nível do treinamento",
		17, Tema.TEXTO, true))
	linha_nivel.add_child(_linha_estrelas(Estrutura.estrelas_de_nivel(nivel)))
	linha_nivel.add_child(Tema.rotulo("%d/20 · ritmo %s× · orçamento %s" % [
		nivel,
		("%.2f" % Gestao.fator_nivel_treinamento(carreira)).replace(".", ","),
		Tema.formatar_dinheiro(float(carreira["orcamento"]))], 15))
	coluna.add_child(linha_nivel)
	coluna.add_child(Tema.rotulo(
		"Nível maior acelera o treino individual e o conversor de " +
		"posições de todos os focos ativos (máx. %d)." %
		Gestao.MAX_TREINOS_SIMULTANEOS))
	if nivel < Estrutura.NIVEL_MAXIMO:
		var custo_melhora := Estrutura.custo_melhorar_treinamento(nivel)
		var melhorar := Tema.botao("Melhorar p/ %d/20 (%s)" % [
			nivel + 1, Tema.formatar_dinheiro(float(custo_melhora))], true)
		melhorar.custom_minimum_size = Vector2(0, 54)
		melhorar.pressed.connect(func() -> void:
			var erro := Estrutura.melhorar_treinamento(carreira)
			if erro != "":
				_aviso(erro)
				return
			SaveManager.salvar(carreira)
			mostrar_treinamento()
			_aviso("Treinamento melhorado p/ o nível %d/20." %
				Estrutura.nivel_treinamento(carreira)))
		coluna.add_child(melhorar)
	coluna.add_child(Tema.titulo("Focos ativos", 21))
	var treinos: Dictionary = carreira.get("treinos", {})
	if treinos.is_empty():
		coluna.add_child(Tema.rotulo(
			"Nenhum foco ativo. Abra a ficha de um jogador no elenco " +
			"e defina o treino dele."))
	for jogador_id in treinos:
		var jogador := Mercado.jogador_por_id(
			carreira["mundo"], str(jogador_id))
		if jogador.is_empty():
			continue
		var treino: Dictionary = treinos[jogador_id]
		var alvo := str(treino.get("alvo", ""))
		coluna.add_child(_linha_info(
			"%s (%s)" % [str(jogador["nome"]), str(jogador["posicao"])],
			("converter p/ " + alvo) if str(treino.get("tipo", "")) == "posicao"
			else ("treinar " + ("FÔL" if alvo == "FOL" else alvo))))
	var elenco_botao := Tema.botao("Abrir elenco p/ definir focos")
	elenco_botao.custom_minimum_size = Vector2(0, 54)
	elenco_botao.pressed.connect(mostrar_elenco)
	coluna.add_child(elenco_botao)


# ---------- Datapacks (Lote 7) ----------

func _cartao_pack(m: Dictionary, botoes: Array) -> PanelContainer:
	var painel := Tema.cartao()
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	painel.add_child(coluna)
	var cabecalho := _linha(10)
	var nome := Tema.titulo(str(m["nome"]), 21)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(nome)
	var origem_rotulo: String = {"jogo": "do jogo", "exemplo": "exemplo",
		"usuario": "seu pack"}.get(str(m["origem"]), str(m["origem"]))
	cabecalho.add_child(Tema.pilula(origem_rotulo))
	if Datapacks.pack_ativo() == str(m["id"]) and not bool(m["invalido"]):
		cabecalho.add_child(Tema.pilula("ativo", Tema.ACENTO))
	coluna.add_child(cabecalho)
	if bool(m["invalido"]):
		coluna.add_child(Tema.rotulo("Inválido: " + str(m["erro"]),
			16, Tema.PERIGO))
	else:
		var detalhe := "%s · v%s · %s" % [
			str(m["autor"]) if str(m["autor"]) != "" else "autor desconhecido",
			str(m["versao"]),
			"completo" if str(m["modo"]) == "completo" else
			("padrão" if str(m["modo"]) == "padrao" else "parcial")]
		if int(m["paises"]) > 0:
			detalhe += " · %d país(es), %d clube(s)" % [
				int(m["paises"]), int(m["clubes"])]
			if int(m["jogadores"]) > 0:
				detalhe += ", %d jogador(es) definidos" % int(m["jogadores"])
		coluna.add_child(Tema.rotulo(detalhe, 15))
		if str(m["descricao"]) != "":
			var desc := Tema.rotulo(str(m["descricao"]), 15)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			coluna.add_child(desc)
	if not botoes.is_empty():
		var linha := _linha(10)
		for b in botoes:
			linha.add_child(_expandir(b))
		coluna.add_child(linha)
	return painel


func mostrar_escolha_pack() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_inicio))
	coluna.add_child(Tema.titulo("Escolha um pacote de dados", 30))
	coluna.add_child(Tema.rotulo(
		"O datapack muda países, clubes e jogadores da carreira nova. "
		+ "Carreiras de packs diferentes coexistem nos slots."))
	for m in Datapacks.listar():
		if bool(m["invalido"]):
			continue
		var escolher := Tema.botao(
			"Usar este pack", Datapacks.pack_ativo() == str(m["id"]))
		escolher.custom_minimum_size = Vector2(0, 54)
		escolher.pressed.connect(_escolher_pack.bind(str(m["id"])))
		coluna.add_child(_cartao_pack(m, [escolher]))
	var gerenciar := Tema.botao("Gerenciar datapacks (editor, importar, exportar)")
	gerenciar.custom_minimum_size = Vector2(0, 54)
	gerenciar.pressed.connect(mostrar_datapacks)
	coluna.add_child(gerenciar)


func _escolher_pack(pack_id: String) -> void:
	var pack := Datapacks.carregar(pack_id)
	if pack.is_empty():
		_aviso("Datapack inválido ou não encontrado.")
		return
	Datapacks.definir_ativo(pack_id)
	_pack_pendente_id = pack_id
	_pack_pendente_nome = str(pack.get("nome", pack_id))
	_mundo_pendente = Datapacks.gerar_mundo(pack)
	mostrar_paises()


func mostrar_datapacks() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_inicio))
	coluna.add_child(Tema.titulo("Datapacks", 30))
	coluna.add_child(Tema.rotulo(
		"Vários packs instalados ao mesmo tempo, sem desinstalar nada. "
		+ "O ativo é o usado na próxima carreira nova."))
	var acoes := _linha(10)
	var novo := Tema.botao("Novo pack no editor", true)
	novo.pressed.connect(_editor_novo)
	acoes.add_child(_expandir(novo))
	var importar := Tema.botao("Importar pack")
	importar.pressed.connect(_overlay_importar)
	acoes.add_child(_expandir(importar))
	coluna.add_child(acoes)
	for m in Datapacks.listar():
		var botoes: Array = []
		var pack_id := str(m["id"])
		if not bool(m["invalido"]):
			var ativar := Tema.botao("Ativar p/ nova carreira",
				Datapacks.pack_ativo() == pack_id)
			ativar.pressed.connect(func() -> void:
				Datapacks.definir_ativo(pack_id)
				mostrar_datapacks()
				_aviso("Pack ativo: " + str(m["nome"])))
			botoes.append(ativar)
			var editar := Tema.botao("Editar")
			editar.pressed.connect(_editor_abrir.bind(pack_id))
			botoes.append(editar)
			var duplicar := Tema.botao("Duplicar")
			duplicar.pressed.connect(func() -> void:
				var r := Datapacks.duplicar(pack_id)
				mostrar_datapacks()
				_aviso("Duplicado." if bool(r["ok"]) else str(r["erro"])))
			botoes.append(duplicar)
			var exportar := Tema.botao("Exportar")
			exportar.pressed.connect(_exportar_pack.bind(pack_id))
			botoes.append(exportar)
		if str(m["origem"]) == "usuario":
			var excluir := Tema.botao("Excluir", false, true)
			excluir.pressed.connect(func() -> void:
				_confirmar("Excluir datapack?",
					"Apaga \"" + str(m["nome"]) + "\" do aparelho. "
					+ "Carreiras já criadas com ele continuam existindo.",
					func() -> void:
						Datapacks.excluir(pack_id)
						mostrar_datapacks()))
			botoes.append(excluir)
		coluna.add_child(_cartao_pack(m, botoes))


func _exportar_pack(pack_id: String) -> void:
	var r := Datapacks.exportar(pack_id)
	if not bool(r["ok"]):
		_aviso(str(r["erro"]))
		return
	_confirmar("Pack exportado",
		"Arquivo salvo em:\n" + str(r["caminhoAbsoluto"])
		+ "\n\nCopie esse .json p/ compartilhar. Quem receber importa "
		+ "pela tela de datapacks (arquivo ou colando o texto).",
		func() -> void: pass)


func _overlay_importar() -> void:
	_fechar_overlay()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_overlay = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := Tema.cartao()
	painel.custom_minimum_size = Vector2(860, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(Tema.titulo("Importar datapack", 24))
	var pastas := Datapacks.pastas_importacao()
	var instrucao := Tema.rotulo(
		"1) \"Importar arquivo…\" abre o seletor do celular: escolha "
		+ "o .zip da comunidade ou .json do Top Soccer de qualquer "
		+ "pasta (Downloads etc.), sem permissão especial. O ZIP "
		+ "vira pack cosmético: nomes e logos, sem atributos.\n"
		+ "2) \"Buscar arquivos\" procura nas pastas conhecidas ("
		+ "Documentos/TopSoccer/datapacks e a pasta do app: "
		+ ProjectSettings.globalize_path(str(pastas[0])) + ").\n"
		+ "3) Ou cole o texto JSON do pack abaixo.", 15)
	instrucao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(instrucao)
	var escolher := Tema.botao("Importar arquivo…", true)
	escolher.pressed.connect(_abrir_seletor_arquivo)
	coluna.add_child(escolher)
	var texto := TextEdit.new()
	texto.custom_minimum_size = Vector2(0, 180)
	texto.placeholder_text = "Cole aqui o JSON do datapack…"
	coluna.add_child(texto)
	var botoes := _linha(10)
	var buscar := Tema.botao("Buscar arquivos")
	buscar.pressed.connect(func() -> void:
		var resultados := Datapacks.importar_arquivos()
		_fechar_overlay()
		mostrar_datapacks()
		if resultados.is_empty():
			_aviso("Nenhum .zip ou .json encontrado nas pastas de importação.")
		else:
			var ok := 0
			var primeiro_erro := ""
			for r in resultados:
				if bool(r["ok"]):
					ok += 1
				elif primeiro_erro == "":
					primeiro_erro = str(r["erro"])
			var msg := "%d de %d pack(s) importado(s)." % [ok, resultados.size()]
			if primeiro_erro != "":
				msg += " " + primeiro_erro
			_aviso(msg))
	botoes.add_child(_expandir(buscar))
	var colar := Tema.botao("Importar texto colado")
	colar.pressed.connect(func() -> void:
		var r := Datapacks.importar_texto(texto.text)
		if bool(r["ok"]):
			_fechar_overlay()
			mostrar_datapacks()
			_aviso("Datapack importado: " + str(r.get("nome", "")))
		else:
			_aviso(str(r["erro"])))
	botoes.add_child(_expandir(colar))
	var fechar := Tema.botao("Fechar")
	fechar.pressed.connect(_fechar_overlay)
	botoes.add_child(_expandir(fechar))
	coluna.add_child(botoes)


## Seletor de arquivo do sistema (SAF no Android): o Davi escolhe
## o datapack de qualquer pasta (Downloads etc.) sem permissão
## ampla de armazenamento — a pasta Documentos/TopSoccer é
## restrita no aparelho dele. Se o seletor nativo não existir
## (desktop/VM), o Godot mostra o FileDialog interno.
func _abrir_seletor_arquivo() -> void:
	var dialogo := FileDialog.new()
	dialogo.title = "Escolha o datapack (.zip ou .json)"
	dialogo.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialogo.access = FileDialog.ACCESS_FILESYSTEM
	dialogo.use_native_dialog = true
	dialogo.filters = PackedStringArray([
		"*.zip ; Datapack ZIP da comunidade",
		"*.json ; Datapack JSON do Top Soccer"])
	dialogo.file_selected.connect(func(caminho: String) -> void:
		dialogo.queue_free()
		var r := Datapacks.importar_caminho(caminho)
		if bool(r["ok"]):
			_fechar_overlay()
			mostrar_datapacks()
			_aviso("Datapack importado: " + str(r.get("nome", "")))
		else:
			_aviso(str(r["erro"])))
	dialogo.canceled.connect(dialogo.queue_free)
	add_child(dialogo)
	dialogo.popup_centered_ratio(0.85)


# ---------- Editor de datapack ----------

func _campo(rotulo_texto: String, valor: String) -> LineEdit:
	var campo := LineEdit.new()
	campo.text = valor
	campo.placeholder_text = rotulo_texto
	campo.custom_minimum_size = Vector2(0, 52)
	campo.add_theme_font_size_override("font_size", 18)
	return campo


func _linha_campo(rotulo_texto: String, controle: Control) -> HBoxContainer:
	var linha := _linha(10)
	var rotulo := Tema.rotulo(rotulo_texto, 16)
	rotulo.custom_minimum_size = Vector2(190, 0)
	linha.add_child(rotulo)
	linha.add_child(_expandir(controle))
	return linha


func _spin(valor: int, minimo: int, maximo: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimo
	spin.max_value = maximo
	spin.value = valor
	spin.custom_minimum_size = Vector2(0, 52)
	spin.add_theme_font_size_override("font_size", 18)
	return spin


func _editor_novo() -> void:
	_editor_pack = Datapacks.pack_completo_do_padrao("Meu datapack")
	_editor_sobrescrever = false
	_editor_pais_id = "BRA"
	mostrar_editor_pack()


func _editor_abrir(pack_id: String) -> void:
	var pack := Datapacks.carregar(pack_id)
	if pack.is_empty():
		_aviso("Datapack inválido ou não encontrado.")
		return
	# padrão/exemplo não se edita direto: vira cópia sua primeiro
	var eh_usuario := FileAccess.file_exists(
		Datapacks.PASTA + "/" + pack_id + ".json")
	if not eh_usuario:
		var r := Datapacks.duplicar(pack_id)
		if not bool(r["ok"]):
			_aviso(str(r["erro"]))
			return
		pack = Datapacks.carregar(str(r["id"]))
		_aviso("Cópia criada p/ editar (o original fica intacto).")
	_editor_pack = pack
	_editor_sobrescrever = true
	_editor_pais_id = str(_editor_pack["paises"][0]["id"]) \
		if not _editor_pack.get("paises", []).is_empty() else ""
	mostrar_editor_pack()


func _editor_salvar() -> void:
	var r := Datapacks.salvar(_editor_pack, _editor_sobrescrever)
	if bool(r["ok"]):
		_editor_pack["id"] = str(r["id"])
		_editor_sobrescrever = true
		_aviso("Datapack salvo: " + str(_editor_pack["nome"]))
	else:
		_aviso("Não salvou: " + str(r["erro"]))


func _editor_pais() -> Dictionary:
	for pais in _editor_pack.get("paises", []):
		if str(pais["id"]) == _editor_pais_id:
			return pais
	return {}


func _editor_clube() -> Dictionary:
	var pais := _editor_pais()
	for clube in pais.get("clubes", []):
		if str(clube.get("id", "")) == _editor_clube_id:
			return clube
	return {}


func mostrar_editor_pack() -> void:
	var coluna := _nova_tela()
	var topo := _linha(10)
	topo.add_child(_botao_voltar(mostrar_datapacks))
	var salvar := Tema.botao("Salvar datapack", true)
	salvar.custom_minimum_size = Vector2(230, 52)
	salvar.pressed.connect(_editor_salvar)
	topo.add_child(salvar)
	coluna.add_child(topo)
	coluna.add_child(Tema.titulo("Editor de datapack", 30))
	var campo_nome := _campo("Nome do pack", str(_editor_pack.get("nome", "")))
	campo_nome.text_changed.connect(func(t: String) -> void:
		_editor_pack["nome"] = t)
	coluna.add_child(_linha_campo("Nome", campo_nome))
	var campo_autor := _campo("Autor", str(_editor_pack.get("autor", "")))
	campo_autor.text_changed.connect(func(t: String) -> void:
		_editor_pack["autor"] = t)
	coluna.add_child(_linha_campo("Autor", campo_autor))
	var campo_versao := _campo("Versão", str(_editor_pack.get("versao", "1.0")))
	campo_versao.text_changed.connect(func(t: String) -> void:
		_editor_pack["versao"] = t)
	coluna.add_child(_linha_campo("Versão", campo_versao))
	var campo_desc := _campo("Descrição", str(_editor_pack.get("descricao", "")))
	campo_desc.text_changed.connect(func(t: String) -> void:
		_editor_pack["descricao"] = t)
	coluna.add_child(_linha_campo("Descrição", campo_desc))
	var modo := OptionButton.new()
	modo.add_item("Completo (substitui a base)", 0)
	modo.add_item("Parcial (sobrepõe o padrão)", 1)
	modo.selected = 0 if str(_editor_pack.get("modo", "completo")) == "completo" else 1
	modo.custom_minimum_size = Vector2(0, 52)
	modo.item_selected.connect(func(i: int) -> void:
		_editor_pack["modo"] = "completo" if i == 0 else "parcial")
	coluna.add_child(_linha_campo("Modo", modo))
	coluna.add_child(Tema.titulo("Países", 22))
	for pais in _editor_pack.get("paises", []):
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var linha := _linha(12)
		painel.add_child(linha)
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_child(Tema.titulo("%s (%s)" % [
			str(pais.get("nome", pais["id"])), str(pais["id"])], 20))
		textos.add_child(Tema.rotulo("%s · força %d · %d clube(s)" % [
			str(pais.get("continente", "")), int(pais.get("forca", 65)),
			(pais.get("clubes", []) as Array).size()], 15))
		linha.add_child(textos)
		var abrir := Tema.botao("Clubes", true)
		abrir.custom_minimum_size = Vector2(150, 54)
		abrir.pressed.connect(func() -> void:
			_editor_pais_id = str(pais["id"])
			mostrar_editor_pais())
		linha.add_child(abrir)
		var remover := Tema.botao("Remover", false, true)
		remover.custom_minimum_size = Vector2(140, 54)
		remover.pressed.connect(func() -> void:
			_confirmar("Remover país?",
				"Remove " + str(pais.get("nome", pais["id"]))
				+ " e os clubes dele do pack.",
				func() -> void:
					_editor_pack["paises"].erase(pais)
					mostrar_editor_pack()))
		linha.add_child(remover)
	var adicionar := Tema.botao("Adicionar país")
	adicionar.custom_minimum_size = Vector2(0, 54)
	adicionar.pressed.connect(_editor_adicionar_pais)
	coluna.add_child(adicionar)


func _editor_adicionar_pais() -> void:
	var n: int = _editor_pack.get("paises", []).size() + 1
	var pais_id := "P" + str(n)
	while true:
		var existe := false
		for pais in _editor_pack.get("paises", []):
			if str(pais["id"]) == pais_id:
				existe = true
		if not existe:
			break
		n += 1
		pais_id = "P" + str(n)
	_editor_pack["paises"].append({
		"id": pais_id, "nome": "País novo", "continente": "Europa",
		"forca": 65, "pool": "en",
		"clubes": [
			{"id": pais_id + "-1", "nome": "Clube Um FC",
				"corPrincipal": "#2c4f73", "corSecundaria": "#f2f2f2",
				"forca": 68},
			{"id": pais_id + "-2", "nome": "Clube Dois FC",
				"corPrincipal": "#7a2c2c", "corSecundaria": "#f2f2f2",
				"forca": 66},
		],
	})
	_editor_pais_id = pais_id
	mostrar_editor_pais()
	_aviso("País criado — edite nome, força e clubes.")


func mostrar_editor_pais() -> void:
	var pais := _editor_pais()
	if pais.is_empty():
		mostrar_editor_pack()
		return
	var coluna := _nova_tela()
	var topo := _linha(10)
	topo.add_child(_botao_voltar(mostrar_editor_pack))
	var salvar := Tema.botao("Salvar datapack", true)
	salvar.custom_minimum_size = Vector2(230, 52)
	salvar.pressed.connect(_editor_salvar)
	topo.add_child(salvar)
	coluna.add_child(topo)
	coluna.add_child(Tema.titulo("Editar país — " + str(pais["id"]), 28))
	var campo_nome := _campo("Nome do país", str(pais.get("nome", "")))
	campo_nome.text_changed.connect(func(t: String) -> void: pais["nome"] = t)
	coluna.add_child(_linha_campo("Nome", campo_nome))
	var continente := OptionButton.new()
	for i in Datapacks.CONTINENTES.size():
		continente.add_item(str(Datapacks.CONTINENTES[i]), i)
		if str(pais.get("continente", "")) == str(Datapacks.CONTINENTES[i]):
			continente.selected = i
	continente.custom_minimum_size = Vector2(0, 52)
	continente.item_selected.connect(func(i: int) -> void:
		pais["continente"] = str(Datapacks.CONTINENTES[i]))
	coluna.add_child(_linha_campo("Continente", continente))
	var forca := _spin(int(pais.get("forca", 65)), 30, 99)
	forca.value_changed.connect(func(v: float) -> void:
		pais["forca"] = int(v))
	coluna.add_child(_linha_campo("Força do país", forca))
	coluna.add_child(Tema.titulo("Clubes", 22))
	for clube in pais.get("clubes", []):
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var linha := _linha(12)
		painel.add_child(linha)
		linha.add_child(Tema.Escudo.new({
			"nome": str(clube.get("nome", "?")),
			"corPrincipal": str(clube.get("corPrincipal", "#2c4f73")),
			"corSecundaria": str(clube.get("corSecundaria", "#f2f2f2")),
		}, 52))
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_child(Tema.titulo(str(clube.get("nome", "?")), 20))
		textos.add_child(Tema.rotulo("Força %d · %s" % [
			int(clube.get("forca", int(pais.get("forca", 65)))),
			"%d jogador(es) definidos" % (clube.get("jogadores", []) as Array).size()
			if not (clube.get("jogadores", []) as Array).is_empty()
			else "elenco gerado"], 15))
		linha.add_child(textos)
		var editar := Tema.botao("Editar", true)
		editar.custom_minimum_size = Vector2(150, 54)
		editar.pressed.connect(func() -> void:
			_editor_clube_id = str(clube.get("id", ""))
			mostrar_editor_clube())
		linha.add_child(editar)
	var adicionar := Tema.botao("Adicionar clube")
	adicionar.custom_minimum_size = Vector2(0, 54)
	adicionar.pressed.connect(func() -> void:
		var novo_id := str(pais["id"]) + "-" + str(pais["clubes"].size() + 1)
		pais["clubes"].append({
			"id": novo_id, "nome": "Clube novo FC",
			"corPrincipal": "#2c4f73", "corSecundaria": "#f2f2f2",
			"forca": int(pais.get("forca", 65))})
		_editor_clube_id = novo_id
		mostrar_editor_clube())
	coluna.add_child(adicionar)


func _editor_materializar_jogadores(clube: Dictionary) -> void:
	if not (clube.get("jogadores", []) as Array).is_empty():
		return
	var mundo := Datapacks.gerar_mundo(_editor_pack)
	var definidos: Array = []
	for j in GeradorMundo.elenco_do_mundo(mundo, str(clube["id"])):
		definidos.append({
			"nome": j["nome"], "posicao": j["posicao"],
			"idade": int(j["idade"]), "ger": int(j["ger"]),
			"potencial": int(j["potencial"])})
	clube["jogadores"] = definidos


func mostrar_editor_clube() -> void:
	var clube := _editor_clube()
	if clube.is_empty():
		mostrar_editor_pais()
		return
	var coluna := _nova_tela()
	var topo := _linha(10)
	topo.add_child(_botao_voltar(mostrar_editor_pais))
	var salvar := Tema.botao("Salvar datapack", true)
	salvar.custom_minimum_size = Vector2(230, 52)
	salvar.pressed.connect(_editor_salvar)
	topo.add_child(salvar)
	coluna.add_child(topo)
	coluna.add_child(Tema.titulo("Editar clube", 28))
	var campo_nome := _campo("Nome do clube", str(clube.get("nome", "")))
	campo_nome.text_changed.connect(func(t: String) -> void: clube["nome"] = t)
	coluna.add_child(_linha_campo("Nome", campo_nome))
	var campo_cor1 := _campo("#rrggbb", str(clube.get("corPrincipal", "#2c4f73")))
	campo_cor1.text_changed.connect(func(t: String) -> void:
		clube["corPrincipal"] = t)
	coluna.add_child(_linha_campo("Cor principal", campo_cor1))
	var campo_cor2 := _campo("#rrggbb", str(clube.get("corSecundaria", "#f2f2f2")))
	campo_cor2.text_changed.connect(func(t: String) -> void:
		clube["corSecundaria"] = t)
	coluna.add_child(_linha_campo("Cor secundária", campo_cor2))
	var forca := _spin(int(clube.get("forca", 65)), 30, 99)
	forca.value_changed.connect(func(v: float) -> void:
		clube["forca"] = int(v))
	coluna.add_child(_linha_campo("Força", forca))
	var orcamento := _spin(int(clube.get("orcamento", 0)), 0, 999)
	orcamento.value_changed.connect(func(v: float) -> void:
		if int(v) > 0:
			clube["orcamento"] = int(v)
		else:
			clube.erase("orcamento"))
	coluna.add_child(_linha_campo("Orçamento (0 = auto)", orcamento))
	var remover_clube := Tema.botao("Remover clube do pack", false, true)
	remover_clube.custom_minimum_size = Vector2(0, 52)
	remover_clube.pressed.connect(func() -> void:
		_confirmar("Remover clube?",
			"Remove " + str(clube.get("nome", "")) + " do pack.",
			func() -> void:
				_editor_pais()["clubes"].erase(clube)
				mostrar_editor_pais()))
	coluna.add_child(remover_clube)
	coluna.add_child(Tema.titulo("Jogadores", 22))
	if (clube.get("jogadores", []) as Array).is_empty():
		coluna.add_child(Tema.rotulo(
			"Elenco gerado pela força do clube. Toque abaixo p/ "
			+ "materializar e editar jogador por jogador."))
		var materializar := Tema.botao("Editar jogadores deste clube")
		materializar.custom_minimum_size = Vector2(0, 54)
		materializar.pressed.connect(func() -> void:
			_editor_materializar_jogadores(clube)
			mostrar_editor_clube())
		coluna.add_child(materializar)
	else:
		for i in clube["jogadores"].size():
			var j: Dictionary = clube["jogadores"][i]
			var linha := _linha(10)
			var rotulo := Tema.rotulo("%s · %s · %d anos · GER %d · pot. %d" % [
				str(j.get("nome", "?")), str(j.get("posicao", "")),
				int(j.get("idade", 25)), int(j.get("ger", 65)),
				int(j.get("potencial", int(j.get("ger", 65))))], 16)
			rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			linha.add_child(rotulo)
			var editar := Tema.botao("Editar")
			editar.custom_minimum_size = Vector2(130, 48)
			editar.pressed.connect(mostrar_editor_jogador.bind(i))
			linha.add_child(editar)
			coluna.add_child(linha)
		var adicionar := Tema.botao("Adicionar jogador")
		adicionar.custom_minimum_size = Vector2(0, 54)
		adicionar.pressed.connect(func() -> void:
			clube["jogadores"].append({
				"nome": "Jogador novo", "posicao": "MO", "idade": 22,
				"ger": 65, "potencial": 72})
			mostrar_editor_jogador(clube["jogadores"].size() - 1))
		coluna.add_child(adicionar)


func mostrar_editor_jogador(indice: int) -> void:
	var clube := _editor_clube()
	if clube.is_empty() or indice < 0 \
			or indice >= (clube.get("jogadores", []) as Array).size():
		mostrar_editor_clube()
		return
	var j: Dictionary = clube["jogadores"][indice]
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_editor_clube))
	coluna.add_child(Tema.titulo("Editar jogador", 28))
	var campo_nome := _campo("Nome", str(j.get("nome", "")))
	campo_nome.text_changed.connect(func(t: String) -> void: j["nome"] = t)
	coluna.add_child(_linha_campo("Nome", campo_nome))
	var posicao := OptionButton.new()
	for i in GeradorMundo.POSICOES.size():
		var pos := str(GeradorMundo.POSICOES[i])
		posicao.add_item(pos + " — " + str(GeradorMundo.NOMES_POSICAO[pos]), i)
		if str(j.get("posicao", "")) == pos:
			posicao.selected = i
	posicao.custom_minimum_size = Vector2(0, 52)
	posicao.item_selected.connect(func(i: int) -> void:
		j["posicao"] = str(GeradorMundo.POSICOES[i]))
	coluna.add_child(_linha_campo("Posição", posicao))
	var idade := _spin(int(j.get("idade", 25)), 14, 50)
	idade.value_changed.connect(func(v: float) -> void: j["idade"] = int(v))
	coluna.add_child(_linha_campo("Idade", idade))
	var ger := _spin(int(j.get("ger", 65)), 30, 99)
	ger.value_changed.connect(func(v: float) -> void:
		j["ger"] = int(v)
		if int(j.get("potencial", int(v))) < int(v):
			j["potencial"] = int(v))
	coluna.add_child(_linha_campo("GER", ger))
	var potencial := _spin(int(j.get("potencial", int(j.get("ger", 65)))), 30, 99)
	potencial.value_changed.connect(func(v: float) -> void:
		j["potencial"] = maxi(int(v), int(j.get("ger", 65))))
	coluna.add_child(_linha_campo("Potencial", potencial))
	var voltar := Tema.botao("Pronto — voltar ao clube", true)
	voltar.custom_minimum_size = Vector2(0, 56)
	voltar.pressed.connect(mostrar_editor_clube)
	coluna.add_child(voltar)
	var remover := Tema.botao("Remover jogador", false, true)
	remover.custom_minimum_size = Vector2(0, 52)
	remover.pressed.connect(func() -> void:
		clube["jogadores"].remove_at(indice)
		mostrar_editor_clube())
	coluna.add_child(remover)
