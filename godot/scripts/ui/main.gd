extends Control

# Top Soccer — telas de gestão (paridade Lotes 1+2 do Kotlin, visual novo).
# Uma tela por vez, construída em código sobre um ScrollContainer;
# transição suave por fade. A partida visual 2D entra como overlay.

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
var _temporada_transferencias: int = 0 # 0 = temporada atual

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

	var gestao_linha := _linha(12)
	var escalacao_botao := Tema.botao("Escalação", true)
	escalacao_botao.pressed.connect(mostrar_escalacao)
	gestao_linha.add_child(_expandir(escalacao_botao))
	var elenco_botao := Tema.botao("Elenco")
	elenco_botao.pressed.connect(mostrar_elenco)
	gestao_linha.add_child(_expandir(elenco_botao))
	coluna.add_child(gestao_linha)

	# mercado (Lote 4): janela, propostas e atalhos
	var janela_aberta := Mercado.janela_aberta(carreira)
	coluna.add_child(Tema.rotulo("💼 " + Mercado.texto_janela(carreira), 16,
		Tema.ACENTO if janela_aberta else Tema.TEXTO_SUAVE, janela_aberta))
	var propostas: Array = carreira.get("propostasRecebidas", [])
	if not propostas.is_empty():
		var botao_propostas := Tema.botao(
			"📩 %d proposta(s) recebida(s) — responder" % propostas.size(), true)
		botao_propostas.pressed.connect(mostrar_propostas)
		coluna.add_child(botao_propostas)
	var mercado_linha := _linha(12)
	var mercado_botao := Tema.botao("Mercado", true)
	mercado_botao.pressed.connect(mostrar_mercado)
	mercado_linha.add_child(_expandir(mercado_botao))
	var transferencias_botao := Tema.botao("Transferências")
	transferencias_botao.pressed.connect(mostrar_transferencias)
	mercado_linha.add_child(_expandir(transferencias_botao))
	coluna.add_child(mercado_linha)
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

	var resumo_mercado: Array = carreira.get("resumoMercadoSemana", [])
	if not resumo_mercado.is_empty():
		coluna.add_child(Tema.titulo("Mercado da semana", 21))
		for linha_mercado in resumo_mercado:
			coluna.add_child(Tema.rotulo(str(linha_mercado), 16, Tema.TEXTO))
		if not carreira.get("propostasRecebidas", []).is_empty():
			var responder := Tema.botao("📩 Responder propostas", true)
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
		var nome_exibido := str(jogador["nome"])
		if not Gestao.treino_de(carreira, str(jogador["id"])).is_empty():
			nome_exibido += "  🏋"
		if bool(jogador.get("aVenda", false)):
			nome_exibido += "  🏷"
		if Mercado.esta_emprestado(carreira, str(jogador["id"])):
			nome_exibido += "  ↩ emprestado"
		linha.add_child(_celula(nome_exibido, 3.2, true, false))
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
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.custom_minimum_size = Vector2(600, 540)
	painel.add_child(rolagem)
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
		{"jogos": 0, "gols": 0, "assistencias": 0})
	var fatos := _linha(10)
	for fato in [["Idade", str(int(jogador["idade"])) + " anos"],
			["Potencial", str(int(jogador["potencial"]))],
			["Valor", Tema.formatar_dinheiro(float(jogador["valor"]))],
			["Multa", Tema.formatar_dinheiro(Mercado.multa_de(jogador))],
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
		"GER do time %s · Defesa %s · Meio %s · Ataque %s" % [
			Tema.formatar_ger_medio(float(resumo["ger"])),
			Tema.formatar_ger_medio(float(resumo["defesa"])),
			Tema.formatar_ger_medio(float(resumo["meio"])),
			Tema.formatar_ger_medio(float(resumo["ataque"]))],
		18, Tema.TEXTO, true))
	if _titular_selecionado >= 0:
		var titulares := Gestao.titulares_escalados(carreira)
		var sel: Dictionary = titulares[_titular_selecionado]
		coluna.add_child(Tema.rotulo(
			"Selecionado: %s (%s). Toque num reserva p/ trocar, ou de novo nele p/ cancelar." % [
				str(sel["nome"]), str(sel["_posicaoEscalada"])],
			16, Tema.ACENTO, true))
	else:
		coluna.add_child(Tema.rotulo(
			"Toque num titular e depois num reserva p/ trocar. ⚠ = fora de posição (GER já com penalidade)."))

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
	var rolagem_reservas := ScrollContainer.new()
	rolagem_reservas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_reservas.custom_minimum_size = Vector2(0, 420)
	painel_reservas.add_child(rolagem_reservas)
	var coluna_reservas := VBoxContainer.new()
	coluna_reservas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna_reservas.add_theme_constant_override("separation", 6)
	rolagem_reservas.add_child(coluna_reservas)
	coluna_reservas.add_child(Tema.titulo("Reservas", 19))
	for reserva in Gestao.reservas(carreira):
		var b := Tema.botao("%s  %s · %d" % [
			str(reserva["posicao"]), str(reserva["nome"]), int(reserva["ger"])])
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
		_aviso("Escalação " + chave + " salva ✓")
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
			int(float(treino["progresso"]) * 100.0)], 15, Tema.ACENTO, true))
	else:
		coluna.add_child(Tema.rotulo(
			"Convertendo p/ %s · %d%% (estimativa %d semanas no total)" % [
				str(GeradorMundo.NOMES_POSICAO.get(treino["alvo"], treino["alvo"])),
				int(float(treino["progresso"])),
				Gestao.semanas_conversao(jogador, str(treino["alvo"]))],
			15, Tema.ACENTO, true))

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
	coluna.add_child(Tema.rotulo("💼 " + Mercado.texto_janela(carreira), 15,
		Tema.ACENTO if Mercado.janela_aberta(carreira) else Tema.TEXTO_SUAVE))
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
			"🏷 Retirar da venda" if a_venda else "🏷 Colocar à venda", a_venda)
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
		"★ Na minha lista" if observado else "☆ Observar", observado)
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
	slider.value_changed.connect(func(v: float) -> void:
		rotulo_oferta.text = "Oferta: " + Tema.formatar_dinheiro(v))
	linha_oferta.add_child(rotulo_oferta)
	linha_oferta.add_child(slider)
	coluna.add_child(linha_oferta)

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
		"💼 %s · Seu orçamento: %s" % [Mercado.texto_janela(carreira),
			Tema.formatar_dinheiro(float(carreira["orcamento"]))],
		16, Tema.ACENTO if janela_aberta else Tema.TEXTO_SUAVE, janela_aberta))
	if not carreira.get("propostasRecebidas", []).is_empty():
		var responder := Tema.botao("📩 %d proposta(s) recebida(s) — responder" %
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
	var botao_venda := Tema.botao("🏷 Só à venda",
		bool(_filtro_mercado.get("apenasAVenda", false)))
	botao_venda.pressed.connect(func() -> void:
		_filtro_mercado["apenasAVenda"] = \
			not bool(_filtro_mercado.get("apenasAVenda", false))
		_filtro_mercado["nome"] = campo_nome.text
		mostrar_mercado())
	linha_filtros2.add_child(_expandir(botao_venda))
	var botao_lista := Tema.botao("★ Minha lista",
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
	var cabecalho := _linha(6)
	cabecalho.add_child(_celula("Pos", 0.8, true))
	cabecalho.add_child(_celula("Nome · Clube", 3.6, true, false))
	cabecalho.add_child(_celula("Idade", 0.8, true))
	cabecalho.add_child(_celula("GER", 0.8, true))
	cabecalho.add_child(_celula("Pot", 0.8, true))
	cabecalho.add_child(_celula("Valor", 1.2, true))
	cabecalho.add_child(_celula("Multa", 1.2, true))
	coluna.add_child(cabecalho)
	for jogador in resultados:
		coluna.add_child(_linha_mercado(jogador))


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


func _linha_mercado(jogador: Dictionary) -> PanelContainer:
	var clube_jogador := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(jogador["clubeId"]))
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(Tema.CARTAO, 10))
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
		nome_exibido += "  🏷"
	if Mercado.esta_emprestado(carreira, str(jogador["id"])):
		nome_exibido += "  ↩ emprestado"
	if carreira.get("observados", []).has(str(jogador["id"])):
		nome_exibido += "  ★"
	linha.add_child(_celula(nome_exibido, 3.6, true, false))
	linha.add_child(_celula(str(int(jogador["idade"])), 0.8))
	linha.add_child(_celula(str(int(jogador["ger"])), 0.8, true))
	linha.add_child(_celula(str(int(jogador["potencial"])), 0.8))
	linha.add_child(_celula(Tema.formatar_dinheiro(float(jogador["valor"])), 1.2))
	linha.add_child(_celula(Tema.formatar_dinheiro(Mercado.multa_de(jogador)), 1.2))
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
	coluna.add_child(Tema.titulo("Propostas recebidas 📩", 26))
	coluna.add_child(Tema.rotulo("💼 " + Mercado.texto_janela(carreira)))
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
		coluna.add_child(_linha_transferencia(lista[i]))


func _linha_transferencia(item: Dictionary) -> PanelContainer:
	var meu: bool = str(item["deClubeId"]) == str(carreira["clubeId"]) or \
		str(item["paraClubeId"]) == str(carreira["clubeId"])
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(
		Tema.CARTAO_CLARO if meu else Tema.CARTAO, 10,
		Tema.ACENTO if meu else Tema.BORDA))
	var linha := _linha(8)
	painel.add_child(linha)
	linha.add_child(_celula("T%d S%d" % [int(item["temporada"]),
		int(item["semana"])], 0.9))
	var selo_pos := Tema.selo(str(item["posicao"]),
		Tema.cor_posicao(str(item["posicao"])))
	selo_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selo_pos.size_flags_stretch_ratio = 0.7
	linha.add_child(selo_pos)
	linha.add_child(_celula(str(item["jogadorNome"]), 2.4, true, false))
	linha.add_child(_celula("%s → %s" % [str(item["deClubeNome"]),
		str(item["paraClubeNome"])], 3.2, meu, false))
	linha.add_child(_celula(Tema.formatar_dinheiro(float(item["valor"])), 1.1, true))
	linha.add_child(_celula(str(ROTULOS_TIPO_TRANSFERENCIA.get(
		str(item["tipo"]), item["tipo"])), 1.6))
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
	var cabecalho := _linha(6)
	cabecalho.add_child(_celula("Clube", 3.2, true, false))
	for titulo_coluna in ["Entradas", "Saídas", "Gasto", "Recebido", "Saldo"]:
		cabecalho.add_child(_celula(titulo_coluna, 1.2, true))
	coluna.add_child(cabecalho)
	for linha_resumo in lista:
		var meu: bool = str(linha_resumo["clubeId"]) == str(carreira["clubeId"])
		var painel := PanelContainer.new()
		painel.add_theme_stylebox_override("panel", Tema.estilo_caixa(
			Tema.CARTAO_CLARO if meu else Tema.CARTAO, 10,
			Tema.ACENTO if meu else Tema.BORDA))
		coluna.add_child(painel)
		var linha := _linha(6)
		painel.add_child(linha)
		linha.add_child(_celula(str(linha_resumo["clubeNome"]), 3.2, meu, false))
		linha.add_child(_celula(str(int(linha_resumo["entradas"])), 1.2, meu))
		linha.add_child(_celula(str(int(linha_resumo["saidas"])), 1.2, meu))
		linha.add_child(_celula(
			Tema.formatar_dinheiro(float(linha_resumo["gasto"])), 1.2, meu))
		linha.add_child(_celula(
			Tema.formatar_dinheiro(float(linha_resumo["recebido"])), 1.2, meu))
		var saldo := float(linha_resumo["saldo"])
		var celula_saldo := _celula(Tema.formatar_dinheiro(absf(saldo)), 1.2, true)
		celula_saldo.text = ("+" if saldo > 0 else "−" if saldo < 0 else "") + \
			celula_saldo.text
		celula_saldo.add_theme_color_override("font_color",
			Tema.ACENTO if saldo > 0 else
			Tema.PERIGO if saldo < 0 else Tema.TEXTO_SUAVE)
		linha.add_child(celula_saldo)
