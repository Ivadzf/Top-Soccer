extends SceneTree

# Layout do hub (polimento 0.6.1: duas faixas esquerda→direita,
# hierarquia, selos, forma, comparação por setor), pré-jogo e pós-jogo
# em viewport larga tipo celular: nada vazando na horizontal e o hub
# cabendo na altura sem rolagem longa.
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


func _confere_botoes_na_tela(rotulo: String, minimo: int = 5) -> void:
	var viewport := root.get_visible_rect().size
	var botoes: Array = []
	_coletar_botoes(_main, botoes)
	_confere(botoes.size() >= minimo, rotulo + ": botões presentes (" +
		str(botoes.size()) + ")")
	var fora := 0
	for b in botoes:
		var r: Rect2 = (b as Control).get_global_rect()
		if r.position.x < -1.0 or r.end.x > viewport.x + 1.0:
			fora += 1
			printerr("  fora (x): ", (b as Button).text, " ", r)
	_confere(fora == 0, rotulo + ": nenhum botão vazando na horizontal")



func _coletar_rotulos(no: Node, lista: Array) -> void:
	if no is Label:
		lista.append((no as Label).text)
	for filho in no.get_children():
		_coletar_rotulos(filho, lista)


func _confere_hub_polido() -> void:
	var rotulos: Array = []
	_coletar_rotulos(_main, rotulos)
	var tudo := " | ".join(rotulos)
	_confere(tudo.contains("PRÓXIMO JOGO"), "hub: próximo jogo em destaque")
	_confere(tudo.contains("Fecha esta semana"),
		"hub: contagem regressiva da janela (semana 4)")
	_confere(tudo.contains("Desfalques"), "hub: lesão em aviso próprio")
	_confere(tudo.contains("Forma"), "hub: forma recente no topo")
	_confere(tudo.contains("TREINAMENTO"), "hub: cartão de treinamento")
	var botoes: Array = []
	_coletar_botoes(_main, botoes)
	var jogar: Button = null
	var menu: Button = null
	for b in botoes:
		if (b as Button).text.begins_with("▶ Jogar"):
			jogar = b
		if (b as Button).text == "Menu inicial":
			menu = b
	_confere(jogar != null and jogar.get_global_rect().size.y >= 56.0,
		"hub: botão Jogar rodada grande (hierarquia)")
	_confere(jogar != null and
		jogar.get_global_rect().end.y <= root.get_visible_rect().size.y + 1.0,
		"hub: Jogar rodada visível sem rolar")
	_confere(menu != null and
		menu.get_global_rect().end.y <= root.get_visible_rect().size.y + 24.0,
		"hub: rodapé cabe na tela (sem rolagem longa) fim=" +
		(str(menu.get_global_rect().end.y) if menu != null else "?") +
		" altura=" + str(root.get_visible_rect().size.y))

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
		# cansaço/lesão de mentira p/ o hub mostrar energia e desfalque
		var elenco := GeradorMundo.elenco_do_mundo(
			_main.carreira["mundo"], "BRA-1")
		elenco[9]["lesaoSemanas"] = 3
		for j in elenco:
			j["energia"] = 62
		# cenário do print do Davi: semana 4 (janela fechando),
		# 3 propostas esperando, forma recente e foco de treino
		_main.carreira["semana"] = 4
		_main.carreira["propostasRecebidas"] = [{}, {}, {}]
		_main.carreira["treinos"] = {str(elenco[0]["id"]): {
			"tipo": "atributo", "alvo": "CHUT", "progresso": 0.4, "ganhos": 0}}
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
		_confere_botoes_na_tela("hub")
		_confere_hub_polido()
		_screenshot("/tmp/hub_davi.png" if root.size.x > 1600 else "/tmp/hub.png")
		_main.mostrar_pre_jogo()
	if _quadros == 18 and _etapa == 1:
		_etapa = 2
		_confere_botoes_na_tela("pré-jogo", 4)
		_screenshot("/tmp/pre_jogo.png")
		Temporada.jogar_semana(_main.carreira)
		_main.mostrar_pos_jogo()
	if _quadros < 26:
		return false
	_confere_botoes_na_tela("pós-jogo", 4)
	_screenshot("/tmp/pos_jogo.png")
	_confere(not _main.carreira["ultimoPosJogo"].is_empty(),
		"pós-jogo com dados da partida")
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT DO HUB PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout do hub falharam")
	quit(1 if _falhas > 0 else 0)
	return true
