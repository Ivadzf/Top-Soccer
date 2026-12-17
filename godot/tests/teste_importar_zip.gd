extends SceneTree

# Teste da importação de datapack por ZIP da comunidade (formato
# WSC: clubs.csv/players.csv/settings.csv "ID,Nome" + club_logos/).
# Conversão cosmética: nomes na ordem dos IDs renomeiam a base na
# ordem dela, logo vira escudo. Rodar:
# godot --headless -s tests/teste_importar_zip.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _zip_sintetico(caminho: String) -> void:
	var imagem := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0.8, 0.1, 0.1))
	var empacotador := ZIPPacker.new()
	empacotador.open(caminho)
	empacotador.start_file("settings.csv")
	empacotador.write_file(
		"DataPackID,teste\r\nTemplateName,default\r\nDataPackAuthor,Teste Zip\r\n"
			.to_utf8_buffer())
	empacotador.close_file()
	# fora de ordem, nome com vírgula entre aspas, duplicado e vazio
	empacotador.start_file("clubs.csv")
	empacotador.write_file(
		"30,Clube Trinta\r\n10,\"Clube, Dez\"\r\n20,Clube Vinte\r\n10,Duplicado\r\n40,\r\n"
			.to_utf8_buffer())
	empacotador.close_file()
	empacotador.start_file("players.csv")
	empacotador.write_file(
		"99,Jogador Noventa e Nove\r\n5,Jogador Cinco\r\n".to_utf8_buffer())
	empacotador.close_file()
	empacotador.start_file("club_logos/10.png")
	empacotador.write_file(imagem.save_png_to_buffer())
	empacotador.close_file()
	empacotador.close()


func _init() -> void:
	Datapacks.excluir("teste-zip-sintetico")
	Datapacks.definir_ativo(Datapacks.ID_PADRAO)
	DirAccess.make_dir_recursive_absolute(Datapacks.PASTA_IMPORTAR)
	var caminho := Datapacks.PASTA_IMPORTAR + "/teste zip sintetico.zip"
	_zip_sintetico(caminho)

	# --- parse + conversão ---
	var r := Datapacks.importar_zip(caminho)
	_confere(bool(r["ok"]), "zip sintético importou: " + str(r["erro"]))
	_confere(int(r["clubesRenomeados"]) == 3,
		"3 clubes renomeados (duplicado/vazio ignorados)")
	_confere(int(r["jogadoresRenomeados"]) == 2, "2 jogadores renomeados")
	_confere(int(r["logos"]) == 1, "1 logo extraído")
	var pack := Datapacks.carregar(str(r["id"]))
	_confere(str(pack.get("autor", "")) == "Teste Zip",
		"autor veio do settings.csv")
	_confere(str(pack.get("descricao", "")).contains("cosmética"),
		"descrição avisa que é conversão cosmética")

	var mundo := Datapacks.gerar_mundo(pack)
	var base := Datapacks._clubes_base_ordenados()
	var primeiro := GeradorMundo.clube_do_mundo(mundo, str(base[0]["clubeId"]))
	var segundo := GeradorMundo.clube_do_mundo(mundo, str(base[1]["clubeId"]))
	_confere(str(primeiro["nome"]) == "Clube, Dez",
		"menor ID renomeia o 1º clube da base (vírgula no nome ok)")
	_confere(str(segundo["nome"]) == "Clube Vinte",
		"ordem por ID, não ordem do arquivo")
	_confere(str(mundo["jogadores"][0]["nome"]) == "Jogador Cinco",
		"jogador de menor ID renomeia o 1º da base")
	_confere(str(primeiro.get("logo", "")) != ""
		and FileAccess.file_exists(str(primeiro["logo"])),
		"logo extraído e ligado ao clube mapeado")
	_confere(str(segundo.get("logo", "")) == "",
		"clube sem logo no zip fica sem logo (fallback desenhado)")

	# --- aparece na lista e pode ativar ---
	var achou := false
	for m in Datapacks.listar():
		if str(m["id"]) == str(r["id"]) and not bool(m["invalido"]):
			achou = true
	_confere(achou, "pack importado aparece válido na lista")

	# --- erros claros ---
	var sem_clubes := Datapacks.PASTA_IMPORTAR + "/sem-clubes.zip"
	var empacotador := ZIPPacker.new()
	empacotador.open(sem_clubes)
	empacotador.start_file("players.csv")
	empacotador.write_file("1,Alguém\n".to_utf8_buffer())
	empacotador.close_file()
	empacotador.close()
	var r2 := Datapacks.importar_zip(sem_clubes)
	_confere(not bool(r2["ok"]) and str(r2["erro"]).contains("clubs.csv"),
		"zip sem clubs.csv rejeitado com mensagem clara")
	var corrompido := Datapacks.PASTA_IMPORTAR + "/corrompido.zip"
	var f := FileAccess.open(corrompido, FileAccess.WRITE)
	f.store_string("isto não é um zip")
	f.close()
	var r3 := Datapacks.importar_zip(corrompido)
	_confere(not bool(r3["ok"]) and str(r3["erro"]).contains("corrompido"),
		"arquivo corrompido rejeitado com mensagem clara")

	# --- excluir remove logos ---
	var pasta_logos := Datapacks.PASTA_LOGOS + "/" + str(r["id"])
	_confere(Datapacks.excluir(str(r["id"])), "excluiu o pack importado")
	_confere(not DirAccess.dir_exists_absolute(pasta_logos),
		"excluir removeu os logos extraídos")

	# --- zip real da comunidade, só leitura (se estiver na VM) ---
	var real := "/home/hatch/workspace/user/files/BRAZIL_2014_0_tb0i.zip"
	if FileAccess.file_exists(real):
		var lido := Datapacks.ler_zip_comunidade(real)
		_confere(bool(lido["ok"]), "zip real da comunidade parseia")
		if bool(lido["ok"]):
			_confere(lido["clubes"].size() > 4000,
				"zip real: %d clubes no clubs.csv" % lido["clubes"].size())
			_confere(lido["jogadores"].size() > 60000,
				"zip real: %d jogadores no players.csv"
					% lido["jogadores"].size())
			_confere(lido["logosPorId"].size() > 4000,
				"zip real: %d logos mapeados por ID"
					% lido["logosPorId"].size())
			_confere(str(lido["settings"].get("DataPackAuthor", "")) != "",
				"zip real: autor lido do settings.csv")
	else:
		print("OK    zip real ausente na VM, parse real pulado")

	# --- seletor de arquivo: caminho arbitrário (Downloads etc.) ---
	# zip sintético FORA das pastas conhecidas, como o SAF entregaria
	var arbitrario := "/tmp/pack escolhido no seletor.zip"
	_zip_sintetico(arbitrario)
	var r4 := Datapacks.importar_caminho(arbitrario)
	_confere(bool(r4["ok"]),
		"importar_caminho importa zip de caminho arbitrário: "
		+ str(r4["erro"]))
	_confere(str(r4.get("nome", "")) == "pack escolhido no seletor",
		"sucesso traz o nome do pack")
	_confere(int(r4.get("clubesRenomeados", 0)) == 3
		and int(r4.get("logos", 0)) == 1,
		"mesmo pipeline: clubes renomeados e logo extraído")
	_confere(not FileAccess.file_exists(
		Datapacks.PASTA_IMPORTAR + "/pack escolhido no seletor.zip"),
		"cópia temporária apagada depois de importar")
	if bool(r4["ok"]):
		Datapacks.excluir(str(r4["id"]))
	DirAccess.remove_absolute(arbitrario)
	var r5 := Datapacks.importar_caminho("/tmp/nao-existe.zip")
	_confere(not bool(r5["ok"]) and str(r5["erro"]).contains("ler"),
		"caminho ilegível rejeitado com mensagem clara")
	var r6 := Datapacks.importar_caminho("/tmp/foto.png")
	_confere(not bool(r6["ok"]) and str(r6["erro"]).contains(".zip"),
		"extensão errada rejeitada com mensagem clara")
	# json pelo mesmo caminho
	var json_arbitrario := "/tmp/pack seletor.json"
	var fj := FileAccess.open(json_arbitrario, FileAccess.WRITE)
	fj.store_string(JSON.stringify({
		"formato": "top-soccer-datapack", "versaoFormato": 1,
		"id": "pack-seletor", "nome": "Pack do Seletor",
		"modo": "parcial", "paises": []}))
	fj.close()
	var r7 := Datapacks.importar_caminho(json_arbitrario)
	_confere(bool(r7["ok"]) and str(r7.get("nome", "")) == "Pack do Seletor",
		"importar_caminho importa json de caminho arbitrário")
	if bool(r7["ok"]):
		Datapacks.excluir(str(r7["id"]))
	DirAccess.remove_absolute(json_arbitrario)

	DirAccess.remove_absolute(caminho)
	DirAccess.remove_absolute(sem_clubes)
	DirAccess.remove_absolute(corrompido)
	Datapacks.definir_ativo(Datapacks.ID_PADRAO)
	if _falhas > 0:
		printerr("FALHAS: ", _falhas)
		quit(1)
	else:
		print("TODOS OS TESTES DE IMPORTAÇÃO ZIP PASSARAM")
		quit(0)
