extends Control

# Top Soccer — telas de gestão (paridade Lotes 1+2 do Kotlin, visual novo).
# Uma tela por vez, construída em código sobre um ScrollContainer;
# transição suave por fade. A partida visual 2D entra como overlay.

var carreira: Dictionary = {}
var _slot_pendente: int = 0
var _ordenacao_elenco: String = "posicao"
var _ordem_crescente: bool = true

var _raiz: VBoxContainer
var _overlay: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mostrar_inicio()


func _draw() -> void:
	# fundo: gradiente verde-escuro + círculos decorativos de "estádio"
	var faixas := 24
	for i in faixas:
		var t := float(i) / float(faixas - 1)
		draw_rect(Rect2(0, size.y * t, size.x, size.y / float(faixas) + 1.0),
			Tema.FUNDO.lerp(Tema.FUNDO_2, t))
	draw_arc(Vector2(size.x * 0.88, size.y * 0.12), size.y * 0.34, 0, TAU, 64,
		Color(Tema.ACENTO, 0.10), 26.0)
	draw_arc(Vector2(size.x * 0.05, size.y * 0.95), size.y * 0.26, 0, TAU, 64,
		Color(Tema.ACENTO, 0.07), 20.0)


# ---------- Infra de telas ----------

func _nova_tela() -> VBoxContainer:
	for filho in get_children():
		filho.queue_free()
	_overlay = null
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 22)
	margem.add_theme_constant_override("margin_bottom", 22)
	add_child(margem)
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margem.add_child(rolagem)
	_raiz = VBoxContainer.new()
	_raiz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_raiz.add_theme_constant_override("separation", 12)
	rolagem.add_child(_raiz)
	# fade de entrada
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.22)
	return _raiz


func _linha(separacao: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separacao)
	return h


func _expandir(controle: Control) -> Control:
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return controle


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


func _aviso(mensagem: String) -> void:
	var rotulo := Tema.rotulo(mensagem, 18, Tema.ACENTO, true)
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
	var bola := Tema.rotulo("⚽", 54, Tema.TEXTO)
	cabecalho.add_child(bola)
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
			textos.add_child(Tema.rotulo("Slot %d · Temporada %d · Semana %d · salvo em %s" % [
				int(info["slot"]), int(info["temporada"]), int(info["semana"]),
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
	mostrar_paises()


# ---------- Escolha de país e clube ----------

func mostrar_paises() -> void:
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_inicio))
	coluna.add_child(Tema.titulo("Escolha o país", 30))
	coluna.add_child(Tema.rotulo("A liga do país escolhido é onde sua carreira começa."))
	var mundo := GeradorMundo.gerar_mundo()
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
	var mundo := GeradorMundo.gerar_mundo()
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
			var mundo := GeradorMundo.gerar_mundo()
			carreira = Carreiras.criar(mundo, str(clube["id"]), _slot_pendente)
			SaveManager.salvar(carreira)
			mostrar_carreira())


# ---------- Tela da carreira ----------

func _meu_clube() -> Dictionary:
	if carreira.is_empty():
		return {}
	return GeradorMundo.clube_do_mundo(carreira["mundo"], str(carreira["clubeId"]))


func mostrar_carreira() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
	var elenco := GeradorMundo.elenco_do_mundo(carreira["mundo"], str(clube["id"]))
	var soma_ger := 0
	var craque: Dictionary = {}
	for j in elenco:
		soma_ger += int(j["ger"])
		if craque.is_empty() or int(j["ger"]) > int(craque["ger"]):
			craque = j
	var ger_medio := float(soma_ger) / float(maxi(1, elenco.size()))

	var cabecalho := _linha(16)
	cabecalho.add_child(Tema.Escudo.new(clube, 76))
	var cab_info := VBoxContainer.new()
	cab_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_info.add_child(Tema.titulo(str(clube["nome"]), 32))
	cab_info.add_child(Tema.rotulo("%s · Temporada %d · Semana %d" % [
		str(pais.get("nome", "")), int(carreira["temporada"]), int(carreira["semana"])], 17))
	cabecalho.add_child(cab_info)
	coluna.add_child(cabecalho)

	var cartoes: Array = [
		["Orçamento", Tema.formatar_dinheiro(float(carreira["orcamento"]))],
		["GER médio do elenco", Tema.formatar_ger_medio(ger_medio)],
		["Jogadores", str(elenco.size())],
		["Craque do time", "%s (%d)" % [str(craque.get("nome", "—")), int(craque.get("ger", 0))]],
	]
	for i in range(0, cartoes.size(), 2):
		var linha_cartoes := _linha(12)
		for k in range(i, mini(i + 2, cartoes.size())):
			var painel := Tema.cartao()
			painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var textos := VBoxContainer.new()
			textos.add_child(Tema.rotulo(str(cartoes[k][0]), 14))
			textos.add_child(Tema.titulo(str(cartoes[k][1]), 22))
			painel.add_child(textos)
			linha_cartoes.add_child(painel)
		coluna.add_child(linha_cartoes)

	var posicao := Temporada.posicao_na_liga(carreira, str(clube["id"]))
	var total_liga := GeradorMundo.clubes_do_pais(
		carreira["mundo"], str(clube["paisId"])).size()
	if posicao > 0:
		coluna.add_child(Tema.rotulo(
			"Posição na liga: %dº de %d" % [posicao, total_liga], 18, Tema.TEXTO))

	var painel_proxima := Tema.cartao()
	coluna.add_child(painel_proxima)
	var textos_proxima := VBoxContainer.new()
	textos_proxima.add_theme_constant_override("separation", 4)
	painel_proxima.add_child(textos_proxima)
	if bool(carreira["temporadaEncerrada"]):
		textos_proxima.add_child(Tema.titulo("Temporada encerrada 🏆", 21))
		textos_proxima.add_child(Tema.rotulo(
			"Veja o resumo e inicie a temporada %d." % (int(carreira["temporada"]) + 1)))
	else:
		textos_proxima.add_child(Tema.titulo("Próxima partida", 21))
		var proxima := Temporada.proxima_partida(carreira)
		if not proxima.is_empty():
			var mandante := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(proxima["mandanteId"]))
			var visitante := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(proxima["visitanteId"]))
			var em_casa: bool = proxima["mandanteId"] == clube["id"]
			textos_proxima.add_child(Tema.rotulo("%s x %s · Rodada %d · %s" % [
				str(mandante.get("nome", "?")), str(visitante.get("nome", "?")),
				int(proxima["rodada"]), "em casa" if em_casa else "fora"], 18, Tema.TEXTO))
		else:
			textos_proxima.add_child(Tema.rotulo(
				"Sua liga já acabou; jogue as rodadas restantes do mundo."))

	if bool(carreira["temporadaEncerrada"]):
		var resumo := Tema.botao("Resumo da temporada", true)
		resumo.pressed.connect(mostrar_fim_temporada)
		coluna.add_child(resumo)
	else:
		var jogar := Tema.botao(_rotulo_jogar_rodada(), true)
		jogar.pressed.connect(_jogar_rodada)
		coluna.add_child(jogar)

	var acoes := _linha(12)
	for item in [["Tabela", mostrar_tabela], ["Resultados", mostrar_resultados],
			["Artilharia", mostrar_artilharia]]:
		var b := Tema.botao(str(item[0]))
		b.pressed.connect(item[1])
		acoes.add_child(_expandir(b))
	coluna.add_child(acoes)

	var elenco_botao := Tema.botao("Elenco")
	elenco_botao.pressed.connect(mostrar_elenco)
	coluna.add_child(elenco_botao)
	var salvar := Tema.botao("Salvar agora")
	salvar.pressed.connect(func() -> void:
		SaveManager.salvar(carreira)
		_aviso("Carreira salva ✓"))
	coluna.add_child(salvar)
	var menu := Tema.botao("Menu inicial")
	menu.pressed.connect(mostrar_inicio)
	coluna.add_child(menu)


func _rotulo_jogar_rodada() -> String:
	if Temporada.proxima_partida(carreira).is_empty():
		return "▶ Simular até o fim da temporada"
	return "▶ Jogar rodada %d" % int(carreira["semana"])


func _jogar_rodada() -> void:
	# se o clube joga nesta semana, oferece assistir à partida 2D
	var proxima := Temporada.proxima_partida(carreira)
	var joga_nesta_semana: bool = not proxima.is_empty() and \
		int(proxima["rodada"]) == int(carreira["semana"])
	if joga_nesta_semana:
		_confirmar("Rodada %d" % int(carreira["semana"]),
			"Quer assistir à partida do seu clube em 2D ou simular direto?",
			func() -> void: _executar_rodada(true))
		# troca o rótulo do confirmar p/ deixar claro (overlay já montado)
		_ajustar_botoes_confirmar("Assistir ⚽", "Simular direto",
			func() -> void: _executar_rodada(false))
	else:
		_executar_rodada(false)


# O diálogo padrão é Confirmar/Cancelar; aqui os dois botões agem.
func _ajustar_botoes_confirmar(texto_ok: String, texto_cancelar: String,
		ao_cancelar: Callable) -> void:
	if _overlay == null:
		return
	var botoes: Array = []
	_coletar_botoes(_overlay, botoes)
	for b in botoes:
		if b.text == "Confirmar":
			b.text = texto_ok
		elif b.text == "Cancelar":
			b.text = texto_cancelar
			for conexao in b.pressed.get_connections():
				b.pressed.disconnect(conexao["callable"])
			b.pressed.connect(func() -> void:
				_fechar_overlay()
				ao_cancelar.call())


func _coletar_botoes(no: Node, lista: Array) -> void:
	if no is Button:
		lista.append(no)
	for filho in no.get_children():
		_coletar_botoes(filho, lista)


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
		if bool(carreira["temporadaEncerrada"]):
			mostrar_fim_temporada()
		else:
			mostrar_resultados())


# ---------- Resultados / tabela / artilharia ----------

func _linha_partida(partida: Dictionary) -> PanelContainer:
	var mandante := GeradorMundo.clube_do_mundo(carreira["mundo"], str(partida["mandanteId"]))
	var visitante := GeradorMundo.clube_do_mundo(carreira["mundo"], str(partida["visitanteId"]))
	var meu_jogo: bool = partida["mandanteId"] == carreira["clubeId"] or \
		partida["visitanteId"] == carreira["clubeId"]
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(
		Tema.CARTAO_CLARO if meu_jogo else Tema.CARTAO, 12,
		Tema.ACENTO if meu_jogo else Tema.BORDA))
	var linha := _linha(12)
	painel.add_child(linha)
	linha.add_child(Tema.Escudo.new(mandante, 36))
	var nome_m := Tema.rotulo(str(mandante.get("nome", "?")), 17, Tema.TEXTO)
	nome_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(_expandir(nome_m))
	var placar := "x"
	if int(partida["golsMandante"]) >= 0:
		placar = "%d x %d" % [int(partida["golsMandante"]), int(partida["golsVisitante"])]
	var rotulo_placar := Tema.titulo(placar, 19)
	rotulo_placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(rotulo_placar)
	var nome_v := Tema.rotulo(str(visitante.get("nome", "?")), 17, Tema.TEXTO)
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
			"Resultados — Rodada %d" % int(resultados[0]["rodada"]), 26))
		var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], str(clube["paisId"]))
		coluna.add_child(Tema.rotulo("Liga: " + str(pais.get("nome", ""))))
		for partida in resultados:
			coluna.add_child(_linha_partida(partida))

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
			coluna.add_child(Tema.rotulo("Rodada %d" % int(proximas[i]["rodada"]), 15))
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

	var cabecalho := _linha(6)
	cabecalho.add_child(_celula("#", 0.5, true))
	cabecalho.add_child(_celula("Clube", 3.4, true))
	for titulo_coluna in ["P", "J", "V", "E", "D", "GP", "GC", "SG"]:
		cabecalho.add_child(_celula(titulo_coluna, 0.7, true))
	coluna.add_child(cabecalho)

	var tab := Temporada.tabela(carreira, str(clube["paisId"]))
	for i in tab.size():
		var linha_tab: Dictionary = tab[i]
		var clube_linha := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(linha_tab["clubeId"]))
		var meu: bool = linha_tab["clubeId"] == carreira["clubeId"]
		var painel := PanelContainer.new()
		painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(
			Tema.CARTAO_CLARO if meu else Tema.CARTAO, 10,
			Tema.ACENTO if meu else Tema.BORDA))
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(i + 1), 0.5, meu))
		linha.add_child(Tema.Escudo.new(clube_linha, 30))
		linha.add_child(_celula(str(clube_linha.get("nome", "?")), 3.4, meu, false))
		for chave in ["pontos", "jogos", "vitorias", "empates", "derrotas",
				"golsPro", "golsContra", "saldo"]:
			linha.add_child(_celula(str(int(linha_tab[chave])), 0.7, meu))


func _celula(texto: String, peso: float, negrito: bool = false,
		centralizar: bool = true) -> Label:
	var l := Tema.rotulo(texto, 16, Tema.TEXTO if negrito else Tema.TEXTO_SUAVE, negrito)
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
	var cabecalho := _linha(6)
	cabecalho.add_child(_celula("#", 0.5, true))
	cabecalho.add_child(_celula("Jogador", 3.2, true, false))
	cabecalho.add_child(_celula("Clube", 2.2, true, false))
	for titulo_coluna in ["J", "G", "A"]:
		cabecalho.add_child(_celula(titulo_coluna, 0.7, true))
	coluna.add_child(cabecalho)
	for i in mini(25, lista.size()):
		var jogador: Dictionary = lista[i]["jogador"]
		var stats: Dictionary = lista[i]["stats"]
		var clube_jogador := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(jogador["clubeId"]))
		var meu: bool = jogador["clubeId"] == carreira["clubeId"]
		var painel := PanelContainer.new()
		painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(
			Tema.CARTAO_CLARO if meu else Tema.CARTAO, 10,
			Tema.ACENTO if meu else Tema.BORDA))
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(i + 1), 0.5, meu))
		linha.add_child(_celula(str(jogador["nome"]), 3.2, meu, false))
		linha.add_child(_celula(str(clube_jogador.get("nome", "?")), 2.2, meu, false))
		linha.add_child(_celula(str(int(stats["jogos"])), 0.7, meu))
		linha.add_child(_celula(str(int(stats["gols"])), 0.7, true))
		linha.add_child(_celula(str(int(stats["assistencias"])), 0.7, meu))


# ---------- Fim de temporada ----------

func mostrar_fim_temporada() -> void:
	var clube := _meu_clube()
	if clube.is_empty():
		mostrar_inicio()
		return
	var coluna := _nova_tela()
	coluna.add_child(_botao_voltar(mostrar_carreira))
	var resumo := Temporada.resumo_fim(carreira)
	coluna.add_child(Tema.titulo("Fim da temporada %d 🏆" % int(resumo["temporada"]), 28))

	var campeao := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(resumo["campeaoLigaId"]))
	if not campeao.is_empty():
		var painel := Tema.cartao()
		coluna.add_child(painel)
		var linha := _linha(14)
		painel.add_child(linha)
		linha.add_child(Tema.Escudo.new(campeao, 64))
		var textos := VBoxContainer.new()
		textos.add_child(Tema.rotulo("Campeão da sua liga", 15))
		textos.add_child(Tema.titulo(str(campeao["nome"]), 24))
		linha.add_child(textos)

	var painel_resumo := Tema.cartao()
	coluna.add_child(painel_resumo)
	var textos_resumo := VBoxContainer.new()
	textos_resumo.add_theme_constant_override("separation", 6)
	painel_resumo.add_child(textos_resumo)
	textos_resumo.add_child(Tema.rotulo("Sua posição: %dº de %d" % [
		int(resumo["posicaoJogador"]), int(resumo["totalClubesLiga"])], 18, Tema.TEXTO))
	var artilharia := Temporada.artilharia(carreira, str(clube["paisId"]))
	if not artilharia.is_empty():
		var artilheiro: Dictionary = artilharia[0]
		textos_resumo.add_child(Tema.rotulo("Artilheiro da liga: %s (%d gols)" % [
			str(artilheiro["jogador"]["nome"]), int(artilheiro["stats"]["gols"])],
			18, Tema.TEXTO))
	textos_resumo.add_child(Tema.rotulo("Prêmio pela posição: " +
		Tema.formatar_dinheiro(float(resumo["premio"])), 18, Tema.ACENTO, true))

	var nova := Tema.botao(
		"Iniciar temporada %d" % (int(carreira["temporada"]) + 1), true)
	nova.pressed.connect(func() -> void:
		Temporada.iniciar_nova_temporada(carreira)
		SaveManager.salvar(carreira)
		mostrar_carreira())
	coluna.add_child(nova)
	var tabela_botao := Tema.botao("Ver tabela final")
	tabela_botao.pressed.connect(mostrar_tabela)
	coluna.add_child(tabela_botao)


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
		["G/A", "", 1.0],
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
					_ordem_crescente = chave in ["posicao", "nome", "idade"]
				mostrar_elenco())
		cabecalho.add_child(b)
	coluna.add_child(cabecalho)

	var elenco := _elenco_ordenado(
		GeradorMundo.elenco_do_mundo(carreira["mundo"], str(clube["id"])))
	for jogador in elenco:
		var stats: Dictionary = carreira["stats"].get(jogador["id"],
			{"jogos": 0, "gols": 0, "assistencias": 0})
		var painel := PanelContainer.new()
		painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(Tema.CARTAO, 10))
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		var selo_pos := Tema.selo(str(jogador["posicao"]),
			Tema.cor_posicao(str(jogador["posicao"])))
		selo_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selo_pos.size_flags_stretch_ratio = 0.9
		linha.add_child(selo_pos)
		linha.add_child(_celula(str(jogador["nome"]), 3.2, true, false))
		linha.add_child(_celula(str(int(jogador["idade"])), 0.9))
		linha.add_child(_celula(str(int(jogador["ger"])), 0.9, true))
		linha.add_child(_celula(str(int(jogador["potencial"])), 0.9))
		linha.add_child(_celula(Tema.formatar_dinheiro(float(jogador["valor"])), 1.3))
		linha.add_child(_celula("%d/%d" % [int(stats["gols"]),
			int(stats["assistencias"])], 1.0))
		# linha inteira clicável
		var botao_linha := Button.new()
		botao_linha.flat = true
		botao_linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		botao_linha.focus_mode = Control.FOCUS_NONE
		var jogador_ref: Dictionary = jogador
		botao_linha.pressed.connect(func() -> void:
			_mostrar_ficha(jogador_ref, clube))
		painel.add_child(botao_linha)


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
	painel.custom_minimum_size = Vector2(560, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)

	var cabecalho := _linha(12)
	cabecalho.add_child(Tema.selo(str(jogador["posicao"]),
		Tema.cor_posicao(str(jogador["posicao"])), Tema.ACENTO_TEXTO, 18))
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_child(Tema.titulo(str(jogador["nome"]), 25))
	textos.add_child(Tema.rotulo("%s · %s" % [
		str(GeradorMundo.NOMES_POSICAO.get(jogador["posicao"], "")),
		str(clube["nome"])]))
	cabecalho.add_child(textos)
	var selo_ger := Tema.selo(str(int(jogador["ger"])),
		Tema.cor_ger(int(jogador["ger"])), Tema.ACENTO_TEXTO, 22)
	cabecalho.add_child(selo_ger)
	coluna.add_child(cabecalho)

	var stats: Dictionary = carreira["stats"].get(jogador["id"],
		{"jogos": 0, "gols": 0, "assistencias": 0})
	var fatos := _linha(10)
	for fato in [["Idade", str(int(jogador["idade"])) + " anos"],
			["Potencial", str(int(jogador["potencial"]))],
			["Valor", Tema.formatar_dinheiro(float(jogador["valor"]))],
			["Temporada", "%dJ · %dG · %dA" % [int(stats["jogos"]),
				int(stats["gols"]), int(stats["assistencias"])]]]:
		var caixa := VBoxContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa.add_child(Tema.rotulo(str(fato[0]), 13))
		caixa.add_child(Tema.titulo(str(fato[1]), 18))
		fatos.add_child(caixa)
	coluna.add_child(fatos)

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
			Tema.estilo_caixa(Color("0d2417"), 6, Tema.BORDA))
		barra.add_theme_stylebox_override("fill",
			Tema.estilo_caixa(Tema.cor_ger(valor), 6, Tema.cor_ger(valor)))
		linha_attr.add_child(barra)
		var rotulo_valor := Tema.rotulo(str(valor), 16, Tema.TEXTO, true)
		rotulo_valor.custom_minimum_size = Vector2(40, 0)
		rotulo_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha_attr.add_child(rotulo_valor)
		coluna.add_child(linha_attr)

	var fechar := Tema.botao("Fechar", true)
	fechar.pressed.connect(_fechar_overlay)
	coluna.add_child(fechar)
