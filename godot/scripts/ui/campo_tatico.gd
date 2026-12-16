class_name CampoTatico
extends Control

# Campo tático da tela de escalação (Lote 3 + energia do Lote 4.5):
# gramado desenhado com os 11 titulares posicionados conforme a
# formação, como botões tocáveis (número, nome, posição escalada, GER
# efetivo já com cansaço, barra de energia embaixo; (!-n) fora de posição,
# (lesionado)/(suspenso) indisponível). Tocar emite titular_tocado(indice do slot).

signal titular_tocado(indice: int)

var _carreira: Dictionary = {}
var _selecionado: int = -1
var _chips: Array = []


func configurar(carreira: Dictionary, selecionado: int = -1) -> void:
	_carreira = carreira
	_selecionado = selecionado
	_montar_chips()
	queue_redraw()


func _ready() -> void:
	# âncoras+offsets: só âncoras manteriam o Control 0x0 (lição 2026-12-16)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar_chips()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_posicionar_chips()
		queue_redraw()


func _nome_curto(nome: String) -> String:
	var partes := nome.split(" ", false)
	if partes.size() >= 2:
		return partes[0].substr(0, 1) + ". " + partes[partes.size() - 1]
	return nome


func _montar_chips() -> void:
	for chip in _chips:
		chip.queue_free()
	_chips.clear()
	if _carreira.is_empty():
		return
	var clube := GeradorMundo.clube_do_mundo(
		_carreira["mundo"], str(_carreira["clubeId"]))
	var cor_clube := Color(str(clube.get("corPrincipal", "#2a5a3c")))
	var cor_texto := Color.WHITE if cor_clube.get_luminance() < 0.55 \
		else Color("14261a")
	var titulares := Gestao.titulares_escalados(_carreira)
	for i in titulares.size():
		var j: Dictionary = titulares[i]
		var penalidade := Gestao.penalidade(j, str(j["_posicaoEscalada"]))
		var texto := "%d  %s\n%s · %d" % [
			int(j["_numero"]), _nome_curto(str(j["nome"])),
			str(j["_posicaoEscalada"]), int(j["_gerEfetivo"])]
		if Vida.esta_lesionado(j):
			texto += "  (lesionado)"
		elif Vida.esta_suspenso(j):
			texto += "  (suspenso)"
		elif penalidade > 0:
			texto += "  (!-%d)" % penalidade
		var chip := Button.new()
		chip.text = texto
		chip.custom_minimum_size = Vector2(158, 72)
		chip.size = Vector2(158, 72)
		chip.focus_mode = Control.FOCUS_NONE
		chip.add_theme_font_size_override("font_size", 15)
		var cor_borda := Color("06182e") # contorno escuro forte (contraste)
		var largura_borda := 3
		if i == _selecionado:
			cor_borda = Tema.ACENTO
			largura_borda = 5
		elif penalidade > 0:
			cor_borda = Color("f08a4b")
		for estado in ["normal", "hover", "pressed"]:
			chip.add_theme_stylebox_override(estado, Tema.estilo_caixa(
				cor_clube, 12, cor_borda, largura_borda))
		for estado in ["font_color", "font_hover_color", "font_pressed_color"]:
			chip.add_theme_color_override(estado, cor_texto)
		var indice := i
		chip.pressed.connect(func() -> void: titular_tocado.emit(indice))
		# barra de energia no pé do chip (Lote 4.5)
		var energia := Vida.energia_de(j)
		var fundo_barra := ColorRect.new()
		fundo_barra.color = Color(0, 0, 0, 0.45)
		fundo_barra.position = Vector2(8, 60)
		fundo_barra.size = Vector2(142, 7)
		fundo_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(fundo_barra)
		var barra := ColorRect.new()
		barra.color = Tema.cor_energia(energia)
		barra.position = Vector2(8, 60)
		barra.size = Vector2(142.0 * float(energia) / 100.0, 7)
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(barra)
		add_child(chip)
		_chips.append(chip)
	_posicionar_chips()


func _retangulo_campo() -> Rect2:
	return Rect2(10, 10, size.x - 20, size.y - 20)


func _posicionar_chips() -> void:
	if _carreira.is_empty() or _chips.is_empty():
		return
	var campo := _retangulo_campo()
	var lista_slots := Gestao.slots(str(_carreira["escalacao"]["formacao"]))
	for i in mini(_chips.size(), lista_slots.size()):
		var slot: Dictionary = lista_slots[i]
		var centro := campo.position + Vector2(
			float(slot["x"]) * campo.size.x, float(slot["y"]) * campo.size.y)
		var chip: Button = _chips[i]
		chip.position = Vector2(
			clampf(centro.x - chip.size.x / 2.0, 0.0, size.x - chip.size.x),
			clampf(centro.y - chip.size.y / 2.0, 0.0, size.y - chip.size.y))


func _draw() -> void:
	var campo := _retangulo_campo()
	var faixas := 12
	for i in faixas:
		var cor := Color("1e6b34") if i % 2 == 0 else Color("1a5f2e")
		draw_rect(Rect2(
			campo.position.x + campo.size.x * float(i) / float(faixas),
			campo.position.y,
			campo.size.x / float(faixas) + 1.0, campo.size.y), cor)
	var linha := Color(1, 1, 1, 0.85)
	draw_rect(campo, linha, false, 3.0)
	var meio_x := campo.position.x + campo.size.x / 2.0
	draw_line(Vector2(meio_x, campo.position.y),
		Vector2(meio_x, campo.position.y + campo.size.y), linha, 2.5)
	draw_arc(campo.get_center(), campo.size.y * 0.16, 0, TAU, 48, linha, 2.5)
	draw_circle(campo.get_center(), 4.0, linha)
	for lado in [0, 1]:
		var largura_area := campo.size.x * 0.14
		var altura_area := campo.size.y * 0.52
		var x := campo.position.x if lado == 0 \
			else campo.position.x + campo.size.x - largura_area
		draw_rect(Rect2(x, campo.position.y + (campo.size.y - altura_area) / 2.0,
			largura_area, altura_area), linha, false, 2.5)
		var largura_pequena := campo.size.x * 0.055
		var altura_pequena := campo.size.y * 0.26
		var x2 := campo.position.x if lado == 0 \
			else campo.position.x + campo.size.x - largura_pequena
		draw_rect(Rect2(x2,
			campo.position.y + (campo.size.y - altura_pequena) / 2.0,
			largura_pequena, altura_pequena), linha, false, 2.5)
