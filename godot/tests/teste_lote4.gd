extends SceneTree

# Teste headless do Lote 4 (mercado): janela, filtros, proposta
# aceita/recusada/contraproposta/multa, compra debita e repara
# escalação, venda credita, empréstimo sai e retorna na virada, IA
# transfere sem quebrar elencos/orçamentos, histórico/saldo e
# migração v3->v5 (passando pelo v4).
# Rodar: godot --headless -s tests/teste_lote4.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _elenco(mundo: Dictionary, clube_id: String) -> Array:
	return GeradorMundo.elenco_do_mundo(mundo, clube_id)


func _init() -> void:
	var mundo := GeradorMundo.gerar_mundo()
	var carreira := Carreiras.criar(mundo, "BRA-1", 1)
	_confere(int(carreira["versao"]) == 9, "save v9 na criação")
	_confere(Mercado.janela_aberta(carreira), "janela aberta na semana 1")
	carreira["semana"] = 6
	_confere(not Mercado.janela_aberta(carreira), "janela fechada na semana 6")
	carreira["semana"] = 13
	_confere(Mercado.janela_aberta(carreira), "janela do meio aberta na semana 13")
	carreira["semana"] = 1

	# multa escala com idade/potencial e fica acima do valor
	var jovem := {"valor": 20.0, "idade": 20, "potencial": 90, "ger": 78}
	var veterano := {"valor": 20.0, "idade": 34, "potencial": 80, "ger": 80}
	_confere(Mercado.multa_de(jovem) > Mercado.multa_de(veterano),
		"multa do jovem > multa do veterano")
	_confere(Mercado.multa_de(veterano) > 20.0, "multa acima do valor")

	# filtros do mercado
	var todos := Mercado.buscar(carreira, {})
	_confere(todos.size() == 60, "busca limitada a 60")
	_confere(todos.all(func(j: Dictionary) -> bool:
		return str(j["clubeId"]) != "BRA-1"), "busca não lista meu elenco")
	var atacantes := Mercado.buscar(carreira,
		{"posicao": "AT", "idadeMax": 24, "gerMin": 70})
	var filtro_at_ok := not atacantes.is_empty()
	for j in atacantes:
		if str(j["posicao"]) != "AT" or int(j["idade"]) > 24 or int(j["ger"]) < 70:
			filtro_at_ok = false
	_confere(filtro_at_ok, "filtro posição/idade/GER")
	var baratos := Mercado.buscar(carreira, {"valorMax": 5.0})
	_confere(baratos.all(func(j: Dictionary) -> bool:
		return float(j["valor"]) <= 5.0), "filtro valor máximo")
	var do_brasil := Mercado.buscar(carreira, {"paisId": "BRA"})
	var filtro_pais_ok := not do_brasil.is_empty()
	for j in do_brasil:
		if str(GeradorMundo.clube_do_mundo(mundo, str(j["clubeId"]))["paisId"]) != "BRA":
			filtro_pais_ok = false
	_confere(filtro_pais_ok, "filtro país")
	var alvo_nome: Dictionary = todos[0]
	var por_nome := Mercado.buscar(carreira,
		{"nome": str(alvo_nome["nome"]).split(" ")[0]})
	_confere(por_nome.any(func(j: Dictionary) -> bool:
		return str(j["id"]) == str(alvo_nome["id"])), "busca por nome")
	var ordenados := Mercado.buscar(carreira, {"ordenacao": "idade"})
	_confere(int(ordenados[0]["idade"]) <= int(ordenados[1]["idade"]),
		"ordenação por idade")

	# proposta recusada (oferta baixa) e contraproposta
	carreira["orcamento"] = 500
	var alvo: Dictionary = {}
	for j in Mercado.buscar(carreira, {"gerMin": 75}):
		if float(j["valor"]) >= 10.0:
			alvo = j
			break
	_confere(not alvo.is_empty(), "alvo p/ negociação encontrado")
	var pedido := Mercado.preco_pedido(carreira, alvo)
	var recusada := Mercado.propor_compra(carreira, str(alvo["id"]), 1)
	_confere(str(recusada["status"]) == "recusada", "oferta baixa recusada")
	var contra := Mercado.propor_compra(carreira, str(alvo["id"]),
		int(pedido * 0.85))
	_confere(str(contra["status"]) == "contraproposta" and
		int(contra["contraproposta"]) > int(pedido * 0.85),
		"contraproposta acima da oferta")

	# compra aceita: debita, muda de clube, evento registrado
	var orcamento_antes := int(carreira["orcamento"])
	var vendedor_id := str(alvo["clubeId"])
	var orc_vendedor_antes := Mercado.orcamento_de(carreira, vendedor_id)
	var aceita := Mercado.fechar_compra(carreira, str(alvo["id"]),
		int(contra["contraproposta"]))
	_confere(str(aceita["status"]) == "aceita", "contraproposta aceita compra")
	_confere(str(alvo["clubeId"]) == "BRA-1", "comprado mudou p/ meu clube")
	_confere(int(carreira["orcamento"]) ==
		orcamento_antes - int(contra["contraproposta"]), "compra debitou orçamento")
	_confere(Mercado.orcamento_de(carreira, vendedor_id) ==
		orc_vendedor_antes + int(contra["contraproposta"]),
		"vendedor creditado")
	_confere(_elenco(mundo, "BRA-1").size() == 23, "elenco cresceu p/ 23")

	# pagar multa: contratação direta
	var alvo2: Dictionary = Mercado.buscar(carreira, {"gerMin": 72})[0]
	var multa2 := int(ceilf(Mercado.multa_de(alvo2)))
	var orc_antes2 := int(carreira["orcamento"])
	var resultado_multa := Mercado.pagar_multa(carreira, str(alvo2["id"]))
	_confere(str(resultado_multa["status"]) == "aceita" and
		int(resultado_multa["valor"]) == multa2, "multa paga contrata")
	_confere(int(carreira["orcamento"]) == orc_antes2 - multa2,
		"multa debitou orçamento")

	# fora da janela não negocia
	carreira["semana"] = 6
	var alvo3: Dictionary = Mercado.buscar(carreira, {})[0]
	_confere(str(Mercado.propor_compra(carreira, str(alvo3["id"]), 50)["status"])
		== "erro", "proposta fora da janela bloqueada")
	_confere(str(Mercado.pagar_multa(carreira, str(alvo3["id"]))["status"])
		== "erro", "multa fora da janela bloqueada")
	carreira["semana"] = 1

	# vender titular repara a escalação (substituto entra)
	Gestao.reparar(carreira)
	var titular_id := str(carreira["escalacao"]["titulares"][9])
	var titular := Mercado.jogador_por_id(mundo, titular_id)
	_confere(Mercado.alternar_a_venda(carreira, titular_id) == "",
		"listar titular à venda")
	_confere(bool(titular["aVenda"]), "titular marcado à venda")
	var orc_antes_venda := int(carreira["orcamento"])
	var venda := Mercado.vender_rapido(carreira, titular_id)
	_confere(str(venda["status"]) == "aceita", "venda rápida executou")
	_confere(int(carreira["orcamento"]) ==
		orc_antes_venda + int(venda["valor"]), "venda creditou orçamento")
	_confere(str(titular["clubeId"]) != "BRA-1", "vendido saiu do clube")
	_confere(Gestao.titulares_escalados(carreira).size() == 11 and
		not (carreira["escalacao"]["titulares"] as Array).has(titular_id),
		"escalação reparada sem o vendido")

	# empréstimo de saída: sai, não vende, retorna na virada
	var emprestavel: Dictionary = Gestao.reservas(carreira)[0]
	var interessados := Mercado.interessados_emprestimo(carreira, emprestavel)
	_confere(interessados.size() > 0 and interessados.size() <= 6,
		"interessados no empréstimo listados")
	var destino_id := str(interessados[0]["clubeId"])
	var taxa := Mercado.taxa_emprestimo(emprestavel, 1)
	var orc_antes_emp := int(carreira["orcamento"])
	_confere(Mercado.emprestar(carreira, str(emprestavel["id"]),
		destino_id, 1, taxa) == "", "empréstimo de saída executou")
	_confere(str(emprestavel["clubeId"]) == destino_id,
		"emprestado joga no destino")
	_confere(int(carreira["orcamento"]) == orc_antes_emp + taxa,
		"taxa de empréstimo creditada")
	_confere(Mercado.alternar_a_venda(carreira, str(emprestavel["id"])) != "",
		"emprestado não pode ser listado à venda")
	_confere(Mercado.emprestar(carreira, str(emprestavel["id"]),
		"BRA-2", 1, 1) != "", "emprestado não empresta de novo")
	_confere(str(Mercado.propor_compra(carreira,
		str(emprestavel["id"]), 99)["status"]) == "erro",
		"emprestado não pode ser comprado")

	# pegar emprestado
	var alvo_emp: Dictionary = {}
	for j in Mercado.buscar(carreira, {"idadeMax": 23}):
		if not Mercado._eh_importante(carreira, j):
			alvo_emp = j
			break
	if not alvo_emp.is_empty():
		var pedido_emp := Mercado.pedir_emprestimo(carreira, str(alvo_emp["id"]))
		_confere(str(pedido_emp["status"]) == "aceita",
			"pedir empréstimo aceito")
		_confere(str(alvo_emp["clubeId"]) == "BRA-1",
			"emprestado recebido no meu elenco")

	# temporada inteira: IA transfere, propostas, nada quebra
	var mundo2 := GeradorMundo.gerar_mundo()
	var carreira2 := Carreiras.criar(mundo2, "BRA-1", 2)
	# lista um jogador p/ atrair propostas
	var listado: Dictionary = Gestao.reservas(carreira2)[0]
	Mercado.alternar_a_venda(carreira2, str(listado["id"]))
	while not bool(carreira2["temporadaEncerrada"]):
		Temporada.jogar_semana(carreira2)
	var historico_ia := Mercado.historico(carreira2, "todas", 2026)
	var so_ia := historico_ia.filter(func(item: Dictionary) -> bool:
		return str(item["tipo"]) == "ia")
	print("transferências da IA na temporada=", so_ia.size(),
		" total=", historico_ia.size())
	_confere(so_ia.size() >= 5, "IA fez transferências na temporada")
	var orcamentos_ok := true
	var elencos_ok := true
	for clube in mundo2["clubes"]:
		if int(clube["orcamento"]) < 0:
			orcamentos_ok = false
		var tamanho := _elenco(mundo2, str(clube["id"])).size()
		if tamanho < 16 or tamanho > 30:
			elencos_ok = false
	_confere(orcamentos_ok, "nenhum orçamento negativo após a temporada")
	_confere(elencos_ok, "elencos dentro dos limites após a temporada")
	_confere(int(carreira2["orcamento"]) >= 0, "meu orçamento não negativou")

	# histórico e saldo conferem com os eventos
	var resumo := Mercado.resumo_por_clube(carreira2, 2026)
	var soma_saldos := 0.0
	var soma_entradas := 0
	var soma_saidas := 0
	for linha in resumo:
		soma_saldos += float(linha["saldo"])
		soma_entradas += int(linha["entradas"])
		soma_saidas += int(linha["saidas"])
		_confere(absf(float(linha["saldo"]) -
			(float(linha["recebido"]) - float(linha["gasto"]))) < 0.01,
			"saldo = recebido - gasto (" + str(linha["clubeNome"]) + ")")
	_confere(absf(soma_saldos) < 0.01, "soma dos saldos do mundo = 0")
	_confere(soma_entradas == historico_ia.size() and
		soma_saidas == historico_ia.size(),
		"entradas/saídas batem com o histórico")
	_confere(Mercado.temporadas_com_transferencias(carreira2).has(2026),
		"temporada listada no histórico")

	# aceitar proposta recebida (forja uma p/ testar o fluxo)
	var mundo3 := GeradorMundo.gerar_mundo()
	var carreira3 := Carreiras.criar(mundo3, "BRA-1", 3)
	var meu_jogador: Dictionary = Gestao.reservas(carreira3)[0]
	carreira3["propostasRecebidas"].append({
		"id": "prop-teste", "jogadorId": str(meu_jogador["id"]),
		"clubeCompradorId": "BRA-2", "valor": 12,
		"temporada": 2026, "semana": 1, "expiraSemana": 3,
	})
	var orc3 := int(carreira3["orcamento"])
	var aceita_prop := Mercado.aceitar_proposta(carreira3, "prop-teste")
	_confere(str(aceita_prop["status"]) == "aceita", "proposta aceita vende")
	_confere(int(carreira3["orcamento"]) == orc3 + 12,
		"proposta creditou orçamento")
	_confere(str(meu_jogador["clubeId"]) == "BRA-2",
		"jogador foi p/ o comprador")
	_confere(carreira3["propostasRecebidas"].is_empty(),
		"proposta consumida some da lista")

	# empréstimo retorna na virada de temporada
	var mundo4 := GeradorMundo.gerar_mundo()
	var carreira4 := Carreiras.criar(mundo4, "BRA-1", 4)
	var jovem_emp: Dictionary = {}
	for j in _elenco(mundo4, "BRA-1"):
		if int(j["idade"]) <= 22:
			jovem_emp = j
			break
	var destino4 := str(Mercado.interessados_emprestimo(
		carreira4, jovem_emp)[0]["clubeId"])
	_confere(Mercado.emprestar(carreira4, str(jovem_emp["id"]), destino4, 1,
		Mercado.taxa_emprestimo(jovem_emp, 1)) == "", "empréstimo p/ virada")
	while not bool(carreira4["temporadaEncerrada"]):
		Temporada.jogar_semana(carreira4)
	Temporada.iniciar_nova_temporada(carreira4)
	_confere(int(carreira4["temporada"]) == 2027, "virada p/ 2027")
	_confere(str(jovem_emp["clubeId"]) == "BRA-1",
		"emprestado retornou na virada")
	_confere(carreira4["emprestimos"].is_empty(),
		"registro de empréstimo limpo após retorno")
	_confere(Mercado.historico(carreira4, "meu", 2027).any(
		func(item: Dictionary) -> bool:
			return str(item["tipo"]) == "retorno_emprestimo"),
		"retorno registrado no histórico")

	# migração v3 -> v5
	var mundo5 := GeradorMundo.gerar_mundo()
	var antiga := Carreiras.criar(mundo5, "BRA-3", 2)
	antiga["versao"] = 3
	antiga.erase("emprestimos")
	antiga.erase("propostasRecebidas")
	antiga.erase("observados")
	antiga.erase("resumoMercadoSemana")
	for j in mundo5["jogadores"]:
		j.erase("multa")
		j.erase("aVenda")
	var orcamento_antiga := int(antiga["orcamento"])
	DirAccess.make_dir_recursive_absolute("user://saves")
	var arquivo := FileAccess.open("user://saves/slot2.json", FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(antiga))
	arquivo.close()
	var migrada := SaveManager.carregar(2)
	_confere(not migrada.is_empty(), "save v3 carrega")
	_confere(int(migrada["versao"]) == 9, "migrou p/ v9")
	_confere(migrada["emprestimos"].is_empty() and
		migrada["propostasRecebidas"].is_empty(),
		"migração com empréstimos/propostas vazios")
	_confere(int(migrada["orcamento"]) == orcamento_antiga,
		"orçamento preservado na migração")
	var algum := Mercado.jogador_por_id(migrada["mundo"],
		str(migrada["mundo"]["jogadores"][0]["id"]))
	_confere(float(algum.get("multa", 0.0)) > 0.0,
		"multa calculada na migração")
	_confere(SaveManager.salvar(migrada), "salvar migrada")
	var relida := SaveManager.carregar(2)
	_confere(int(relida["versao"]) == 9 and
		relida["mundo"]["jogadores"].size() == 3014,
		"round-trip v6 preserva mundo")
	SaveManager.apagar(2)

	if _falhas == 0:
		print("TODOS OS TESTES DO LOTE 4 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) do Lote 4 falharam")
	quit(1 if _falhas > 0 else 0)
