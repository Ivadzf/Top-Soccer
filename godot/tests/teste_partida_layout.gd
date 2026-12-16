extends SceneTree

# Regressão do bug da partida 2D no celular (2026-12-16): campo/botões
# não apareciam, só o HUD superior cortado. Instancia a Partida2D como o
# main.gd faz, em viewport larga, e confere os retângulos.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_partida_layout.gd

var _falhas := 0
var _quadros := 0
var _partida: Partida2D


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _initialize() -> void:
	root.size = Vector2i(1600, 720) # aspect largo tipo celular 2048x921
	var mundo := GeradorMundo.gerar_mundo()
	var carreira := Carreiras.criar(mundo, "BRA-1", 1)
	var resultado := Temporada.jogar_semana(carreira)
	var detalhe: Dictionary = resultado["detalhe_usuario"]
	# pai igual ao Main: Control full rect na raiz
	var pai := Control.new()
	pai.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(pai)
	_partida = Partida2D.new()
	_partida.configurar(detalhe, carreira)
	pai.add_child(_partida)


func _process(_delta: float) -> bool:
	_quadros += 1
	if _quadros < 5:
		return false
	var viewport := root.get_visible_rect().size
	print("pai.size=", _partida.get_parent().size, " anchors=", _partida.anchor_right, ",", _partida.anchor_bottom, " offsets=", _partida.offset_left, ",", _partida.offset_top, ",", _partida.offset_right, ",", _partida.offset_bottom)
	print("viewport=", viewport, " partida.size=", _partida.size,
		" partida.pos=", _partida.position)
	_confere(_partida.size.x >= viewport.x - 1.0, "Partida2D cobre a largura")
	_confere(_partida.size.y >= viewport.y - 1.0, "Partida2D cobre a altura")
	var campo: Rect2 = _partida._retangulo_campo()
	print("campo=", campo)
	_confere(campo.size.x > viewport.x * 0.8, "campo largo")
	_confere(campo.size.y > viewport.y * 0.5, "campo alto")
	_confere(campo.position.x >= 0.0 and campo.end.x <= viewport.x + 1.0,
		"campo dentro da viewport (x)")
	_confere(campo.position.y >= 0.0 and campo.end.y <= viewport.y + 1.0,
		"campo dentro da viewport (y)")
	for filho in _partida.get_children():
		if filho is Control:
			var r: Rect2 = (filho as Control).get_global_rect()
			print("filho ", filho.get_class(), " rect=", r)
			_confere(r.position.x >= -1.0 and r.end.x <= viewport.x + 1.0,
				"HUD dentro da tela (x): " + filho.get_class())
			_confere(r.position.y >= -1.0 and r.end.y <= viewport.y + 1.0,
				"HUD dentro da tela (y): " + filho.get_class())
	if DisplayServer.get_name() != "headless":
		var imagem := root.get_texture().get_image()
		imagem.save_png("/tmp/partida.png")
		print("screenshot salvo em /tmp/partida.png ", imagem.get_size())
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout falharam")
	quit(1 if _falhas > 0 else 0)
	return true
