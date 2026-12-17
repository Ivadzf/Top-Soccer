class_name Premios
extends RefCounted

# Prêmios, estatísticas e coeficientes (Lote 5) — funções 1, 4, 9, 13
# e 14 do beta, com modelo nosso sobre o registro de eventos:
#
# - cada partida gera NOTA 0–10 p/ os 22 titulares (gol, assistência,
#   cartão, resultado, clean sheet, posição e GER) e o MVP da partida;
#   stats da temporada ganham "notaSoma"/"mvps" e statsCarreira
#   acumula a carreira inteira do jogador (sobrevive à virada).
# - seleção do campeonato: melhor por posição (4-3-3) da liga, com
#   nota média e MVP em destaque; parcial durante a temporada.
# - prêmios da temporada por liga (MVP, artilheiro, garçom, goleiro,
#   revelação) e mundiais (Jogador do Ano, Chuteira de Ouro, Goleiro
#   do Ano), fechados no fim da temporada em "premiosHistorico" com
#   snapshot de nome/clube (sobrevive a aposentadoria/transferência).
# - coeficientes de países: começam na força do país e são
#   recalculados a cada fim de temporada (GER médio da liga, campanha
#   do campeão NA LIGA, gols da liga, prêmios mundiais e bônus
#   continental do Lote 8A: campeão +3, vice +1,5, semifinalista
#   +0,75 p/ o país do clube), com variação de posição. O
#   coeficiente define as vagas continentais (competicoes.gd).
# - stats/prêmios/seleção contam TODAS as competições (liga, copa,
#   continental, supercopa); tabela/artilharia da liga, só a liga.
# - troféus/dominação/perfil do técnico derivam do histórico + eventos
#   (campeao_liga/copa/continental/supercopa).

const POSICOES_SELECAO: Array = [
	"GL", "LD", "ZG", "ZG", "LE", "VL", "MO", "MO", "PD", "AT", "PE",
]
const IDADE_REVELACAO := 21


# ---------- Reparação / migração v6 ----------

static func _stats_vazias() -> Dictionary:
	return {"jogos": 0, "gols": 0, "assistencias": 0, "amarelos": 0,
		"vermelhos": 0, "notaSoma": 0.0, "mvps": 0}


static func stats_de(carreira: Dictionary, jogador_id: String,
		carreira_inteira: bool = false) -> Dictionary:
	var chave := "statsCarreira" if carreira_inteira else "stats"
	if not carreira.has(chave) or typeof(carreira[chave]) != TYPE_DICTIONARY:
		carreira[chave] = {}
	if not carreira[chave].has(jogador_id):
		carreira[chave][jogador_id] = _stats_vazias()
	var st: Dictionary = carreira[chave][jogador_id]
	for campo in ["jogos", "gols", "assistencias", "amarelos", "vermelhos",
			"mvps"]:
		if not st.has(campo):
			st[campo] = 0
	if not st.has("notaSoma"):
		st["notaSoma"] = 0.0
	return st


## Temporada encerrada sem registro fechado (ou só com o registro
## reconstruído dos eventos) precisa da cerimônia de fechamento.
static func _precisa_fechar(carreira: Dictionary) -> bool:
	if not bool(carreira.get("temporadaEncerrada", false)):
		return false
	if carreira.get("campeoes", {}).is_empty():
		return false
	var registro := registro_da_temporada(
		carreira, int(carreira.get("temporada", 0)))
	return registro.is_empty() or bool(registro.get("reconstruido", false))


static func reparar(carreira: Dictionary, fechar_encerrada: bool = true) -> void:
	# caminho rápido: estrutura v6 completa não precisa varrer os
	# stats de novo (estatisticas/prêmios chamam reparar toda hora)
	var paises: Array = carreira.get("mundo", {}).get("paises", [])
	if carreira.has("stats") and carreira.has("statsCarreira") and \
			carreira.has("premiosHistorico") and \
			typeof(carreira.get("coeficientes")) == TYPE_DICTIONARY and \
			(carreira["coeficientes"] as Dictionary).size() >= paises.size():
		if fechar_encerrada and _precisa_fechar(carreira):
			fechar_temporada(carreira)
		return
	if not carreira.has("stats") or typeof(carreira["stats"]) != TYPE_DICTIONARY:
		carreira["stats"] = {}
	# notas/MVP zerados p/ quem já tinha stats (save v5)
	for jogador_id in carreira["stats"]:
		stats_de(carreira, str(jogador_id))
	# carreira inteira nasce da temporada em curso (o que dá p/ saber)
	if not carreira.has("statsCarreira") or \
			typeof(carreira["statsCarreira"]) != TYPE_DICTIONARY:
		carreira["statsCarreira"] = {}
		for jogador_id in carreira["stats"]:
			carreira["statsCarreira"][jogador_id] = \
				(carreira["stats"][jogador_id] as Dictionary).duplicate()
	for jogador_id in carreira["statsCarreira"]:
		stats_de(carreira, str(jogador_id), true)
	# coeficientes iniciais = força do país
	if not carreira.has("coeficientes") or \
			typeof(carreira["coeficientes"]) != TYPE_DICTIONARY:
		carreira["coeficientes"] = {}
	for pais in carreira.get("mundo", {}).get("paises", []):
		if not carreira["coeficientes"].has(pais["id"]):
			carreira["coeficientes"][pais["id"]] = float(pais["forca"])
	if not carreira.has("coeficientesPosAnterior") or \
			typeof(carreira["coeficientesPosAnterior"]) != TYPE_DICTIONARY:
		carreira["coeficientesPosAnterior"] = {}
	if not carreira.has("premiosHistorico") or \
			typeof(carreira["premiosHistorico"]) != TYPE_ARRAY:
		carreira["premiosHistorico"] = []
		_reconstruir_historico_dos_eventos(carreira)
	# save antigo já encerrado sem registro: fecha com o que há
	if fechar_encerrada and _precisa_fechar(carreira):
		fechar_temporada(carreira)


## Histórico parcial de save antigo: campeões por temporada a partir
## dos eventos "campeao_liga" (prêmios antigos não dá p/ reconstruir).
static func _reconstruir_historico_dos_eventos(carreira: Dictionary) -> void:
	var por_temporada: Dictionary = {}
	for evento in carreira.get("eventos", []):
		if str(evento.get("tipo", "")) != "campeao_liga":
			continue
		var temporada := int(evento.get("temporada", 0))
		if not por_temporada.has(temporada):
			por_temporada[temporada] = {}
		var dados: Dictionary = evento.get("dados", {})
		por_temporada[temporada][str(dados.get("ligaId", ""))] = \
			str(dados.get("clubeId", ""))
	var temporadas: Array = por_temporada.keys()
	temporadas.sort()
	for temporada in temporadas:
		carreira["premiosHistorico"].append({
			"temporada": int(temporada),
			"campeoes": por_temporada[temporada],
			"ligas": {}, "mundial": {}, "coeficientes": {},
			"reconstruido": true,
		})


static func registro_da_temporada(carreira: Dictionary,
		temporada: int) -> Dictionary:
	for registro in carreira.get("premiosHistorico", []):
		if int(registro.get("temporada", 0)) == temporada:
			return registro
	return {}


# ---------- Nota e MVP da partida ----------

## Nota 0–10 de um titular numa partida. Determinística (ruído vem de
## seed própria, não consome o RNG da simulação).
static func nota_partida(carreira: Dictionary, partida: Dictionary,
		jogador: Dictionary, gols: int, assistencias: int,
		amarelos: int, vermelhos: int) -> float:
	var mandante: bool = str(jogador["clubeId"]) == str(partida["mandanteId"])
	var pro := int(partida["golsMandante"]) if mandante \
		else int(partida["golsVisitante"])
	var contra := int(partida["golsVisitante"]) if mandante \
		else int(partida["golsMandante"])
	var posicao := str(jogador.get("_posicaoEscalada", jogador["posicao"]))
	var nota := 6.1
	nota += float(int(jogador.get("_gerEfetivo", jogador["ger"])) - 75) * 0.02
	if pro > contra:
		nota += 0.35
	elif pro == contra:
		nota += 0.10
	else:
		nota -= 0.30
	nota += clampf(float(pro - contra) * 0.08, -0.30, 0.30)
	nota += float(gols) * (1.5 if posicao == "GL" else 0.9)
	nota += float(assistencias) * 0.55
	if contra == 0:
		nota += 0.7 if posicao == "GL" else \
			0.35 if posicao in ["LD", "LE", "ZG"] else \
			0.15 if posicao in ["VL", "MO"] else 0.05
	else:
		nota -= float(contra) * (0.18 if posicao == "GL" else
			0.08 if posicao in ["LD", "LE", "ZG"] else 0.03)
	nota -= float(amarelos) * 0.35
	nota -= float(vermelhos) * 1.2
	var rng := GeradorMundo.Rng.new(str(carreira.get("seedCarreira", "")) +
		":nota:t" + str(carreira["temporada"]) + ":r" +
		str(partida["rodada"]) + ":" + str(partida["mandanteId"]) + "x" +
		str(partida["visitanteId"]) + ":" + str(jogador["id"]))
	nota += rng.proximo_double() * 0.8 - 0.4
	return clampf(snappedf(nota, 0.1), 3.5, 10.0)


## Registra notas dos 22 titulares e o MVP da partida.
## Retorna {mvp: {jogadorId, nome, clubeId, nota}, notas: {id: nota}}.
static func registrar_partida(carreira: Dictionary, partida: Dictionary,
		tit_m: Array, tit_v: Array, gols: Array, cartoes: Array) -> Dictionary:
	# reparar completo só se faltar estrutura (save antigo); no jogo
	# normal os campos já existem e stats_de garante nota/MVP
	if not carreira.has("coeficientes") or not carreira.has("premiosHistorico") \
			or not carreira.has("statsCarreira"):
		reparar(carreira, false)
	var gols_de: Dictionary = {}
	var assist_de: Dictionary = {}
	for gol in gols:
		gols_de[str(gol["jogadorId"])] = int(gols_de.get(str(gol["jogadorId"]), 0)) + 1
		if str(gol.get("assistenteId", "")) != "":
			assist_de[str(gol["assistenteId"])] = \
				int(assist_de.get(str(gol["assistenteId"]), 0)) + 1
	var amarelos_de: Dictionary = {}
	var vermelhos_de: Dictionary = {}
	for cartao in cartoes:
		var alvo := amarelos_de if str(cartao["tipo"]) == "amarelo" \
			else vermelhos_de
		alvo[str(cartao["jogadorId"])] = int(alvo.get(str(cartao["jogadorId"]), 0)) + 1

	var notas: Dictionary = {}
	var melhor: Dictionary = {}
	for jogador in tit_m + tit_v:
		var jogador_id := str(jogador["id"])
		var nota := nota_partida(carreira, partida, jogador,
			int(gols_de.get(jogador_id, 0)), int(assist_de.get(jogador_id, 0)),
			int(amarelos_de.get(jogador_id, 0)),
			int(vermelhos_de.get(jogador_id, 0)))
		notas[jogador_id] = nota
		for inteira in [false, true]:
			var st := stats_de(carreira, jogador_id, inteira)
			st["notaSoma"] = float(st["notaSoma"]) + nota
			if inteira:
				# jogos/gols/assist./cartões da carreira acompanham aqui;
				# os da temporada já foram lançados na simulação/vida
				st["jogos"] = int(st["jogos"]) + 1
				st["gols"] = int(st["gols"]) + int(gols_de.get(jogador_id, 0))
				st["assistencias"] = int(st["assistencias"]) + \
					int(assist_de.get(jogador_id, 0))
				st["amarelos"] = int(st["amarelos"]) + \
					int(amarelos_de.get(jogador_id, 0))
				st["vermelhos"] = int(st["vermelhos"]) + \
					int(vermelhos_de.get(jogador_id, 0))
		if melhor.is_empty() or nota > float(melhor["nota"]) or \
				(nota == float(melhor["nota"]) and
				int(gols_de.get(jogador_id, 0)) > int(melhor["gols"])):
			melhor = {"jogadorId": jogador_id, "nome": str(jogador["nome"]),
				"clubeId": str(jogador["clubeId"]), "nota": nota,
				"gols": int(gols_de.get(jogador_id, 0))}
	if not melhor.is_empty():
		for inteira in [false, true]:
			var st := stats_de(carreira, str(melhor["jogadorId"]), inteira)
			st["mvps"] = int(st["mvps"]) + 1
		Carreiras.adicionar_evento(carreira, "mvp_partida", {
			"ligaId": str(partida["ligaId"]),
			"competicaoId": str(partida.get("competicaoId", "")),
			"tipo": str(partida.get("tipo", "liga")),
			"fase": str(partida.get("fase", "")),
			"rodada": str(partida["rodada"]),
			"clubeId": str(melhor["clubeId"]),
			"jogadorId": str(melhor["jogadorId"]),
			"nota": str(melhor["nota"]),
		})
	return {"mvp": melhor, "notas": notas}


static func nota_media(stats: Dictionary) -> float:
	var jogos := int(stats.get("jogos", 0))
	if jogos <= 0:
		return 0.0
	return float(stats.get("notaSoma", 0.0)) / float(jogos)


# ---------- Rankings de jogadores ----------

## Linha de ranking: {jogador, stats, notaMedia, pontos}.
## pontos = desempenho p/ MVP/seleção (nota pesa mais; sem nota de
## save antigo, gols/assistências/MVP/GER seguram o ranking).
static func _linha(carreira: Dictionary, jogador: Dictionary,
		carreira_inteira: bool = false) -> Dictionary:
	var st := stats_de(carreira, str(jogador["id"]), carreira_inteira)
	var media := nota_media(st)
	var pontos := media * 10.0 + float(int(st["gols"])) * 1.2 + \
		float(int(st["assistencias"])) * 0.8 + float(int(st["mvps"])) * 2.0 + \
		float(int(jogador["ger"])) * 0.05
	return {"jogador": jogador, "stats": st, "notaMedia": media,
		"pontos": pontos}


static func _jogadores_da_liga(carreira: Dictionary, liga_id: String) -> Array:
	if liga_id == "":
		return carreira["mundo"]["jogadores"]
	var clubes: Dictionary = {}
	for c in GeradorMundo.clubes_do_pais(carreira["mundo"], liga_id):
		clubes[str(c["id"])] = true
	var lista: Array = []
	for j in carreira["mundo"]["jogadores"]:
		if clubes.has(str(j["clubeId"])):
			lista.append(j)
	return lista


static func _ordenar(linhas: Array, chave: String) -> Array:
	linhas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var vx: float
		var vy: float
		match chave:
			"gols":
				vx = float(int(x["stats"]["gols"])) * 100.0 + \
					float(int(x["stats"]["assistencias"]))
				vy = float(int(y["stats"]["gols"])) * 100.0 + \
					float(int(y["stats"]["assistencias"]))
			"assistencias":
				vx = float(int(x["stats"]["assistencias"])) * 100.0 + \
					float(int(x["stats"]["gols"]))
				vy = float(int(y["stats"]["assistencias"])) * 100.0 + \
					float(int(y["stats"]["gols"]))
			"mvps":
				vx = float(int(x["stats"]["mvps"])) * 100.0 + float(x["pontos"])
				vy = float(int(y["stats"]["mvps"])) * 100.0 + float(y["pontos"])
			"nota":
				vx = float(x["notaMedia"]) * 100.0 + float(x["pontos"])
				vy = float(y["notaMedia"]) * 100.0 + float(y["pontos"])
			_:
				vx = float(x["pontos"])
				vy = float(y["pontos"])
		if vx != vy:
			return vx > vy
		return str(x["jogador"]["nome"]) < str(y["jogador"]["nome"]))
	return linhas


## Estatísticas pesquisáveis (função 14): filtros nome/posição/clube/
## liga, ordenação e limite. Só quem jogou (ou todos, se pedir).
static func estatisticas(carreira: Dictionary, filtros: Dictionary = {}) -> Array:
	reparar(carreira, false) # interno: nunca fechar aqui (recursão)
	var nome_busca := str(filtros.get("nome", "")).to_lower()
	var posicao := str(filtros.get("posicao", ""))
	var clube_id := str(filtros.get("clubeId", ""))
	var liga_id := str(filtros.get("ligaId", ""))
	var inteira := bool(filtros.get("carreiraInteira", false))
	var linhas: Array = []
	for jogador in _jogadores_da_liga(carreira, liga_id):
		if clube_id != "" and str(jogador["clubeId"]) != clube_id:
			continue
		if posicao != "" and str(jogador["posicao"]) != posicao:
			continue
		if nome_busca != "" and \
				not str(jogador["nome"]).to_lower().contains(nome_busca):
			continue
		var linha := _linha(carreira, jogador, inteira)
		if int(linha["stats"]["jogos"]) < int(filtros.get("minJogos", 0)):
			continue
		if int(linha["stats"]["jogos"]) <= 0 and \
				not bool(filtros.get("incluirSemJogos", false)):
			continue
		linhas.append(linha)
	_ordenar(linhas, str(filtros.get("ordenacao", "pontos")))
	var limite := int(filtros.get("limite", 60))
	if limite > 0 and linhas.size() > limite:
		linhas.resize(limite)
	return linhas


## Cartões de destaque: artilheiro, garçom, craque (MVPs) e maior média.
static func destaques(carreira: Dictionary, liga_id: String = "",
		clube_id: String = "") -> Dictionary:
	# maior média/craque exigem presença mínima (2 jogos com nota 9
	# não é destaque da temporada)
	var minimo := _minimo_jogos(carreira, liga_id) if clube_id == "" else 1
	var base := {"ligaId": liga_id, "clubeId": clube_id, "limite": 1}
	var resultado: Dictionary = {}
	for par in [["artilheiro", "gols"], ["garcom", "assistencias"],
			["craque", "mvps"], ["maiorMedia", "nota"]]:
		var filtros := base.duplicate()
		filtros["ordenacao"] = par[1]
		if par[0] in ["craque", "maiorMedia"]:
			filtros["minJogos"] = minimo
		var lista := estatisticas(carreira, filtros)
		# destaque sem feito nenhum não é destaque
		if not lista.is_empty():
			var st: Dictionary = lista[0]["stats"]
			var feito := int(st["gols"]) if par[0] == "artilheiro" else \
				int(st["assistencias"]) if par[0] == "garcom" else \
				int(st["mvps"]) if par[0] == "craque" else int(st["jogos"])
			if feito > 0:
				resultado[par[0]] = lista[0]
	return resultado


static func _minimo_jogos(carreira: Dictionary, liga_id: String) -> int:
	var maximo := 0
	for jogador in _jogadores_da_liga(carreira, liga_id):
		maximo = maxi(maximo,
			int(stats_de(carreira, str(jogador["id"]))["jogos"]))
	# parcial no começo da temporada; no fim, exige presença de verdade
	return maxi(1, int(floor(float(maximo) * 0.4)))


static func _melhor(carreira: Dictionary, liga_id: String, chave: String,
		filtro: Callable = Callable()) -> Dictionary:
	var minimo := _minimo_jogos(carreira, liga_id)
	var linhas: Array = []
	for jogador in _jogadores_da_liga(carreira, liga_id):
		if filtro.is_valid() and not bool(filtro.call(jogador)):
			continue
		var linha := _linha(carreira, jogador)
		if int(linha["stats"]["jogos"]) < minimo:
			continue
		linhas.append(linha)
	if linhas.is_empty():
		return {}
	_ordenar(linhas, chave)
	return linhas[0]


## Seleção do campeonato (função 1): 11 por posição no 4-3-3, cada um
## {posicao, jogador, stats, notaMedia, pontos, mvp}.
static func selecao_do_campeonato(carreira: Dictionary,
		liga_id: String) -> Array:
	reparar(carreira, false) # interno: nunca fechar aqui (recursão)
	var minimo := _minimo_jogos(carreira, liga_id)
	var por_posicao: Dictionary = {}
	for jogador in _jogadores_da_liga(carreira, liga_id):
		var linha := _linha(carreira, jogador)
		if int(linha["stats"]["jogos"]) < minimo:
			continue
		var pos := str(jogador["posicao"])
		if not por_posicao.has(pos):
			por_posicao[pos] = []
		por_posicao[pos].append(linha)
	for pos in por_posicao:
		_ordenar(por_posicao[pos], "pontos")
	var selecao: Array = []
	var usados: Dictionary = {}
	for posicao in POSICOES_SELECAO:
		var candidatos: Array = por_posicao.get(posicao, [])
		var escolhido: Dictionary = {}
		for candidato in candidatos:
			if not usados.has(str(candidato["jogador"]["id"])):
				escolhido = candidato
				break
		if escolhido.is_empty():
			continue
		usados[str(escolhido["jogador"]["id"])] = true
		var entrada := escolhido.duplicate()
		entrada["posicao"] = posicao
		entrada["mvp"] = false
		selecao.append(entrada)
	# MVP da seleção = maior pontuação entre os 11
	var melhor_pontos := -1.0
	var indice_mvp := -1
	for i in selecao.size():
		if float(selecao[i]["pontos"]) > melhor_pontos:
			melhor_pontos = float(selecao[i]["pontos"])
			indice_mvp = i
	if indice_mvp >= 0:
		selecao[indice_mvp]["mvp"] = true
	return selecao


# ---------- Prêmios da temporada / mundiais ----------

static func _snapshot(carreira: Dictionary, linha: Dictionary,
		valor: int = -1) -> Dictionary:
	if linha.is_empty():
		return {}
	var jogador: Dictionary = linha["jogador"]
	var clube := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(jogador["clubeId"]))
	return {
		"jogadorId": str(jogador["id"]), "nome": str(jogador["nome"]),
		"clubeId": str(jogador["clubeId"]),
		"clubeNome": str(clube.get("nome", "?")),
		"posicao": str(jogador["posicao"]),
		"idade": int(jogador["idade"]), "ger": int(jogador["ger"]),
		"jogos": int(linha["stats"]["jogos"]),
		"gols": int(linha["stats"]["gols"]),
		"assistencias": int(linha["stats"]["assistencias"]),
		"mvps": int(linha["stats"]["mvps"]),
		"notaMedia": snappedf(float(linha["notaMedia"]), 0.01),
		"valor": valor,
	}


## Prêmios de uma liga ("" = mundial): snapshots prontos p/ tela/save.
static func premios_da_liga(carreira: Dictionary, liga_id: String) -> Dictionary:
	reparar(carreira, false) # interno: nunca fechar aqui (recursão)
	var mvp := _melhor(carreira, liga_id, "pontos")
	var artilheiro := _melhor(carreira, liga_id, "gols")
	var garcom := _melhor(carreira, liga_id, "assistencias")
	var goleiro := _melhor(carreira, liga_id, "nota",
		func(j: Dictionary) -> bool: return str(j["posicao"]) == "GL")
	var revelacao := _melhor(carreira, liga_id, "pontos",
		func(j: Dictionary) -> bool:
			return int(j["idade"]) <= IDADE_REVELACAO)
	if revelacao.is_empty():
		revelacao = _melhor(carreira, liga_id, "pontos",
			func(j: Dictionary) -> bool: return int(j["idade"]) <= 23)
	return {
		"mvp": _snapshot(carreira, mvp),
		"artilheiro": _snapshot(carreira, artilheiro,
			int(artilheiro["stats"]["gols"]) if not artilheiro.is_empty() else 0),
		"garcom": _snapshot(carreira, garcom,
			int(garcom["stats"]["assistencias"]) if not garcom.is_empty() else 0),
		"goleiro": _snapshot(carreira, goleiro),
		"revelacao": _snapshot(carreira, revelacao),
	}


static func premios_mundiais(carreira: Dictionary) -> Dictionary:
	var da_liga := premios_da_liga(carreira, "")
	return {
		"jogadorDoAno": da_liga["mvp"],
		"chuteiraDeOuro": da_liga["artilheiro"],
		"goleiroDoAno": da_liga["goleiro"],
		"garcomMundial": da_liga["garcom"],
		"revelacaoMundial": da_liga["revelacao"],
	}


# ---------- Coeficientes de países (função 13) ----------

static func _posicoes_coeficiente(carreira: Dictionary) -> Dictionary:
	var paises: Array = []
	for pais in carreira["mundo"]["paises"]:
		paises.append({"id": str(pais["id"]),
			"coef": float(carreira["coeficientes"].get(pais["id"], pais["forca"]))})
	paises.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if float(x["coef"]) != float(y["coef"]):
			return float(x["coef"]) > float(y["coef"])
		return str(x["id"]) < str(y["id"]))
	var posicoes: Dictionary = {}
	for i in paises.size():
		posicoes[str(paises[i]["id"])] = i + 1
	return posicoes


## Ranking de países: [{pais, coeficiente, posicao, variacao, clubes,
## prestígio (1–5 estrelas)}] ordenado.
static func ranking_coeficientes(carreira: Dictionary) -> Array:
	reparar(carreira, false) # interno: nunca fechar aqui (recursão)
	var posicoes := _posicoes_coeficiente(carreira)
	var lista: Array = []
	for pais in carreira["mundo"]["paises"]:
		var posicao := int(posicoes[str(pais["id"])])
		var anterior := int(carreira["coeficientesPosAnterior"].get(pais["id"], 0))
		lista.append({
			"pais": pais,
			"coeficiente": float(carreira["coeficientes"].get(
				pais["id"], pais["forca"])),
			"posicao": posicao,
			"variacao": anterior - posicao if anterior > 0 else 0,
			"clubes": GeradorMundo.clubes_do_pais(
				carreira["mundo"], str(pais["id"])).size(),
			"prestigio": 5 if posicao <= 4 else 4 if posicao <= 10 else
				3 if posicao <= 20 else 2 if posicao <= 34 else 1,
		})
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["posicao"]) < int(y["posicao"]))
	return lista


static func _recalcular_coeficientes(carreira: Dictionary,
		mundial: Dictionary) -> void:
	carreira["coeficientesPosAnterior"] = _posicoes_coeficiente(carreira)
	# bônus dos prêmios mundiais p/ o país do clube do vencedor
	var bonus: Dictionary = {}
	for par in [["jogadorDoAno", 3.0], ["chuteiraDeOuro", 2.0],
			["goleiroDoAno", 1.5]]:
		var vencedor: Dictionary = mundial.get(par[0], {})
		if vencedor.is_empty():
			continue
		var clube := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(vencedor.get("clubeId", "")))
		if not clube.is_empty():
			bonus[str(clube["paisId"])] = \
				float(bonus.get(str(clube["paisId"]), 0.0)) + float(par[1])
	# bônus continental (Lote 8A): campanha dos clubes do país na
	# continental da temporada entra no desempenho do coeficiente
	var bonus_continental: Dictionary = {}
	for comp in carreira.get("competicoes", []):
		if str(comp.get("tipo", "")) != "continental":
			continue
		var feitos: Array = []
		if str(comp.get("campeaoId", "")) != "":
			feitos.append([str(comp["campeaoId"]), 3.0])
		if str(comp.get("viceId", "")) != "":
			feitos.append([str(comp["viceId"]), 1.5])
		for confronto in comp.get("chaveamento", []):
			if str(confronto.get("fase", "")) == "Semifinais" and \
					str(confronto.get("perdedorId", "")) != "":
				feitos.append([str(confronto["perdedorId"]), 0.75])
		for feito in feitos:
			var clube_feito := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(feito[0]))
			if not clube_feito.is_empty():
				bonus_continental[str(clube_feito["paisId"])] = \
					float(bonus_continental.get(
						str(clube_feito["paisId"]), 0.0)) + float(feito[1])
	for pais in carreira["mundo"]["paises"]:
		var pais_id := str(pais["id"])
		var clubes := GeradorMundo.clubes_do_pais(carreira["mundo"], pais_id)
		if clubes.is_empty():
			continue
		var soma_ger := 0.0
		for clube in clubes:
			soma_ger += float(clube["gerMedio"])
		var ger_medio := soma_ger / float(clubes.size())
		# campanha do campeão + gols da liga, das partidas jogadas
		var pontos_campeao := 0
		var jogos_campeao := 0
		var gols_liga := 0
		var jogos_liga := 0
		var campeao_id := str(carreira["campeoes"].get(pais_id, ""))
		for p in carreira["partidas"]:
			# só liga: copa/continental não inflam o coeficiente aqui
			# (continental entra pelo bônus explícito acima)
			if str(p.get("tipo", "liga")) != "liga":
				continue
			if str(p["ligaId"]) != pais_id or int(p["golsMandante"]) < 0:
				continue
			jogos_liga += 1
			gols_liga += int(p["golsMandante"]) + int(p["golsVisitante"])
			if str(p["mandanteId"]) == campeao_id or \
					str(p["visitanteId"]) == campeao_id:
				jogos_campeao += 1
				var pro := int(p["golsMandante"]) if \
					str(p["mandanteId"]) == campeao_id else int(p["golsVisitante"])
				var contra := int(p["golsVisitante"]) if \
					str(p["mandanteId"]) == campeao_id else int(p["golsMandante"])
				pontos_campeao += 3 if pro > contra else 1 if pro == contra else 0
		var ppg_campeao := float(pontos_campeao) / float(maxi(1, jogos_campeao))
		var gols_por_jogo := float(gols_liga) / float(maxi(1, jogos_liga))
		var desempenho := ger_medio + ppg_campeao * 2.0 + \
			gols_por_jogo * 1.5 + float(bonus.get(pais_id, 0.0)) + \
			float(bonus_continental.get(pais_id, 0.0))
		var antigo := float(carreira["coeficientes"].get(pais_id, pais["forca"]))
		carreira["coeficientes"][pais_id] = snappedf(
			antigo * 0.65 + desempenho * 0.35, 0.01)


# ---------- Fechamento da temporada ----------

## Fecha prêmios/seleções/coeficientes da temporada em premiosHistorico
## (idempotente por temporada). Chamado no fim da temporada.
static func fechar_temporada(carreira: Dictionary) -> Dictionary:
	# sem fechar de novo aqui dentro: reparar chamaria fechar_temporada
	# e fechar_temporada chamaria reparar, em recursão infinita
	reparar(carreira, false)
	var temporada := int(carreira["temporada"])
	var existente := registro_da_temporada(carreira, temporada)
	if not existente.is_empty() and not bool(existente.get("reconstruido", false)):
		return existente
	var mundial := premios_mundiais(carreira)
	var ligas: Dictionary = {}
	for pais in carreira["mundo"]["paises"]:
		var liga_id := str(pais["id"])
		var selecao: Array = []
		for entrada in selecao_do_campeonato(carreira, liga_id):
			var snap := _snapshot(carreira, entrada)
			snap["posicaoSelecao"] = str(entrada["posicao"])
			snap["mvpSelecao"] = bool(entrada["mvp"])
			selecao.append(snap)
		ligas[liga_id] = {
			"premios": premios_da_liga(carreira, liga_id),
			"selecao": selecao,
		}
	_recalcular_coeficientes(carreira, mundial)
	# snapshot das competições do Lote 8A (sobrevive à virada)
	var competicoes_snapshot: Array = []
	var campeoes_copa: Dictionary = {}
	var campeoes_supercopa: Dictionary = {}
	var campeoes_continental: Dictionary = {}
	for comp in carreira.get("competicoes", []):
		competicoes_snapshot.append({
			"id": str(comp.get("id", "")), "tipo": str(comp.get("tipo", "")),
			"nome": str(comp.get("nome", "")),
			"paisId": str(comp.get("paisId", "")),
			"continente": str(comp.get("continente", "")),
			"campeaoId": str(comp.get("campeaoId", "")),
			"viceId": str(comp.get("viceId", "")),
		})
		if str(comp.get("tipo", "")) == "copa":
			campeoes_copa[str(comp["paisId"])] = str(comp.get("campeaoId", ""))
		elif str(comp.get("tipo", "")) == "supercopa":
			campeoes_supercopa[str(comp["paisId"])] = \
				str(comp.get("campeaoId", ""))
		elif str(comp.get("tipo", "")) == "continental":
			campeoes_continental[str(comp["continente"])] = \
				str(comp.get("campeaoId", ""))
	var registro := {
		"temporada": temporada,
		"campeoes": (carreira.get("campeoes", {}) as Dictionary).duplicate(),
		"campeoesCopa": campeoes_copa,
		"campeoesSupercopa": campeoes_supercopa,
		"campeoesContinental": campeoes_continental,
		"competicoes": competicoes_snapshot,
		"ligas": ligas,
		"mundial": mundial,
		"coeficientes": (carreira["coeficientes"] as Dictionary).duplicate(),
	}
	if not existente.is_empty():
		carreira["premiosHistorico"].erase(existente)
	carreira["premiosHistorico"].append(registro)
	carreira["premiosHistorico"].sort_custom(
		func(x: Dictionary, y: Dictionary) -> bool:
			return int(x["temporada"]) < int(y["temporada"]))
	for chave in ["jogadorDoAno", "chuteiraDeOuro", "goleiroDoAno"]:
		var vencedor: Dictionary = mundial.get(chave, {})
		if not vencedor.is_empty():
			Carreiras.adicionar_evento(carreira, "premio_mundial", {
				"premio": chave,
				"jogadorId": str(vencedor["jogadorId"]),
				"nome": str(vencedor["nome"]),
				"clubeId": str(vencedor["clubeId"]),
			})
	Carreiras.adicionar_evento(carreira, "premios_temporada", {
		"temporada": str(temporada),
	})
	return registro


## "Mais vezes" de um prêmio mundial: [{nome, jogadorId, vezes}].
static func mais_vezes(carreira: Dictionary, premio: String) -> Array:
	var contagem: Dictionary = {}
	for registro in carreira.get("premiosHistorico", []):
		var vencedor: Dictionary = registro.get("mundial", {}).get(premio, {})
		if vencedor.is_empty():
			continue
		var chave := str(vencedor.get("jogadorId", vencedor.get("nome", "")))
		if not contagem.has(chave):
			contagem[chave] = {"jogadorId": chave,
				"nome": str(vencedor.get("nome", "?")), "vezes": 0}
		contagem[chave]["vezes"] = int(contagem[chave]["vezes"]) + 1
	var lista: Array = contagem.values()
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["vezes"]) != int(y["vezes"]):
			return int(x["vezes"]) > int(y["vezes"])
		return str(x["nome"]) < str(y["nome"]))
	return lista


# ---------- Troféus, dominação e perfil do técnico ----------

static func _titulos_do_clube(carreira: Dictionary, clube_id: String) -> Array:
	var titulos: Array = []
	for registro in carreira.get("premiosHistorico", []):
		for liga_id in registro.get("campeoes", {}):
			if str(registro["campeoes"][liga_id]) == clube_id:
				titulos.append({"temporada": int(registro["temporada"]),
					"ligaId": str(liga_id)})
	return titulos


## Sala de troféus + dominação + técnico, tudo derivado do histórico.
static func sala_de_trofeus(carreira: Dictionary) -> Dictionary:
	reparar(carreira, false) # interno: nunca fechar aqui (recursão)
	var meu_id := str(carreira["clubeId"])
	var titulos := _titulos_do_clube(carreira, meu_id)
	var paises_vencidos: Dictionary = {}
	var continentes: Dictionary = {}
	for pais in carreira["mundo"]["paises"]:
		var continente := str(pais["continente"])
		if not continentes.has(continente):
			continentes[continente] = {"total": 0, "vencidos": 0}
		continentes[continente]["total"] = \
			int(continentes[continente]["total"]) + 1
	for titulo in titulos:
		paises_vencidos[str(titulo["ligaId"])] = true
	for pais in carreira["mundo"]["paises"]:
		if paises_vencidos.has(str(pais["id"])):
			var continente := str(pais["continente"])
			continentes[continente]["vencidos"] = \
				int(continentes[continente]["vencidos"]) + 1
	# prêmios individuais e seleções com jogadores do meu clube
	var premios_clube := 0
	var selecoes_clube := 0
	for registro in carreira.get("premiosHistorico", []):
		for liga_id in registro.get("ligas", {}):
			var dados_liga: Dictionary = registro["ligas"][liga_id]
			for premio in dados_liga.get("premios", {}).values():
				if typeof(premio) == TYPE_DICTIONARY and \
						str(premio.get("clubeId", "")) == meu_id:
					premios_clube += 1
			for entrada in dados_liga.get("selecao", []):
				if str(entrada.get("clubeId", "")) == meu_id:
					selecoes_clube += 1
		for premio in registro.get("mundial", {}).values():
			if typeof(premio) == TYPE_DICTIONARY and \
					str(premio.get("clubeId", "")) == meu_id:
				premios_clube += 1
	# troféus de copa/continental/supercopa (Lote 8A) dos eventos
	var trofeus_competicoes: Array = []
	var contagem_trofeus := {"copa": 0, "continental": 0, "supercopa": 0}
	for evento in carreira.get("eventos", []):
		var tipo_evento := str(evento.get("tipo", ""))
		if tipo_evento not in ["campeao_copa", "campeao_continental",
				"campeao_supercopa"]:
			continue
		var dados_evento: Dictionary = evento.get("dados", {})
		if str(dados_evento.get("clubeId", "")) != meu_id:
			continue
		var tipo_comp := tipo_evento.trim_prefix("campeao_")
		contagem_trofeus[tipo_comp] = int(contagem_trofeus[tipo_comp]) + 1
		trofeus_competicoes.append({
			"temporada": int(evento.get("temporada", 0)),
			"tipo": tipo_comp,
			"competicaoId": str(dados_evento.get("competicaoId", "")),
			"nome": str(dados_evento.get("competicaoNome", "")),
			"clubeId": meu_id,
		})
	var total_titulos := titulos.size() + trofeus_competicoes.size()
	# técnico: resultados do meu clube nos eventos (todas as temporadas)
	var tecnico := {"jogos": 0, "vitorias": 0, "empates": 0, "derrotas": 0,
		"golsPro": 0, "golsContra": 0, "titulos": total_titulos,
		"titulosLiga": titulos.size(),
		"titulosCopa": int(contagem_trofeus["copa"]),
		"titulosContinental": int(contagem_trofeus["continental"]),
		"titulosSupercopa": int(contagem_trofeus["supercopa"]),
		"temporadas": carreira.get("premiosHistorico", []).size() +
			(0 if bool(carreira.get("temporadaEncerrada", false)) else 1)}
	for evento in carreira.get("eventos", []):
		if str(evento.get("tipo", "")) != "resultado_partida":
			continue
		var dados: Dictionary = evento.get("dados", {})
		if str(dados.get("mandanteId", "")) != meu_id and \
				str(dados.get("visitanteId", "")) != meu_id:
			continue
		var mandante: bool = str(dados["mandanteId"]) == meu_id
		var pro := int(dados["golsMandante"]) if mandante \
			else int(dados["golsVisitante"])
		var contra := int(dados["golsVisitante"]) if mandante \
			else int(dados["golsMandante"])
		tecnico["jogos"] = int(tecnico["jogos"]) + 1
		tecnico["golsPro"] = int(tecnico["golsPro"]) + pro
		tecnico["golsContra"] = int(tecnico["golsContra"]) + contra
		if pro > contra:
			tecnico["vitorias"] = int(tecnico["vitorias"]) + 1
		elif pro == contra:
			tecnico["empates"] = int(tecnico["empates"]) + 1
		else:
			tecnico["derrotas"] = int(tecnico["derrotas"]) + 1
	var total_paises: int = carreira["mundo"]["paises"].size()
	return {
		"titulos": titulos,
		"trofeusLiga": titulos.size(),
		"trofeusCopa": int(contagem_trofeus["copa"]),
		"trofeusContinental": int(contagem_trofeus["continental"]),
		"trofeusSupercopa": int(contagem_trofeus["supercopa"]),
		"totalTitulos": total_titulos,
		"titulosCompeticoes": trofeus_competicoes,
		"paisesVencidos": paises_vencidos.size(),
		"totalPaises": total_paises,
		"dominacaoPct": int(roundf(100.0 * float(paises_vencidos.size()) /
			float(maxi(1, total_paises)))),
		"continentes": continentes,
		"premiosClube": premios_clube,
		"selecoesClube": selecoes_clube,
		"tecnico": tecnico,
	}
