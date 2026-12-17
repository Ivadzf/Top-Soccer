extends SceneTree

# Teste headless da lógica pura: godot --headless -s tests/teste_logica.gd
# Confere paridade com o Kotlin (base idêntica), temporada completa,
# virada e round-trip do save.

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _init() -> void:
	var mundo := GeradorMundo.gerar_mundo()
	_confere(mundo["paises"].size() == 48, "48 países")
	_confere(mundo["clubes"].size() == 137, "137 clubes")
	_confere(mundo["jogadores"].size() == 3014, "3014 jogadores")
	var flamengo := GeradorMundo.clube_do_mundo(mundo, "BRA-1")
	print("Flamengo GER médio=", flamengo["gerMedio"], " orçamento=", flamengo["orcamento"])
	_confere(absf(float(flamengo["gerMedio"]) - 80.3) < 0.05, "Flamengo GER médio 80,3 (igual Kotlin)")
	_confere(int(flamengo["orcamento"]) == 77, "Flamengo orçamento 77 (igual Kotlin)")
	var mundo2 := GeradorMundo.gerar_mundo()
	_confere(JSON.stringify(mundo) == JSON.stringify(mundo2), "geração determinística")

	var carreira := Carreiras.criar(mundo, "BRA-1", 1)
	var partidas_liga := 0
	for p in carreira["partidas"]:
		if str(p.get("tipo", "liga")) == "liga":
			partidas_liga += 1
	_confere(partidas_liga == 340, "340 partidas de liga na temporada")
	_confere(carreira["partidas"].size() > 340,
		"copa/continental somam partidas ao calendário")
	_confere(Temporada.total_semanas(carreira) == 26,
		"26 semanas multi-competição (Lote 8A)")

	var detalhe_ok := false
	var gols_total := 0
	while not bool(carreira["temporadaEncerrada"]):
		var resultado := Temporada.jogar_semana(carreira)
		var detalhe: Dictionary = resultado["detalhe_usuario"]
		if not detalhe.is_empty():
			var partida: Dictionary = detalhe["partida"]
			var soma_gols: int = int(partida["golsMandante"]) + int(partida["golsVisitante"])
			if detalhe["gols"].size() == soma_gols:
				detalhe_ok = true
			for gol in detalhe["gols"]:
				if int(gol["minuto"]) < 3 or int(gol["minuto"]) > 90:
					detalhe_ok = false
	for p in carreira["partidas"]:
		gols_total += int(p["golsMandante"]) + int(p["golsVisitante"])
	print("gols na temporada=", gols_total, " partidas=", carreira["partidas"].size(), " média=", float(gols_total) / float(carreira["partidas"].size()))
	_confere(detalhe_ok, "detalhe da partida do usuário com minutos válidos")
	_confere(carreira["campeoes"].size() == 48, "48 campeões de liga")
	var tab := Temporada.tabela(carreira, "BRA")
	_confere(tab.size() == 8 and int(tab[0]["jogos"]) == 14, "tabela BRA completa")
	var artilharia := Temporada.artilharia(carreira, "BRA")
	_confere(not artilharia.is_empty(), "artilharia com jogadores")

	# save round-trip + escrita segura
	_confere(SaveManager.salvar(carreira), "salvar slot 1")
	_confere(SaveManager.salvar(carreira), "salvar de novo (gera .bak)")
	var carregada := SaveManager.carregar(1)
	_confere(not carregada.is_empty(), "carregar slot 1")
	_confere(str(carregada["clubeId"]) == "BRA-1", "clube preservado no save")
	_confere(carregada["mundo"]["jogadores"].size() >= 3014, "elenco preservado (prodígio pode somar)")
	_confere(typeof(carregada["temporada"]) == TYPE_INT, "inteiros normalizados")
	_confere(FileAccess.file_exists("user://saves/slot1.json.bak"), "backup .bak existe")

	# virada de temporada
	var premio := Temporada.iniciar_nova_temporada(carreira)
	print("prêmio do jogador=", premio, " temporada=", carreira["temporada"])
	_confere(int(carreira["temporada"]) == 2027, "virada p/ 2027")
	_confere(carreira["mundo"]["jogadores"].size() >= 3014, "elencos repostos após virada")
	var partidas_liga_nova := 0
	for p in carreira["partidas"]:
		if str(p.get("tipo", "liga")) == "liga":
			partidas_liga_nova += 1
	_confere(partidas_liga_nova == 340 and
		Temporada.total_semanas(carreira) == 26,
		"calendário novo multi-competição")

	SaveManager.apagar(1)
	_confere(SaveManager.carregar(1).is_empty(), "apagar slot limpa save")

	if _falhas == 0:
		print("TODOS OS TESTES PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) falharam")
	quit(1 if _falhas > 0 else 0)
