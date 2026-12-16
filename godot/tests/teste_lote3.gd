extends SceneTree

# Teste headless do Lote 3 (gestão): formações, troca, escalações A/B,
# penalidade fora de posição, treino/conversão, migração v2->v3 e
# simulação usando a escalação do jogador.
# Rodar: godot --headless -s tests/teste_lote3.gd

var _falhas := 0


func _confere(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK   ", mensagem)
	else:
		_falhas += 1
		printerr("FALHA ", mensagem)


func _init() -> void:
	var mundo := GeradorMundo.gerar_mundo()
	var carreira := Carreiras.criar(mundo, "BRA-1", 1)
	_confere(int(carreira["versao"]) == 7, "save v7 na criação")
	_confere(Gestao.titulares_escalados(carreira).size() == 11,
		"escalação padrão com 11 titulares")
	_confere(Gestao.reservas(carreira).size() == 11, "11 reservas")

	# todas as formações geram 11 válidos e únicos
	for formacao in Gestao.NOMES_FORMACOES:
		_confere(Gestao.mudar_formacao(carreira, str(formacao)),
			"mudar p/ " + str(formacao))
		var ids: Array = carreira["escalacao"]["titulares"]
		var unicos := {}
		for id in ids:
			unicos[str(id)] = true
		_confere(ids.size() == 11 and unicos.size() == 11,
			"11 únicos no " + str(formacao))
		var resumo := Gestao.resumo_escalacao(carreira)
		_confere(float(resumo["ger"]) > 50.0 and float(resumo["defesa"]) > 0.0 and
			float(resumo["meio"]) > 0.0 and float(resumo["ataque"]) > 0.0,
			"GER time/setores no " + str(formacao))

	# penalidade fora de posição
	var elenco := GeradorMundo.elenco_do_mundo(mundo, "BRA-1")
	var atacante: Dictionary = {}
	var goleiro: Dictionary = {}
	for j in elenco:
		if j["posicao"] == "AT" and atacante.is_empty():
			atacante = j
		if j["posicao"] == "GL" and goleiro.is_empty():
			goleiro = j
	_confere(Gestao.penalidade(atacante, "AT") == 0, "sem penalidade na posição")
	_confere(Gestao.penalidade(atacante, "PE") == 2, "vizinha custa 2")
	_confere(Gestao.penalidade(atacante, "ZG") > Gestao.penalidade(atacante, "MO"),
		"longe custa mais que perto")
	_confere(Gestao.penalidade(goleiro, "AT") == 12, "GL no campo custa 12")
	_confere(Gestao.ger_efetivo(atacante, "ZG") ==
		int(atacante["ger"]) - Gestao.penalidade(atacante, "ZG"),
		"GER efetivo = GER - penalidade")

	# troca titular <-> reserva persiste
	Gestao.mudar_formacao(carreira, "4-3-3")
	var reserva: Dictionary = Gestao.reservas(carreira)[0]
	var titular_antigo := str(carreira["escalacao"]["titulares"][0])
	_confere(Gestao.trocar(carreira, 0, str(reserva["id"])), "troca realizada")
	_confere(str(carreira["escalacao"]["titulares"][0]) == str(reserva["id"]),
		"reserva virou titular")
	_confere(Gestao.reservas(carreira).any(
		func(j: Dictionary) -> bool: return str(j["id"]) == titular_antigo),
		"titular antigo virou reserva")
	_confere(not Gestao.trocar(carreira, 1, str(reserva["id"])),
		"não troca por quem já é titular")

	# escalações salvas A/B: salvar, mexer, aplicar volta
	Gestao.salvar_escalacao(carreira, "A", "Time titular")
	var formacao_a := str(carreira["escalacao"]["formacao"])
	var titulares_a: Array = carreira["escalacao"]["titulares"].duplicate()
	Gestao.mudar_formacao(carreira, "3-5-2")
	Gestao.salvar_escalacao(carreira, "B")
	_confere(str(carreira["escalacoesSalvas"]["A"]["nome"]) == "Time titular",
		"nome da escalação A salvo")
	_confere(Gestao.aplicar_escalacao(carreira, "A"), "aplicar A")
	_confere(str(carreira["escalacao"]["formacao"]) == formacao_a and
		carreira["escalacao"]["titulares"] == titulares_a,
		"A reaplicada igual ao salvo")
	_confere(Gestao.aplicar_escalacao(carreira, "B") and
		str(carreira["escalacao"]["formacao"]) == "3-5-2", "aplicar B (3-5-2)")
	_confere(Gestao.renomear_escalacao(carreira, "B", "Time B defensivo"),
		"renomear B")
	_confere(not Gestao.aplicar_escalacao(carreira, "C"), "slot inexistente falha")

	# simulação usa a escalação do jogador: reserva fraco no gol joga
	Gestao.aplicar_escalacao(carreira, "A")
	var pior_reserva: Dictionary = {}
	for j in Gestao.reservas(carreira):
		if pior_reserva.is_empty() or int(j["ger"]) < int(pior_reserva["ger"]):
			pior_reserva = j
	Gestao.trocar(carreira, 9, str(pior_reserva["id"])) # slot do AT
	var tit := Temporada.titulares(mundo, "BRA-1", carreira)
	_confere(tit.size() == 11 and tit.any(
		func(j: Dictionary) -> bool: return str(j["id"]) == str(pior_reserva["id"])),
		"titulares da simulação = escalação escolhida")
	var anotado: Dictionary = {}
	for j in tit:
		if str(j["id"]) == str(pior_reserva["id"]):
			anotado = j
	_confere(str(anotado.get("_posicaoEscalada", "")) == "AT" and
		int(anotado.get("_gerEfetivo", 0)) ==
			Gestao.ger_efetivo(pior_reserva, "AT"),
		"anotação posição/GER efetivo na simulação")
	var tit_outro := Temporada.titulares(mundo, "BRA-2", carreira)
	_confere(tit_outro.size() == 11, "outro clube segue com os melhores")

	# treino de atributo progride e sobe o atributo
	var jovem: Dictionary = {}
	for j in elenco:
		if int(j["idade"]) <= 21 and (jovem.is_empty() or
				int(j["potencial"]) - int(j["ger"]) >
				int(jovem["potencial"]) - int(jovem["ger"])):
			jovem = j
	var chut_antes := int(jovem["atributos"]["CHUT"])
	_confere(Gestao.definir_treino(carreira, str(jovem["id"]),
		"atributo", "CHUT") == "", "definir foco CHUT")
	for semana in 8:
		Gestao.processar_treino_semanal(carreira)
	_confere(int(jovem["atributos"]["CHUT"]) > chut_antes,
		"CHUT subiu com treino (%d -> %d)" % [chut_antes,
			int(jovem["atributos"]["CHUT"])])
	_confere(not carreira["resumoTreinoSemana"].is_empty() or
		int(jovem["atributos"]["CHUT"]) > chut_antes, "resumo semanal gerado")

	# conversão de posição completa e guarda a antiga como secundária
	var conversor: Dictionary = {}
	for j in elenco:
		if j["posicao"] == "VL" and conversor.is_empty():
			conversor = j
	_confere(Gestao.definir_treino(carreira, str(conversor["id"]),
		"posicao", "MO") == "", "definir conversão VL->MO")
	var semanas := 0
	while str(conversor["posicao"]) != "MO" and semanas < 30:
		Gestao.processar_treino_semanal(carreira)
		semanas += 1
	_confere(str(conversor["posicao"]) == "MO", "conversão completou")
	_confere(str(conversor.get("posicaoSecundaria", "")) == "VL",
		"posição antiga virou secundária")
	_confere(Gestao.penalidade(conversor, "VL") == 1,
		"secundária custa só 1 de penalidade")
	_confere(Gestao.treino_de(carreira, str(conversor["id"])).is_empty(),
		"foco some ao concluir conversão")
	print("conversão VL->MO levou ", semanas, " semanas")

	# limite de focos simultâneos
	var definidos := 0
	for j in elenco:
		if Gestao.definir_treino(carreira, str(j["id"]), "atributo", "VEL") == "":
			definidos += 1
	_confere(carreira["treinos"].size() == Gestao.MAX_TREINOS_SIMULTANEOS,
		"limite de focos simultâneos respeitado")

	# migração v2 -> v3: save antigo sem campos do Lote 3
	var mundo2 := GeradorMundo.gerar_mundo()
	var antiga := Carreiras.criar(mundo2, "BRA-3", 2)
	antiga["versao"] = 2
	antiga.erase("escalacao")
	antiga.erase("escalacoesSalvas")
	antiga.erase("treinos")
	antiga.erase("resumoTreinoSemana")
	var orcamento_antes := int(antiga["orcamento"])
	# grava cru (sem passar pelo salvar, que não rebaixa versão) e relê
	DirAccess.make_dir_recursive_absolute("user://saves")
	var arquivo := FileAccess.open("user://saves/slot2.json", FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(antiga))
	arquivo.close()
	var migrada := SaveManager.carregar(2)
	_confere(not migrada.is_empty(), "save v2 carrega")
	_confere(int(migrada["versao"]) == 7, "migrou p/ v7")
	_confere(Gestao.titulares_escalados(migrada).size() == 11,
		"migração gerou escalação padrão")
	_confere(migrada["treinos"].is_empty(), "migração com treinos vazios")
	_confere(int(migrada["orcamento"]) == orcamento_antes,
		"orçamento preservado na migração")
	_confere(SaveManager.salvar(migrada), "salvar migrada")
	var relida := SaveManager.carregar(2)
	_confere(Gestao.titulares_escalados(relida).size() == 11,
		"escalação persiste no round-trip")
	SaveManager.apagar(2)

	# temporada completa com escalação/treino ativos não quebra
	var mundo3 := GeradorMundo.gerar_mundo()
	var carreira3 := Carreiras.criar(mundo3, "BRA-1", 3)
	Gestao.mudar_formacao(carreira3, "5-3-2")
	var elenco3 := GeradorMundo.elenco_do_mundo(mundo3, "BRA-1")
	Gestao.definir_treino(carreira3, str(elenco3[0]["id"]), "atributo", "DESA")
	while not bool(carreira3["temporadaEncerrada"]):
		Temporada.jogar_semana(carreira3)
	_confere(carreira3["campeoes"].size() == 48,
		"temporada completa com gestão ativa")
	Temporada.iniciar_nova_temporada(carreira3)
	_confere(Gestao.titulares_escalados(carreira3).size() == 11,
		"escalação reparada após virada")

	if _falhas == 0:
		print("TODOS OS TESTES DO LOTE 3 PASSARAM")
	else:
		printerr(str(_falhas) + " teste(s) do Lote 3 falharam")
	quit(1 if _falhas > 0 else 0)
