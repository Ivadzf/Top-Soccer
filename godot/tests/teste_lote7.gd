extends SceneTree

# Testes do Lote 7: datapacks múltiplos (parcial sobrepõe, completo
# substitui, inválido rejeitado), coexistência, carreira com pack,
# exportar/importar round-trip, editor (salvar e usar) e migração
# v7 -> v8. Rodar: godot --headless -s tests/teste_lote7.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _limpar_packs_teste() -> void:
	for id in ["teste-parcial", "teste-completo", "teste-editor",
			"teste-importado", "brasil-enxuto-copia"]:
		Datapacks.excluir(id)
	Datapacks.definir_ativo(Datapacks.ID_PADRAO)


func _init() -> void:
	_limpar_packs_teste()

	# --- lista: padrão + exemplos sempre presentes ---
	var lista := Datapacks.listar()
	var ids: Array = []
	for m in lista:
		ids.append(str(m["id"]))
	_confere(ids.has("padrao") and ids.has("brasil-enxuto")
		and ids.has("mundo-classico"),
		"lista tem padrão + 2 exemplos")
	_confere(Datapacks.pack_ativo() == "padrao", "pack ativo inicial é o padrão")

	# --- parcial sobrepõe: renomeia e muda força, resto igual ---
	var parcial := {
		"formato": "top-soccer-datapack", "versaoFormato": 1,
		"id": "teste-parcial", "nome": "Teste parcial", "autor": "Teste",
		"versao": "1.0", "modo": "parcial", "descricao": "",
		"paises": [{"id": "BRA", "clubes": [
			{"id": "BRA-1", "nome": "Clube Renomeado", "forca": 60,
				"jogadores": [
					{"nome": "Craque Teste", "posicao": "AT", "idade": 24,
						"ger": 91, "potencial": 94},
				]},
		]}],
	}
	_confere(bool(Datapacks.validar(parcial)["ok"]), "pack parcial válido")
	var mundo_parcial := Datapacks.gerar_mundo(parcial)
	var mundo_padrao := GeradorMundo.gerar_mundo()
	_confere(mundo_parcial["paises"].size() == mundo_padrao["paises"].size()
		and mundo_parcial["clubes"].size() == mundo_padrao["clubes"].size(),
		"parcial mantém países/clubes do padrão")
	var renomeado := GeradorMundo.clube_do_mundo(mundo_parcial, "BRA-1")
	_confere(str(renomeado["nome"]) == "Clube Renomeado"
		and int(renomeado["forca"]) == 60, "parcial renomeou e mudou força")
	var elenco := GeradorMundo.elenco_do_mundo(mundo_parcial, "BRA-1")
	var tem_craque := false
	for j in elenco:
		if str(j["nome"]) == "Craque Teste" and int(j["ger"]) == 91:
			tem_craque = true
	_confere(tem_craque and elenco.size() >= 22,
		"jogador definido entra e elenco é completado")
	var outro := GeradorMundo.clube_do_mundo(mundo_parcial, "BRA-2")
	var outro_padrao := GeradorMundo.clube_do_mundo(mundo_padrao, "BRA-2")
	_confere(str(outro["nome"]) == str(outro_padrao["nome"]),
		"clube fora do pack fica igual ao padrão")

	# exemplo Brasil enxuto renomeia os 8 brasileiros
	var mundo_brasil := Datapacks.gerar_mundo(Datapacks.carregar("brasil-enxuto"))
	_confere(str(GeradorMundo.clube_do_mundo(mundo_brasil, "BRA-1")["nome"])
		== "Águia Rubra", "exemplo Brasil enxuto aplicado")

	# --- completo substitui a base ---
	var completo := {
		"formato": "top-soccer-datapack", "versaoFormato": 1,
		"id": "teste-completo", "nome": "Teste completo", "autor": "Teste",
		"versao": "1.0", "modo": "completo", "descricao": "",
		"paises": [
			{"id": "XYZ", "nome": "Xerém", "continente": "Europa",
				"forca": 70, "clubes": [
					{"nome": "Alfa FC", "corPrincipal": "#123456",
						"corSecundaria": "#ffffff", "forca": 75},
					{"nome": "Beta FC", "corPrincipal": "#654321",
						"corSecundaria": "#ffffff", "forca": 72},
					{"nome": "Gama FC", "corPrincipal": "#111111",
						"corSecundaria": "#eeeeee", "forca": 70},
				]},
			{"id": "ABC", "nome": "Abecedário", "continente": "Ásia",
				"forca": 66, "clubes": [
					{"nome": "Delta FC", "forca": 68},
					{"nome": "Épsilon FC", "forca": 66},
				]},
		],
	}
	_confere(bool(Datapacks.validar(completo)["ok"]), "pack completo válido")
	var mundo_completo := Datapacks.gerar_mundo(completo)
	_confere(mundo_completo["paises"].size() == 2
		and mundo_completo["clubes"].size() == 5,
		"completo substitui a base (2 países, 5 clubes)")
	_confere(GeradorMundo.elenco_do_mundo(mundo_completo, "XYZ-1").size() == 22,
		"elenco gerado p/ clube sem jogadores definidos")

	# --- inválido rejeitado sem quebrar ---
	var invalido := {"nome": "", "modo": "completo", "paises": [
		{"id": "BRA", "clubes": [{"nome": "Só Um", "corPrincipal": "verde",
			"jogadores": [{"nome": "X", "posicao": "XX", "ger": 120}]}]}]}
	var v := Datapacks.validar(invalido)
	_confere(not bool(v["ok"]) and v["erros"].size() >= 3,
		"inválido rejeitado com mensagens (" + str(v["erros"].size()) + " erros)")
	_confere(not bool(Datapacks.salvar(invalido)["ok"]),
		"salvar inválido é recusado")
	_confere(not bool(Datapacks.importar_texto("{quebrado")["ok"]),
		"importar texto quebrado é recusado")
	_confere(not Datapacks.listar().is_empty(),
		"jogo continua listando packs depois dos inválidos")

	# --- múltiplos coexistem + ativo + carreira com pack ---
	_confere(bool(Datapacks.salvar(parcial)["ok"]), "salvou parcial")
	_confere(bool(Datapacks.salvar(completo)["ok"]), "salvou completo")
	ids.clear()
	for m in Datapacks.listar():
		ids.append(str(m["id"]))
	_confere(ids.has("teste-parcial") and ids.has("teste-completo"),
		"dois packs do usuário coexistem com padrão/exemplos")
	Datapacks.definir_ativo("teste-completo")
	_confere(Datapacks.pack_ativo() == "teste-completo",
		"pack ativo p/ nova carreira")
	var pack_ativo := Datapacks.carregar(Datapacks.pack_ativo())
	var carreira := Carreiras.criar(Datapacks.gerar_mundo(pack_ativo),
		"XYZ-1", 1, str(pack_ativo["id"]), str(pack_ativo["nome"]))
	_confere(not carreira.is_empty() and int(carreira["versao"]) == 8
		and str(carreira["packId"]) == "teste-completo",
		"carreira nova nasce no pack escolhido (save v8)")
	_confere(str(GeradorMundo.clube_do_mundo(
		carreira["mundo"], "XYZ-1")["nome"]) == "Alfa FC",
		"mundo da carreira é o do pack")
	_confere(not carreira["partidas"].is_empty(),
		"calendário gerado no mundo do pack")

	# duplicar exemplo vira pack do usuário editável
	var dup := Datapacks.duplicar("brasil-enxuto")
	_confere(bool(dup["ok"]) and str(dup["id"]) != "brasil-enxuto",
		"duplicar exemplo cria cópia do usuário")
	Datapacks.excluir(str(dup["id"]))

	# --- exportar / importar round-trip ---
	var exp := Datapacks.exportar("teste-completo")
	_confere(bool(exp["ok"]) and FileAccess.file_exists(str(exp["caminho"])),
		"exportou p/ arquivo em user://")
	var f := FileAccess.open(str(exp["caminho"]), FileAccess.READ)
	var texto := f.get_as_text()
	f.close()
	Datapacks.excluir("teste-completo")
	_confere(Datapacks.carregar("teste-completo").is_empty(),
		"excluir remove o pack do usuário")
	var imp := Datapacks.importar_texto(texto)
	_confere(bool(imp["ok"]), "importar o exportado funciona")
	var reimportado := Datapacks.carregar(str(imp["id"]))
	_confere(str(reimportado.get("nome", "")) == "Teste completo"
		and Datapacks.gerar_mundo(reimportado)["clubes"].size() == 5,
		"round-trip preserva o pack")
	Datapacks.excluir(str(imp["id"]))

	# importar de arquivo na pasta de importação
	var caminho_imp := Datapacks.PASTA_IMPORTAR + "/teste-importado.json"
	var arquivo_imp := FileAccess.open(caminho_imp, FileAccess.WRITE)
	arquivo_imp.store_string(JSON.stringify({
		"formato": "top-soccer-datapack", "nome": "Teste importado",
		"modo": "parcial", "paises": [{"id": "BRA", "clubes": [
			{"id": "BRA-2", "nome": "Importado FC"}]}]}))
	arquivo_imp.close()
	var resultados := Datapacks.importar_arquivos()
	var importou := false
	for r in resultados:
		if bool(r["ok"]):
			importou = true
			Datapacks.excluir(str(r["id"]))
	_confere(importou, "importou arquivo da pasta de importação")
	DirAccess.remove_absolute(caminho_imp)

	# --- editor: criar do padrão, editar, salvar e usar ---
	var editado := Datapacks.pack_completo_do_padrao("Teste editor")
	editado["id"] = "teste-editor"
	var bra: Dictionary = editado["paises"][0]
	bra["clubes"][0]["nome"] = "Editado FC"
	bra["clubes"][0]["forca"] = 88
	bra["clubes"][0]["jogadores"] = [
		{"nome": "Editado Craque", "posicao": "MO", "idade": 23,
			"ger": 89, "potencial": 92}]
	bra["clubes"].append({"id": "BRA-99", "nome": "Novo Clube FC",
		"corPrincipal": "#224466", "corSecundaria": "#ffffff", "forca": 70})
	_confere(bool(Datapacks.salvar(editado)["ok"]), "editor salvou o pack")
	var mundo_editor := Datapacks.gerar_mundo(Datapacks.carregar("teste-editor"))
	_confere(str(GeradorMundo.clube_do_mundo(mundo_editor, "BRA-1")["nome"])
		== "Editado FC", "clube editado aparece no mundo")
	_confere(not GeradorMundo.clube_do_mundo(mundo_editor, "BRA-99").is_empty(),
		"clube adicionado no editor aparece no mundo")
	var carreira_editor := Carreiras.criar(mundo_editor, "BRA-99", 2,
		"teste-editor", "Teste editor")
	_confere(not carreira_editor.is_empty()
		and str(carreira_editor["packId"]) == "teste-editor",
		"carreira nova usa o pack do editor")

	# --- migração v7 -> v8 ---
	var antiga := Carreiras.criar(GeradorMundo.gerar_mundo(), "BRA-1", 3)
	antiga["versao"] = 7
	antiga.erase("packId")
	antiga.erase("packNome")
	SaveManager.salvar(antiga)
	var migrada := SaveManager.carregar(3)
	_confere(int(migrada["versao"]) == 8
		and str(migrada["packId"]) == "padrao",
		"migração v7->v8: carreira antiga = pack padrão")
	SaveManager.apagar(3)

	_limpar_packs_teste()
	if _falhas > 0:
		printerr("teste_lote7: ", _falhas, " falha(s)")
		quit(1)
	else:
		print("teste_lote7: tudo OK")
		quit(0)
