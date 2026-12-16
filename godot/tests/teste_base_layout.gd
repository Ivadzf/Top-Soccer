extends SceneTree

# Layout do Lote 6: telas Olheiros, Academia, Treinamento e
# propostas com negociação (chances %). Rodar:
# godot --headless --resolution 1600x720 -s tests/teste_base_layout.gd
# Aspect do Davi: ... -- --res=2048x921
# Com Xvfb (sem --headless) salva screenshots em /tmp.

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


func _coletar(no: Node, botoes: Array, rotulos: Array) -> void:
	if no is Button:
		botoes.append((no as Button).text)
	if no is Label:
		rotulos.append((no as Label).text)
	for filho in no.get_children():
		_coletar(filho, botoes, rotulos)


func _texto_tela() -> String:
	var botoes: Array = []
	var rotulos: Array = []
	_coletar(_main, botoes, rotulos)
	return " | ".join(botoes + rotulos)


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
		_main.carreira["seedCarreira"] = "teste-base-layout"
		_main.carreira["semana"] = 4
		var olheiro: Dictionary = _main.carreira["olheiros"][0]
		Estrutura.definir_missao(_main.carreira, str(olheiro["id"]), {
			"tipo": "regiao", "posicao": "AT", "perfil": "caca_joias",
			"idadeMax": 21, "duracao": 1,
		})
		Estrutura.processar_semana(_main.carreira)
		var elenco := GeradorMundo.elenco_do_mundo(
			_main.carreira["mundo"], "BRA-1")
		_main.carreira["propostasRecebidas"] = [{
			"id": "prop-layout", "jogadorId": str(elenco[3]["id"]),
			"clubeCompradorId": "BRA-2", "valor": 40,
			"temporada": 2026, "semana": 4, "expiraSemana": 6,
		}]
		_main.mostrar_olheiros()
	if _quadros == 10 and _etapa == 0:
		_etapa = 1
		var texto := _texto_tela()
		_confere(texto.contains("Olheiros e missões"),
			"olheiros: título da tela")
		_confere(texto.contains("Rede de observação"),
			"olheiros: rede de observação")
		_confere(texto.contains("Avaliação de potencial"),
			"olheiros: atributos do olheiro")
		_confere(texto.contains("Último relatório"),
			"olheiros: relatório da missão")
		_confere(texto.contains("pot."),
			"olheiros: potencial em faixa no relatório")
		_confere(texto.contains("Contratar olheiro"),
			"olheiros: mercado de candidatos")
		_confere(texto.contains("Definir missão") or
			texto.contains("Mudar missão"), "olheiros: botão de missão")
		_screenshot("/tmp/olheiros.png")
		_main.mostrar_academia()
	if _quadros == 16 and _etapa == 1:
		_etapa = 2
		var texto := _texto_tela()
		_confere(texto.contains("Academia juvenil"), "academia: título")
		_confere(texto.contains("Nível da base") and texto.contains("/20"),
			"academia: nível x/20")
		_confere(texto.contains("vagas"), "academia: vagas")
		_confere(texto.contains("Promover"), "academia: promover promessa")
		_confere(texto.contains("Dispensar"), "academia: dispensar")
		_confere(texto.contains("Melhorar p/"), "academia: melhorar nível")
		_screenshot("/tmp/academia.png")
		_main.mostrar_treinamento()
	if _quadros == 22 and _etapa == 2:
		_etapa = 3
		var texto := _texto_tela()
		_confere(texto.contains("Treinamento do clube"),
			"treinamento: título")
		_confere(texto.contains("/20") and texto.contains("ritmo"),
			"treinamento: nível e ritmo")
		_confere(texto.contains("Melhorar p/"),
			"treinamento: melhorar nível")
		_screenshot("/tmp/treinamento.png")
		_main.mostrar_propostas()
	if _quadros == 28 and _etapa == 3:
		_etapa = 4
		var texto := _texto_tela()
		_confere(texto.contains("Negociar"),
			"propostas: botão Negociar (contrapropor)")
		_confere(texto.contains("Aceitar") and texto.contains("Recusar"),
			"propostas: aceitar/recusar seguem lá")
		_screenshot("/tmp/propostas.png")
		var proposta: Dictionary = _main.carreira["propostasRecebidas"][0]
		_main._negociar_proposta(proposta, 44)
	if _quadros < 34:
		return false
	var texto_neg := _texto_tela()
	_confere(texto_neg.contains("Negociar venda"),
		"negociação: overlay abre")
	_confere(texto_neg.contains("Chances:"),
		"negociação: chances % mostradas")
	_confere(texto_neg.contains("Contrapropor por"),
		"negociação: confirmar contraproposta")
	_screenshot("/tmp/negociar.png")
	if _falhas == 0:
		print("TODOS OS TESTES DE LAYOUT DO LOTE 6 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) de layout do Lote 6 falharam")
	quit(1 if _falhas > 0 else 0)
	return true
