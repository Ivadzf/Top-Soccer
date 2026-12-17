class_name Tema
extends RefCounted

# Tema visual próprio do Top Soccer (Lote 4.5 + polimento 0.6.1 a
# partir do feedback do Davi no celular, no espírito dos managers
# clássicos das fotos, com arte 100% nossa): azul-marinho profundo e
# dessaturado, cartões azuis harmoniosos, verde contido reservado à
# ação principal, amarelo só p/ alerta, azul p/ navegação, tabelas
# com faixas claras e cabeçalho escuro, ícones desenhados em código.

# fundo bem escuro e cartões em gradiente translúcido por cima
# (feedback do Davi no Lote 6, como no WSC: contraste claro entre
# fundo e cartão; antes as cores eram muito parecidas)
const FUNDO := Color("040a14")
const FUNDO_2 := Color("0a1830")
const CARTAO := Color(0.13, 0.27, 0.45, 0.88)
const CARTAO_CLARO := Color(0.20, 0.38, 0.60, 0.92)
const BORDA := Color("5d84ad")
const TEXTO := Color("f2f6fb")
# rótulos clareados: o cinza-azulado tinha pouco contraste no escuro
const TEXTO_SUAVE := Color("c7d7e8")
const ACENTO := Color("2e9e57")
const ACENTO_CLARO := Color("74bd8d")
const ACENTO_TEXTO := Color("0b2416")
const PERIGO := Color("c95454")
const OURO := Color("d3a13e")
const ALERTA := Color("d3a13e")
const NAVEGACAO := Color("2c4f73")
# tabelas: faixas claras com texto escuro, cabeçalho azul-marinho
const FAIXA_CLARA := Color("eef3f9")
const FAIXA_CLARA_2 := Color("d9e5f2")
const FAIXA_DESTAQUE := Color("d3e6da")
const TEXTO_ESCURO := Color("10233c")
const TEXTO_ESCURO_SUAVE := Color("47617f")
const CABECALHO_TABELA := Color("0e2238")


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
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


## Botão por função (feedback do Davi): verde só p/ ação principal,
## azul/contorno p/ navegação secundária, amarelo contorno p/ alerta.
static func botao(texto: String, primario: bool = false, perigo: bool = false,
		alerta: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_size_override("font_size", 19)
	b.focus_mode = Control.FOCUS_NONE
	var cor_fundo := NAVEGACAO.darkened(0.18)
	var cor_texto := TEXTO
	var cor_borda := BORDA.lightened(0.12)
	if primario:
		cor_fundo = ACENTO
		cor_texto = Color.WHITE
		cor_borda = ACENTO.darkened(0.15)
	elif perigo:
		cor_fundo = Color("42262b")
		cor_texto = Color("e8b4b4")
		cor_borda = PERIGO.darkened(0.25)
	elif alerta:
		cor_fundo = Color("3d3420")
		cor_texto = Color("f0d9a0")
		cor_borda = ALERTA
	b.add_theme_stylebox_override("normal", estilo_caixa(cor_fundo, 14, cor_borda,
		2 if alerta else 1))
	b.add_theme_stylebox_override("hover", estilo_caixa(cor_fundo.lightened(0.07), 14,
		cor_borda, 2 if alerta else 1))
	b.add_theme_stylebox_override("pressed", estilo_caixa(cor_fundo.darkened(0.12), 14,
		cor_borda, 2 if alerta else 1))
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


## Cartão em gradiente translúcido desenhado em código (Lote 6):
## claro no topo, escurecendo p/ baixo, sobre o fundo bem escuro —
## contraste claro entre fundo e cartão, como pediu o Davi.
class CartaoGradiente:
	extends PanelContainer

	func _init() -> void:
		var vazio := StyleBoxEmpty.new()
		vazio.content_margin_left = 16
		vazio.content_margin_right = 16
		vazio.content_margin_top = 10
		vazio.content_margin_bottom = 10
		add_theme_stylebox_override("panel", vazio)

	func _draw() -> void:
		var raio := 16.0
		var topo := Color(0.23, 0.43, 0.67, 0.95)
		var base := Color(0.07, 0.16, 0.30, 0.92)
		# sombra suave
		draw_rect(Rect2(2, 5, size.x - 2, size.y - 3),
			Color(0, 0, 0, 0.35))
		var faixas := 28
		for i in faixas:
			var t := float(i) / float(faixas - 1)
			var y := size.y * t
			var altura_faixa := size.y / float(faixas) + 1.0
			# recorte dos cantos arredondados
			var recorte := 0.0
			var dist_canto := minf(y + altura_faixa / 2.0,
				size.y - (y + altura_faixa / 2.0))
			if dist_canto < raio:
				recorte = raio - sqrt(maxf(0.0,
					raio * raio - pow(raio - dist_canto, 2.0)))
			draw_rect(Rect2(recorte, y, size.x - recorte * 2.0,
				altura_faixa), topo.lerp(base, t))
		# borda
		var cor_borda := Tema.BORDA
		draw_line(Vector2(raio, 0.75), Vector2(size.x - raio, 0.75),
			cor_borda, 1.5)
		draw_line(Vector2(raio, size.y - 0.75),
			Vector2(size.x - raio, size.y - 0.75), cor_borda, 1.5)
		draw_line(Vector2(0.75, raio), Vector2(0.75, size.y - raio),
			cor_borda, 1.5)
		draw_line(Vector2(size.x - 0.75, raio),
			Vector2(size.x - 0.75, size.y - raio), cor_borda, 1.5)
		draw_arc(Vector2(raio, raio), raio - 0.75, PI, PI * 1.5, 16,
			cor_borda, 1.5)
		draw_arc(Vector2(size.x - raio, raio), raio - 0.75, PI * 1.5,
			TAU, 16, cor_borda, 1.5)
		draw_arc(Vector2(size.x - raio, size.y - raio), raio - 0.75,
			0, PI * 0.5, 16, cor_borda, 1.5)
		draw_arc(Vector2(raio, size.y - raio), raio - 0.75, PI * 0.5,
			PI, 16, cor_borda, 1.5)


static func cartao() -> PanelContainer:
	return CartaoGradiente.new()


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



## Pílula de informação (posição na liga, contagem da janela etc.).
static func pilula(texto: String, cor_fundo: Color = NAVEGACAO,
		cor_texto: Color = TEXTO, tamanho: int = 15) -> PanelContainer:
	var p := PanelContainer.new()
	var estilo := estilo_caixa(cor_fundo, 999, cor_fundo.lightened(0.18))
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	estilo.shadow_size = 0
	p.add_theme_stylebox_override("panel", estilo)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := rotulo(texto, tamanho, cor_texto, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## Selo de notificação: bolinha com número (propostas, desfalques).
static func selo_notificacao(texto: String, cor: Color = PERIGO) -> PanelContainer:
	var p := pilula(texto, cor, Color.WHITE, 14)
	p.custom_minimum_size = Vector2(30, 30)
	return p


## Pílula de forma recente: V verde contido, E cinza-azulado, D vermelho.
static func pilula_forma(letra: String) -> PanelContainer:
	var cor := Color("5b7186")
	if letra == "V":
		cor = ACENTO.darkened(0.08)
	elif letra == "D":
		cor = PERIGO.darkened(0.12)
	var p := pilula(letra, cor, Color.WHITE, 14)
	p.custom_minimum_size = Vector2(30, 30)
	return p


## Botão de navegação com ícone desenhado + texto (atalhos do hub).
static func botao_icone(icone: String, texto: String,
		alerta: bool = false) -> Button:
	var b := botao("", false, false, alerta)
	b.custom_minimum_size = Vector2(0, 52)
	var linha := HBoxContainer.new()
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 7)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(Icone.new(icone, 24,
		Color("f0d9a0") if alerta else TEXTO_SUAVE))
	var l := rotulo(texto, 16, Color("f0d9a0") if alerta else TEXTO, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(l)
	b.add_child(linha)
	return b


## Barra dupla de comparação por setor: meu valor cresce p/ a
## esquerda a partir do centro, o do adversário p/ a direita.
class BarraComparacao:
	extends Control
	var meu: float
	var dele: float

	func _init(meu_valor: float, valor_dele: float) -> void:
		meu = meu_valor
		dele = valor_dele
		custom_minimum_size = Vector2(120, 16)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var centro := size.x / 2.0
		var altura := minf(size.y, 14.0)
		var y := (size.y - altura) / 2.0
		# trilho
		draw_rect(Rect2(4, y, size.x - 8, altura), Color(0, 0, 0, 0.32))
		# escala relativa 60..100: diferença de 1 ponto já aparece
		var frac_meu := clampf((meu - 60.0) / 40.0, 0.04, 1.0)
		var frac_dele := clampf((dele - 60.0) / 40.0, 0.04, 1.0)
		# cor fixa por lado (meu verde contido, dele ardósia); quem leva
		# vantagem é a setinha ao lado, não a barra gritando vermelho
		var cor_meu := Tema.ACENTO_CLARO
		var cor_dele := Color("7d94ab")
		draw_rect(Rect2(centro - (centro - 4.0) * frac_meu, y,
			(centro - 4.0) * frac_meu, altura), cor_meu)
		draw_rect(Rect2(centro, y, (centro - 4.0) * frac_dele, altura), cor_dele)
		draw_line(Vector2(centro, y - 2), Vector2(centro, y + altura + 2),
			Color(1, 1, 1, 0.55), 2.0)

static func cor_posicao(posicao: String) -> Color:
	match posicao:
		"GL":
			return Color("d3a13e")
		"LD", "LE", "ZG":
			return Color("7ba7c9")
		"VL", "MO":
			return Color("74bd8d")
		_:
			return Color("c98a5e")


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


## Barra de progresso 0–100 numa cor dada (treino, calendário...).
static func barra_progresso(pct: int, cor: Color, altura: float = 12.0) -> ProgressBar:
	var barra := ProgressBar.new()
	barra.min_value = 0
	barra.max_value = 100
	barra.value = clampi(pct, 0, 100)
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
	var preenchimento := estilo_caixa(cor, 6, cor.darkened(0.15))
	preenchimento.shadow_size = 0
	preenchimento.content_margin_left = 0
	preenchimento.content_margin_right = 0
	preenchimento.content_margin_top = 0
	preenchimento.content_margin_bottom = 0
	barra.add_theme_stylebox_override("fill", preenchimento)
	return barra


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
				draw_rect(campo, Color("2c5c3a"))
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
			"resultados":
				for i in 3:
					var y := c.y + (float(i) - 1.0) * r * 0.62
					draw_circle(Vector2(c.x - r * 0.72, y), r * 0.16, cor)
					draw_line(Vector2(c.x - r * 0.38, y),
						Vector2(c.x + r * 0.85, y), cor, 3.0)
			"artilharia":
				draw_arc(c, r * 0.88, 0, TAU, 40, cor, 3.0)
				draw_arc(c, r * 0.52, 0, TAU, 36, cor, 3.0)
				draw_circle(c, r * 0.2, OURO)
			"moral":
				draw_circle(c, r * 0.92, OURO)
				draw_arc(c, r * 0.92, 0, TAU, 40, OURO.darkened(0.3), 2.5)
				draw_circle(c + Vector2(-r * 0.34, -r * 0.22), r * 0.11,
					Color("5a4200"))
				draw_circle(c + Vector2(r * 0.34, -r * 0.22), r * 0.11,
					Color("5a4200"))
				draw_arc(c + Vector2(0, r * 0.08), r * 0.48, PI * 0.18,
					PI * 0.82, 24, Color("5a4200"), 3.0)
			"lesao":
				draw_circle(c, r * 0.95, Color.WHITE)
				draw_arc(c, r * 0.95, 0, TAU, 40, PERIGO.darkened(0.15), 2.5)
				draw_rect(Rect2(c + Vector2(-r * 0.18, -r * 0.58),
					Vector2(r * 0.36, r * 1.16)), PERIGO)
				draw_rect(Rect2(c + Vector2(-r * 0.58, -r * 0.18),
					Vector2(r * 1.16, r * 0.36)), PERIGO)
			"treino":
				# haltere simples
				draw_line(c + Vector2(-r * 0.55, 0), c + Vector2(r * 0.55, 0),
					cor, 5.0)
				for lado in [-1.0, 1.0]:
					draw_rect(Rect2(c + Vector2(lado * r * 0.72 - r * 0.13,
						-r * 0.72), Vector2(r * 0.26, r * 1.44)), cor)
					draw_rect(Rect2(c + Vector2(lado * r * 0.42 - r * 0.1,
						-r * 0.48), Vector2(r * 0.2, r * 0.96)),
						cor.darkened(0.18))
			"menu":
				for i in 3:
					var y := c.y + (float(i) - 1.0) * r * 0.55
					draw_line(Vector2(c.x - r * 0.85, y),
						Vector2(c.x + r * 0.85, y), cor, 4.0)
			"carta":
				var rect := Rect2(c - Vector2(r, r * 0.72), Vector2(r * 2, r * 1.44))
				draw_rect(rect, Color.WHITE)
				draw_polyline(PackedVector2Array([
					rect.position, Vector2(c.x, c.y + r * 0.25),
					Vector2(rect.end.x, rect.position.y)]), cor.darkened(0.2), 3.0)
				draw_rect(rect, cor.darkened(0.2), false, 2.5)
			"relogio":
				draw_circle(c, r * 0.92, Color.WHITE)
				draw_arc(c, r * 0.92, 0, TAU, 40, cor.darkened(0.2), 3.0)
				draw_line(c, c + Vector2(0, -r * 0.58), cor.darkened(0.25), 3.5)
				draw_line(c, c + Vector2(r * 0.42, r * 0.2), cor.darkened(0.25), 3.5)
				draw_circle(c, r * 0.1, cor.darkened(0.25))
			"estrela":
				var pontos := PackedVector2Array()
				for i in 10:
					var ang := -PI / 2.0 + TAU * float(i) / 10.0
					var raio := r if i % 2 == 0 else r * 0.45
					pontos.append(c + Vector2(cos(ang), sin(ang)) * raio)
				draw_colored_polygon(pontos, OURO if cor == Tema.ACENTO_CLARO else cor)
			"medalha":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 0.55, -r), c + Vector2(-r * 0.1, -r),
					c + Vector2(-r * 0.28, -r * 0.05)]), PERIGO.darkened(0.1))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(r * 0.55, -r), c + Vector2(r * 0.1, -r),
					c + Vector2(r * 0.28, -r * 0.05)]), NAVEGACAO.lightened(0.15))
				draw_circle(c + Vector2(0, r * 0.38), r * 0.58, OURO)
				draw_arc(c + Vector2(0, r * 0.38), r * 0.58, 0, TAU, 36,
					OURO.darkened(0.3), 2.5)
				draw_circle(c + Vector2(0, r * 0.38), r * 0.3, OURO.lightened(0.18))
			"cartao_amarelo", "cartao_vermelho":
				var cor_cartao := OURO if tipo == "cartao_amarelo" else PERIGO
				var rect := Rect2(c - Vector2(r * 0.55, r * 0.85),
					Vector2(r * 1.1, r * 1.7))
				draw_rect(rect, cor_cartao)
				draw_rect(rect, cor_cartao.darkened(0.35), false, 2.5)
			"globo":
				draw_circle(c, r * 0.95, Color("2c6e9e"))
				draw_arc(c, r * 0.95, 0, TAU, 40, cor, 2.5)
				draw_arc(c, r * 0.95, 0, TAU, 40, Color(1, 1, 1, 0.5), 1.5)
				draw_line(c + Vector2(-r * 0.95, 0), c + Vector2(r * 0.95, 0),
					Color(1, 1, 1, 0.55), 2.0)
				for lado in [-0.45, 0.45]:
					draw_arc(c + Vector2(r * lado, 0), r * 0.8, PI * 0.5,
						PI * 1.5 if lado < 0 else PI * 0.5, 24,
						Color(1, 1, 1, 0.45), 1.8)
			"grafico":
				var base_y := c.y + r * 0.85
				draw_line(Vector2(c.x - r, base_y), Vector2(c.x + r, base_y),
					cor, 3.0)
				for i in 3:
					var altura := r * (0.55 + 0.45 * float(i))
					var x := c.x + (float(i) - 1.0) * r * 0.62
					draw_rect(Rect2(Vector2(x - r * 0.2, base_y - altura),
						Vector2(r * 0.4, altura)), cor)
			"olheiro":
				# lupa de observação
				draw_arc(c + Vector2(-r * 0.22, -r * 0.22), r * 0.62,
					0, TAU, 40, cor, 4.0)
				draw_circle(c + Vector2(-r * 0.22, -r * 0.22), r * 0.5,
					Color(0.65, 0.85, 1.0, 0.25))
				draw_line(c + Vector2(r * 0.25, r * 0.25),
					c + Vector2(r * 0.85, r * 0.85), cor, 6.0)
				draw_circle(c + Vector2(-r * 0.22, -r * 0.22), r * 0.14, cor)
			"academia":
				# prédio da base com bandeirinha
				var predio := Rect2(c + Vector2(-r * 0.85, -r * 0.25),
					Vector2(r * 1.7, r * 1.15))
				draw_rect(predio, cor)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r, -r * 0.25), c + Vector2(0, -r * 0.95),
					c + Vector2(r, -r * 0.25)]), cor.darkened(0.25))
				draw_line(c + Vector2(0, -r * 0.95), c + Vector2(0, -r * 1.25),
					cor, 3.0)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -r * 1.25), c + Vector2(r * 0.5, -r * 1.1),
					c + Vector2(0, -r * 0.95)]), OURO)
				for janela_i in 3:
					draw_rect(Rect2(c + Vector2(
						-r * 0.62 + float(janela_i) * r * 0.48, r * 0.05),
						Vector2(r * 0.3, r * 0.38)), Color.WHITE)
				draw_rect(Rect2(c + Vector2(-r * 0.16, r * 0.42),
					Vector2(r * 0.32, r * 0.48)), cor.darkened(0.35))
			_:
				draw_circle(c, r * 0.7, cor)


## Escudo do clube: imagem do datapack importado (logo extraído do
## ZIP) quando houver e carregar; senão, forma desenhada com as
## cores do clube.
class Escudo:
	extends Control
	var cor1: Color
	var cor2: Color
	var iniciais: String
	var textura: Texture2D = null
	static var _cache_logos: Dictionary = {}

	func _init(clube: Dictionary, tamanho: float = 64.0) -> void:
		cor1 = Color(str(clube.get("corPrincipal", "#17406b")))
		cor2 = Color(str(clube.get("corSecundaria", "#ffffff")))
		iniciais = Tema.iniciais_clube(str(clube.get("nome", "?")))
		var logo := str(clube.get("logo", ""))
		if logo != "":
			textura = _carregar_logo(logo)
		custom_minimum_size = Vector2(tamanho, tamanho)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		clip_contents = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	static func _carregar_logo(caminho: String) -> Texture2D:
		if _cache_logos.has(caminho):
			return _cache_logos[caminho]
		var tex: Texture2D = null
		var imagem := Image.new()
		if imagem.load(caminho) == OK and not imagem.is_empty():
			tex = ImageTexture.create_from_image(imagem)
		_cache_logos[caminho] = tex
		return tex

	func _draw() -> void:
		if textura != null:
			var tex_tamanho := textura.get_size()
			if tex_tamanho.x > 0.0 and tex_tamanho.y > 0.0:
				var escala := minf(size.x / tex_tamanho.x,
					size.y / tex_tamanho.y)
				var destino := tex_tamanho * escala
				draw_texture_rect(textura,
					Rect2((size - destino) / 2.0, destino), false)
				return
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
		# fonte contida e baseline abaixo do topo do escudo: as letras
		# (PA, BO) não cortam mais no topo (feedback do Davi)
		var tamanho_fonte := int(h * 0.23)
		var largura_texto := fonte.get_string_size(
			iniciais, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
		var cor_texto := Color.WHITE if cor1.get_luminance() < 0.55 else Color("10233c")
		var altura_texto := fonte.get_ascent(tamanho_fonte)
		# centralizado na faixa superior (0,06h–0,34h), sem vazar
		# p/ a faixa inferior nem cortar no topo
		draw_string(fonte, Vector2((w - largura_texto) / 2.0,
			h * 0.20 + altura_texto / 2.0),
			iniciais, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte, cor_texto)
