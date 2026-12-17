extends SceneTree

# Testes do Lote 5: nota por partida/MVP, seleção do campeonato,
# prêmios da liga e mundiais, histórico ano a ano (2 temporadas),
# coeficientes, sala de troféus e migração v5 -> v6.
# Rodar: godot --headless -s tests/teste_lote5.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _jogar_temporada(c: Dictionary) -> void:
	var guard := 0
	while not bool(c["temporadaEncerrada"]) and guard < 60:
		Temporada.jogar_semana(c)
		guard += 1


func _init() -> void:
	var mundo := GeradorMundo.gerar_mundo()
	var c := Carreiras.criar(mundo, "BRA-1", 1)
	c["seedCarreira"] = "teste-lote5"
	_confere(int(c["versao"]) == 9, "save novo é v9")
	_confere(c["coeficientes"].size() == c["mundo"]["paises"].size(),
		"coeficientes iniciais p/ todos os países")
	var ranking_inicial := Premios.ranking_coeficientes(c)
	_confere(ranking_inicial.size() == c["mundo"]["paises"].size(),
		"ranking de coeficientes completo")
	var ordenado := true
	for i in range(1, ranking_inicial.size()):
		if float(ranking_inicial[i]["coeficiente"]) > \
				float(ranking_inicial[i - 1]["coeficiente"]):
			ordenado = false
	_confere(ordenado, "ranking de coeficientes ordenado")

	# nota por partida: determinística, na faixa, gol sobe a nota
	var elenco := GeradorMundo.elenco_do_mundo(c["mundo"], "BRA-1")
	var atacante: Dictionary = {}
	for j in elenco:
		if str(j["posicao"]) == "AT":
			atacante = j
			break
	var vitoria := {"rodada": 1, "mandanteId": "BRA-1",
		"visitanteId": "BRA-2", "golsMandante": 2, "golsVisitante": 0}
	var derrota_jogo := {"rodada": 1, "mandanteId": "BRA-1",
		"visitanteId": "BRA-2", "golsMandante": 0, "golsVisitante": 3}
	var base := Premios.nota_partida(c, vitoria, atacante, 0, 0, 0, 0)
	var com_gol := Premios.nota_partida(c, vitoria, atacante, 2, 1, 0, 0)
	var derrota := Premios.nota_partida(c, derrota_jogo, atacante, 0, 0, 1, 1)
	_confere(base >= 3.5 and base <= 10.0, "nota na faixa 3,5–10")
	_confere(com_gol > base + 1.0, "gol/assistência sobem a nota")
	_confere(derrota < base - 1.0, "derrota + vermelho derrubam a nota")
	_confere(Premios.nota_partida(c, vitoria, atacante, 0, 0, 0, 0) == base,
		"nota determinística (mesma seed, mesma nota)")

	# temporada inteira: notas, MVP por partida, prêmios, histórico
	_jogar_temporada(c)
	_confere(bool(c["temporadaEncerrada"]), "temporada encerra")
	var com_nota := 0
	var total_mvps := 0
	for id in c["stats"]:
		var st: Dictionary = c["stats"][id]
		if int(st["jogos"]) > 0:
			if float(st["notaSoma"]) > 0.0:
				com_nota += 1
			total_mvps += int(st["mvps"])
	_confere(com_nota > 100, "notas registradas p/ quem jogou (%d)" % com_nota)
	var partidas_jogadas := 0
	for p in c["partidas"]:
		if int(p["golsMandante"]) >= 0:
			partidas_jogadas += 1
	_confere(total_mvps == partidas_jogadas,
		"um MVP por partida (%d MVPs, %d partidas)" %
		[total_mvps, partidas_jogadas])
	var eventos_mvp := 0
	for e in c["eventos"]:
		if str(e["tipo"]) == "mvp_partida":
			eventos_mvp += 1
	_confere(eventos_mvp == partidas_jogadas, "evento de MVP por partida")

	# seleção do campeonato: 11 válidos, sem repetir, MVP marcado
	var selecao := Premios.selecao_do_campeonato(c, "BRA")
	_confere(selecao.size() == 11, "seleção do campeonato tem 11")
	var ids: Dictionary = {}
	var posicoes: Dictionary = {}
	var mvps_selecao := 0
	for entrada in selecao:
		ids[str(entrada["jogador"]["id"])] = true
		posicoes[str(entrada["posicao"])] = \
			int(posicoes.get(str(entrada["posicao"]), 0)) + 1
		if bool(entrada["mvp"]):
			mvps_selecao += 1
	_confere(ids.size() == 11, "seleção sem jogador repetido")
	_confere(int(posicoes.get("GL", 0)) == 1 and
		int(posicoes.get("ZG", 0)) == 2 and int(posicoes.get("MO", 0)) == 2,
		"seleção 4-3-3 por posição")
	_confere(mvps_selecao == 1, "seleção com exatamente um MVP")

	# prêmios coerentes com as estatísticas
	var da_liga := Premios.premios_da_liga(c, "BRA")
	_confere(not da_liga["mvp"].is_empty() and
		not da_liga["artilheiro"].is_empty() and
		not da_liga["goleiro"].is_empty() and
		not da_liga["revelacao"].is_empty(),
		"prêmios da liga preenchidos")
	_confere(str(da_liga["goleiro"]["posicao"]) == "GL",
		"melhor goleiro é goleiro")
	_confere(int(da_liga["revelacao"]["idade"]) <= 23,
		"revelação é jovem")
	var max_gols := 0
	for linha in Premios.estatisticas(c, {"ligaId": "BRA"}):
		max_gols = maxi(max_gols, int(linha["stats"]["gols"]))
	_confere(int(da_liga["artilheiro"]["valor"]) == max_gols,
		"artilheiro da liga = maior nº de gols")
	var mundial := Premios.premios_mundiais(c)
	_confere(not mundial["jogadorDoAno"].is_empty() and
		not mundial["chuteiraDeOuro"].is_empty() and
		not mundial["goleiroDoAno"].is_empty(),
		"prêmios mundiais preenchidos")
	_confere(int(mundial["chuteiraDeOuro"]["valor"]) >= max_gols,
		"Chuteira de Ouro >= artilheiro da minha liga")

	# histórico fechado da temporada + coeficientes recalculados
	_confere(c["premiosHistorico"].size() == 1, "histórico com 1 temporada")
	var registro: Dictionary = c["premiosHistorico"][0]
	_confere(int(registro["temporada"]) == 2026 and
		not registro["mundial"].is_empty() and
		registro["ligas"].has("BRA") and
		(registro["ligas"]["BRA"]["selecao"] as Array).size() == 11,
		"registro: mundial + seleção da minha liga")
	_confere(not registro["campeoes"].is_empty(), "registro: campeões")
	var coef_bra := float(c["coeficientes"]["BRA"])
	_confere(coef_bra > 40.0 and coef_bra < 110.0,
		"coeficiente do Brasil recalculado (%s)" % str(snappedf(coef_bra, 0.1)))

	# estatísticas globais: filtros e destaques
	var busca := Premios.estatisticas(c, {"nome": "silva", "limite": 5})
	_confere(busca.size() <= 5, "busca por nome respeita limite")
	var so_gl := Premios.estatisticas(c, {"posicao": "GL", "limite": 10})
	var gl_ok := true
	for linha in so_gl:
		if str(linha["jogador"]["posicao"]) != "GL":
			gl_ok = false
	_confere(gl_ok and not so_gl.is_empty(), "filtro por posição (GL)")
	var destaques := Premios.destaques(c, "BRA")
	_confere(destaques.has("artilheiro") and destaques.has("maiorMedia"),
		"destaques da liga (artilheiro/maior média)")

	# sala de troféus / perfil do técnico
	var sala := Premios.sala_de_trofeus(c)
	_confere(int(sala["tecnico"]["jogos"]) > 0 and
		int(sala["tecnico"]["vitorias"]) + int(sala["tecnico"]["empates"]) +
		int(sala["tecnico"]["derrotas"]) == int(sala["tecnico"]["jogos"]),
		"perfil do técnico coerente (J=V+E+D)")
	_confere(int(sala["dominacaoPct"]) >= 0 and
		int(sala["dominacaoPct"]) <= 100,
		"dominação em % válida")

	# segunda temporada: histórico acumula, coeficientes variam
	var coef_antes: Dictionary = c["coeficientes"].duplicate()
	Temporada.iniciar_nova_temporada(c)
	_confere(c["stats"].is_empty() or
		int(c["stats"].values()[0].get("jogos", 0)) == 0,
		"stats da temporada zeram na virada")
	_confere(not c["statsCarreira"].is_empty(),
		"stats de carreira sobrevivem à virada")
	_jogar_temporada(c)
	_confere(c["premiosHistorico"].size() == 2,
		"histórico acumula 2 temporadas")
	var mudou := false
	for pais_id in c["coeficientes"]:
		if absf(float(c["coeficientes"][pais_id]) -
				float(coef_antes.get(pais_id, 0.0))) > 0.01:
			mudou = true
	_confere(mudou, "coeficientes mudam ano a ano")
	var mais := Premios.mais_vezes(c, "jogadorDoAno")
	_confere(not mais.is_empty() and int(mais[0]["vezes"]) >= 1,
		"mais vezes (Jogador do Ano) calculado")

	# migração v5 -> v6: sem notas/MVP/coeficientes/histórico
	var mundo2 := GeradorMundo.gerar_mundo()
	var v5 := Carreiras.criar(mundo2, "BRA-1", 1)
	v5["seedCarreira"] = "teste-migracao-v5"
	Temporada.jogar_semana(v5)
	Temporada.jogar_semana(v5)
	# volta p/ o formato v5
	v5["versao"] = 5
	v5.erase("premiosHistorico")
	v5.erase("coeficientes")
	v5.erase("coeficientesPosAnterior")
	v5.erase("statsCarreira")
	for id in v5["stats"]:
		v5["stats"][id].erase("notaSoma")
		v5["stats"][id].erase("mvps")
	SaveManager._normalizar(v5)
	SaveManager._migrar_se_preciso(v5)
	var normalizada: Dictionary = v5
	_confere(int(normalizada["versao"]) == 9, "migração sobe p/ v9")
	_confere(normalizada["coeficientes"].size() ==
		normalizada["mundo"]["paises"].size(),
		"migração cria coeficientes iniciais")
	_confere(normalizada.has("premiosHistorico") and
		normalizada.has("statsCarreira"),
		"migração cria histórico e stats de carreira")
	var nota_migrada_ok := true
	for id in normalizada["stats"]:
		if not normalizada["stats"][id].has("notaSoma") or \
				not normalizada["stats"][id].has("mvps"):
			nota_migrada_ok = false
	_confere(nota_migrada_ok, "migração zera nota/MVP nos stats antigos")
	# e continua jogável depois da migração
	Temporada.jogar_semana(normalizada)
	var nota_nova := false
	for id in normalizada["stats"]:
		if float(normalizada["stats"][id]["notaSoma"]) > 0.0:
			nota_nova = true
	_confere(nota_nova, "notas voltam a registrar após a migração")

	# migração de temporada já encerrada no v5: fecha prêmios do passado
	var mundo3 := GeradorMundo.gerar_mundo()
	var v5_fim := Carreiras.criar(mundo3, "BRA-1", 1)
	v5_fim["seedCarreira"] = "teste-migracao-fim"
	_jogar_temporada(v5_fim)
	v5_fim["versao"] = 5
	v5_fim.erase("premiosHistorico")
	v5_fim.erase("coeficientes")
	v5_fim.erase("coeficientesPosAnterior")
	v5_fim.erase("statsCarreira")
	for id in v5_fim["stats"]:
		v5_fim["stats"][id].erase("notaSoma")
		v5_fim["stats"][id].erase("mvps")
	SaveManager._normalizar(v5_fim)
	SaveManager._migrar_se_preciso(v5_fim)
	var migrada_fim: Dictionary = v5_fim
	_confere(migrada_fim["premiosHistorico"].size() == 1 and
		not (migrada_fim["premiosHistorico"][0]["mundial"] as Dictionary).is_empty(),
		"migração fecha prêmios da temporada encerrada")

	if _falhas == 0:
		print("TODOS OS TESTES DO LOTE 5 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) do Lote 5 falharam")
	quit(1 if _falhas > 0 else 0)
