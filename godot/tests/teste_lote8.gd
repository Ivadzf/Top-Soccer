extends SceneTree

# Teste headless do Lote 8A (competições): godot --headless -s
# tests/teste_lote8.gd — calendário multi-competição, copa nacional,
# continental com vagas por coeficiente, supercopa, ida/volta com
# agregado/pênaltis, migração v8→v9 e API p/ UI.

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _jogar_temporada(carreira: Dictionary) -> void:
	var guarda := 0
	while not bool(carreira["temporadaEncerrada"]) and guarda < 60:
		Temporada.jogar_semana(carreira)
		guarda += 1


func _contar_eventos(carreira: Dictionary, tipo: String) -> int:
	var total := 0
	for evento in carreira["eventos"]:
		if str(evento["tipo"]) == tipo:
			total += 1
	return total


# Volta uma carreira nova p/ o formato v8 (só liga, rodada = rodada
# da liga, sem campos do Lote 8) p/ testar a migração de verdade.
func _rebaixar_para_v8(carreira: Dictionary) -> void:
	var antigas: Array = []
	for p in carreira["partidas"]:
		if str(p.get("tipo", "liga")) != "liga":
			continue
		antigas.append({
			"ligaId": p["ligaId"], "rodada": int(p["rodadaLiga"]),
			"mandanteId": p["mandanteId"], "visitanteId": p["visitanteId"],
			"golsMandante": -1, "golsVisitante": -1,
		})
	carreira["partidas"] = antigas
	carreira.erase("competicoes")
	carreira.erase("totalSemanas")
	carreira.erase("calendarioResumo")
	carreira.erase("classificacaoAnterior")
	carreira["versao"] = 8


func _init() -> void:
	# ---------- calendário e estrutura na criação ----------
	var mundo := GeradorMundo.gerar_mundo()
	var c := Carreiras.criar(mundo, "BRA-1", 1)
	c["seedCarreira"] = "teste-lote8"
	_confere(int(c["versao"]) == 9, "save novo é v9")
	_confere(Temporada.total_semanas(c) == 26,
		"temporada de 26 semanas (14 liga + 3 copa + 8 continental + 1 supercopa)")
	var resumo_cal: Dictionary = c["calendarioResumo"]
	_confere((resumo_cal["semanasLiga"] as Array).size() == 14 and
		(resumo_cal["semanasCopa"] as Array).size() == 3 and
		(resumo_cal["semanasContinental"] as Array).size() == 8 and
		int(resumo_cal["semanaSupercopa"]) == 26,
		"semanas por tipo 14/3/8/1, supercopa na última")
	_confere(str(resumo_cal["sequencia"][0]) == "liga",
		"temporada abre com semana de liga")

	var copas := Competicoes.listar(c, "copa")
	var continentais := Competicoes.listar(c, "continental")
	var supercopas := Competicoes.listar(c, "supercopa")
	_confere(copas.size() == 48 and continentais.size() == 5 and
		supercopas.size() == 48,
		"48 copas + 5 continentais + 48 supercopas")
	_confere(Competicoes.continente_competicao("Oceania") == "Ásia e Oceania",
		"Oceania entra na continental da Ásia")

	var copa_bra := Competicoes.competicao_por_id(c, "copa-BRA")
	_confere((copa_bra["participantes"] as Array).size() == 8 and
		(copa_bra["fases"] as Array).size() == 3 and
		str(copa_bra["fases"][0]["nome"]) == "Quartas de final",
		"copa do Brasil: 8 clubes, quartas/semifinais/final")
	# país de 2 clubes: final direta alinhada com a final das outras
	var pais_dois := ""
	for pais in mundo["paises"]:
		if GeradorMundo.clubes_do_pais(mundo, str(pais["id"])).size() == 2:
			pais_dois = str(pais["id"])
			break
	var copa_dois := Competicoes.competicao_por_id(c, "copa-" + pais_dois)
	_confere((copa_dois["participantes"] as Array).size() == 2 and
		(copa_dois["fases"] as Array).size() == 1 and
		int(copa_dois["semanasFases"][0]) ==
			int(copa_bra["semanasFases"][2]),
		"país de 2 clubes tem copa (final direta na semana da final)")

	# ---------- vagas por coeficiente ----------
	var europa := Competicoes.competicao_por_id(c, "continental-europa")
	_confere((europa["participantes"] as Array).size() == 16 and
		(europa["grupos"] as Array).size() == 4 and
		(europa["semanasFases"] as Array).size() == 8,
		"Europa: 16 clubes, 4 grupos, 8 semanas")
	var vagas_europa: Dictionary = europa["vagas"]
	var soma_vagas := 0
	for pais_id in vagas_europa:
		soma_vagas += int(vagas_europa[pais_id])
	_confere(soma_vagas == 16 and vagas_europa.size() == 16,
		"Europa: 16 vagas p/ os 16 países de maior coeficiente")
	var menor_com_vaga := 999.0
	var maior_sem_vaga := -1.0
	for pais in mundo["paises"]:
		if str(pais["continente"]) != "Europa":
			continue
		var coef := float(c["coeficientes"][pais["id"]])
		if vagas_europa.has(pais["id"]):
			menor_com_vaga = minf(menor_com_vaga, coef)
		else:
			maior_sem_vaga = maxf(maior_sem_vaga, coef)
	_confere(menor_com_vaga >= maior_sem_vaga,
		"vaga continental segue a ordem do coeficiente")
	var america_sul := Competicoes.competicao_por_id(c,
		"continental-america-do-sul")
	var soma_as := 0
	var com_duas := 0
	for pais_id in america_sul["vagas"]:
		soma_as += int(america_sul["vagas"][pais_id])
		if int(america_sul["vagas"][pais_id]) == 2:
			com_duas += 1
	_confere((america_sul["participantes"] as Array).size() == 12 and
		soma_as == 12 and com_duas == 4,
		"América do Sul: 12 vagas, 4 países com 2 (coeficiente)")
	var africa := Competicoes.competicao_por_id(c, "continental-africa")
	_confere((africa["participantes"] as Array).size() == 8 and
		(africa["grupos"] as Array).is_empty() and
		int(africa["fases"][0]["pernas"]) == 2,
		"África: 8 clubes, mata-mata ida/volta sem grupos")

	var proximo := Competicoes.proximo_jogo_usuario(c)
	_confere(not proximo.is_empty() and str(proximo["tipo"]) == "liga" and
		int(proximo["rodada"]) == 1,
		"próximo jogo do usuário: liga na semana 1")

	# ---------- temporada inteira multi-competição ----------
	var tipos_usuario: Dictionary = {}
	var guarda := 0
	while not bool(c["temporadaEncerrada"]) and guarda < 60:
		var resultado := Temporada.jogar_semana(c)
		var detalhe: Dictionary = resultado["detalhe_usuario"]
		if not detalhe.is_empty():
			tipos_usuario[str(detalhe["partida"]["tipo"])] = true
		guarda += 1
	_confere(bool(c["temporadaEncerrada"]) and guarda == 26,
		"temporada encerra em 26 semanas jogadas")
	_confere(tipos_usuario.has("liga") and tipos_usuario.has("copa") and
		tipos_usuario.has("continental"),
		"clube do usuário jogou liga, copa e continental")

	var todas_encerradas := true
	for comp in Competicoes.listar(c):
		if not bool(comp["encerrada"]) or str(comp["campeaoId"]) == "" or \
				str(comp["viceId"]) == "" or \
				str(comp["campeaoId"]) == str(comp["viceId"]):
			todas_encerradas = false
	_confere(todas_encerradas,
		"todas as 101 competições terminam com campeão e vice")
	_confere(_contar_eventos(c, "campeao_copa") == 48 and
		_contar_eventos(c, "campeao_continental") == 5 and
		_contar_eventos(c, "campeao_supercopa") == 48,
		"eventos de campeão p/ sala de troféus (48/5/48)")

	# nenhum clube jogou 2x na mesma semana
	var por_semana_clube: Dictionary = {}
	var duplicou := false
	for p in c["partidas"]:
		for clube_id in [str(p["mandanteId"]), str(p["visitanteId"])]:
			var chave: String = str(p["rodada"]) + ":" + clube_id
			if por_semana_clube.has(chave):
				duplicou = true
			por_semana_clube[chave] = true
	_confere(not duplicou, "nenhum clube joga 2 partidas na mesma semana")

	# tabela/artilharia da liga sem contaminação de copa/continental
	var tab_bra := Temporada.tabela(c, "BRA")
	_confere(tab_bra.size() == 8 and int(tab_bra[0]["jogos"]) == 14,
		"tabela BRA só com os 14 jogos de liga")
	var gols_liga_bra := 0
	for evento in c["eventos"]:
		if str(evento["tipo"]) == "gol":
			var dados: Dictionary = evento["dados"]
			if str(dados.get("tipo", "")) == "liga" and \
					str(dados.get("ligaId", "")) == "BRA":
				gols_liga_bra += 1
	var soma_artilharia := 0
	for linha in Temporada.artilharia(c, "BRA"):
		soma_artilharia += int(linha["stats"]["gols"])
	_confere(soma_artilharia == gols_liga_bra and gols_liga_bra > 0,
		"artilharia BRA soma só gols de liga")
	# stats da temporada contam todas as competições (prêmios)
	var max_jogos := 0
	for jogador_id in c["stats"]:
		max_jogos = maxi(max_jogos, int(c["stats"][jogador_id]["jogos"]))
	_confere(max_jogos > 14,
		"stats da temporada incluem copa/continental (jogos > 14)")

	# ida/volta: agregado e vencedor coerentes nas quartas da Europa
	var chave_europa := Competicoes.chaveamento(c, "continental-europa")
	var ida_volta_ok := true
	var quartas := 0
	for confronto in chave_europa:
		if str(confronto["fase"]) != "Quartas de final":
			continue
		quartas += 1
		var partidas: Array = confronto["partidas"]
		if partidas.size() != 2:
			ida_volta_ok = false
			continue
		var agg_a := int(partidas[0]["golsMandante"]) + \
			int(partidas[1]["golsVisitante"])
		var agg_b := int(partidas[0]["golsVisitante"]) + \
			int(partidas[1]["golsMandante"])
		if int(confronto["agregadoA"]) != agg_a or \
				int(confronto["agregadoB"]) != agg_b:
			ida_volta_ok = false
		if agg_a != agg_b:
			var esperado := str(confronto["clubeAId"]) if agg_a > agg_b \
				else str(confronto["clubeBId"])
			if str(confronto["vencedorId"]) != esperado:
				ida_volta_ok = false
		elif int(partidas[1]["penaltisMandante"]) < 0 or \
				int(partidas[1]["penaltisMandante"]) == \
				int(partidas[1]["penaltisVisitante"]):
			ida_volta_ok = false
	_confere(quartas == 4 and ida_volta_ok,
		"quartas Europa ida/volta: agregado e vencedor/pênaltis coerentes")

	# supercopa: campeão da liga × campeão da copa (ou vice da liga)
	var supercopa_ok := true
	for comp in supercopas:
		var pais_id := str(comp["paisId"])
		var participantes: Array = comp["participantes"]
		var copa := Competicoes.competicao_por_id(c, "copa-" + pais_id)
		if participantes.size() != 2 or \
				str(participantes[0]) != str(c["campeoes"][pais_id]):
			supercopa_ok = false
			continue
		var tab := Temporada.tabela(c, pais_id)
		var esperado := str(copa["campeaoId"])
		if esperado == str(participantes[0]):
			esperado = str(tab[1]["clubeId"])
		if str(participantes[1]) != esperado:
			supercopa_ok = false
	_confere(supercopa_ok,
		"supercopas: campeão da liga × campeão da copa (vice se repetido)")

	# API p/ UI
	_confere(Competicoes.chaveamento(c, "copa-BRA").size() == 7,
		"chaveamento copa BRA: 4 quartas + 2 semifinais + final")
	_confere(Competicoes.resultados(c, "continental-europa").size() == 37,
		"resultados Europa: 24 grupos + 8 quartas + 4 semifinais + final")
	var tabelas := Competicoes.tabelas_grupos(c, "continental-europa")
	var grupos_ok := tabelas.size() == 4
	for tabela_grupo in tabelas:
		if (tabela_grupo["linhas"] as Array).size() != 4 or \
				not bool(tabela_grupo["linhas"][0]["classificado"]) or \
				bool(tabela_grupo["linhas"][3]["classificado"]):
			grupos_ok = false
	_confere(grupos_ok, "tabelas de grupo: 4 grupos, 2 classificados cada")
	var gols_copa_bra := 0
	for p in Competicoes.resultados(c, "copa-BRA"):
		gols_copa_bra += int(p["golsMandante"]) + int(p["golsVisitante"])
	var soma_art_copa := 0
	for linha in Competicoes.artilharia_competicao(c, "copa-BRA"):
		soma_art_copa += int(linha["stats"]["gols"])
	_confere(soma_art_copa == gols_copa_bra,
		"artilharia da copa soma os gols da copa")
	var resumo := Competicoes.resumo_temporada(c)
	_confere((resumo["campeoes"] as Dictionary).size() == 101 and
		(resumo["emAndamento"] as Array).is_empty(),
		"resumo da temporada: 101 campeões, nada em andamento")
	var registro: Dictionary = c["premiosHistorico"][0]
	_confere((registro["competicoes"] as Array).size() == 101 and
		(registro["campeoesCopa"] as Dictionary).size() == 48 and
		(registro["campeoesContinental"] as Dictionary).size() == 5,
		"histórico de prêmios guarda snapshot das competições")
	var sala := Premios.sala_de_trofeus(c)
	_confere(int(sala["totalTitulos"]) == int(sala["trofeusLiga"]) +
		int(sala["trofeusCopa"]) + int(sala["trofeusContinental"]) +
		int(sala["trofeusSupercopa"]) and
		int(sala["tecnico"]["titulos"]) == int(sala["totalTitulos"]),
		"sala de troféus soma liga+copa+continental+supercopa")

	# save round-trip v9
	c["slot"] = 3
	_confere(SaveManager.salvar(c), "salvar v9 no slot 3")
	var relida := SaveManager.carregar(3)
	_confere(int(relida["versao"]) == 9 and
		(relida["competicoes"] as Array).size() == 101 and
		typeof(relida["totalSemanas"]) == TYPE_INT and
		Temporada.total_semanas(relida) == 26,
		"save v9 relido com competições e inteiros normalizados")
	SaveManager.apagar(3)

	# ---------- virada: vagas pela classificação anterior ----------
	var campeao_bra := str(c["campeoes"]["BRA"])
	Temporada.iniciar_nova_temporada(c)
	_confere(int(c["temporada"]) == 2027 and int(c["semana"]) == 1 and
		Temporada.total_semanas(c) == 26 and
		Competicoes.listar(c).size() == 101,
		"virada gera competições da temporada nova")
	var america_sul2 := Competicoes.competicao_por_id(c,
		"continental-america-do-sul")
	_confere((america_sul2["participantes"] as Array).has(campeao_bra),
		"campeão da liga anterior entra na continental (vaga do país)")

	# ---------- ida/volta agregado empatado → pênaltis (unitário) ----------
	var mundo_u := GeradorMundo.gerar_mundo()
	var cu := Carreiras.criar(mundo_u, "BRA-1", 2)
	cu["seedCarreira"] = "teste-penaltis"
	var comp_u := {"id": "teste-mata", "tipo": "continental",
		"nome": "Teste", "paisId": "", "continente": "Europa",
		"fases": [{"nome": "Semifinais", "pernas": 2, "semanas": [1, 2]}]}
	var confronto_u := {"id": "teste-mata:c0:0", "fase": "Semifinais",
		"faseIndice": 0, "chave": 0, "clubeAId": "BRA-1",
		"clubeBId": "BRA-2", "partidaIds": [], "vencedorId": "",
		"perdedorId": "", "agregadoA": -1, "agregadoB": -1}
	var ida := Competicoes._nova_partida(cu, comp_u, 0, 0, 1, 1,
		"BRA-1", "BRA-2", "", "teste-mata:c0:0")
	ida["golsMandante"] = 2
	ida["golsVisitante"] = 1
	var volta := Competicoes._nova_partida(cu, comp_u, 0, 0, 2, 2,
		"BRA-2", "BRA-1", "", "teste-mata:c0:0")
	volta["golsMandante"] = 1
	volta["golsVisitante"] = 0 # agregado 2×2
	confronto_u["partidaIds"] = [str(ida["id"]), str(volta["id"])]
	_confere(Competicoes._resolver_confronto(cu, comp_u, confronto_u) and
		int(confronto_u["agregadoA"]) == 2 and
		int(confronto_u["agregadoB"]) == 2 and
		int(volta["penaltisMandante"]) >= 0 and
		int(volta["penaltisMandante"]) != int(volta["penaltisVisitante"]) and
		str(confronto_u["vencedorId"]) in ["BRA-1", "BRA-2"] and
		str(volta["vencedorId"]) == str(confronto_u["vencedorId"]),
		"agregado empatado decide nos pênaltis da volta")
	# jogo único empatado → pênaltis
	var confronto_s := {"id": "teste-mata:c1:0", "fase": "Final",
		"faseIndice": 0, "chave": 0, "clubeAId": "BRA-1",
		"clubeBId": "BRA-2", "partidaIds": [], "vencedorId": "",
		"perdedorId": "", "agregadoA": -1, "agregadoB": -1}
	var unica := Competicoes._nova_partida(cu, comp_u, 0, 0, 0, 3,
		"BRA-1", "BRA-2", "", "teste-mata:c1:0")
	unica["golsMandante"] = 1
	unica["golsVisitante"] = 1
	confronto_s["partidaIds"] = [str(unica["id"])]
	_confere(Competicoes._resolver_confronto(cu, comp_u, confronto_s) and
		int(unica["penaltisMandante"]) != int(unica["penaltisVisitante"]) and
		str(unica["vencedorId"]) != "",
		"jogo único empatado decide nos pênaltis")

	# ---------- migração v8→v9 no meio da temporada ----------
	var mundo_m := GeradorMundo.gerar_mundo()
	var cm := Carreiras.criar(mundo_m, "BRA-1", 1)
	cm["seedCarreira"] = "teste-migracao-lote8"
	_rebaixar_para_v8(cm)
	cm["semana"] = 5
	for p in cm["partidas"]:
		if int(p["rodada"]) < 5:
			p["golsMandante"] = 2
			p["golsVisitante"] = 1
	var tab_antes := Temporada.tabela(cm, "BRA")
	SaveManager._normalizar(cm)
	_confere(SaveManager._migrar_se_preciso(cm), "migração v8 aceita")
	_confere(int(cm["versao"]) == 9 and int(cm["semana"]) == 5 and
		Competicoes.listar(cm).size() == 101 and
		Temporada.total_semanas(cm) > 14,
		"migração entra já nas competições e expande a temporada")
	var tab_depois := Temporada.tabela(cm, "BRA")
	var tabela_intacta := tab_antes.size() == tab_depois.size()
	for i in tab_antes.size():
		if str(tab_antes[i]["clubeId"]) != str(tab_depois[i]["clubeId"]) or \
				int(tab_antes[i]["pontos"]) != int(tab_depois[i]["pontos"]) or \
				int(tab_antes[i]["jogos"]) != int(tab_depois[i]["jogos"]):
			tabela_intacta = false
	_confere(tabela_intacta, "tabela da liga intacta na migração")
	var proximo_m := Competicoes.proximo_jogo_usuario(cm)
	_confere(not proximo_m.is_empty() and int(proximo_m["rodada"]) >= 5,
		"próximo jogo migrado não volta no tempo")
	_jogar_temporada(cm)
	var migrada_ok := bool(cm["temporadaEncerrada"])
	for comp in Competicoes.listar(cm):
		if not bool(comp["encerrada"]) or str(comp["campeaoId"]) == "":
			migrada_ok = false
	_confere(migrada_ok and int(Temporada.tabela(cm, "BRA")[0]["jogos"]) == 14,
		"temporada migrada termina com todos os campeões e liga completa")

	# ---------- migração v8 com temporada encerrada ----------
	var mundo_f := GeradorMundo.gerar_mundo()
	var cf := Carreiras.criar(mundo_f, "BRA-1", 1)
	cf["seedCarreira"] = "teste-migracao-fim-lote8"
	_rebaixar_para_v8(cf)
	for p in cf["partidas"]:
		p["golsMandante"] = 1
		p["golsVisitante"] = 0
	cf["semana"] = 14
	cf["temporadaEncerrada"] = true
	cf["campeoes"] = {}
	for pais in mundo_f["paises"]:
		var tab_f := Temporada.tabela(cf, str(pais["id"]))
		if not tab_f.is_empty():
			cf["campeoes"][pais["id"]] = tab_f[0]["clubeId"]
	SaveManager._normalizar(cf)
	SaveManager._migrar_se_preciso(cf)
	_confere(int(cf["versao"]) == 9 and Competicoes.listar(cf).is_empty() and
		(cf["classificacaoAnterior"].get("BRA", []) as Array).size() == 8,
		"encerrada migra sem competição retroativa, com classificação")
	Temporada.iniciar_nova_temporada(cf)
	_confere(Competicoes.listar(cf).size() == 101 and
		Temporada.total_semanas(cf) == 26,
		"virada pós-migração gera as competições")

	# ---------- mundo pequeno (datapack completo enxuto) ----------
	for paises_mantidos in [["BRA"], ["BRA", "ARG"]]:
		var mundo_p := GeradorMundo.gerar_mundo()
		var paises_filtrados: Array = []
		var clubes_filtrados: Array = []
		var jogadores_filtrados: Array = []
		for pais in mundo_p["paises"]:
			if paises_mantidos.has(str(pais["id"])):
				paises_filtrados.append(pais)
		for clube in mundo_p["clubes"]:
			if paises_mantidos.has(str(clube["paisId"])):
				clubes_filtrados.append(clube)
		for jogador in mundo_p["jogadores"]:
			if paises_mantidos.has(str(jogador["paisId"])):
				jogadores_filtrados.append(jogador)
		mundo_p["paises"] = paises_filtrados
		mundo_p["clubes"] = clubes_filtrados
		mundo_p["jogadores"] = jogadores_filtrados
		var cp := Carreiras.criar(mundo_p, "BRA-1", 2)
		cp["seedCarreira"] = "teste-mundo-pequeno-" + str(paises_mantidos.size())
		_jogar_temporada(cp)
		var pequeno_ok := bool(cp["temporadaEncerrada"])
		for comp in Competicoes.listar(cp):
			if not bool(comp["encerrada"]) or str(comp["campeaoId"]) == "":
				pequeno_ok = false
		_confere(pequeno_ok,
			"mundo com " + str(paises_mantidos.size()) +
			" país(es) fecha a temporada (" +
			str(Temporada.total_semanas(cp)) + " semanas, " +
			str(Competicoes.listar(cp).size()) + " competições)")

	if _falhas == 0:
		print("TODOS OS TESTES DO LOTE 8 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) do Lote 8 falharam")
	quit(1 if _falhas > 0 else 0)
