extends SceneTree
# Layout Lote 8: competições, chaveamento continental e hub.
var _falhas := 0
var _quadros := 0
var _main: Control
func _confere(c: bool, m: String) -> void:
	if c: print("OK   ", m)
	else:
		_falhas += 1
		printerr("FALHA ", m)
func _initialize() -> void:
	root.size = Vector2i(1600, 720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--res="):
			var p := arg.trim_prefix("--res=").split("x")
			root.size = Vector2i(int(p[0]), int(p[1]))
	_main = load("res://main.tscn").instantiate()
	root.add_child(_main)
func _coletar(no: Node, rotulos: Array, botoes: Array) -> void:
	if no is Label: rotulos.append((no as Label).text)
	if no is Button: botoes.append((no as Button).text)
	for f in no.get_children(): _coletar(f, rotulos, botoes)
func _texto() -> String:
	var r: Array = []
	var b: Array = []
	_coletar(_main, r, b)
	return " | ".join(r + b)
func _shot(caminho: String) -> void:
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(caminho)
		print("screenshot ", caminho)
func _process(_d: float) -> bool:
	_quadros += 1
	if _quadros == 3:
		_main.carreira = Carreiras.criar(GeradorMundo.gerar_mundo(), "BRA-1", 1)
		_main.mostrar_carreira()
	if _quadros == 8:
		_confere(_texto().contains("CALENDÁRIO"), "hub: calendário presente")
		_confere(_texto().contains("Copas"), "hub: atalho Copas no calendário")
		_shot("/tmp/hub_lote8.png")
		_main.mostrar_competicoes()
	if _quadros == 13:
		var t := _texto()
		_confere(t.contains("Competições"), "competições: título")
		_confere(t.contains("Do seu clube"), "competições: seção do clube")
		_confere(t.contains("Chaveamento"), "competições: botão chaveamento")
		_shot("/tmp/competicoes.png")
		var cont := ""
		for comp in Competicoes.listar(_main.carreira, "continental"):
			if str(comp.get("continente", "")).contains("Sul"):
				cont = str(comp["id"])
		_main.mostrar_chaveamento(cont if cont != "" else "copa-BRA")
	if _quadros == 18:
		var t2 := _texto()
		_confere(t2.contains("Grupo") or t2.contains("×"), "chaveamento: grupos/confrontos")
		_shot("/tmp/chaveamento.png")
		_main.mostrar_trofeus()
	if _quadros == 23:
		_confere(_texto().contains("Copas / continentais / supercopas"), "troféus: novos títulos")
		_shot("/tmp/trofeus_lote8.png")
	if _quadros < 26:
		return false
	print("LAYOUT LOTE8 ", "PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)
	return true
