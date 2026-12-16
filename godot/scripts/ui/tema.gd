class_name Tema
extends RefCounted

# Tema visual próprio do Top Soccer: verde-escuro de estádio à noite,
# acento lima, cartões arredondados e toques grandes p/ celular.

const FUNDO := Color("0a1f16")
const FUNDO_2 := Color("0e2a1d")
const CARTAO := Color("14301f")
const CARTAO_CLARO := Color("1b3d28")
const BORDA := Color("2a5a3c")
const TEXTO := Color("f2f7f0")
const TEXTO_SUAVE := Color("a9c4ae")
const ACENTO := Color("9be15d")
const ACENTO_TEXTO := Color("10240f")
const PERIGO := Color("e05252")
const OURO := Color("f5c542")


static func estilo_caixa(cor: Color, raio: int = 14, cor_borda: Color = BORDA,
		largura_borda: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.corner_radius_top_left = raio
	s.corner_radius_top_right = raio
	s.corner_radius_bottom_left = raio
	s.corner_radius_bottom_right = raio
	s.border_color = cor_borda
	s.border_width_left = largura_borda
	s.border_width_right = largura_borda
	s.border_width_top = largura_borda
	s.border_width_bottom = largura_borda
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


static func botao(texto: String, primario: bool = false, perigo: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_size_override("font_size", 19)
	b.focus_mode = Control.FOCUS_NONE
	var cor_fundo := CARTAO_CLARO
	var cor_texto := TEXTO
	if primario:
		cor_fundo = ACENTO
		cor_texto = ACENTO_TEXTO
	elif perigo:
		cor_fundo = Color("3a1a1a")
		cor_texto = Color("ffb3b3")
	b.add_theme_stylebox_override("normal", estilo_caixa(cor_fundo, 14,
		ACENTO if primario else BORDA))
	b.add_theme_stylebox_override("hover", estilo_caixa(cor_fundo.lightened(0.08), 14,
		ACENTO if primario else BORDA))
	b.add_theme_stylebox_override("pressed", estilo_caixa(cor_fundo.darkened(0.12), 14,
		ACENTO if primario else BORDA))
	b.add_theme_color_override("font_color", cor_texto)
	b.add_theme_color_override("font_hover_color", cor_texto)
	b.add_theme_color_override("font_pressed_color", cor_texto)
	return b


static func rotulo(texto: String, tamanho: int = 17, cor: Color = TEXTO_SUAVE,
		negrito: bool = false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if negrito:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	return l


static func titulo(texto: String, tamanho: int = 30) -> Label:
	return rotulo(texto, tamanho, TEXTO, true)


static func cartao() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo_caixa(CARTAO, 16))
	return p


static func formatar_dinheiro(milhoes: float) -> String:
	if milhoes >= 100.0:
		return "€ " + str(int(roundf(milhoes))) + " mi"
	var texto := "%.1f" % milhoes
	return "€ " + texto.replace(".", ",") + " mi"


static func formatar_ger_medio(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


static func cor_ger(ger: int) -> Color:
	if ger >= 85:
		return OURO
	if ger >= 78:
		return ACENTO
	if ger >= 70:
		return Color("cfe8c9")
	if ger >= 62:
		return TEXTO_SUAVE
	return Color("d99a9a")


## Selo de posição/GER: painelzinho colorido com texto.
static func selo(texto: String, cor_fundo: Color, cor_texto: Color = ACENTO_TEXTO,
		tamanho: int = 15) -> PanelContainer:
	var p := PanelContainer.new()
	var estilo := estilo_caixa(cor_fundo, 8, cor_fundo.darkened(0.2))
	estilo.content_margin_left = 8
	estilo.content_margin_right = 8
	estilo.content_margin_top = 3
	estilo.content_margin_bottom = 3
	estilo.shadow_size = 0
	p.add_theme_stylebox_override("panel", estilo)
	var l := rotulo(texto, tamanho, cor_texto, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func cor_posicao(posicao: String) -> Color:
	match posicao:
		"GL":
			return Color("f5c542")
		"LD", "LE", "ZG":
			return Color("6cb4e4")
		"VL", "MO":
			return Color("9be15d")
		_:
			return Color("f08a4b")


static func iniciais_clube(nome: String) -> String:
	var partes := nome.split(" ", false)
	if partes.size() >= 2:
		return (partes[0].substr(0, 1) + partes[1].substr(0, 1)).to_upper()
	return nome.substr(0, 2).to_upper()


## Escudo gerado: forma de escudo desenhada com as cores do clube.
class Escudo:
	extends Control
	var cor1: Color
	var cor2: Color
	var iniciais: String

	func _init(clube: Dictionary, tamanho: float = 64.0) -> void:
		cor1 = Color(str(clube.get("corPrincipal", "#2a5a3c")))
		cor2 = Color(str(clube.get("corSecundaria", "#ffffff")))
		iniciais = Tema.iniciais_clube(str(clube.get("nome", "?")))
		custom_minimum_size = Vector2(tamanho, tamanho)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var forma := PackedVector2Array([
			Vector2(w * 0.08, h * 0.06), Vector2(w * 0.92, h * 0.06),
			Vector2(w * 0.92, h * 0.52), Vector2(w * 0.5, h * 0.97),
			Vector2(w * 0.08, h * 0.52),
		])
		draw_colored_polygon(forma, cor1)
		var faixa := PackedVector2Array([
			Vector2(w * 0.08, h * 0.34), Vector2(w * 0.92, h * 0.34),
			Vector2(w * 0.92, h * 0.52), Vector2(w * 0.5, h * 0.97),
			Vector2(w * 0.08, h * 0.52),
		])
		# faixa inferior na cor secundária, recortada pela forma via alfa simples
		draw_colored_polygon(faixa, Color(cor2, 0.9))
		draw_polyline(forma + PackedVector2Array([forma[0]]), Color(0, 0, 0, 0.45), 2.5)
		var fonte := ThemeDB.fallback_font
		var tamanho_fonte := int(h * 0.34)
		var largura_texto := fonte.get_string_size(
			iniciais, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
		var cor_texto := Color.WHITE if cor1.get_luminance() < 0.55 else Color("14261a")
		draw_string(fonte, Vector2((w - largura_texto) / 2.0, h * 0.42),
			iniciais, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte, cor_texto)
