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


## ZIP sintético genérico p/ variantes: entradas nome -> String
## (UTF-8) ou PackedByteArray (bytes crus: BOM, latin1, UTF-16…).
func _zip_variante(caminho: String, entradas: Dictionary) -> void:
	var empacotador := ZIPPacker.new()
	empacotador.open(caminho)
	for nome in entradas:
		empacotador.start_file(nome)
		var valor: Variant = entradas[nome]
		if typeof(valor) == TYPE_STRING:
			empacotador.write_file((valor as String).to_utf8_buffer())
		else:
			empacotador.write_file(valor)
		empacotador.close_file()
	empacotador.close()


func _latin1(texto: String) -> PackedByteArray:
	var bytes := PackedByteArray()
	for i in texto.length():
		bytes.append(texto.unicode_at(i) & 0xFF)
	return bytes


func _utf16le(texto: String) -> PackedByteArray:
	var bytes := PackedByteArray([0xFF, 0xFE])
	for i in texto.length():
		bytes.append(texto.unicode_at(i) & 0xFF)
		bytes.append((texto.unicode_at(i) >> 8) & 0xFF)
	return bytes


func _com_bom(texto: String) -> PackedByteArray:
	var bytes := PackedByteArray([0xEF, 0xBB, 0xBF])
	bytes.append_array(texto.to_utf8_buffer())
	return bytes


## Importa variante, confere que entrou válida (listar/carregar)
## e devolve {r, pack} p/ asserts extras; quem chama limpa com
## _limpar_variante.
func _importa_variante(rotulo: String, caminho: String) -> Dictionary:
	var r := Datapacks.importar_caminho(caminho)
	_confere(bool(r["ok"]), rotulo + " importou: " + str(r["erro"]))
	var pack := {}
	if bool(r["ok"]):
		pack = Datapacks.carregar(str(r["id"]))
		_confere(not pack.is_empty()
			and bool(Datapacks.validar(pack)["ok"]),
			rotulo + ": pack salvo carrega e valida")
	return {"r": r, "pack": pack}


func _limpar_variante(resultado: Dictionary, caminho: String) -> void:
	var r: Dictionary = resultado["r"]
	if bool(r.get("ok", false)):
		Datapacks.excluir(str(r["id"]))
	DirAccess.remove_absolute(caminho)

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

	# --- zips reais da comunidade, só leitura (se estiverem na VM;
	# no CI não existem e a seção é pulada) ---
	# pipeline completo: importar_caminho -> listar -> carregar
	# -> gerar_mundo, como no celular
	var reais := [
		"/home/hatch/workspace/user/files/BRAZIL_2014_0_tb0i.zip",
		"/home/hatch/workspace/user/files/IBIS_FRANQUIA_final_1_lqes.zip",
		"/home/hatch/workspace/user/files/CORINTHIANS_DA_FIEL_2_a1w1.zip",
	]
	var base_total := Datapacks._clubes_base_ordenados().size()
	for real in reais:
		if not FileAccess.file_exists(real):
			print("OK    zip real ausente, pulado: ", real.get_file())
			continue
		var lido := Datapacks.ler_zip_comunidade(real)
		_confere(bool(lido["ok"]),
			real.get_file() + " parseia: " + str(lido["erro"]))
		if bool(lido["ok"]):
			_confere(lido["clubes"].size() > 4000,
				"%s: %d clubes no clubs.csv"
					% [real.get_file(), lido["clubes"].size()])
			_confere(lido["jogadores"].size() > 60000,
				"%s: %d jogadores no players.csv"
					% [real.get_file(), lido["jogadores"].size()])
			_confere(lido["logosPorId"].size() > 4000,
				"%s: %d logos mapeados por ID"
					% [real.get_file(), lido["logosPorId"].size()])
			_confere(str(lido["settings"].get("DataPackAuthor", "")) != "",
				real.get_file() + ": autor lido do settings.csv")
		var rr := Datapacks.importar_caminho(real)
		_confere(bool(rr["ok"]),
			real.get_file() + " importou: " + str(rr["erro"]))
		if not bool(rr["ok"]):
			continue
		_confere(int(rr["clubesRenomeados"]) == base_total,
			real.get_file() + ": todos os clubes da base renomeados")
		_confere(int(rr["jogadoresRenomeados"]) == base_total * 22,
			real.get_file() + ": todos os jogadores da base renomeados")
		_confere(int(rr["logos"]) >= 100,
			real.get_file() + ": logos extraídos (%d)" % int(rr["logos"]))
		var meta_real := {}
		for m in Datapacks.listar():
			if str(m["id"]) == str(rr["id"]):
				meta_real = m
		_confere(not meta_real.is_empty() and not bool(meta_real["invalido"]),
			real.get_file() + ": aparece válido na lista")
		_confere(int(meta_real.get("jogadores", 0)) == base_total * 22,
			real.get_file() + ": lista conta os jogadores renomeados")
		var pack_real := Datapacks.carregar(str(rr["id"]))
		_confere(not pack_real.is_empty()
			and bool(Datapacks.validar(pack_real)["ok"]),
			real.get_file() + ": carrega e valida")
		var mundo_real := Datapacks.gerar_mundo(pack_real)
		_confere(mundo_real["clubes"].size() == base_total
			and mundo_real["jogadores"].size() == base_total * 22,
			real.get_file() + ": gerar_mundo completo")
		_confere(str(mundo_real["clubes"][0].get("logo", "")) != ""
			and FileAccess.file_exists(
				str(mundo_real["clubes"][0]["logo"])),
			real.get_file() + ": logo do 1º clube existe no disco")
		Datapacks.excluir(str(rr["id"]))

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
	var ffoto := FileAccess.open("/tmp/foto.png", FileAccess.WRITE)
	ffoto.store_buffer(PackedByteArray(
		[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]))
	ffoto.close()
	var r6 := Datapacks.importar_caminho("/tmp/foto.png")
	_confere(not bool(r6["ok"]) and str(r6["erro"]).contains("foto.png")
		and str(r6["erro"]).contains(".zip"),
		"arquivo que não é pack rejeitado com mensagem específica: "
		+ str(r6["erro"]))
	DirAccess.remove_absolute("/tmp/foto.png")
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

	# --- variantes do mundo real (regressão do "não válido" no
	# seletor Android): SAF opaco, CSV de Excel, zip re-zipado… ---
	var clubs_simples := "10,Clube Dez\n20,Clube Vinte\n"
	var settings_simples := "DataPackID,pro\nDataPackAuthor,Autor\n"
	DirAccess.make_dir_recursive_absolute("/tmp/teste_dp_variantes")
	var pasta_v := "/tmp/teste_dp_variantes"

	# SAF de Downloads/WhatsApp: URI opaca, arquivo sem nome nem
	# extensão — fareja o conteúdo, nome genérico válido
	var v_opaco := pasta_v + "/msf%3A123456"
	_zip_variante(v_opaco, {"clubs.csv": clubs_simples,
		"players.csv": "5,Jogador Cinco\n",
		"settings.csv": settings_simples})
	var res_opaco := _importa_variante("SAF opaco sem extensão", v_opaco)
	_confere(str(res_opaco["r"].get("nome", "")) == "Datapack importado",
		"SAF opaco: nome genérico, nunca vazio")
	_limpar_variante(res_opaco, v_opaco)

	# nome com espaços, acentos e parênteses
	var v_acentos := pasta_v + "/Meu Pack Acentuação (final).zip"
	_zip_variante(v_acentos, {"clubs.csv": clubs_simples,
		"settings.csv": settings_simples})
	var res_acentos := _importa_variante("nome com acentos", v_acentos)
	_confere(str(res_acentos["r"].get("nome", "")).contains("Acentuação"),
		"nome com acentos preservado no pack")
	_limpar_variante(res_acentos, v_acentos)

	# nome só de símbolos + settings com DataPackID vazio
	var v_simbolos := pasta_v + "/---.zip"
	_zip_variante(v_simbolos, {"clubs.csv": clubs_simples,
		"settings.csv": "DataPackID,\n"})
	var res_simbolos := _importa_variante("nome ---", v_simbolos)
	_confere(str(res_simbolos["pack"].get("nome", "")) != "",
		"nome --- + settings vazio: pack nasce com nome")
	_limpar_variante(res_simbolos, v_simbolos)

	# CSV do Excel PT-BR: separador ";", cabeçalho, ";" no nome
	var v_pv := pasta_v + "/ponto-e-virgula.zip"
	_zip_variante(v_pv, {
		"clubs.csv": "ID;Nome\n10;Clube; Dez\n20;Clube Vinte\n",
		"players.csv": "ID;Nome\n5;Jogador Cinco\n",
		"settings.csv": "DataPackID;pro\nDataPackAuthor;Autor PV\n"})
	var res_pv := _importa_variante("CSV ponto-e-vírgula", v_pv)
	_confere(int(res_pv["r"].get("clubesRenomeados", 0)) == 2
		and str(res_pv["pack"].get("autor", "")) == "Autor PV",
		"CSV ;: clubes e autor lidos")
	_limpar_variante(res_pv, v_pv)

	# BOM UTF-8 não come a primeira linha nem a 1ª chave
	var v_bom := pasta_v + "/bom.zip"
	_zip_variante(v_bom, {"clubs.csv": _com_bom(clubs_simples),
		"settings.csv": _com_bom(settings_simples)})
	var res_bom := _importa_variante("BOM UTF-8", v_bom)
	_confere(int(res_bom["r"].get("clubesRenomeados", 0)) == 2
		and str(res_bom["pack"].get("autor", "")) == "Autor",
		"BOM: 1º clube e autor preservados")
	_limpar_variante(res_bom, v_bom)

	# Latin-1: acento preservado, sem "�"
	var v_latin1 := pasta_v + "/latin1.zip"
	_zip_variante(v_latin1, {
		"clubs.csv": _latin1("10,São Paulo Acentuação\n20,Grêmio\n"),
		"settings.csv": settings_simples})
	var res_latin1 := _importa_variante("CSV latin1", v_latin1)
	var mundo_latin1 := Datapacks.gerar_mundo(res_latin1["pack"])
	_confere(str(mundo_latin1["clubes"][0]["nome"])
		== "São Paulo Acentuação",
		"latin1: acento do clube preservado")
	_limpar_variante(res_latin1, v_latin1)

	# UTF-16 (Excel "Unicode")
	var v_utf16 := pasta_v + "/utf16.zip"
	_zip_variante(v_utf16, {"clubs.csv": _utf16le(clubs_simples),
		"settings.csv": settings_simples})
	var res_utf16 := _importa_variante("CSV UTF-16", v_utf16)
	_confere(int(res_utf16["r"].get("clubesRenomeados", 0)) == 2,
		"UTF-16: clubes lidos")
	_limpar_variante(res_utf16, v_utf16)

	# pasta raiz + caixa diferente + logo em maiúsculas
	var v_raiz := pasta_v + "/pasta-raiz.zip"
	_zip_variante(v_raiz, {"MeuPack/CLUBS.CSV": clubs_simples,
		"MeuPack/Players.csv": "5,Jogador Cinco\n",
		"MeuPack/SETTINGS.CSV": settings_simples,
		"MeuPack/CLUB_LOGOS/10.WEBP": PackedByteArray([1, 2, 3])})
	var res_raiz := _importa_variante("pasta raiz maiúsculas", v_raiz)
	_confere(int(res_raiz["r"].get("logos", 0)) == 1,
		"pasta raiz: logo achado")
	_limpar_variante(res_raiz, v_raiz)

	# zip feito no Windows: barra invertida nas entradas
	var v_win := pasta_v + "/windows.zip"
	_zip_variante(v_win, {"MeuPack\\clubs.csv": clubs_simples,
		"MeuPack\\settings.csv": settings_simples,
		"club_logos\\10.webp": PackedByteArray([1, 2, 3])})
	var res_win := _importa_variante("backslash Windows", v_win)
	_confere(int(res_win["r"].get("logos", 0)) == 1,
		"backslash: logo achado")
	_limpar_variante(res_win, v_win)

	# zip dentro de zip (download re-zipado)
	var v_interno := pasta_v + "/interno.zip"
	_zip_variante(v_interno, {"clubs.csv": clubs_simples,
		"settings.csv": settings_simples})
	var finterno := FileAccess.open(v_interno, FileAccess.READ)
	var bytes_interno := finterno.get_buffer(finterno.get_length())
	finterno.close()
	var v_externo := pasta_v + "/pack-externo.zip"
	_zip_variante(v_externo, {"MeuPack.zip": bytes_interno,
		"leiame.txt": "oi"})
	var res_externo := _importa_variante("zip dentro de zip", v_externo)
	_confere(str(res_externo["r"].get("nome", "")) == "pack externo",
		"zip dentro de zip: nome vem do ZIP de fora")
	_limpar_variante(res_externo, v_externo)
	DirAccess.remove_absolute(v_interno)

	# settings: ordem, caixa, separador "=", aspas e chave extra
	var v_settings := pasta_v + "/settings-variante.zip"
	_zip_variante(v_settings, {"clubs.csv": clubs_simples,
		"settings.csv": "extra=1\ndatapackauthor = \"Autor Novo\"\n"
			+ "TemplateName,default\nDataPackID,meu-id\n"})
	var res_settings := _importa_variante("settings variante", v_settings)
	_confere(str(res_settings["pack"].get("autor", "")) == "Autor Novo",
		"settings: autor lido apesar de caixa/=/aspas")
	_limpar_variante(res_settings, v_settings)

	# cabeçalho + ID entre aspas + ID "20.0" do Excel
	var v_cab := pasta_v + "/cabecalho.zip"
	_zip_variante(v_cab, {
		"clubs.csv": "ID,Nome\n\"10\",\"Clube Dez\"\n20.0,Clube Vinte\n",
		"settings.csv": settings_simples})
	var res_cab := _importa_variante("cabeçalho/aspas/float", v_cab)
	_confere(int(res_cab["r"].get("clubesRenomeados", 0)) == 2,
		"cabeçalho/aspas/float: 2 clubes")
	_limpar_variante(res_cab, v_cab)

	# nome de arquivo muito longo não estoura cópia nem pack
	var v_longo := pasta_v + "/" + "a".repeat(240) + ".zip"
	_zip_variante(v_longo, {"clubs.csv": clubs_simples,
		"settings.csv": settings_simples})
	var res_longo := _importa_variante("nome longo", v_longo)
	_confere(str(res_longo["pack"].get("nome", "")).length() <= 80,
		"nome longo: nome do pack limitado")
	_limpar_variante(res_longo, v_longo)

	# JSON sem extensão e JSON com id estranho/sem nome
	var v_json := pasta_v + "/987654321"
	var fjson := FileAccess.open(v_json, FileAccess.WRITE)
	fjson.store_string("{\"nome\":\"Pack Sem Extensão\","
		+ "\"modo\":\"Parcial\",\"paises\":[]}")
	fjson.close()
	var res_json := _importa_variante("JSON sem extensão", v_json)
	_confere(str(res_json["r"].get("nome", "")) == "Pack Sem Extensão",
		"JSON sem extensão farejado pelo conteúdo")
	_limpar_variante(res_json, v_json)
	var r_id := Datapacks.importar_texto(
		"{\"id\":\"../Meu Pack!\",\"modo\":\"parcial\",\"paises\":[]}")
	_confere(bool(r_id["ok"]) and not str(r_id["id"]).contains("/")
		and not str(r_id["id"]).contains("."),
		"JSON com id estranho: id vira slug seguro (" + str(r_id["id"]) + ")")
	if bool(r_id["ok"]):
		Datapacks.excluir(str(r_id["id"]))

	# erros sempre específicos, nunca genéricos
	var v_sem := pasta_v + "/so-players.zip"
	_zip_variante(v_sem, {"players.csv": "1,Alguém\n",
		"settings.csv": settings_simples})
	var r_sem := Datapacks.importar_caminho(v_sem)
	_confere(not bool(r_sem["ok"])
		and str(r_sem["erro"]).contains("clubs.csv")
		and str(r_sem["erro"]).contains("players.csv"),
		"sem clubs.csv: erro diz o que achou: " + str(r_sem["erro"]))
	DirAccess.remove_absolute(v_sem)
	var v_vazio := pasta_v + "/so-cabecalho.zip"
	_zip_variante(v_vazio, {"clubs.csv": "ID,Nome\n"})
	var r_vazio := Datapacks.importar_caminho(v_vazio)
	_confere(not bool(r_vazio["ok"])
		and str(r_vazio["erro"]).contains("ID,Nome")
		and str(r_vazio["erro"]).contains("so-cabecalho.zip"),
		"clubs.csv só cabeçalho: erro específico: " + str(r_vazio["erro"]))
	DirAccess.remove_absolute(v_vazio)
	var v_texto := pasta_v + "/falso.zip"
	var ftexto := FileAccess.open(v_texto, FileAccess.WRITE)
	ftexto.store_string("isto não é um zip de verdade")
	ftexto.close()
	var r_texto := Datapacks.importar_caminho(v_texto)
	_confere(not bool(r_texto["ok"])
		and str(r_texto["erro"]).contains("não é um ZIP válido"),
		".zip falso: erro específico: " + str(r_texto["erro"]))
	DirAccess.remove_absolute(v_texto)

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
