extends SceneTree

# Layout das telas de mercado e transferências (Lote 4) em viewport
# larga tipo celular: filtros e linhas dentro da tela.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_mercado_layout.gd
# Com Xvfb (sem --headless) também salva screenshots em /tmp/mercado.png
# e /tmp/transferencias.png.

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


func _confere_botoes_na_tela(rotulo: String) -> void:
	var viewport := root.get_visible_rect().size
	var botoes: Array = []
	_coletar_botoes(_main, botoes)
	_confere(botoes.size() >= 5, rotulo + ": botões presentes (" +
		str(botoes.size()) + ")")
	var fora := 0
	for b in botoes:
		var r: Rect2 = (b as Control).get_global_rect()
		# linhas clicáveis da lista podem rolar p/ baixo da dobra;
		# o que não pode é vazar na horizontal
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
		# joga 2 rodadas na janela p/ o histórico ter movimentação
		Temporada.jogar_semana(_main.carreira)
		Temporada.jogar_semana(_main.carreira)
		_main.mostrar_mercado()
	if _quadros == 10 and _etapa == 0:
		_etapa = 1
		_confere_botoes_na_tela("mercado")
		_screenshot("/tmp/mercado.png")
		_main.mostrar_transferencias()
	if _quadros < 18:
		return false
	_confere_botoes_na_tela("transferências")
	_screenshot("/tmp/transferencias.png")
	_confere(Mercado.historico(_main.carreira, "todas", 2026).size() > 0,
		"histórico com movimentação p/ exibir")
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT DO MERCADO PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout do mercado falharam")
	quit(1 if _falhas > 0 else 0)
	return true
