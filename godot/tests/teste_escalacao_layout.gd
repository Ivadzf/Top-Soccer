extends SceneTree

# Layout da tela de escalação (Lote 3) em viewport larga tipo celular:
# campo tático visível, 11 chips dentro da tela, reservas ao lado.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_escalacao_layout.gd
# Com Xvfb (sem --headless) também salva screenshot em /tmp/escalacao.png.

var _falhas := 0
var _quadros := 0
var _main: Control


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
	# carreira é atribuída no quadro 3: o _ready do Main abre a tela
	# inicial e limpa a carreira se atribuída antes


func _coletar(no: Node, tipo: String, lista: Array) -> void:
	if no.get_class() == tipo or (tipo == "CampoTatico" and no is CampoTatico):
		lista.append(no)
	for filho in no.get_children():
		_coletar(filho, tipo, lista)


func _process(_delta: float) -> bool:
	_quadros += 1
	if _quadros == 3:
		var mundo := GeradorMundo.gerar_mundo()
		_main.carreira = Carreiras.criar(mundo, "BRA-1", 1)
		_main.mostrar_escalacao()
	if _quadros < 10:
		return false
	var viewport := root.get_visible_rect().size
	var campos: Array = []
	_coletar(_main, "CampoTatico", campos)
	_confere(campos.size() == 1, "um campo tático na tela")
	if campos.size() == 1:
		var campo: CampoTatico = campos[0]
		var rect := campo.get_global_rect()
		print("viewport=", viewport, " campo=", rect)
		_confere(rect.size.x > viewport.x * 0.45, "campo largo")
		_confere(rect.size.y >= 400.0, "campo alto (>=420 de projeto)")
		_confere(rect.position.x >= -1.0 and rect.end.x <= viewport.x + 1.0,
			"campo dentro da viewport (x)")
		var chips := 0
		for filho in campo.get_children():
			if filho is Button:
				chips += 1
				var r: Rect2 = (filho as Control).get_global_rect()
				_confere(r.position.x >= -1.0 and r.end.x <= viewport.x + 1.0,
					"chip dentro da tela (x): " + (filho as Button).text.split("\n")[0])
				_confere(r.position.y >= -1.0,
					"chip dentro da tela (y): " + (filho as Button).text.split("\n")[0])
		_confere(chips == 11, "11 chips de titulares")
	# screenshot quando há renderização de verdade (Xvfb)
	if DisplayServer.get_name() != "headless":
		var imagem := root.get_texture().get_image()
		imagem.save_png("/tmp/escalacao.png")
		print("screenshot salvo em /tmp/escalacao.png ", imagem.get_size())
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT DA ESCALAÇÃO PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout da escalação falharam")
	quit(1 if _falhas > 0 else 0)
	return true
