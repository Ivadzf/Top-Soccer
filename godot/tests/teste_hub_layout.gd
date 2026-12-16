extends SceneTree

# Layout do hub em cartões, pré-jogo e pós-jogo (Lote 4.5) em viewport
# larga tipo celular: nada vazando na horizontal.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_hub_layout.gd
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
		_main.mostrar_carreira()
	if _quadros == 10 and _etapa == 0:
		_etapa = 1
		_confere_botoes_na_tela("hub")
		_screenshot("/tmp/hub.png")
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
