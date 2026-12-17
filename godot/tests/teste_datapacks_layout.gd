extends SceneTree

# Layout do Lote 7: escolha de pack, lista de datapacks e editor
# (pack/país/clube/jogador). Rodar:
# godot --headless --resolution 1600x720 -s tests/teste_datapacks_layout.gd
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
		_main._slot_pendente = 1
		_main.mostrar_escolha_pack()
	if _quadros == 10 and _etapa == 0:
		_etapa = 1
		var texto := _texto_tela()
		_confere(texto.contains("Escolha um pacote de dados"),
			"escolha: título da tela")
		_confere(texto.contains("Padrão do Top Soccer")
			and texto.contains("Brasil enxuto")
			and texto.contains("Mundo clássico"),
			"escolha: padrão + exemplos em cartões")
		_confere(texto.contains("Usar este pack"),
			"escolha: botão de usar o pack")
		_screenshot("/tmp/escolha_pack.png")
		_main.mostrar_datapacks()
	if _quadros == 20 and _etapa == 1:
		_etapa = 2
		var texto := _texto_tela()
		_confere(texto.contains("Datapacks")
			and texto.contains("Novo pack no editor")
			and texto.contains("Importar pack"),
			"lista: título e ações")
		_confere(texto.contains("Ativar p/ nova carreira")
			and texto.contains("Editar")
			and texto.contains("Duplicar")
			and texto.contains("Exportar"),
			"lista: ativar/editar/duplicar/exportar")
		_screenshot("/tmp/datapacks.png")
		_main._overlay_importar()
	if _quadros == 25 and _etapa == 2:
		var texto := _texto_tela()
		_confere(texto.contains("Importar arquivo…")
			and texto.contains("Buscar arquivos")
			and texto.contains("Importar texto colado"),
			"importar: seletor, pastas conhecidas e colar JSON")
		_screenshot("/tmp/importar_pack.png")
		_main._fechar_overlay()
		_main._editor_novo()
	if _quadros == 30 and _etapa == 2:
		_etapa = 3
		var texto := _texto_tela()
		_confere(texto.contains("Editor de datapack")
			and texto.contains("Salvar datapack")
			and texto.contains("Países"),
			"editor: meta do pack e países")
		_screenshot("/tmp/editor_pack.png")
		_main._editor_pais_id = "BRA"
		_main.mostrar_editor_pais()
	if _quadros == 40 and _etapa == 3:
		_etapa = 4
		var texto := _texto_tela()
		_confere(texto.contains("Editar país")
			and texto.contains("Clubes")
			and texto.contains("Adicionar clube"),
			"editor país: clubes e adicionar")
		_screenshot("/tmp/editor_pais.png")
		_main._editor_clube_id = "BRA-1"
		_main.mostrar_editor_clube()
	if _quadros == 50 and _etapa == 4:
		_etapa = 5
		var texto := _texto_tela()
		_confere(texto.contains("Editar clube")
			and texto.contains("Cor principal")
			and texto.contains("Jogadores"),
			"editor clube: nome/cores/força/jogadores")
		_screenshot("/tmp/editor_clube.png")
		_main._editor_materializar_jogadores(_main._editor_clube())
		_main.mostrar_editor_clube()
	if _quadros == 60 and _etapa == 5:
		_etapa = 6
		var texto := _texto_tela()
		_confere(texto.contains("Adicionar jogador")
			and texto.contains("GER"),
			"editor clube: jogadores materializados editáveis")
		_main.mostrar_editor_jogador(0)
	if _quadros == 70 and _etapa == 6:
		_etapa = 7
		var texto := _texto_tela()
		_confere(texto.contains("Editar jogador")
			and texto.contains("Posição")
			and texto.contains("Potencial"),
			"editor jogador: posição/idade/GER/potencial")
		_screenshot("/tmp/editor_jogador.png")
		if _falhas > 0:
			printerr("teste_datapacks_layout: ", _falhas, " falha(s)")
			quit(1)
		else:
			print("teste_datapacks_layout: tudo OK")
			quit(0)
		return true
	return false
