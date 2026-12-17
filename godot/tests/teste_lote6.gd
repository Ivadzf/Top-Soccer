extends SceneTree

# Testes do Lote 6: olheiros (contratar/missão/relatório/faixa de
# potencial), academia (fornada/promover/dispensar/evolução),
# nível de treinamento acelerando, negociação de venda com
# chances %, economia sem dinheiro e migração v6 -> v7.
# Rodar: godot --headless -s tests/teste_lote6.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _nova(seed_texto: String) -> Dictionary:
	var mundo := GeradorMundo.gerar_mundo()
	var c := Carreiras.criar(mundo, "BRA-1", 1)
	c["seedCarreira"] = seed_texto
	return c


func _init() -> void:
	var c := _nova("teste-lote6")
	_confere(int(c["versao"]) == 9, "save novo é v9")
	_confere(c["olheiros"].size() == 1, "carreira nova com 1 olheiro inicial")
	_confere(int(c["academia"]["nivel"]) == 1, "academia começa nível 1")
	_confere(c["academia"]["promessas"].size() >= 2,
		"fornada inicial na academia")
	_confere(int(c["nivelTreinamento"]) >= 4 and
		int(c["nivelTreinamento"]) <= 16,
		"nível de treinamento inicial pela força do clube")
	_confere(Estrutura.vagas_academia(c) == 4, "vagas nível 1 = 4")
	_confere(Estrutura.promessas(c).size() <= Estrutura.vagas_academia(c),
		"fornada respeita vagas")

	# --- olheiros: contratar / limite / sem dinheiro ---
	var orcamento_antes := int(c["orcamento"])
	var candidatos := Estrutura.candidatos_olheiro(c)
	_confere(candidatos.size() == 4, "4 candidatos a olheiro")
	_confere(Estrutura.contratar_olheiro(c, str(candidatos[0]["id"])) == "",
		"contratou olheiro")
	_confere(c["olheiros"].size() == 2, "rede com 2 olheiros")
	_confere(int(c["orcamento"]) == orcamento_antes -
		int(candidatos[0]["custoContratacao"]) - int(candidatos[0]["salario"]),
		"contratação debitou custo + salário")
	c["orcamento"] = 0
	var erro_sem_grana := Estrutura.contratar_olheiro(
		c, str(candidatos[1]["id"]))
	_confere(erro_sem_grana != "" and c["olheiros"].size() == 2,
		"sem dinheiro não contrata olheiro")
	_confere(Estrutura.melhorar_academia(c) != "",
		"sem dinheiro não melhora academia")
	_confere(Estrutura.melhorar_treinamento(c) != "",
		"sem dinheiro não melhora treinamento")
	c["orcamento"] = 500

	# --- missão gera relatório coerente ---
	var olheiro: Dictionary = c["olheiros"][0]
	_confere(Estrutura.definir_missao(c, str(olheiro["id"]), {
		"tipo": "regiao", "posicao": "AT", "regiao": "Europa",
		"perfil": "caca_joias", "idadeMax": 21, "gerMin": 0,
		"potencialMin": 0, "duracao": 1,
	}) == "", "missão definida")
	var relatorio := Estrutura.gerar_relatorio(c, olheiro)
	_confere(not relatorio.is_empty(), "relatório com nomes")
	var coerente := true
	for entrada in relatorio:
		var jogador := Mercado.jogador_por_id(
			c["mundo"], str(entrada["jogadorId"]))
		if str(entrada["posicao"]) != "AT" or int(entrada["idade"]) > 21:
			coerente = false
		if int(entrada["potencialMin"]) > int(jogador["potencial"]) or \
				int(entrada["potencialMax"]) < int(jogador["potencial"]):
			coerente = false
		var clube_j := GeradorMundo.clube_do_mundo(
			c["mundo"], str(jogador["clubeId"]))
		var pais_j := GeradorMundo.pais_do_mundo(
			c["mundo"], str(clube_j["paisId"]))
		if str(pais_j["continente"]) != "Europa":
			coerente = false
	_confere(coerente,
		"relatório coerente: posição/idade/região e faixa contém potencial")

	# missão de próximo adversário
	_confere(Estrutura.definir_missao(c, str(olheiro["id"]), {
		"tipo": "proximo_adversario", "duracao": 1,
	}) == "", "missão próximo adversário definida")
	var relatorio_adv := Estrutura.gerar_relatorio(c, olheiro)
	_confere(relatorio_adv.size() == 11,
		"relatório do adversário traz os 11 titulares")

	# semana conclui missão, gera relatório, renova e noticia
	_confere(Estrutura.definir_missao(c, str(olheiro["id"]), {
		"tipo": "livre", "perfil": "normal", "duracao": 1,
	}) == "", "missão livre definida")
	var resumo_semana := Estrutura.processar_semana(c)
	_confere(not (olheiro["ultimoRelatorio"] as Array).is_empty(),
		"semana gerou relatório do olheiro")
	_confere(int(olheiro["missao"]["semanasRestantes"]) == 1,
		"missão renovou sozinha")
	_confere(not resumo_semana.is_empty(), "resumo da semana da estrutura")
	var tem_noticia := false
	for noticia in c["noticias"]:
		if str(noticia["titulo"]) == "Relatório de olheiro":
			tem_noticia = true
	_confere(tem_noticia, "notícia do relatório publicada")

	# --- precisão do potencial: olheiro melhor, faixa mais estreita ---
	var alvo: Dictionary = {}
	for j in c["mundo"]["jogadores"]:
		if str(j["clubeId"]) != "BRA-1" and int(j["idade"]) <= 21:
			alvo = j
			break
	var fraco := {"id": "fraco", "avaliacaoPotencial": 3,
		"jovens": 3, "experiencia": 3}
	var craque := {"id": "craque", "avaliacaoPotencial": 20,
		"jovens": 20, "experiencia": 20}
	var faixa_fraco := Estrutura.faixa_potencial(c, fraco, alvo)
	var faixa_craque := Estrutura.faixa_potencial(c, craque, alvo)
	_confere(int(faixa_craque["largura"]) < int(faixa_fraco["largura"]),
		"olheiro melhor = faixa de potencial mais estreita")
	_confere(int(faixa_craque["min"]) <= int(alvo["potencial"]) and
		int(faixa_craque["max"]) >= int(alvo["potencial"]),
		"faixa do craque contém o potencial real")

	# --- academia: foco, evolução, promover, dispensar ---
	var promessa: Dictionary = Estrutura.promessas(c)[0]
	_confere(Estrutura.definir_foco_promessa(
		c, str(promessa["id"]), "VEL") == "", "foco da promessa definido")
	var ger_antes := int(promessa["ger"])
	promessa["progresso"] = 0.99
	Estrutura.processar_semana(c)
	_confere(int(promessa["ger"]) >= ger_antes,
		"promessa evolui na academia (GER não cai)")
	var elenco_antes := GeradorMundo.elenco_do_mundo(c["mundo"], "BRA-1").size()
	var orc_antes_promocao := int(c["orcamento"])
	var custo_promocao := Estrutura.custo_contrato_promessa(promessa)
	_confere(Estrutura.promover_promessa(c, str(promessa["id"])) == "",
		"promoveu promessa ao elenco")
	_confere(GeradorMundo.elenco_do_mundo(c["mundo"], "BRA-1").size() ==
		elenco_antes + 1, "promovido entrou no elenco principal")
	_confere(int(c["orcamento"]) == orc_antes_promocao - custo_promocao,
		"promoção debitou custo de contrato")
	_confere(Estrutura.promessa_por_id(c, str(promessa["id"])).is_empty(),
		"promovido saiu da base")
	var outra: Dictionary = Estrutura.promessas(c)[0]
	_confere(Estrutura.dispensar_promessa(c, str(outra["id"])) == "" and
		Estrutura.promessa_por_id(c, str(outra["id"])).is_empty(),
		"dispensou promessa")
	_confere(Estrutura.gerar_fornada(c).is_empty(),
		"fornada só 1x por temporada")

	# melhorar academia/treinamento debita e sobe nível
	var nivel_base_antes := Estrutura.nivel_academia(c)
	var orc_antes_melhora := int(c["orcamento"])
	_confere(Estrutura.melhorar_academia(c) == "" and
		Estrutura.nivel_academia(c) == nivel_base_antes + 1,
		"academia melhorou de nível")
	_confere(int(c["orcamento"]) == orc_antes_melhora -
		Estrutura.custo_melhorar_academia(nivel_base_antes),
		"melhoria da academia debitou")
	_confere(Estrutura.custo_melhorar_academia(10) >
		Estrutura.custo_melhorar_academia(2),
		"custo de melhoria cresce com o nível")

	# --- nível de treinamento acelera o treino ---
	var c_lento := _nova("teste-treino-lento")
	var c_rapido := _nova("teste-treino-rapido")
	for carreira_teste in [c_lento, c_rapido]:
		var jovem: Dictionary = {}
		for j in GeradorMundo.elenco_do_mundo(carreira_teste["mundo"], "BRA-1"):
			if int(j["potencial"]) - int(j["ger"]) >= 8 and \
					int(j["idade"]) <= 21:
				jovem = j
				break
		Gestao.definir_treino(carreira_teste, str(jovem["id"]),
			"atributo", "VEL")
	c_lento["nivelTreinamento"] = 1
	c_rapido["nivelTreinamento"] = 20
	_confere(Gestao.fator_nivel_treinamento(c_rapido) >
		Gestao.fator_nivel_treinamento(c_lento),
		"fator de treinamento cresce com o nível")
	for semana in 6:
		Gestao.processar_treino_semanal(c_lento)
		Gestao.processar_treino_semanal(c_rapido)
	var progresso_lento := 0.0
	var progresso_rapido := 0.0
	for id_treino in c_lento["treinos"]:
		progresso_lento = float(c_lento["treinos"][id_treino]["progresso"]) + \
			float(c_lento["treinos"][id_treino].get("ganhos", 0))
	for id_treino in c_rapido["treinos"]:
		progresso_rapido = float(c_rapido["treinos"][id_treino]["progresso"]) + \
			float(c_rapido["treinos"][id_treino].get("ganhos", 0))
	_confere(progresso_rapido > progresso_lento,
		"nível 20 treina mais rápido que nível 1")

	# --- negociação de venda com chances ---
	var c_neg := _nova("teste-negociacao")
	c_neg["semana"] = 1
	var meu_jogador: Dictionary = GeradorMundo.elenco_do_mundo(
		c_neg["mundo"], "BRA-1")[5]
	var comprador: Dictionary = {}
	for clube in c_neg["mundo"]["clubes"]:
		if str(clube["id"]) != "BRA-1" and int(clube["orcamento"]) >= 200:
			comprador = clube
			break
	if comprador.is_empty():
		comprador = GeradorMundo.clube_do_mundo(c_neg["mundo"], "BRA-2")
		comprador["orcamento"] = 500
	c_neg["propostasRecebidas"] = [{
		"id": "prop-teste", "jogadorId": str(meu_jogador["id"]),
		"clubeCompradorId": str(comprador["id"]), "valor": 100,
		"temporada": int(c_neg["temporada"]), "semana": 1,
		"expiraSemana": 3,
	}]
	var proposta: Dictionary = c_neg["propostasRecebidas"][0]
	_confere(Mercado.chances_contraproposta(c_neg, proposta, 100) == 100,
		"pedir o valor da proposta = 100%")
	var chances_meio := Mercado.chances_contraproposta(c_neg, proposta, 105)
	_confere(chances_meio >= 40 and chances_meio <= 85,
		"pedir +5% cai p/ faixa intermediária (%d por cento)" % chances_meio)
	_confere(Mercado.chances_contraproposta(c_neg, proposta, 130) == 0,
		"pedir +30% = 0%")
	_confere(Mercado.passo_negociacao(100) == 2, "passo de negociação 2%")
	# recusa: pedir absurdo (0%) derruba a proposta
	var recusada := Mercado.contrapropor_venda(c_neg, "prop-teste", 130)
	_confere(str(recusada["status"]) == "recusada" and
		c_neg["propostasRecebidas"].is_empty(),
		"contraproposta recusada derruba a proposta")
	_confere(str(meu_jogador["clubeId"]) == "BRA-1",
		"jogador continua no elenco após recusa")
	# aceite: pedir o valor da proposta vende
	c_neg["propostasRecebidas"] = [{
		"id": "prop-teste-2", "jogadorId": str(meu_jogador["id"]),
		"clubeCompradorId": str(comprador["id"]), "valor": 100,
		"temporada": int(c_neg["temporada"]), "semana": 1,
		"expiraSemana": 3,
	}]
	var orc_antes_venda := int(c_neg["orcamento"])
	var aceita := Mercado.contrapropor_venda(c_neg, "prop-teste-2", 100)
	_confere(str(aceita["status"]) == "aceita" and
		str(meu_jogador["clubeId"]) == str(comprador["id"]),
		"contraproposta aceita vende o jogador")
	_confere(int(c_neg["orcamento"]) == orc_antes_venda + 100,
		"venda negociada creditou o orçamento")
	# chances de compra
	var alvo_compra: Dictionary = {}
	for j in c_neg["mundo"]["jogadores"]:
		if str(j["clubeId"]) != "BRA-1":
			alvo_compra = j
			break
	_confere(Mercado.chances_compra(c_neg, alvo_compra,
		int(ceilf(Mercado.multa_de(alvo_compra)))) == 100,
		"oferta na multa = 100% de chances")
	_confere(Mercado.chances_compra(c_neg, alvo_compra, 1) < 45,
		"oferta simbólica = chances baixas")

	# --- temporada inteira + virada (salário, fornada, idade) ---
	var c_temp := _nova("teste-lote6-temporada")
	var olheiro_temp: Dictionary = c_temp["olheiros"][0]
	Estrutura.definir_missao(c_temp, str(olheiro_temp["id"]), {
		"tipo": "livre", "perfil": "pechincha", "duracao": 2,
	})
	var guarda := 0
	while not bool(c_temp["temporadaEncerrada"]) and guarda < 60:
		Temporada.jogar_semana(c_temp)
		guarda += 1
	_confere(bool(c_temp["temporadaEncerrada"]),
		"temporada inteira com olheiros/academia sem travar")
	_confere(not (olheiro_temp["ultimoRelatorio"] as Array).is_empty(),
		"relatórios chegaram durante a temporada")
	var promessas_antes := Estrutura.promessas(c_temp).size()
	Temporada.iniciar_nova_temporada(c_temp)
	_confere(int(c_temp["temporada"]) == 2027, "virada p/ 2027")
	_confere(Estrutura.promessas(c_temp).size() >= promessas_antes,
		"fornada nova na virada")
	_confere(c_temp["olheiros"].size() >= 1,
		"olheiro segue após salário da virada")
	var idades_ok := true
	for promessa_v in Estrutura.promessas(c_temp):
		if int(promessa_v["idade"]) >= 20:
			idades_ok = false
	_confere(idades_ok, "nenhuma promessa com 20+ na base")

	# --- migração v6 -> v7 ---
	var v6 := _nova("teste-migracao-v6")
	v6["versao"] = 6
	v6.erase("olheiros")
	v6.erase("academia")
	v6.erase("nivelTreinamento")
	v6.erase("resumoBaseSemana")
	var normalizada: Dictionary = JSON.parse_string(JSON.stringify(v6))
	SaveManager._normalizar(normalizada)
	SaveManager._migrar_se_preciso(normalizada)
	_confere(int(normalizada["versao"]) == 9, "migração sobe p/ v9")
	_confere(normalizada["olheiros"].size() == 1,
		"migração dá 1 olheiro inicial")
	_confere(int(normalizada["academia"]["nivel"]) == 1 and
		(normalizada["academia"]["promessas"] as Array).is_empty(),
		"migração: academia nível 1 vazia")
	_confere(int(normalizada["nivelTreinamento"]) > 0,
		"migração: nível de treinamento inicial")
	_confere(not Estrutura.gerar_fornada(normalizada).is_empty(),
		"migrado pode captar a fornada")

	# salvar e reler mantém estrutura
	var c_save := _nova("teste-lote6-save")
	Estrutura.definir_missao(c_save, str(c_save["olheiros"][0]["id"]), {
		"tipo": "regiao", "posicao": "ZG", "duracao": 3,
	})
	SaveManager.salvar(c_save)
	var relida := SaveManager.carregar(1)
	_confere(not relida.is_empty() and int(relida["versao"]) == 9 and
		relida["olheiros"].size() == 1 and
		str(relida["olheiros"][0]["missao"].get("posicao", "")) == "ZG" and
		relida["academia"]["promessas"].size() ==
			c_save["academia"]["promessas"].size(),
		"salvar/reler mantém olheiros, missão e academia")

	if _falhas == 0:
		print("TODOS OS TESTES DO LOTE 6 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) do Lote 6 falharam")
	quit(1 if _falhas > 0 else 0)
