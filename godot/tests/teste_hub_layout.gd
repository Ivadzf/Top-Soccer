extends SceneTree

# Layout do hub (Lote 5, feedback do Davi): grade única alinhada de
# cartões maiores em rolagem horizontal por arrasto livre em qualquer
# parte da tela, sem rolagem vertical/barra visível, menu no
# cabeçalho, selos com regra, comparação com delta e escudos.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_hub_layout.gd
# Aspect do Davi: ... -- --res=2048x921 (screenshot /tmp/hub_davi.png)
# Com Xvfb (sem --headless) salva /tmp/hub.png, /tmp/pre_jogo.png e
# /tmp/pos_jogo.png.

var _falhas := 0
var _quadros := 0
var _main: Control
var _etapa := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _initialize() -> void:
	root.size = Vector2i(1600, 720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--res="):
			var partes := arg.trim_prefix("--res=").split("x")
			root.size = Vector2i(int(partes[0]), int(partes[1]))
	var cena: PackedScene = load("res://main.tscn")
	_main = cena.instantiate()
	root.add_child(_main)


func _coletar_botoes(no: Node, lista: Array) -> void:
	if no is Button:
		lista.append(no)
	for filho in no.get_children():
		_coletar_botoes(filho, lista)


func _coletar_rotulos(no: Node, lista: Array) -> void:
	if no is Label:
		lista.append((no as Label).text)
	for filho in no.get_children():
		_coletar_rotulos(filho, lista)


func _botao_com_texto(prefixo: String) -> Button:
	var botoes: Array = []
	_coletar_botoes(_main, botoes)
	for b in botoes:
		if (b as Button).text.begins_with(prefixo):
			return b
	return null


func _confere_hub() -> void:
	var viewport := root.get_visible_rect().size
	var rotulos: Array = []
	_coletar_rotulos(_main, rotulos)
	var tudo := " | ".join(rotulos)
	_confere(tudo.contains("PRÓXIMO JOGO"), "hub: próximo jogo em destaque")
	_confere(tudo.contains("Fecha esta semana"),
		"hub: contagem regressiva da janela (semana 15, janela 12-15)")
	_confere(tudo.contains("Desfalques"), "hub: lesão em aviso próprio")
	_confere(tudo.contains("Forma"), "hub: forma recente no topo")
	_confere(tudo.contains("Moral: Neutra"), "hub: selo Moral: Neutra")
	_confere(tudo.contains("TREINAMENTO"), "hub: cartão de treinamento")
	_confere(tudo.contains("PRÊMIOS & ESTATÍSTICAS"),
		"hub: cartão de prêmios do Lote 5")
	_confere(tudo.contains("OLHEIROS") and tudo.contains("ACADEMIA"),
		"hub: cartões Olheiros e Academia do Lote 6")
	_confere(tudo.contains("Nível do treinamento") and
		tudo.contains("/20"), "hub: nível de treinamento x/20 no cartão")
	_confere(not tudo.contains("Atenção") and
		not tudo.contains("Urgente"),
		"hub: sem redundância de alerta (Atenção/Urgente)")
	_confere(tudo.contains("você") and tudo.contains("adversário"),
		"hub: legenda da comparação (verde=você, cinza=adversário)")
	_confere(tudo.contains("Energia dos titulares"),
		"hub: energia rotulada (titulares)")
	_confere(tudo.contains("Energia do elenco"),
		"hub: energia rotulada (elenco)")
	_confere(tudo.contains("Focos ativos") and tudo.contains("0/5"),
		"hub: focos ativos com valor 0/5")
	_confere(tudo.contains("▲") or tudo.contains("▼") or
		tudo.contains("— "),
		"hub: delta da comparação com seta")
	_confere(tudo.contains("Propostas esperando") and
		tudo.contains("Observados / seus à venda"),
		"hub: mercado preenchido (sem vazio no fundo)")
	_confere(tudo.contains("Sem notícias ainda."),
		"hub: notícias vazia em linha estreita")
	var jogos_calendario := 0
	for texto in rotulos:
		if str(texto).begins_with("S") and str(texto).length() <= 3 and \
				str(texto).substr(1).is_valid_int():
			jogos_calendario += 1
	_confere(jogos_calendario == 5,
		"hub: calendário com 5 jogos seguintes (veio " +
		str(jogos_calendario) + ")")
	_confere(not tudo.contains("Salvar agora") and
		not tudo.contains("Menu inicial"),
		"hub: salvar/menu saíram do rodapé")
	var jogar := _botao_com_texto("▶ Jogar")
	_confere(jogar != null and jogar.get_global_rect().size.y >= 52.0,
		"hub: botão Jogar rodada grande (hierarquia)")
	_confere(jogar != null and
		jogar.get_global_rect().end.y <= viewport.y + 1.0 and
		jogar.get_global_rect().position.x >= -1.0 and
		jogar.get_global_rect().end.x <= viewport.x + 1.0,
		"hub: Jogar rodada visível sem rolar")
	_confere(_botao_com_texto("Buscar jogadores") != null and
		_botao_com_texto("Propostas e histórico") != null,
		"hub: mercado renomeado (buscar/propostas e histórico)")
	var botoes: Array = []
	_coletar_botoes(_main, botoes)
	var cortados := 0
	for b in botoes:
		var r: Rect2 = (b as Control).get_global_rect()
		if r.end.y > viewport.y + 1.0 or r.position.y < -1.0:
			cortados += 1
			printerr("  cortado (y): ", (b as Button).text, " ", r)
	_confere(cortados == 0, "hub: nada cortado na base (sem rolagem vertical)")
	var rolagem: ScrollContainer = _main._hub_rolagem
	_confere(rolagem != null, "hub: rolagem horizontal presente")
	if rolagem != null:
		_confere(rolagem.vertical_scroll_mode ==
			ScrollContainer.SCROLL_MODE_DISABLED,
			"hub: rolagem vertical desligada")
		_confere(rolagem.horizontal_scroll_mode ==
			ScrollContainer.SCROLL_MODE_SHOW_NEVER,
			"hub: sem barra de rolagem visível")
		var grade: VBoxContainer = rolagem.get_child(0)
		_confere(grade.get_child_count() == 2,
			"hub: duas faixas de cartões")
		var faixa1: HBoxContainer = grade.get_child(0)
		var faixa2: HBoxContainer = grade.get_child(1)
		_confere(faixa1.get_child_count() == 5 and
			faixa2.get_child_count() == 5,
			"hub: 10 cartões (5 por faixa, com Olheiros/Academia)")
		var larguras := {}
		for cartao in faixa1.get_children() + faixa2.get_children():
			larguras[int((cartao as Control).custom_minimum_size.x)] = true
		_confere(larguras.size() >= 4,
			"hub: cartões com tamanhos variados pela importância")
		_confere((faixa1.get_child(0) as Control).custom_minimum_size.x >
			(faixa1.get_child(2) as Control).custom_minimum_size.x,
			"hub: Próximo jogo maior que secundários")
		_confere(grade.size.x > viewport.x,
			"hub: cartões maiores que a tela (arrastar revela) grade=" +
			str(int(grade.size.x)) + " tela=" + str(int(viewport.x)))


func _confere_arrasto() -> void:
	var rolagem: ScrollContainer = _main._hub_rolagem
	if rolagem == null:
		_confere(false, "arrasto: rolagem presente")
		return
	var jogar := _botao_com_texto("▶ Jogar")
	var centro := jogar.get_global_rect().get_center()
	var semana_antes := int(_main.carreira["semana"])
	var toque := InputEventScreenTouch.new()
	toque.position = centro
	toque.pressed = true
	_main._input(toque)
	for passo in [60.0, 160.0, 300.0]:
		var arrasto := InputEventScreenDrag.new()
		arrasto.position = centro + Vector2(-passo, 4)
		_main._input(arrasto)
	_confere(rolagem.scroll_horizontal > 150,
		"arrasto: hub rolou p/ o lado (scroll=" +
		str(rolagem.scroll_horizontal) + ")")
	var soltar := InputEventScreenTouch.new()
	soltar.position = centro + Vector2(-300, 4)
	soltar.pressed = false
	_main._input(soltar)
	_confere(int(_main.carreira["semana"]) == semana_antes,
		"arrasto: não disparou clique no botão")
	var rotulos: Array = []
	_coletar_rotulos(_main, rotulos)
	_confere(" | ".join(rotulos).contains("PRÓXIMO JOGO"),
		"arrasto: continua no hub (pré-jogo não abriu)")
	rolagem.scroll_horizontal = 0


func _screenshot(caminho: String) -> void:
	if DisplayServer.get_name() != "headless":
		var imagem := root.get_texture().get_image()
		imagem.save_png(caminho)
		print("screenshot salvo em ", caminho, " ", imagem.get_size())


func _process(_delta: float) -> bool:
	_quadros += 1
	if _quadros == 3:
		var mundo := GeradorMundo.gerar_mundo()
		_main.carreira = Carreiras.criar(mundo, "BRA-1", 1)
		_main.carreira["seedCarreira"] = "teste-hub-layout"
		var elenco := GeradorMundo.elenco_do_mundo(
			_main.carreira["mundo"], "BRA-1")
		elenco[9]["lesaoSemanas"] = 3
		for j in elenco:
			j["energia"] = 62
		_main.carreira["semana"] = 15
		_main.carreira["propostasRecebidas"] = [{}, {}, {}]
		_main.carreira["noticias"] = []
		_main.carreira["eventosSemana"] = []
		var placares := [[2, 1], [1, 1], [0, 2]]
		var idx := 0
		for partida in _main.carreira["partidas"]:
			if idx >= placares.size():
				break
			if partida["mandanteId"] == "BRA-1" or \
					partida["visitanteId"] == "BRA-1":
				var meu_em_casa: bool = partida["mandanteId"] == "BRA-1"
				partida["golsMandante"] = placares[idx][0] if meu_em_casa \
					else placares[idx][1]
				partida["golsVisitante"] = placares[idx][1] if meu_em_casa \
					else placares[idx][0]
				idx += 1
		_main.mostrar_carreira()
	if _quadros == 10 and _etapa == 0:
		_etapa = 1
		_confere_hub()
		_confere_arrasto()
		_screenshot("/tmp/hub_davi.png" if root.size.x > 1600 else "/tmp/hub.png")
		if _main._hub_rolagem != null:
			_main._hub_rolagem.scroll_horizontal = 950
	if _quadros == 12 and _etapa == 1:
		_screenshot("/tmp/hub_arrastado.png")
		if _main._hub_rolagem != null:
			_main._hub_rolagem.scroll_horizontal = 0
		_main._abrir_menu_hub()
	if _quadros == 14 and _etapa == 1:
		_etapa = 2
		_confere(_botao_com_texto("Salvar agora") != null and
			_botao_com_texto("Menu inicial") != null,
			"menu: salvar e menu inicial no menu do cabeçalho")
		_screenshot("/tmp/hub_menu.png")
		_main._fechar_overlay()
		_main.mostrar_pre_jogo()
	if _quadros == 20 and _etapa == 2:
		_etapa = 3
		var viewport_pre := root.get_visible_rect().size
		for texto_botao in ["Jogar", "Pular", "Ajustar escalação"]:
			var b_pre := _botao_com_texto(texto_botao)
			if texto_botao == "Jogar" and b_pre != null and b_pre.text != "Jogar":
				var botoes_pre: Array = []
				_coletar_botoes(_main, botoes_pre)
				for bb in botoes_pre:
					if (bb as Button).text == "Jogar":
						b_pre = bb
			_confere(b_pre != null and
				b_pre.get_global_rect().position.y < 140.0 and
				b_pre.get_global_rect().end.y <= viewport_pre.y and
				b_pre.get_global_rect().end.x <= viewport_pre.x + 1.0,
				"pré-jogo: botão " + texto_botao +
				" fixo no topo, visível sem rolar")
		_screenshot("/tmp/pre_jogo.png")
		# joga a semana do próximo jogo do usuário (pode ser copa/
		# continental no calendário de 26 semanas)
		var prox := Temporada.proxima_partida(_main.carreira)
		if not prox.is_empty():
			_main.carreira["semana"] = int(prox["rodada"])
		Temporada.jogar_semana(_main.carreira)
		_main.mostrar_pos_jogo()
	if _quadros < 28:
		return false
	_screenshot("/tmp/pos_jogo.png")
	_confere(not _main.carreira["ultimoPosJogo"].is_empty(),
		"pós-jogo com dados da partida")
	_confere(not _main.carreira["ultimoPosJogo"].get("mvp", {}).is_empty(),
		"pós-jogo com craque do jogo (MVP)")
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT DO HUB PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout do hub falharam")
	quit(1 if _falhas > 0 else 0)
	return true
