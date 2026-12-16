class_name Tema
extends RefCounted

# Tema visual próprio do Top Soccer (reformulado no Lote 4.5, no
# espírito dos managers clássicos que o Davi mostrou nas fotos, com
# arte 100% nossa): azul-marinho profundo, cartões azuis, verde vivo
# de ação, tabelas com faixas claras e cabeçalho escuro, ícones
# desenhados em código e toques grandes p/ celular.

const FUNDO := Color("06182e")
const FUNDO_2 := Color("0b2a4d")
const CARTAO := Color("0f2f52")
const CARTAO_CLARO := Color("17406b")
const BORDA := Color("2c5a8a")
const TEXTO := Color("f4f8fd")
const TEXTO_SUAVE := Color("b3c8de")
const ACENTO := Color("2fbf5a")
const ACENTO_CLARO := Color("57e389")
const ACENTO_TEXTO := Color("06281a")
const PERIGO := Color("e05252")
const OURO := Color("f5c542")
# tabelas: faixas claras com texto escuro, cabeçalho azul-marinho
const FAIXA_CLARA := Color("eef3f9")
const FAIXA_CLARA_2 := Color("d9e5f2")
const FAIXA_DESTAQUE := Color("cdeeda")
const TEXTO_ESCURO := Color("10233c")
const TEXTO_ESCURO_SUAVE := Color("47617f")
const CABECALHO_TABELA := Color("0a2440")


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
		cor_texto = Color.WHITE
	elif perigo:
		cor_fundo = Color("4a1d24")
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
		return ACENTO_CLARO
	if ger >= 70:
		return Color("cfe4f7")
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
			return Color("57e389")
		_:
			return Color("f08a4b")


static func iniciais_clube(nome: String) -> String:
	var partes := nome.split(" ", false)
	if partes.size() >= 2:
		return (partes[0].substr(0, 1) + partes[1].substr(0, 1)).to_upper()
	return nome.substr(0, 2).to_upper()


## Cor da energia: verde cheio, amarelo cansando, vermelho no limite.
static func cor_energia(energia: int) -> Color:
	if energia >= 70:
		return ACENTO_CLARO
	if energia >= 45:
		return OURO
	return PERIGO


## Barra de energia 0–100 com rótulo opcional à direita.
static func barra_energia(energia: int, altura: float = 14.0) -> ProgressBar:
	var barra := ProgressBar.new()
	barra.min_value = 0
	barra.max_value = 100
	barra.value = clampi(energia, 0, 100)
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, altura)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fundo := estilo_caixa(Color(0, 0, 0, 0.35), 6, Color(0, 0, 0, 0.2))
	fundo.shadow_size = 0
	fundo.content_margin_left = 0
	fundo.content_margin_right = 0
	fundo.content_margin_top = 0
	fundo.content_margin_bottom = 0
	barra.add_theme_stylebox_override("background", fundo)
	var cor := cor_energia(energia)
	var preenchimento := estilo_caixa(cor, 6, cor.darkened(0.15))
	preenchimento.shadow_size = 0
	preenchimento.content_margin_left = 0
	preenchimento.content_margin_right = 0
	preenchimento.content_margin_top = 0
	preenchimento.content_margin_bottom = 0
	barra.add_theme_stylebox_override("fill", preenchimento)
	return barra


## Painel de linha de tabela: faixa clara alternada (zebra) ou
## destaque esverdeado p/ o clube/jogador do usuário.
static func painel_faixa(indice: int, destaque: bool = false) -> PanelContainer:
	var painel := PanelContainer.new()
	var cor := FAIXA_DESTAQUE if destaque else \
		(FAIXA_CLARA if indice % 2 == 0 else FAIXA_CLARA_2)
	var estilo := estilo_caixa(cor, 10, BORDA.darkened(0.1))
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	estilo.shadow_size = 0
	painel.add_theme_stylebox_override("panel", estilo)
	return painel


## Cabeçalho escuro de tabela.
static func painel_cabecalho_tabela() -> PanelContainer:
	var painel := PanelContainer.new()
	var estilo := estilo_caixa(CABECALHO_TABELA, 10, BORDA)
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	estilo.shadow_size = 0
	painel.add_theme_stylebox_override("panel", estilo)
	return painel


## Ícone desenhado em código (formas simples, arte própria):
## bola, calendario, dinheiro, noticias, mercado, gestao, trofeu,
## energia, elenco, tabela.
class Icone:
	extends Control
	var tipo: String
	var cor: Color

	func _init(tipo_icone: String, tamanho: float = 30.0,
			cor_icone: Color = Tema.ACENTO_CLARO) -> void:
		tipo = tipo_icone
		cor = cor_icone
		custom_minimum_size = Vector2(tamanho, tamanho)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.42
		match tipo:
			"bola":
				draw_circle(c, r, Color.WHITE)
				draw_arc(c, r, 0, TAU, 40, cor, 2.5)
				var pent := PackedVector2Array()
				for i in 5:
					var ang := -PI / 2.0 + TAU * float(i) / 5.0
					pent.append(c + Vector2(cos(ang), sin(ang)) * r * 0.42)
				draw_colored_polygon(pent, cor)
				for i in 5:
					var ang := -PI / 2.0 + TAU * float(i) / 5.0
					draw_line(c + Vector2(cos(ang), sin(ang)) * r * 0.42,
						c + Vector2(cos(ang), sin(ang)) * r, cor, 2.0)
			"calendario":
				var rect := Rect2(c - Vector2(r, r * 0.9), Vector2(r * 2, r * 1.8))
				draw_rect(rect, Color.WHITE)
				draw_rect(Rect2(rect.position, Vector2(rect.size.x, r * 0.55)), cor)
				draw_rect(rect, cor.darkened(0.25), false, 2.0)
				for linha_i in 2:
					for col_i in 3:
						draw_circle(rect.position + Vector2(
							rect.size.x * (0.25 + 0.25 * col_i),
							r * 0.95 + linha_i * r * 0.45), r * 0.09, cor)
			"dinheiro":
				draw_circle(c, r, OURO)
				draw_arc(c, r, 0, TAU, 40, OURO.darkened(0.3), 2.5)
				draw_arc(c, r * 0.72, 0, TAU, 36, OURO.darkened(0.25), 2.0)
				var fonte := ThemeDB.fallback_font
				var tam := int(r * 1.15)
				var larg := fonte.get_string_size("€",
					HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
				draw_string(fonte, c + Vector2(-larg / 2.0, tam * 0.36),
					"€", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("5a4200"))
			"noticias":
				var rect := Rect2(c - Vector2(r * 0.95, r * 0.8),
					Vector2(r * 1.9, r * 1.6))
				draw_rect(rect, Color.WHITE)
				draw_rect(rect, cor.darkened(0.2), false, 2.0)
				draw_rect(Rect2(rect.position + Vector2(r * 0.18, r * 0.18),
					Vector2(r * 0.65, r * 0.55)), cor)
				for i in 3:
					var y := rect.position.y + r * (0.28 + 0.34 * i)
					draw_line(Vector2(rect.position.x + r * 1.0, y),
						Vector2(rect.end.x - r * 0.18, y),
						Color("47617f"), 2.5)
				draw_line(Vector2(rect.position.x + r * 0.18,
					rect.end.y - r * 0.28),
					Vector2(rect.end.x - r * 0.18, rect.end.y - r * 0.28),
					Color("47617f"), 2.5)
			"mercado":
				# duas setas trocando de lado
				draw_line(c + Vector2(-r, -r * 0.45), c + Vector2(r * 0.7, -r * 0.45), cor, 4.0)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(r, -r * 0.45), c + Vector2(r * 0.55, -r * 0.8),
					c + Vector2(r * 0.55, -r * 0.1)]), cor)
				draw_line(c + Vector2(r, r * 0.45), c + Vector2(-r * 0.7, r * 0.45),
					OURO, 4.0)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r, r * 0.45), c + Vector2(-r * 0.55, r * 0.1),
					c + Vector2(-r * 0.55, r * 0.8)]), OURO)
			"gestao":
				# prancheta com campinho
				var rect := Rect2(c - Vector2(r * 0.8, r), Vector2(r * 1.6, r * 2))
				draw_rect(rect, Color.WHITE)
				draw_rect(rect, cor.darkened(0.2), false, 2.0)
				draw_rect(Rect2(c - Vector2(r * 0.35, r * 1.12),
					Vector2(r * 0.7, r * 0.3)), cor)
				var campo := Rect2(rect.position + Vector2(r * 0.18, r * 0.42),
					Vector2(r * 1.24, r * 1.35))
				draw_rect(campo, Color("1e6b34"))
				draw_rect(campo, Color.WHITE, false, 1.8)
				draw_arc(campo.get_center(), r * 0.3, 0, TAU, 28, Color.WHITE, 1.8)
				draw_circle(campo.get_center(), 2.2, Color.WHITE)
			"trofeu":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 0.62, -r * 0.85), c + Vector2(r * 0.62, -r * 0.85),
					c + Vector2(r * 0.45, r * 0.05), c + Vector2(-r * 0.45, r * 0.05)]),
					OURO)
				draw_arc(c + Vector2(-r * 0.72, -r * 0.5), r * 0.3, PI * 0.5, PI * 1.6,
					20, OURO.darkened(0.15), 3.0)
				draw_arc(c + Vector2(r * 0.72, -r * 0.5), r * 0.3, -PI * 0.6, PI * 0.5,
					20, OURO.darkened(0.15), 3.0)
				draw_rect(Rect2(c + Vector2(-r * 0.14, r * 0.05),
					Vector2(r * 0.28, r * 0.45)), OURO.darkened(0.1))
				draw_rect(Rect2(c + Vector2(-r * 0.5, r * 0.5),
					Vector2(r, r * 0.28)), OURO.darkened(0.25))
			"energia":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(r * 0.25, -r), c + Vector2(-r * 0.55, r * 0.15),
					c + Vector2(-r * 0.05, r * 0.15), c + Vector2(-r * 0.25, r),
					c + Vector2(r * 0.55, -r * 0.15), c + Vector2(r * 0.05, -r * 0.15)]),
					OURO)
			"elenco":
				for desloc in [Vector2(-r * 0.45, r * 0.1), Vector2(r * 0.45, r * 0.1),
						Vector2(0, -r * 0.25)]:
					draw_circle(c + desloc + Vector2(0, -r * 0.32), r * 0.34, cor)
					draw_arc(c + desloc + Vector2(0, r * 0.75), r * 0.48,
						PI, TAU, 24, cor, r * 0.34)
			"tabela":
				var rect := Rect2(c - Vector2(r, r * 0.85), Vector2(r * 2, r * 1.7))
				draw_rect(rect, Color.WHITE)
				draw_rect(Rect2(rect.position, Vector2(rect.size.x, r * 0.5)),
					CABECALHO_TABELA)
				for i in 3:
					var y := rect.position.y + r * (0.82 + 0.36 * i)
					draw_rect(Rect2(Vector2(rect.position.x, y - r * 0.16),
						Vector2(rect.size.x, r * 0.32)),
						FAIXA_CLARA_2 if i % 2 == 0 else FAIXA_CLARA)
					draw_line(Vector2(rect.position.x + r * 0.18, y),
						Vector2(rect.end.x - r * 0.18, y), Color("47617f"), 2.5)
				draw_rect(rect, cor.darkened(0.2), false, 2.0)
			_:
				draw_circle(c, r * 0.7, cor)


## Escudo gerado: forma de escudo desenhada com as cores do clube.
class Escudo:
	extends Control
	var cor1: Color
	var cor2: Color
	var iniciais: String

	func _init(clube: Dictionary, tamanho: float = 64.0) -> void:
		cor1 = Color(str(clube.get("corPrincipal", "#17406b")))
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
		var cor_texto := Color.WHITE if cor1.get_luminance() < 0.55 else Color("10233c")
		draw_string(fonte, Vector2((w - largura_texto) / 2.0, h * 0.42),
			iniciais, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte, cor_texto)
