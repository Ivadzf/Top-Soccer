extends SceneTree

# Layout das telas do Lote 5 (estatísticas, prêmios, histórico,
# coeficientes, troféus, cerimônia) em viewport larga tipo celular:
# nada vazando na horizontal. Com Xvfb salva screenshots em /tmp.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_premios_layout.gd
# Aspect do Davi: ... -- --res=2048x921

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


func _confere_tela(nome: String, esperado: String) -> void:
	var viewport := root.get_visible_rect().size
	var rotulos: Array = []
	_coletar_rotulos(_main, rotulos)
	_confere(" | ".join(rotulos).contains(esperado),
		nome + ": mostra '" + esperado + "'")
	var botoes: Array = []
	_coletar_botoes(_main, botoes)
	var fora := 0
	for b in botoes:
		var r: Rect2 = (b as Control).get_global_rect()
		if r.position.x < -1.0 or r.end.x > viewport.x + 1.0:
			# linhas de tabela rolam na vertical; horizontal nunca vaza
			if r.size.x <= viewport.x:
				fora += 1
				printerr("  fora (x): ", (b as Button).text.left(40), " ", r)
	_confere(fora == 0, nome + ": botões dentro da largura")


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
		_main.carreira["seedCarreira"] = "teste-premios-layout"
		var guard := 0
		while not bool(_main.carreira["temporadaEncerrada"]) and guard < 60:
			Temporada.jogar_semana(_main.carreira)
			guard += 1
		_main.mostrar_fim_temporada()
	if _quadros == 10 and _etapa == 0:
		_etapa = 1
		_confere_tela("cerimônia", "Cerimônia de prêmios")
		_screenshot("/tmp/cerimonia.png")
		_main.mostrar_premios()
	if _quadros == 16 and _etapa == 1:
		_etapa = 2
		_confere_tela("prêmios", "Seleção do campeonato")
		_screenshot("/tmp/premios.png")
		_main.mostrar_estatisticas()
	if _quadros == 22 and _etapa == 2:
		_etapa = 3
		_confere_tela("estatísticas", "ARTILHEIRO")
		_screenshot("/tmp/estatisticas.png")
		_main.mostrar_coeficientes()
	if _quadros == 28 and _etapa == 3:
		_etapa = 4
		_confere_tela("coeficientes", "Coeficientes de países")
		_screenshot("/tmp/coeficientes.png")
		_main.mostrar_historico_premios()
	if _quadros == 34 and _etapa == 4:
		_etapa = 5
		_confere_tela("histórico", "Premiações históricas")
		_screenshot("/tmp/historico_premios.png")
		_main.mostrar_trofeus()
	if _quadros < 42:
		return false
	_confere_tela("troféus", "Sala de troféus")
	_screenshot("/tmp/trofeus.png")
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT DO LOTE 5 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout do Lote 5 falharam")
	quit(1 if _falhas > 0 else 0)
	return true
