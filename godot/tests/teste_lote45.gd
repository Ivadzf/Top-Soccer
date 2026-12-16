extends SceneTree

# Teste headless do Lote 4.5 (vida do elenco): energia/cansaço,
# lesões, cartões/suspensões, eventos aleatórios, mentalidade/pressão,
# migração v4->v5 e temporada inteira com elenco curto.
# Rodar: godot --headless --path . -s tests/teste_lote45.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _nova_carreira(clube_id: String = "BRA-1") -> Dictionary:
	var mundo := GeradorMundo.gerar_mundo()
	var carreira := Carreiras.criar(mundo, clube_id, 1)
	# seed fixa: simulação/eventos reproduzíveis no teste
	carreira["seedCarreira"] = "teste-lote45:" + clube_id
	return carreira


func _elenco(carreira: Dictionary) -> Array:
	return GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))


func _init() -> void:
	var carreira := _nova_carreira()
	_confere(int(carreira["versao"]) == 6, "save v6 na criação")
	_confere(str(carreira["mentalidade"]) == "equilibrada" and
		str(carreira["pressao"]) == "media", "tática padrão")
	_confere(_elenco(carreira).all(func(j: Dictionary) -> bool:
		return Vida.energia_de(j) == 100 and Vida.disponivel(j)),
		"elenco começa descansado e disponível")

	# --- cansaço derruba o GER efetivo ---
	var jogador: Dictionary = _elenco(carreira)[5]
	var ger_descansado := Gestao.ger_efetivo(jogador, str(jogador["posicao"]))
	jogador["energia"] = 30
	_confere(Vida.penalidade_cansaco(jogador) == 6, "energia 30 = penalidade 6")
	_confere(Gestao.ger_efetivo(jogador, str(jogador["posicao"])) ==
		ger_descansado - 6, "GER efetivo cai com o cansaço")
	jogador["energia"] = 100
	_confere(Vida.penalidade_cansaco(jogador) == 0, "energia cheia sem penalidade")

	# --- energia cai jogando e recupera descansando ---
	for j in carreira["mundo"]["jogadores"]:
		j["energia"] = 80
	var partida_fake := {
		"ligaId": "BRA", "rodada": 1,
		"mandanteId": "BRA-1", "visitanteId": "BRA-2",
		"golsMandante": 0, "golsVisitante": 0,
	}
	var tit_m := Temporada.titulares(carreira["mundo"], "BRA-1", carreira)
	var tit_v := Temporada.titulares(carreira["mundo"], "BRA-2", carreira)
	var ids_titulares: Dictionary = {}
	for j in tit_m + tit_v:
		ids_titulares[str(j["id"])] = true
	var rng := GeradorMundo.Rng.new("teste-energia")
	Vida.processar_partida(carreira, partida_fake, tit_m, tit_v, rng)
	var energia_titular := Vida.energia_media(
		Gestao.titulares_escalados(carreira))
	_confere(energia_titular < 76.0,
		"titulares cansam na partida (média %.1f)" % energia_titular)
	var reserva: Dictionary = Gestao.reservas(carreira)[0]
	var energia_reserva_antes := Vida.energia_de(reserva)
	Vida.encerrar_semana(carreira, {},
		{"BRA-1": true, "BRA-2": true}, ids_titulares)
	_confere(Vida.energia_de(reserva) == mini(100, energia_reserva_antes + 20),
		"reserva recupera +20 na semana")
	_confere(Vida.energia_media(Gestao.titulares_escalados(carreira)) <
		energia_titular + 9.0, "titular recupera pouco (+8)")

	# --- lesão afasta da escalação e volta ---
	var carreira2 := _nova_carreira()
	var titular_id := str(carreira2["escalacao"]["titulares"][9])
	var titular := Mercado.jogador_por_id(carreira2["mundo"], titular_id)
	titular["lesaoSemanas"] = 2
	Gestao.reparar(carreira2)
	_confere(not carreira2["escalacao"]["titulares"].has(titular_id),
		"titular lesionado sai da escalação")
	_confere(carreira2["escalacao"]["titulares"].size() == 11,
		"substituto entra (11 titulares)")
	_confere(not Gestao.trocar(carreira2, 9, titular_id),
		"não dá p/ escalar lesionado na mão")
	for semana in 2:
		var snapshot := Vida.snapshot_indisponiveis(carreira2)
		Vida.encerrar_semana(carreira2, snapshot,
			{str(carreira2["clubeId"]): true}, {})
	_confere(Vida.disponivel(titular), "lesionado volta após cumprir as semanas")
	_confere(carreira2["resumoVidaSemana"].any(
		func(t: String) -> bool: return t.contains("recuperou da lesão")),
		"retorno de lesão avisado no resumo")

	# --- cartões: acúmulo e vermelho suspendem, depois libera ---
	var carreira3 := _nova_carreira()
	var alvo_id := str(carreira3["escalacao"]["titulares"][4])
	var alvo := Mercado.jogador_por_id(carreira3["mundo"], alvo_id)
	alvo["amarelosAcumulados"] = Vida.AMARELOS_PARA_SUSPENSAO - 1
	var cartoes: Array = []
	Vida._aplicar_cartao(carreira3, partida_fake,
		{"id": alvo_id}, "BRA-1", "amarelo", 55, cartoes)
	_confere(int(alvo["suspensao"]) == 1, "3º amarelo acumulado suspende 1 jogo")
	_confere(int(carreira3["stats"][alvo_id]["amarelos"]) == 1,
		"amarelo entra nas estatísticas")
	Gestao.reparar(carreira3)
	_confere(not carreira3["escalacao"]["titulares"].has(alvo_id),
		"suspenso sai da escalação")
	var snapshot3 := Vida.snapshot_indisponiveis(carreira3)
	Vida.encerrar_semana(carreira3, snapshot3, {"BRA-1": true}, {})
	_confere(Vida.disponivel(alvo), "suspensão cumprida libera o jogador")
	Vida._aplicar_cartao(carreira3, partida_fake,
		{"id": alvo_id}, "BRA-1", "vermelho", 80, cartoes)
	_confere(int(alvo["suspensao"]) == 1 and
		int(carreira3["stats"][alvo_id]["vermelhos"]) == 1,
		"vermelho suspende e entra nas estatísticas")
	_confere(cartoes.size() == 2 and str(cartoes[1]["tipo"]) == "vermelho",
		"cartões registrados p/ pós-jogo/partida 2D")

	# --- IA roda elenco cansado e ignora indisponível ---
	var carreira4 := _nova_carreira()
	var elenco_ia := GeradorMundo.elenco_do_mundo(carreira4["mundo"], "BRA-2")
	var atacantes: Array = []
	for j in elenco_ia:
		if str(j["posicao"]) == "AT":
			atacantes.append(j)
	atacantes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["ger"]) > int(y["ger"]))
	var estrela: Dictionary = atacantes[0]
	estrela["ger"] = 88
	estrela["energia"] = 10
	if atacantes.size() > 1:
		atacantes[1]["ger"] = 82
		atacantes[1]["energia"] = 100
	var tit_ia := Temporada.titulares(carreira4["mundo"], "BRA-2", carreira4)
	_confere(not tit_ia.any(func(j: Dictionary) -> bool:
		return str(j["id"]) == str(estrela["id"])),
		"IA poupa estrela exausta (rotação)")
	estrela["energia"] = 100
	estrela["lesaoSemanas"] = 3
	tit_ia = Temporada.titulares(carreira4["mundo"], "BRA-2", carreira4)
	_confere(not tit_ia.any(func(j: Dictionary) -> bool:
		return str(j["id"]) == str(estrela["id"])),
		"IA não escala lesionado")

	# --- mentalidade/pressão mexem na simulação ---
	var ofensiva := Vida.fatores_tatica(
		{"mentalidade": "ofensiva", "pressao": "alta"})
	var defensiva := Vida.fatores_tatica(
		{"mentalidade": "defensiva", "pressao": "baixa"})
	_confere(float(ofensiva["ataque"]) > float(defensiva["ataque"]) and
		float(ofensiva["exposicao"]) > float(defensiva["exposicao"]),
		"ofensiva+alta ataca mais e se expõe mais")
	_confere(Vida.definir_tatica(carreira4, "ofensiva", "alta") and
		str(carreira4["mentalidade"]) == "ofensiva",
		"definir tática persiste na carreira")
	_confere(not Vida.definir_tatica(carreira4, "maluca", "alta"),
		"tática inválida recusada")
	# pressão alta gasta mais energia e rende mais cartões
	var gasto_alta := 0
	var gasto_baixa := 0
	var cartoes_alta := 0
	var cartoes_baixa := 0
	for repeticao in 12:
		for pressao in ["alta", "baixa"]:
			var c := _nova_carreira()
			Vida.definir_tatica(c, "equilibrada", pressao)
			var tm := Temporada.titulares(c["mundo"], "BRA-1", c)
			var tv := Temporada.titulares(c["mundo"], "BRA-2", c)
			var resultado := Vida.processar_partida(c, partida_fake, tm, tv,
				GeradorMundo.Rng.new("pressao-" + str(repeticao)))
			var gasto := 0
			for j in _elenco(c):
				gasto += 100 - Vida.energia_de(j)
			if pressao == "alta":
				gasto_alta += gasto
				cartoes_alta += resultado["cartoes"].filter(
					func(x: Dictionary) -> bool:
						return str(x["clubeId"]) == "BRA-1").size()
			else:
				gasto_baixa += gasto
				cartoes_baixa += resultado["cartoes"].filter(
					func(x: Dictionary) -> bool:
						return str(x["clubeId"]) == "BRA-1").size()
	_confere(gasto_alta > gasto_baixa,
		"pressão alta gasta mais energia (%d > %d)" % [gasto_alta, gasto_baixa])
	_confere(cartoes_alta >= cartoes_baixa,
		"pressão alta rende mais cartões (%d >= %d)" % [cartoes_alta, cartoes_baixa])

	# --- eventos aleatórios: catálogo e efeitos reais ---
	_confere(Vida.CATALOGO_EVENTOS.size() >= 12,
		"catálogo com %d eventos" % Vida.CATALOGO_EVENTOS.size())
	var carreira5 := _nova_carreira()
	var elenco_antes := _elenco(carreira5).size()
	var cartao := Vida.aplicar_evento(carreira5, "prodigio",
		GeradorMundo.Rng.new("evento-prodigio"))
	_confere(_elenco(carreira5).size() == elenco_antes + 1 and
		str(cartao["efeito"]) != "", "prodígio entra no elenco")
	var energia_antes := Vida.energia_media(_elenco(carreira5))
	Vida.aplicar_evento(carreira5, "festa_elenco",
		GeradorMundo.Rng.new("evento-festa"))
	_confere(Vida.energia_media(_elenco(carreira5)) < energia_antes - 10.0,
		"festa cansa o elenco")
	var orcamento_antes := int(carreira5["orcamento"])
	Vida.aplicar_evento(carreira5, "patrocinio",
		GeradorMundo.Rng.new("evento-patrocinio"))
	_confere(int(carreira5["orcamento"]) > orcamento_antes,
		"patrocínio entra no orçamento")
	orcamento_antes = int(carreira5["orcamento"])
	Vida.aplicar_evento(carreira5, "multa_federacao",
		GeradorMundo.Rng.new("evento-multa"))
	_confere(int(carreira5["orcamento"]) < orcamento_antes,
		"multa sai do orçamento")
	var machucado: Dictionary = _elenco(carreira5)[3]
	machucado["lesaoSemanas"] = 5
	Vida.aplicar_evento(carreira5, "medico_milagre",
		GeradorMundo.Rng.new("evento-medico"))
	_confere(int(machucado["lesaoSemanas"]) == 3,
		"departamento médico acelera recuperação")
	# todos os eventos do catálogo aplicam sem quebrar e geram cartão
	var todos_ok := true
	for item in Vida.CATALOGO_EVENTOS:
		var c := _nova_carreira()
		var resultado_evento := Vida.aplicar_evento(c, str(item["id"]),
			GeradorMundo.Rng.new("evento-" + str(item["id"])))
		if resultado_evento.is_empty() or str(resultado_evento["texto"]) == "" or \
				str(resultado_evento["efeito"]) == "":
			todos_ok = false
			printerr("  evento sem cartão/efeito: ", item["id"])
	_confere(todos_ok, "todos os eventos aplicam com texto e efeito")
	_confere(carreira5["noticias"].size() > 0 and
		carreira5["eventos"].any(func(e: Dictionary) -> bool:
			return str(e["tipo"]) == "evento_aleatorio"),
		"evento vira notícia e registro")

	# --- migração v4 -> v5 ---
	var antiga := _nova_carreira("BRA-3")
	antiga["versao"] = 4
	for campo in ["mentalidade", "pressao", "moral", "eventosSemana",
			"resumoVidaSemana", "noticias", "ultimoPosJogo"]:
		antiga.erase(campo)
	for j in antiga["mundo"]["jogadores"]:
		for campo in ["energia", "lesaoSemanas", "suspensao",
				"amarelosAcumulados"]:
			j.erase(campo)
	var orcamento_antiga := int(antiga["orcamento"])
	DirAccess.make_dir_recursive_absolute("user://saves")
	var arquivo := FileAccess.open("user://saves/slot3.json", FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(antiga))
	arquivo.close()
	var migrada := SaveManager.carregar(3)
	_confere(not migrada.is_empty() and int(migrada["versao"]) == 6,
		"save v4 migra p/ v6")
	_confere(str(migrada["mentalidade"]) == "equilibrada" and
		str(migrada["pressao"]) == "media" and
		migrada["eventosSemana"].is_empty() and migrada["noticias"].is_empty(),
		"migração com tática padrão e eventos vazios")
	_confere(GeradorMundo.elenco_do_mundo(migrada["mundo"], "BRA-3").all(
		func(j: Dictionary) -> bool:
			return Vida.energia_de(j) == 100 and Vida.disponivel(j)),
		"migração com energia cheia, sem lesão/suspensão")
	_confere(int(migrada["orcamento"]) == orcamento_antiga,
		"orçamento preservado na migração")
	_confere(SaveManager.salvar(migrada), "salvar migrada v6")
	var relida := SaveManager.carregar(3)
	_confere(int(relida["versao"]) == 6 and
		typeof(relida["mundo"]["jogadores"][0]["energia"]) == TYPE_INT,
		"round-trip v6 com inteiros normalizados")
	SaveManager.apagar(3)

	# --- pós-jogo: posse/chutes/cartões da rodada do jogador ---
	var carreira6 := _nova_carreira()
	var resultado6 := Temporada.jogar_semana(carreira6)
	var detalhe6: Dictionary = resultado6["detalhe_usuario"]
	_confere(not detalhe6.is_empty() and detalhe6.has("cartoes"),
		"detalhe da partida traz cartões")
	var pos: Dictionary = carreira6["ultimoPosJogo"]
	_confere(not pos.is_empty() and int(pos["posseMandante"]) >= 28 and
		int(pos["posseMandante"]) <= 72, "pós-jogo com posse plausível")
	_confere(int(pos["chutesMandante"]) >= int(pos["golsMandante"]) and
		int(pos["chutesGolMandante"]) <= int(pos["chutesMandante"]),
		"pós-jogo com chutes coerentes")

	# --- temporada inteira com elenco curto (lesão/suspensão em massa) ---
	var carreira7 := _nova_carreira()
	var elenco7 := _elenco(carreira7)
	for i in elenco7.size():
		if i % 3 != 0: # 2/3 do elenco fora no começo
			if i % 2 == 0:
				elenco7[i]["lesaoSemanas"] = 3 + (i % 5)
			else:
				elenco7[i]["suspensao"] = 2
			elenco7[i]["energia"] = 35
	var semanas_ok := true
	while not bool(carreira7["temporadaEncerrada"]):
		Temporada.jogar_semana(carreira7)
		if Gestao.titulares_escalados(carreira7).size() != 11:
			semanas_ok = false
		for j in carreira7["mundo"]["jogadores"]:
			var energia := Vida.energia_de(j)
			if energia < 0 or energia > 100:
				semanas_ok = false
	_confere(semanas_ok, "temporada com elenco curto sem travar (11 em campo)")
	_confere(carreira7["campeoes"].size() == 48, "48 campeões mesmo no caos")
	var total_cartoes := 0
	var total_lesoes := 0
	for e in carreira7["eventos"]:
		if str(e["tipo"]) in ["cartao_amarelo", "cartao_vermelho"]:
			total_cartoes += 1
		if str(e["tipo"]) == "lesao":
			total_lesoes += 1
	print("temporada: cartões=", total_cartoes, " lesões=", total_lesoes)
	_confere(total_cartoes > 200, "cartões acontecem no mundo todo")
	_confere(total_lesoes > 20, "lesões acontecem no mundo todo")
	var premio := Temporada.iniciar_nova_temporada(carreira7)
	_confere(int(carreira7["temporada"]) == 2027 and premio >= 0,
		"virada após temporada caótica")
	_confere(_elenco(carreira7).all(func(j: Dictionary) -> bool:
		return Vida.energia_de(j) == 100 and Vida.disponivel(j)),
		"férias resetam energia/lesão/suspensão")

	if _falhas == 0:
		print("TODOS OS TESTES DO LOTE 4.5 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) do Lote 4.5 falharam")
	quit(1 if _falhas > 0 else 0)
