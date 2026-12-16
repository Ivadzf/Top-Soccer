extends SceneTree

# Layout da tela de escalação (Lote 3) em viewport larga tipo celular:
# campo tático visível, 11 chips dentro da tela, reservas ao lado.
# Rodar: godot --headless --resolution 1600x720 -s tests/teste_escalacao_layout.gd
# Aspect do Davi: ... -- --res=2048x921
# Com Xvfb (sem --headless) também salva screenshot em /tmp/escalacao.png.

var _falhas := 0
var _quadros := 0
var _main: Control
var _etapa := 0
var _aplicar_b: Button
var _rolagem: ScrollContainer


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
	if _quadros == 8 and _etapa == 0 and \
			DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/escalacao.png")
	if _quadros == 10 and _etapa == 0:
		# encolhe a área visível (viewport headless é alta demais e o
		# conteúdo caberia inteiro) e espera o layout assentar
		_etapa = 1
		var rolagens0: Array = []
		_coletar(_main, "ScrollContainer", rolagens0)
		if rolagens0.size() == 1:
			var sc0 := rolagens0[0] as ScrollContainer
			sc0.custom_minimum_size = Vector2(0, 400)
			sc0.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			sc0.size.y = 400
		return false
	if _quadros < 16:
		return false
	if _etapa == 1:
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
	if _etapa == 1:
		# rolagem: nenhuma barra visível e arrasto vertical (começando
		# sobre um botão de reserva) rola a tela até as escalações A/B
		var rolagens: Array = []
		_coletar(_main, "ScrollContainer", rolagens)
		var barras_visiveis := 0
		for r in rolagens:
			var sc := r as ScrollContainer
			if sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_ALWAYS or \
					sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_ALWAYS or \
					sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO or \
					sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO:
				barras_visiveis += 1
		_confere(barras_visiveis == 0,
			"escalação: nenhuma barra de rolagem visível")
		_confere(rolagens.size() == 1,
			"escalação: uma rolagem só (reservas sem rolagem interna)")
		var botoes: Array = []
		_coletar(_main, "Button", botoes)
		var reserva: Button = null
		var aplicar_b: Button = null
		for b in botoes:
			if (b as Button).text.contains("energia") and reserva == null:
				reserva = b
			if (b as Button).text == "Aplicar B":
				aplicar_b = b
		_confere(reserva != null and aplicar_b != null,
			"escalação: reservas e A/B presentes")
		if reserva != null and aplicar_b != null and rolagens.size() == 1:
			var centro := reserva.get_global_rect().get_center()
			centro.y = minf(centro.y, 380.0)
			var toque := InputEventScreenTouch.new()
			toque.position = centro
			toque.pressed = true
			_main._input(toque)
			for passo in [120.0, 300.0, 600.0, 1200.0]:
				var arrasto := InputEventScreenDrag.new()
				arrasto.position = centro + Vector2(3, -passo)
				_main._input(arrasto)
			var soltar := InputEventScreenTouch.new()
			soltar.position = centro + Vector2(3, -1200)
			soltar.pressed = false
			_main._input(soltar)
			var sc2 := rolagens[0] as ScrollContainer
			_confere(sc2.scroll_vertical > 200,
				"escalação: arrasto vertical rolou (scroll=" +
				str(sc2.scroll_vertical) + ")")
			var barra := sc2.get_v_scroll_bar()
			_confere(sc2.scroll_vertical >= int(barra.max_value - barra.page) - 2,
				"escalação: rolagem chega ao fim do conteúdo")
			_aplicar_b = aplicar_b
			_rolagem = sc2
	if _etapa == 1:
		_etapa = 2
		return false # espera o layout refletir a rolagem
	if _aplicar_b != null and _rolagem != null:
		var rect_b := _aplicar_b.get_global_rect()
		_confere(rect_b.position.y >= _rolagem.get_global_rect().position.y - 1.0 and
			rect_b.end.y <= _rolagem.get_global_rect().end.y + 1.0,
			"escalação: A/B visível no fim da rolagem " + str(rect_b))
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("/tmp/escalacao_fim.png")
		_rolagem.scroll_vertical = 0
		if _falhas == 0:
			print("TODOS OS TESTES DE LAYOUT DA ESCALAÇÃO PASSARAM")
		else:
			printerr(str(_falhas) + " teste(s) de layout da escalação falharam")
		quit(1 if _falhas > 0 else 0)
		return true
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
