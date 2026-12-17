class_name Competicoes
extends RefCounted

# Competições do Lote 8A — copa nacional, continental e supercopa
# sobre o calendário multi-competição, adaptado à base enxuta
# (48 países/137 clubes; divisões/estaduais/seleções ficam p/ o 8B).
#
# Calendário: a semana continua global e partida["rodada"] continua
# sendo a SEMANA global (é o que jogar_semana/proxima_partida/UI já
# usam). Cada semana é de um tipo só (liga, copa, continental ou
# supercopa), intercaladas proporcionalmente — nenhum clube joga
# 2x na mesma semana. Na base padrão: 14 semanas de liga (rodadas
# da maior liga; ligas menores espalham as rodadas pelas semanas de
# liga, da primeira à última) + 3 de copa + 8 de continental + 1 de
# supercopa = 26 semanas. Fases menores alinham pelo FIM (a final
# da copa de 2 clubes cai na mesma semana da final da copa de 8).
#
# Copa nacional: mata-mata jogo único (empate = pênaltis) com TODOS
# os clubes do país — país de 2 clubes tem final direta, 3 tem
# semifinal+final (melhor seed folga), 4 semifinal+final, 5–6 fase
# preliminar+semifinal+final, 8 quartas+semifinal+final. Seeds pelo
# GER médio atual; melhores seeds folgam quando não é potência de 2.
#
# Continental: uma por continente, com vagas por país pelo
# COEFICIENTE (o do Lote 5 ganha efeito mecânico): países ordenados
# por coeficiente recebem vagas em rodadas (1ª vaga p/ todos na
# ordem, depois 2ª etc., teto = nº de clubes do país) até o alvo
# do continente (16 se ≥32 clubes, 12 se ≥24, 8 se ≥8, 4 se ≥4;
# continente com <2 países ou <4 clubes não tem continental).
# Oceania (2 clubes) entra na Ásia: "Ásia e Oceania". Clubes
# classificados pela tabela da temporada anterior (1ª temporada:
# GER médio; migração no meio: tabela parcial). Formato: 16 =
# 4 grupos de 4 (jogo único) → quartas/semifinais ida e volta
# (agregado, pênaltis se empatar) → final jogo único; 12 = 4 grupos
# de 3 → quartas jogo único → semifinais ida/volta → final;
# 8 = quartas/semifinais ida/volta → final; 4 = semifinais
# ida/volta → final.
#
# Supercopa: campeão da liga × campeão da copa DA MESMA temporada,
# na última semana (depois de todas as finais); se for o mesmo
# clube, entra o vice-campeão da liga. O confronto só é gerado
# quando os dois campeões são conhecidos.
#
# Dados: carreira["competicoes"] (lista de Dictionaries, ver
# _nova_competicao) e partidas ganham id/competicaoId/tipo/fase/
# competicaoNome/grupo/confrontoId/perna/vencedorId/penaltis*/
# agregado*. Tabela/artilharia da liga só contam a liga; stats da
# temporada (prêmios/seleção) contam todas as competições;
# coeficiente só usa a liga + bônus continental (ver premios.gd).
# Campeão vira evento campeao_copa/continental/supercopa (sala de
# troféus conta daí), prêmio em dinheiro e notícia (continental
# sempre; copa/supercopa só se o clube do jogador estiver na final).

const TIPO_LIGA := "liga"
const TIPO_COPA := "copa"
const TIPO_CONTINENTAL := "continental"
const TIPO_SUPERCOPA := "supercopa"


# ---------- Utilidades ----------

static func slug(texto: String) -> String:
	var mapa := {"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e",
		"ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u",
		"ç": "c", "ñ": "n"}
	var saida := ""
	for letra in texto.to_lower():
		if mapa.has(letra):
			saida += str(mapa[letra])
		elif (letra >= "a" and letra <= "z") or (letra >= "0" and letra <= "9"):
			saida += letra
		elif saida != "" and not saida.ends_with("-"):
			saida += "-"
	return saida.trim_suffix("-")


## Continente da competição: Oceania joga com a Ásia (só tem 2 clubes).
static func continente_competicao(continente: String) -> String:
	if continente == "Oceania" or continente == "Ásia":
		return "Ásia e Oceania"
	return continente


static func _clube(carreira: Dictionary, clube_id: String) -> Dictionary:
	return GeradorMundo.clube_do_mundo(carreira["mundo"], clube_id)


static func _nome_clube(carreira: Dictionary, clube_id: String) -> String:
	if clube_id == "":
		return "A definir"
	return str(_clube(carreira, clube_id).get("nome", clube_id))


static func _coeficiente(carreira: Dictionary, pais: Dictionary) -> float:
	return float(carreira.get("coeficientes", {}).get(
		pais["id"], pais.get("forca", 60)))


## Garante os campos do Lote 8 sem gerar nada (save v9 relido, ou
## carreira antiga antes da migração de verdade).
static func reparar(carreira: Dictionary) -> void:
	if not carreira.has("competicoes") or \
			typeof(carreira["competicoes"]) != TYPE_ARRAY:
		carreira["competicoes"] = []
	if not carreira.has("classificacaoAnterior") or \
			typeof(carreira["classificacaoAnterior"]) != TYPE_DICTIONARY:
		carreira["classificacaoAnterior"] = {}
	if not carreira.has("calendarioResumo") or \
			typeof(carreira["calendarioResumo"]) != TYPE_DICTIONARY:
		carreira["calendarioResumo"] = {}
	if not carreira.has("totalSemanas"):
		carreira["totalSemanas"] = 0
	for p in carreira.get("partidas", []):
		_anotar_partida_liga(carreira, p)


static func _anotar_partida_liga(carreira: Dictionary, p: Dictionary) -> void:
	if str(p.get("tipo", "")) != "":
		return
	var liga_id := str(p.get("ligaId", ""))
	var pais := GeradorMundo.pais_do_mundo(carreira["mundo"], liga_id)
	p["tipo"] = TIPO_LIGA
	p["competicaoId"] = "liga-" + liga_id
	p["competicaoNome"] = "Liga — " + str(pais.get("nome", liga_id))
	p["fase"] = "Liga"
	p["rodadaLiga"] = int(p.get("rodadaLiga", p.get("rodada", 0)))
	p["grupo"] = ""
	p["confrontoId"] = ""
	p["perna"] = 0
	p["vencedorId"] = ""
	p["penaltisMandante"] = -1
	p["penaltisVisitante"] = -1
	p["agregadoMandante"] = -1
	p["agregadoVisitante"] = -1
	if str(p.get("id", "")) == "":
		p["id"] = "liga-" + liga_id + ":r" + str(p["rodadaLiga"]) + ":" + \
			str(p["mandanteId"]) + "x" + str(p["visitanteId"])


# ---------- Ordem dos clubes / vagas (coeficiente) ----------

## Clubes do país ordenados p/ classificação continental.
## fonte: "anterior" (tabela da temporada passada, virada),
## "atual" (tabela parcial, migração no meio) ou "forca" (GER médio,
## carreira nova). Sem dados da fonte, cai p/ GER médio.
static func ordem_clubes_pais(carreira: Dictionary, pais_id: String,
		fonte: String = "forca") -> Array:
	var clubes := GeradorMundo.clubes_do_pais(carreira["mundo"], pais_id)
	var ids: Array = []
	if fonte == "anterior":
		var anterior: Array = carreira.get("classificacaoAnterior", {}).get(pais_id, [])
		for clube_id in anterior:
			if not _clube(carreira, str(clube_id)).is_empty() and \
					str(_clube(carreira, str(clube_id))["paisId"]) == pais_id:
				ids.append(str(clube_id))
	elif fonte == "atual":
		var jogou := false
		for p in carreira.get("partidas", []):
			if str(p.get("tipo", TIPO_LIGA)) == TIPO_LIGA and \
					str(p.get("ligaId", "")) == pais_id and \
					int(p.get("golsMandante", -1)) >= 0:
				jogou = true
				break
		if jogou:
			for linha in Temporada.tabela(carreira, pais_id):
				ids.append(str(linha["clubeId"]))
	if ids.size() < clubes.size():
		var resto: Array = []
		for clube in clubes:
			if not ids.has(str(clube["id"])):
				resto.append(clube)
		resto.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if float(x["gerMedio"]) != float(y["gerMedio"]):
				return float(x["gerMedio"]) > float(y["gerMedio"])
			return str(x["nome"]) < str(y["nome"]))
		for clube in resto:
			ids.append(str(clube["id"]))
	return ids


## Captura a ordem final de cada liga (p/ vagas da próxima temporada).
static func capturar_classificacao(carreira: Dictionary) -> Dictionary:
	var classificacao: Dictionary = {}
	for pais in carreira["mundo"]["paises"]:
		var ids: Array = []
		for linha in Temporada.tabela(carreira, str(pais["id"])):
			ids.append(str(linha["clubeId"]))
		if not ids.is_empty():
			classificacao[str(pais["id"])] = ids
	return classificacao


static func _paises_do_continente(carreira: Dictionary,
		continente: String) -> Array:
	var paises: Array = []
	for pais in carreira["mundo"]["paises"]:
		if continente_competicao(str(pais["continente"])) == continente:
			paises.append(pais)
	# ordem das vagas: coeficiente, depois força, depois id
	paises.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var cx := _coeficiente(carreira, x)
		var cy := _coeficiente(carreira, y)
		if cx != cy:
			return cx > cy
		if int(x["forca"]) != int(y["forca"]):
			return int(x["forca"]) > int(y["forca"])
		return str(x["id"]) < str(y["id"]))
	return paises


static func _alvo_continental(total_clubes: int, total_paises: int) -> int:
	if total_paises < 2 or total_clubes < 4:
		return 0
	if total_clubes >= 32:
		return 16
	if total_clubes >= 24:
		return 12
	if total_clubes >= 8:
		return 8
	return 4


## Vagas continentais por país (efeito mecânico do coeficiente):
## {paisId: vagas}. Rodadas na ordem do coeficiente, teto = clubes
## do país, até o alvo do continente.
static func vagas_por_pais(carreira: Dictionary, continente: String) -> Dictionary:
	var paises := _paises_do_continente(carreira, continente)
	var total_clubes := 0
	for pais in paises:
		total_clubes += GeradorMundo.clubes_do_pais(
			carreira["mundo"], str(pais["id"])).size()
	var alvo := _alvo_continental(total_clubes, paises.size())
	var vagas: Dictionary = {}
	var distribuidas := 0
	while distribuidas < alvo:
		var avancou := false
		for pais in paises:
			if distribuidas >= alvo:
				break
			var pais_id := str(pais["id"])
			var teto := GeradorMundo.clubes_do_pais(
				carreira["mundo"], pais_id).size()
			if int(vagas.get(pais_id, 0)) < teto:
				vagas[pais_id] = int(vagas.get(pais_id, 0)) + 1
				distribuidas += 1
				avancou = true
		if not avancou:
			break
	return vagas


# ---------- Definição das competições da temporada ----------

static func _fases_copa(total_clubes: int) -> Array:
	var fases: Array = []
	var vivos := total_clubes
	while vivos > 1:
		var nome := "Fase preliminar"
		if vivos == 2:
			nome = "Final"
		elif vivos == 3:
			nome = "Semifinal"
		elif vivos == 4:
			nome = "Semifinais"
		elif vivos == 8:
			nome = "Quartas de final"
		elif vivos == 16:
			nome = "Oitavas de final"
		elif vivos > 16:
			nome = "Fase de " + str(vivos)
		fases.append({"nome": nome, "pernas": 1, "tipoFase": "mata"})
		var potencia := 1
		while potencia < vivos:
			potencia *= 2
		vivos = potencia / 2
	return fases


static func _fases_continental(participantes: int) -> Array:
	var fases: Array = []
	if participantes >= 12:
		for rodada in range(1, 4):
			fases.append({"nome": "Grupos — rodada " + str(rodada),
				"pernas": 1, "tipoFase": "grupos"})
		# 16: quartas ida/volta; 12: quartas jogo único
		fases.append({"nome": "Quartas de final",
			"pernas": 2 if participantes >= 16 else 1, "tipoFase": "mata"})
	elif participantes == 8:
		fases.append({"nome": "Quartas de final", "pernas": 2,
			"tipoFase": "mata"})
	fases.append({"nome": "Semifinais", "pernas": 2, "tipoFase": "mata"})
	fases.append({"nome": "Final", "pernas": 1, "tipoFase": "mata"})
	return fases


static func _premios(tipo: String, participantes: int) -> Array:
	# [campeão, vice] em milhões — continental paga como título de
	# liga grande; copa/supercopa são bônus menores.
	match tipo:
		TIPO_CONTINENTAL:
			return [participantes * 2 + 8, participantes + 4]
		TIPO_COPA:
			return [6 + participantes, 3 + participantes / 2]
		TIPO_SUPERCOPA:
			return [5, 2]
	return [0, 0]


static func _nova_competicao(carreira: Dictionary, id: String, tipo: String,
		nome: String, pais_id: String, continente: String,
		participantes: Array, fases: Array, modo_chave: String) -> Dictionary:
	var seeds: Dictionary = {}
	for i in participantes.size():
		seeds[str(participantes[i])] = i + 1
	var premios := _premios(tipo, maxi(2, participantes.size()))
	return {
		"id": id, "tipo": tipo, "nome": nome,
		"paisId": pais_id, "continente": continente,
		"temporada": int(carreira["temporada"]),
		"faseAtual": str(fases[0]["nome"]) if not fases.is_empty() else "",
		"faseIndice": 0, "fases": fases, "semanasFases": [],
		"participantes": participantes, "seeds": seeds,
		"grupos": [], "chaveamento": [], "byesFase": [],
		"campeaoId": "", "viceId": "", "encerrada": false,
		"vagas": {}, "modoChave": modo_chave,
		"premioCampeao": int(premios[0]), "premioVice": int(premios[1]),
	}


static func _definir_competicoes(carreira: Dictionary, fonte: String) -> Array:
	var competicoes: Array = []
	# copas nacionais (todos os clubes; seeds pelo GER médio)
	for pais in carreira["mundo"]["paises"]:
		var pais_id := str(pais["id"])
		var clubes := GeradorMundo.clubes_do_pais(carreira["mundo"], pais_id)
		if clubes.size() < 2:
			continue
		var participantes := ordem_clubes_pais(carreira, pais_id, "forca")
		competicoes.append(_nova_competicao(carreira, "copa-" + pais_id,
			TIPO_COPA, "Copa Nacional — " + str(pais["nome"]), pais_id,
			str(pais["continente"]), participantes,
			_fases_copa(clubes.size()), "seed"))
	# continentais (vagas pelo coeficiente; clubes pela fonte)
	var continentes: Array = []
	for pais in carreira["mundo"]["paises"]:
		var continente := continente_competicao(str(pais["continente"]))
		if not continentes.has(continente):
			continentes.append(continente)
	for continente in continentes:
		var vagas := vagas_por_pais(carreira, continente)
		if vagas.is_empty():
			continue
		var classificados: Array = [] # {clubeId, posicaoPais, coeficiente}
		for pais in _paises_do_continente(carreira, continente):
			var pais_id := str(pais["id"])
			var ordem := ordem_clubes_pais(carreira, pais_id, fonte)
			for i in mini(int(vagas.get(pais_id, 0)), ordem.size()):
				classificados.append({"clubeId": str(ordem[i]),
					"posicaoPais": i + 1,
					"coeficiente": _coeficiente(carreira, pais)})
		# formato fechado: corta os piores seeds p/ 16/12/8/4
		var formato := 0
		for candidato in [16, 12, 8, 4]:
			if classificados.size() >= candidato:
				formato = candidato
				break
		if formato == 0:
			continue
		classificados.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if int(x["posicaoPais"]) != int(y["posicaoPais"]):
				return int(x["posicaoPais"]) < int(y["posicaoPais"])
			if float(x["coeficiente"]) != float(y["coeficiente"]):
				return float(x["coeficiente"]) > float(y["coeficiente"])
			var gx := float(_clube(carreira, str(x["clubeId"])).get("gerMedio", 0))
			var gy := float(_clube(carreira, str(y["clubeId"])).get("gerMedio", 0))
			if gx != gy:
				return gx > gy
			return str(x["clubeId"]) < str(y["clubeId"]))
		classificados.resize(formato)
		var participantes: Array = []
		for entrada in classificados:
			participantes.append(str(entrada["clubeId"]))
		var comp := _nova_competicao(carreira,
			"continental-" + slug(continente), TIPO_CONTINENTAL,
			"Copa Continental — " + continente, "", continente,
			participantes, _fases_continental(formato), "chave")
		comp["vagas"] = vagas
		if formato >= 12:
			comp["grupos"] = _montar_grupos(carreira, participantes)
		competicoes.append(comp)
	# supercopas (confronto gerado quando os campeões forem conhecidos)
	for pais in carreira["mundo"]["paises"]:
		var pais_id := str(pais["id"])
		if GeradorMundo.clubes_do_pais(carreira["mundo"], pais_id).size() < 2:
			continue
		competicoes.append(_nova_competicao(carreira, "supercopa-" + pais_id,
			TIPO_SUPERCOPA, "Supercopa — " + str(pais["nome"]), pais_id,
			str(pais["continente"]), [],
			[{"nome": "Final", "pernas": 1, "tipoFase": "mata"}], "chave"))
	return competicoes


static func _montar_grupos(carreira: Dictionary, participantes: Array) -> Array:
	var total_grupos := 4
	var tamanho := int(ceil(float(participantes.size()) / float(total_grupos)))
	var grupos: Array = []
	for i in total_grupos:
		grupos.append({"nome": String.chr(65 + i), "clubes": []})
	# seeds em ordem, grupo mais vazio e sem clube do mesmo país
	for clube_id in participantes:
		var pais_id := str(_clube(carreira, str(clube_id)).get("paisId", ""))
		var melhor := -1
		var melhor_pontos := 9999
		for i in grupos.size():
			var clubes_grupo: Array = grupos[i]["clubes"]
			if clubes_grupo.size() >= tamanho:
				continue
			var mesmo_pais := false
			for outro in clubes_grupo:
				if str(_clube(carreira, str(outro)).get("paisId", "")) == pais_id:
					mesmo_pais = true
			var pontos := clubes_grupo.size() * 10 + (100 if mesmo_pais else 0)
			if pontos < melhor_pontos:
				melhor_pontos = pontos
				melhor = i
		if melhor >= 0:
			grupos[melhor]["clubes"].append(str(clube_id))
	return grupos


# ---------- Calendário multi-competição ----------

## Intercala os tipos de semana proporcionalmente (supercopa por
## último, fora da conta). Retorna a sequência de tipos.
static func _sequencia_semanas(liga: int, copa: int, continental: int) -> Array:
	var contagens := {TIPO_LIGA: liga, TIPO_COPA: copa,
		TIPO_CONTINENTAL: continental}
	var total := liga + copa + continental
	var colocadas := {TIPO_LIGA: 0, TIPO_COPA: 0, TIPO_CONTINENTAL: 0}
	var sequencia: Array = []
	for i in total:
		var melhor := ""
		var melhor_deficit := -9999.0
		for tipo in [TIPO_LIGA, TIPO_CONTINENTAL, TIPO_COPA]:
			if int(colocadas[tipo]) >= int(contagens[tipo]):
				continue
			var deficit := float(contagens[tipo]) * float(i + 1) / \
				float(maxi(1, total)) - float(colocadas[tipo])
			if deficit > melhor_deficit:
				melhor_deficit = deficit
				melhor = tipo
		sequencia.append(melhor)
		colocadas[melhor] = int(colocadas[melhor]) + 1
	return sequencia


## Gera competições + calendário da temporada sobre as partidas de
## liga que já estão em carreira["partidas"] (nova carreira/virada:
## todas futuras; migração: jogadas ficam, futuras são remarcadas
## p/ as semanas de liga a partir de semana_inicial).
## fonte: ver ordem_clubes_pais. Retorna o resumo do calendário.
static func gerar_temporada(carreira: Dictionary, semana_inicial: int = 1,
		fonte: String = "forca") -> Dictionary:
	reparar(carreira)
	for p in carreira["partidas"]:
		_anotar_partida_liga(carreira, p)
	var competicoes := _definir_competicoes(carreira, fonte)

	# semanas necessárias por tipo
	var rodadas_futuras_por_pais: Dictionary = {}
	var max_rodadas_liga := 0
	for pais in carreira["mundo"]["paises"]:
		var pais_id := str(pais["id"])
		var rodadas: Array = []
		for p in carreira["partidas"]:
			if str(p["tipo"]) == TIPO_LIGA and str(p["ligaId"]) == pais_id and \
					int(p["golsMandante"]) < 0 and \
					not rodadas.has(int(p["rodadaLiga"])):
				rodadas.append(int(p["rodadaLiga"]))
		rodadas.sort()
		rodadas_futuras_por_pais[pais_id] = rodadas
		max_rodadas_liga = maxi(max_rodadas_liga, rodadas.size())
	var max_copa := 0
	var max_continental := 0
	var tem_supercopa := false
	for comp in competicoes:
		var semanas := 0
		for fase in comp["fases"]:
			semanas += int(fase["pernas"])
		if str(comp["tipo"]) == TIPO_COPA:
			max_copa = maxi(max_copa, semanas)
		elif str(comp["tipo"]) == TIPO_CONTINENTAL:
			max_continental = maxi(max_continental, semanas)
		elif str(comp["tipo"]) == TIPO_SUPERCOPA:
			tem_supercopa = true

	var sequencia := _sequencia_semanas(max_rodadas_liga, max_copa,
		max_continental)
	if tem_supercopa:
		sequencia.append(TIPO_SUPERCOPA)
	var slots := {TIPO_LIGA: [], TIPO_COPA: [], TIPO_CONTINENTAL: [],
		TIPO_SUPERCOPA: []}
	for i in sequencia.size():
		slots[str(sequencia[i])].append(semana_inicial + i)

	# remarca as rodadas futuras de liga nas semanas de liga
	# (ligas menores espalham: primeira e última semana incluídas)
	var slots_liga: Array = slots[TIPO_LIGA]
	for pais_id in rodadas_futuras_por_pais:
		var rodadas: Array = rodadas_futuras_por_pais[pais_id]
		if rodadas.is_empty() or slots_liga.is_empty():
			continue
		var mapa: Dictionary = {}
		for i in rodadas.size():
			var indice := 0
			if rodadas.size() > 1:
				indice = int(roundf(float(i) * float(slots_liga.size() - 1) /
					float(rodadas.size() - 1)))
			mapa[int(rodadas[i])] = int(slots_liga[indice])
		for p in carreira["partidas"]:
			if str(p["tipo"]) == TIPO_LIGA and str(p["ligaId"]) == pais_id and \
					int(p["golsMandante"]) < 0:
				p["rodada"] = int(mapa[int(p["rodadaLiga"])])

	# alinha as fases de cada competição pelo fim dos slots do tipo
	for comp in competicoes:
		var slots_tipo: Array = slots[str(comp["tipo"])]
		var semanas_comp := 0
		for fase in comp["fases"]:
			semanas_comp += int(fase["pernas"])
		var inicio := maxi(0, slots_tipo.size() - semanas_comp)
		var cursor := inicio
		var semanas_fases: Array = []
		for fase in comp["fases"]:
			var semanas_fase: Array = []
			for perna in int(fase["pernas"]):
				var semana := int(slots_tipo[mini(cursor, slots_tipo.size() - 1)])
				semanas_fase.append(semana)
				semanas_fases.append(semana)
				cursor += 1
			fase["semanas"] = semanas_fase
			fase["semana"] = int(semanas_fase[0]) if not semanas_fase.is_empty() else 0
			fase["concluida"] = false
		comp["semanasFases"] = semanas_fases

	carreira["competicoes"] = competicoes
	carreira["totalSemanas"] = semana_inicial + sequencia.size() - 1
	carreira["calendarioResumo"] = {
		"semanaInicial": semana_inicial,
		"totalSemanas": int(carreira["totalSemanas"]),
		"semanasLiga": slots[TIPO_LIGA].duplicate(),
		"semanasCopa": slots[TIPO_COPA].duplicate(),
		"semanasContinental": slots[TIPO_CONTINENTAL].duplicate(),
		"semanaSupercopa": int(slots[TIPO_SUPERCOPA][0]) \
			if not slots[TIPO_SUPERCOPA].is_empty() else 0,
		"sequencia": sequencia.duplicate(),
	}
	# confrontos/partidas iniciais (grupos inteiros; mata só 1ª fase)
	for comp in competicoes:
		if str(comp["tipo"]) == TIPO_SUPERCOPA:
			continue
		if not (comp["grupos"] as Array).is_empty():
			_gerar_partidas_grupos(carreira, comp)
		else:
			_gerar_fase_mata(carreira, comp, 0,
				_pares_iniciais(carreira, comp))
	Carreiras.adicionar_evento(carreira, "competicoes_temporada", {
		"totalSemanas": str(carreira["totalSemanas"]),
		"competicoes": str(competicoes.size()),
	})
	return carreira["calendarioResumo"]


## Migração v8→v9: carreira em curso entra JÁ nas competições —
## partidas jogadas e tabela ficam intactas, as rodadas futuras de
## liga são remarcadas e copa/continental/supercopa entram nas
## semanas restantes (temporada expande). Temporada já encerrada
## não ganha competição retroativa: só captura a classificação
## p/ as vagas da virada.
static func migrar(carreira: Dictionary) -> void:
	reparar(carreira)
	if not (carreira["competicoes"] as Array).is_empty():
		return # já tem competições (save v9 ou migração repetida)
	if bool(carreira.get("temporadaEncerrada", false)):
		carreira["classificacaoAnterior"] = capturar_classificacao(carreira)
		var total := 0
		for p in carreira["partidas"]:
			total = maxi(total, int(p["rodada"]))
		carreira["totalSemanas"] = total
		return
	gerar_temporada(carreira, maxi(1, int(carreira.get("semana", 1))), "atual")


# ---------- Geração de confrontos/partidas ----------

static func _nova_partida(carreira: Dictionary, comp: Dictionary,
		fase_indice: int, chave: int, perna: int, semana: int,
		mandante_id: String, visitante_id: String, grupo: String = "",
		confronto_id: String = "") -> Dictionary:
	var fase: Dictionary = comp["fases"][fase_indice]
	var partida := {
		"id": str(comp["id"]) + ":" + str(fase_indice) + ":" + str(chave) +
			":" + str(perna) + (":" + grupo if grupo != "" else ""),
		"ligaId": str(comp["paisId"]),
		"rodada": semana, "rodadaLiga": 0,
		"mandanteId": mandante_id, "visitanteId": visitante_id,
		"golsMandante": -1, "golsVisitante": -1,
		"competicaoId": str(comp["id"]), "tipo": str(comp["tipo"]),
		"competicaoNome": str(comp["nome"]), "fase": str(fase["nome"]),
		"grupo": grupo, "confrontoId": confronto_id, "perna": perna,
		"vencedorId": "", "penaltisMandante": -1, "penaltisVisitante": -1,
		"agregadoMandante": -1, "agregadoVisitante": -1,
	}
	carreira["partidas"].append(partida)
	return partida


static func _gerar_confrontos(carreira: Dictionary, comp: Dictionary,
		fase_indice: int, pares: Array) -> int:
	var fase: Dictionary = comp["fases"][fase_indice]
	var geradas := 0
	for chave in pares.size():
		var clube_a := str(pares[chave][0])
		var clube_b := str(pares[chave][1])
		var confronto_id := str(comp["id"]) + ":c" + str(fase_indice) + \
			":" + str(chave)
		var confronto := {
			"id": confronto_id, "fase": str(fase["nome"]),
			"faseIndice": fase_indice, "chave": chave,
			"clubeAId": clube_a, "clubeBId": clube_b,
			"partidaIds": [], "vencedorId": "", "perdedorId": "",
			"agregadoA": -1, "agregadoB": -1,
		}
		if int(fase["pernas"]) == 2:
			var ida := _nova_partida(carreira, comp, fase_indice, chave, 1,
				int(fase["semanas"][0]), clube_a, clube_b, "", confronto_id)
			var volta := _nova_partida(carreira, comp, fase_indice, chave, 2,
				int(fase["semanas"][1]), clube_b, clube_a, "", confronto_id)
			confronto["partidaIds"] = [str(ida["id"]), str(volta["id"])]
			geradas += 2
		else:
			var unica := _nova_partida(carreira, comp, fase_indice, chave, 0,
				int(fase["semanas"][0]), clube_a, clube_b, "", confronto_id)
			confronto["partidaIds"] = [str(unica["id"])]
			geradas += 1
		comp["chaveamento"].append(confronto)
	return geradas


## Pares da 1ª fase mata-mata. Copa (modo seed): melhores seeds
## folgam se não for potência de 2, resto joga melhor×pior.
## Continental (modo chave): bracket padrão 1×8, 4×5, 2×7, 3×6.
static func _pares_iniciais(carreira: Dictionary, comp: Dictionary) -> Array:
	var participantes: Array = comp["participantes"]
	if str(comp["modoChave"]) == "seed":
		return _pares_por_seed(comp, participantes)
	var pares: Array = []
	if participantes.size() == 8:
		for par in [[0, 7], [3, 4], [1, 6], [2, 5]]:
			pares.append([str(participantes[par[0]]),
				str(participantes[par[1]])])
	elif participantes.size() == 4:
		for par in [[0, 3], [1, 2]]:
			pares.append([str(participantes[par[0]]),
				str(participantes[par[1]])])
	else:
		for i in range(0, participantes.size() - 1, 2):
			pares.append([str(participantes[i]), str(participantes[i + 1])])
	return pares


static func _pares_por_seed(comp: Dictionary, vivos: Array) -> Array:
	var ordenados := vivos.duplicate()
	ordenados.sort_custom(func(x: Variant, y: Variant) -> bool:
		return int(comp["seeds"].get(str(x), 99)) < \
			int(comp["seeds"].get(str(y), 99)))
	var potencia := 1
	while potencia < ordenados.size():
		potencia *= 2
	var byes := potencia - ordenados.size()
	comp["byesFase"] = ordenados.slice(0, byes)
	var jogando: Array = ordenados.slice(byes)
	var pares: Array = []
	for i in jogando.size() / 2:
		pares.append([str(jogando[i]), str(jogando[jogando.size() - 1 - i])])
	return pares


static func _gerar_fase_mata(carreira: Dictionary, comp: Dictionary,
		fase_indice: int, pares: Array) -> int:
	return _gerar_confrontos(carreira, comp, fase_indice, pares)


static func _gerar_partidas_grupos(carreira: Dictionary,
		comp: Dictionary) -> int:
	var geradas := 0
	for grupo in comp["grupos"]:
		var clubes: Array = grupo["clubes"]
		# round-robin jogo único (reusa o calendário de liga, só turno)
		var calendario := Temporada.calendario_liga(str(comp["id"]), clubes)
		var chave := 0
		for p in calendario:
			var rodada_grupo := int(p["rodada"])
			if rodada_grupo > 3:
				continue # returno não entra: grupos são jogo único
			_nova_partida(carreira, comp, rodada_grupo - 1, chave, 0,
				int(comp["fases"][rodada_grupo - 1]["semanas"][0]),
				str(p["mandanteId"]), str(p["visitanteId"]),
				str(grupo["nome"]))
			chave += 1
			geradas += 1
	return geradas


# ---------- Processamento semanal (avanço de fases/campeões) ----------

static func _partida_por_id(carreira: Dictionary, partida_id: String) -> Dictionary:
	for p in carreira["partidas"]:
		if str(p.get("id", "")) == partida_id:
			return p
	return {}


static func _penaltis(carreira: Dictionary, comp: Dictionary,
		confronto: Dictionary, mandante_id: String,
		visitante_id: String) -> Array:
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":penaltis:t" + str(carreira["temporada"]) + ":" +
		str(confronto["id"]))
	var ger_m := float(_clube(carreira, mandante_id).get("gerMedio", 70))
	var ger_v := float(_clube(carreira, visitante_id).get("gerMedio", 70))
	var prob_m := clampf(0.72 + (ger_m - ger_v) * 0.006, 0.58, 0.86)
	var prob_v := clampf(0.72 + (ger_v - ger_m) * 0.006, 0.58, 0.86)
	var pm := 0
	var pv := 0
	for i in 5:
		if rng.proximo_double() < prob_m:
			pm += 1
		if rng.proximo_double() < prob_v:
			pv += 1
	var guarda := 0
	while pm == pv and guarda < 20:
		guarda += 1
		if rng.proximo_double() < prob_m:
			pm += 1
		if rng.proximo_double() < prob_v:
			pv += 1
	if pm == pv:
		pm += 1
	return [pm, pv]


static func _resolver_confronto(carreira: Dictionary, comp: Dictionary,
		confronto: Dictionary) -> bool:
	if str(confronto["vencedorId"]) != "":
		return true
	var partidas: Array = []
	for partida_id in confronto["partidaIds"]:
		var partida := _partida_por_id(carreira, str(partida_id))
		if partida.is_empty() or int(partida["golsMandante"]) < 0:
			return false
		partidas.append(partida)
	var clube_a := str(confronto["clubeAId"])
	var clube_b := str(confronto["clubeBId"])
	var agregado_a := 0
	var agregado_b := 0
	if partidas.size() == 1:
		var p: Dictionary = partidas[0]
		agregado_a = int(p["golsMandante"])
		agregado_b = int(p["golsVisitante"])
		p["agregadoMandante"] = agregado_a
		p["agregadoVisitante"] = agregado_b
		if agregado_a == agregado_b:
			var pen := _penaltis(carreira, comp, confronto, clube_a, clube_b)
			p["penaltisMandante"] = int(pen[0])
			p["penaltisVisitante"] = int(pen[1])
			confronto["vencedorId"] = clube_a if int(pen[0]) > int(pen[1]) else clube_b
		else:
			confronto["vencedorId"] = clube_a if agregado_a > agregado_b else clube_b
		p["vencedorId"] = str(confronto["vencedorId"])
	else:
		var ida: Dictionary = partidas[0]
		var volta: Dictionary = partidas[1]
		agregado_a = int(ida["golsMandante"]) + int(volta["golsVisitante"])
		agregado_b = int(ida["golsVisitante"]) + int(volta["golsMandante"])
		volta["agregadoMandante"] = agregado_b
		volta["agregadoVisitante"] = agregado_a
		if agregado_a == agregado_b:
			# pênaltis na volta (mandante da volta = clube B)
			var pen := _penaltis(carreira, comp, confronto, clube_b, clube_a)
			volta["penaltisMandante"] = int(pen[0])
			volta["penaltisVisitante"] = int(pen[1])
			confronto["vencedorId"] = clube_b if int(pen[0]) > int(pen[1]) else clube_a
		else:
			confronto["vencedorId"] = clube_a if agregado_a > agregado_b else clube_b
		volta["vencedorId"] = str(confronto["vencedorId"])
	confronto["agregadoA"] = agregado_a
	confronto["agregadoB"] = agregado_b
	confronto["perdedorId"] = clube_b if str(confronto["vencedorId"]) == clube_a else clube_a
	return true


static func _pagar_premio(carreira: Dictionary, clube_id: String,
		valor: int) -> void:
	if valor <= 0 or clube_id == "":
		return
	var clube := _clube(carreira, clube_id)
	if not clube.is_empty():
		clube["orcamento"] = int(clube["orcamento"]) + valor
	if clube_id == str(carreira["clubeId"]):
		carreira["orcamento"] = int(carreira["orcamento"]) + valor


static func _coroar(carreira: Dictionary, comp: Dictionary,
		campeao_id: String, vice_id: String, resumo: Dictionary) -> void:
	comp["campeaoId"] = campeao_id
	comp["viceId"] = vice_id
	comp["encerrada"] = true
	comp["faseAtual"] = "Encerrada"
	_pagar_premio(carreira, campeao_id, int(comp["premioCampeao"]))
	_pagar_premio(carreira, vice_id, int(comp["premioVice"]))
	Carreiras.adicionar_evento(carreira, "campeao_" + str(comp["tipo"]), {
		"competicaoId": str(comp["id"]),
		"competicaoNome": str(comp["nome"]),
		"tipo": str(comp["tipo"]),
		"paisId": str(comp["paisId"]),
		"continente": str(comp["continente"]),
		"clubeId": campeao_id,
		"clubeNome": _nome_clube(carreira, campeao_id),
		"viceId": vice_id,
		"viceNome": _nome_clube(carreira, vice_id),
		"premio": str(comp["premioCampeao"]),
	})
	var meu := str(carreira["clubeId"])
	if campeao_id == meu:
		carreira["moral"] = clampi(int(carreira.get("moral", 0)) + 2, -5, 5)
	# notícia: continental sempre; copa/supercopa só com o meu clube
	if str(comp["tipo"]) == TIPO_CONTINENTAL or campeao_id == meu or \
			vice_id == meu:
		if not carreira.has("noticias") or \
				typeof(carreira["noticias"]) != TYPE_ARRAY:
			carreira["noticias"] = []
		var noticias: Array = carreira["noticias"]
		noticias.push_front({
			"temporada": int(carreira["temporada"]),
			"semana": int(carreira["semana"]),
			"titulo": _nome_clube(carreira, campeao_id) + " campeão — " +
				str(comp["nome"]),
			"texto": "Final contra " + _nome_clube(carreira, vice_id) +
				". Prêmio de " + str(comp["premioCampeao"]) + " milhões.",
			"tipo": "competicao",
		})
		if noticias.size() > 80:
			noticias.resize(80)
	resumo["campeoes"].append({
		"competicaoId": str(comp["id"]), "tipo": str(comp["tipo"]),
		"nome": str(comp["nome"]), "clubeId": campeao_id,
		"viceId": vice_id, "premio": int(comp["premioCampeao"]),
	})


static func _campeao_liga_conhecido(carreira: Dictionary,
		pais_id: String) -> Array:
	# [campeão, vice] ou [] se a liga ainda não acabou
	var jogou_alguma := false
	for p in carreira["partidas"]:
		if str(p.get("tipo", TIPO_LIGA)) == TIPO_LIGA and \
				str(p["ligaId"]) == pais_id:
			if int(p["golsMandante"]) < 0:
				return []
			jogou_alguma = true
	if not jogou_alguma:
		return []
	var tab := Temporada.tabela(carreira, pais_id)
	if tab.size() < 2:
		return []
	return [str(tab[0]["clubeId"]), str(tab[1]["clubeId"])]


static func _tentar_gerar_supercopa(carreira: Dictionary,
		comp: Dictionary) -> int:
	if not (comp["participantes"] as Array).is_empty():
		return 0
	var pais_id := str(comp["paisId"])
	var liga := _campeao_liga_conhecido(carreira, pais_id)
	if liga.is_empty():
		return 0
	var copa := competicao_por_id(carreira, "copa-" + pais_id)
	if copa.is_empty() or not bool(copa.get("encerrada", false)):
		return 0
	var campeao_liga := str(liga[0])
	var adversario := str(copa["campeaoId"])
	if adversario == campeao_liga:
		adversario = str(liga[1]) # mesmo clube: entra o vice da liga
	comp["participantes"] = [campeao_liga, adversario]
	comp["seeds"] = {campeao_liga: 1, adversario: 2}
	return _gerar_confrontos(carreira, comp, 0, [[campeao_liga, adversario]])


static func _classificados_grupos(carreira: Dictionary,
		comp: Dictionary) -> Array:
	# pares das quartas: 1A×2B, 1B×2A, 1C×2D, 1D×2C
	var tabelas := tabelas_grupos(carreira, str(comp["id"]))
	var pares: Array = []
	var cruzamentos := [[0, 1], [1, 0], [2, 3], [3, 2]]
	for cruzamento in cruzamentos:
		var grupo_vencedor: Dictionary = tabelas[int(cruzamento[0])]
		var grupo_segundo: Dictionary = tabelas[int(cruzamento[1])]
		var linhas_v: Array = grupo_vencedor["linhas"]
		var linhas_s: Array = grupo_segundo["linhas"]
		if linhas_v.size() >= 1 and linhas_s.size() >= 2:
			pares.append([str(linhas_v[0]["clubeId"]),
				str(linhas_s[1]["clubeId"])])
	return pares


static func _processar_competicao(carreira: Dictionary, comp: Dictionary,
		resumo: Dictionary) -> void:
	var guarda := 0
	while not bool(comp["encerrada"]) and guarda < 12:
		guarda += 1
		var fase_indice := int(comp["faseIndice"])
		if fase_indice >= (comp["fases"] as Array).size():
			return
		var fase: Dictionary = comp["fases"][fase_indice]
		if str(fase["tipoFase"]) == "grupos":
			var pendente := false
			for p in carreira["partidas"]:
				if str(p.get("competicaoId", "")) == str(comp["id"]) and \
						str(p["fase"]) == str(fase["nome"]) and \
						int(p["golsMandante"]) < 0:
					pendente = true
					break
			if pendente:
				return
			fase["concluida"] = true
			comp["faseIndice"] = fase_indice + 1
			if fase_indice + 1 < (comp["fases"] as Array).size():
				comp["faseAtual"] = str(comp["fases"][fase_indice + 1]["nome"])
				if str(comp["fases"][fase_indice + 1]["tipoFase"]) == "mata":
					resumo["partidasGeradas"] = int(resumo["partidasGeradas"]) + \
						_gerar_fase_mata(carreira, comp, fase_indice + 1,
							_classificados_grupos(carreira, comp))
			continue
		# fase mata-mata
		var confrontos: Array = []
		for confronto in comp["chaveamento"]:
			if int(confronto["faseIndice"]) == fase_indice:
				confrontos.append(confronto)
		if confrontos.is_empty():
			return # aguardando geração (supercopa)
		var completa := true
		for confronto in confrontos:
			if not _resolver_confronto(carreira, comp, confronto):
				completa = false
		if not completa:
			return
		fase["concluida"] = true
		if str(fase["nome"]) == "Final":
			var final: Dictionary = confrontos[0]
			_coroar(carreira, comp, str(final["vencedorId"]),
				str(final["perdedorId"]), resumo)
			return
		# próxima fase
		var vencedores: Array = []
		confrontos.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return int(x["chave"]) < int(y["chave"]))
		for confronto in confrontos:
			vencedores.append(str(confronto["vencedorId"]))
		var pares: Array
		if str(comp["modoChave"]) == "seed":
			var vivos: Array = (comp["byesFase"] as Array).duplicate()
			vivos.append_array(vencedores)
			pares = _pares_por_seed(comp, vivos)
		else:
			pares = []
			for i in range(0, vencedores.size() - 1, 2):
				pares.append([str(vencedores[i]), str(vencedores[i + 1])])
		comp["faseIndice"] = fase_indice + 1
		comp["faseAtual"] = str(comp["fases"][fase_indice + 1]["nome"])
		resumo["partidasGeradas"] = int(resumo["partidasGeradas"]) + \
			_gerar_fase_mata(carreira, comp, fase_indice + 1, pares)
		return # partidas novas são futuras


## Chamado por Temporada.jogar_semana depois de simular a semana:
## resolve confrontos (pênaltis/agregado), gera a próxima fase,
## coroa campeões e gera supercopas cujos campeões já são conhecidos.
## Retorna {campeoes: [...], partidasGeradas: int}.
static func processar_semana(carreira: Dictionary) -> Dictionary:
	reparar(carreira)
	var resumo := {"campeoes": [], "partidasGeradas": 0}
	for comp in carreira["competicoes"]:
		if bool(comp.get("encerrada", false)):
			continue
		if str(comp["tipo"]) == TIPO_SUPERCOPA and \
				(comp["participantes"] as Array).is_empty():
			resumo["partidasGeradas"] = int(resumo["partidasGeradas"]) + \
				_tentar_gerar_supercopa(carreira, comp)
			continue
		_processar_competicao(carreira, comp, resumo)
	# supercopa pode ter destravado com a copa que acabou nesta semana
	for comp in carreira["competicoes"]:
		if str(comp["tipo"]) == TIPO_SUPERCOPA and \
				not bool(comp.get("encerrada", false)) and \
				(comp["participantes"] as Array).is_empty():
			resumo["partidasGeradas"] = int(resumo["partidasGeradas"]) + \
				_tentar_gerar_supercopa(carreira, comp)
	return resumo


# ---------- API p/ UI ----------

## Todas as competições da temporada (referências vivas do save).
## filtro_tipo: "" | "copa" | "continental" | "supercopa".
static func listar(carreira: Dictionary, filtro_tipo: String = "") -> Array:
	reparar(carreira)
	var lista: Array = []
	for comp in carreira["competicoes"]:
		if filtro_tipo == "" or str(comp["tipo"]) == filtro_tipo:
			lista.append(comp)
	return lista


static func competicao_por_id(carreira: Dictionary, id: String) -> Dictionary:
	for comp in carreira.get("competicoes", []):
		if str(comp.get("id", "")) == id:
			return comp
	return {}


static func do_clube(carreira: Dictionary, clube_id: String) -> Array:
	var lista: Array = []
	for comp in listar(carreira):
		if (comp["participantes"] as Array).has(clube_id):
			lista.append(comp)
	return lista


## Partidas de uma competição ordenadas por semana (referências).
static func partidas_da_competicao(carreira: Dictionary, id: String,
		apenas_jogadas: bool = false) -> Array:
	var lista: Array = []
	for p in carreira.get("partidas", []):
		if str(p.get("competicaoId", "")) != id:
			continue
		if apenas_jogadas and int(p["golsMandante"]) < 0:
			continue
		lista.append(p)
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["rodada"]) != int(y["rodada"]):
			return int(x["rodada"]) < int(y["rodada"])
		return str(x.get("id", "")) < str(y.get("id", "")))
	return lista


static func resultados(carreira: Dictionary, id: String) -> Array:
	return partidas_da_competicao(carreira, id, true)


## Chaveamento mata-mata enriquecido p/ tela: confrontos com nomes,
## agregado, vencedor e as partidas (ida/volta) referenciadas.
static func chaveamento(carreira: Dictionary, id: String) -> Array:
	var comp := competicao_por_id(carreira, id)
	if comp.is_empty():
		return []
	var lista: Array = []
	for confronto in comp["chaveamento"]:
		var entrada: Dictionary = confronto.duplicate()
		entrada["clubeANome"] = _nome_clube(carreira, str(confronto["clubeAId"]))
		entrada["clubeBNome"] = _nome_clube(carreira, str(confronto["clubeBId"]))
		entrada["vencedorNome"] = _nome_clube(carreira,
			str(confronto["vencedorId"])) if str(confronto["vencedorId"]) != "" else ""
		var partidas: Array = []
		for partida_id in confronto["partidaIds"]:
			var partida := _partida_por_id(carreira, str(partida_id))
			if not partida.is_empty():
				partidas.append(partida)
		entrada["partidas"] = partidas
		lista.append(entrada)
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["faseIndice"]) != int(y["faseIndice"]):
			return int(x["faseIndice"]) < int(y["faseIndice"])
		return int(x["chave"]) < int(y["chave"]))
	return lista


## Tabelas dos grupos continentais: [{nome, linhas: [{clubeId,
## posicao, jogos, vitorias, empates, derrotas, golsPro, golsContra,
## pontos, saldo, classificado}]}]. Vazio se não tem grupos.
static func tabelas_grupos(carreira: Dictionary, id: String) -> Array:
	var comp := competicao_por_id(carreira, id)
	if comp.is_empty():
		return []
	var tabelas: Array = []
	for grupo in comp.get("grupos", []):
		var linhas_por_clube: Dictionary = {}
		for clube_id in grupo["clubes"]:
			linhas_por_clube[str(clube_id)] = {
				"clubeId": str(clube_id), "jogos": 0, "vitorias": 0,
				"empates": 0, "derrotas": 0, "golsPro": 0, "golsContra": 0,
			}
		for p in carreira["partidas"]:
			if str(p.get("competicaoId", "")) != id or \
					str(p.get("grupo", "")) != str(grupo["nome"]) or \
					int(p["golsMandante"]) < 0:
				continue
			if not linhas_por_clube.has(str(p["mandanteId"])) or \
					not linhas_por_clube.has(str(p["visitanteId"])):
				continue
			var m: Dictionary = linhas_por_clube[str(p["mandanteId"])]
			var v: Dictionary = linhas_por_clube[str(p["visitanteId"])]
			m["jogos"] = int(m["jogos"]) + 1
			v["jogos"] = int(v["jogos"]) + 1
			m["golsPro"] = int(m["golsPro"]) + int(p["golsMandante"])
			m["golsContra"] = int(m["golsContra"]) + int(p["golsVisitante"])
			v["golsPro"] = int(v["golsPro"]) + int(p["golsVisitante"])
			v["golsContra"] = int(v["golsContra"]) + int(p["golsMandante"])
			if int(p["golsMandante"]) > int(p["golsVisitante"]):
				m["vitorias"] = int(m["vitorias"]) + 1
				v["derrotas"] = int(v["derrotas"]) + 1
			elif int(p["golsMandante"]) < int(p["golsVisitante"]):
				v["vitorias"] = int(v["vitorias"]) + 1
				m["derrotas"] = int(m["derrotas"]) + 1
			else:
				m["empates"] = int(m["empates"]) + 1
				v["empates"] = int(v["empates"]) + 1
		var linhas: Array = linhas_por_clube.values()
		for linha in linhas:
			linha["pontos"] = int(linha["vitorias"]) * 3 + int(linha["empates"])
			linha["saldo"] = int(linha["golsPro"]) - int(linha["golsContra"])
		linhas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if int(x["pontos"]) != int(y["pontos"]):
				return int(x["pontos"]) > int(y["pontos"])
			if int(x["vitorias"]) != int(y["vitorias"]):
				return int(x["vitorias"]) > int(y["vitorias"])
			if int(x["saldo"]) != int(y["saldo"]):
				return int(x["saldo"]) > int(y["saldo"])
			if int(x["golsPro"]) != int(y["golsPro"]):
				return int(x["golsPro"]) > int(y["golsPro"])
			return _nome_clube(carreira, str(x["clubeId"])) < \
				_nome_clube(carreira, str(y["clubeId"])))
		for i in linhas.size():
			linhas[i]["posicao"] = i + 1
			linhas[i]["classificado"] = i < 2
		tabelas.append({"nome": str(grupo["nome"]), "linhas": linhas})
	return tabelas


## Artilharia de uma competição (gols/assistências dos eventos "gol"
## da temporada atual): [{jogador, stats: {gols, assistencias}}].
static func artilharia_competicao(carreira: Dictionary, id: String) -> Array:
	var contagem: Dictionary = {}
	for evento in carreira.get("eventos", []):
		if str(evento.get("tipo", "")) != "gol" or \
				int(evento.get("temporada", 0)) != int(carreira["temporada"]):
			continue
		var dados: Dictionary = evento.get("dados", {})
		if str(dados.get("competicaoId", "")) != id:
			continue
		var autor := str(dados.get("jogadorId", ""))
		if autor != "":
			if not contagem.has(autor):
				contagem[autor] = {"gols": 0, "assistencias": 0}
			contagem[autor]["gols"] = int(contagem[autor]["gols"]) + 1
		var assistente := str(dados.get("assistenteId", ""))
		if assistente != "":
			if not contagem.has(assistente):
				contagem[assistente] = {"gols": 0, "assistencias": 0}
			contagem[assistente]["assistencias"] = \
				int(contagem[assistente]["assistencias"]) + 1
	var lista: Array = []
	for jogador in carreira["mundo"]["jogadores"]:
		if contagem.has(str(jogador["id"])):
			lista.append({"jogador": jogador,
				"stats": contagem[str(jogador["id"])]})
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["stats"]["gols"]) != int(y["stats"]["gols"]):
			return int(x["stats"]["gols"]) > int(y["stats"]["gols"])
		if int(x["stats"]["assistencias"]) != int(y["stats"]["assistencias"]):
			return int(x["stats"]["assistencias"]) > \
				int(y["stats"]["assistencias"])
		return str(x["jogador"]["nome"]) < str(y["jogador"]["nome"]))
	return lista


## Próximo jogo do clube do jogador em QUALQUER competição
## (partida com competicaoId/tipo/fase/competicaoNome) ou {}.
static func proximo_jogo_usuario(carreira: Dictionary) -> Dictionary:
	return Temporada.proxima_partida(carreira)


## Resumo p/ hub/calendário: total de semanas, semanas por tipo,
## campeões já definidos e competições em andamento.
static func resumo_temporada(carreira: Dictionary) -> Dictionary:
	reparar(carreira)
	var campeoes: Dictionary = {}
	var em_andamento: Array = []
	for comp in carreira["competicoes"]:
		if bool(comp.get("encerrada", false)):
			campeoes[str(comp["id"])] = str(comp["campeaoId"])
		else:
			em_andamento.append(str(comp["id"]))
	return {
		"totalSemanas": Temporada.total_semanas(carreira),
		"calendarioResumo": carreira.get("calendarioResumo", {}),
		"campeoes": campeoes,
		"emAndamento": em_andamento,
	}
