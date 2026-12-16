class_name Temporada
extends RefCounted

# Motor da temporada (Lote 2) — lógica pura, portada do Kotlin.
#
# Cada país é uma liga (2–8 clubes), turno e returno round-robin duplo
# (ímpar = folga). A semana é global: "Jogar rodada" simula todas as
# ligas. Placar por força dos titulares + mando, Poisson com RNG semeado
# pela carreira (reprodutível). Gols/assistências em jogadores reais e
# tudo vira evento. Para a partida visual 2D, jogar_semana pode capturar
# os gols da partida do clube do jogador com minuto sorteado à parte
# (sem alterar placar/autores da simulação).

const FORMACAO: Array = [
	["GL", 1], ["LD", 1], ["LE", 1], ["ZG", 2],
	["VL", 2], ["MO", 1], ["PE", 1], ["PD", 1], ["AT", 1],
]

const PESO_GOL: Dictionary = {
	"GL": 0.02, "LD": 1.0, "LE": 1.0, "ZG": 0.8, "VL": 1.5,
	"MO": 4.0, "PE": 6.0, "PD": 6.0, "AT": 10.0,
}

const PESO_ASSIST: Dictionary = {
	"GL": 0.05, "LD": 2.0, "LE": 2.0, "ZG": 0.7, "VL": 3.0,
	"MO": 6.0, "PE": 5.0, "PD": 5.0, "AT": 3.5,
}


# ---------- Calendário round-robin duplo ----------

static func gerar_calendario(mundo: Dictionary) -> Array:
	var partidas: Array = []
	for pais in mundo["paises"]:
		var clubes: Array = []
		for c in GeradorMundo.clubes_do_pais(mundo, str(pais["id"])):
			clubes.append(str(c["id"]))
		if clubes.size() < 2:
			continue
		partidas.append_array(calendario_liga(str(pais["id"]), clubes))
	return partidas


static func calendario_liga(liga_id: String, clube_ids: Array) -> Array:
	var times: Array = clube_ids.duplicate()
	if times.size() % 2 == 1:
		times.append("") # folga
	var n: int = times.size()
	var rodadas_turno: int = n - 1
	var turno: Array = []
	var circulo: Array = times.duplicate()
	for rodada in range(1, rodadas_turno + 1):
		for i in range(n / 2):
			var a: String = str(circulo[i])
			var b: String = str(circulo[n - 1 - i])
			if a == "" or b == "":
				continue
			var a_em_casa: bool = (rodada + i) % 2 == 0
			turno.append({
				"ligaId": liga_id, "rodada": rodada,
				"mandanteId": a if a_em_casa else b,
				"visitanteId": b if a_em_casa else a,
				"golsMandante": -1, "golsVisitante": -1,
			})
		var ultimo: Variant = circulo[n - 1]
		circulo.remove_at(n - 1)
		circulo.insert(1, ultimo)
	var todas: Array = turno.duplicate()
	for p in turno:
		todas.append({
			"ligaId": liga_id, "rodada": int(p["rodada"]) + rodadas_turno,
			"mandanteId": p["visitanteId"], "visitanteId": p["mandanteId"],
			"golsMandante": -1, "golsVisitante": -1,
		})
	return todas


static func total_semanas(carreira: Dictionary) -> int:
	var total := 0
	for p in carreira["partidas"]:
		total = maxi(total, int(p["rodada"]))
	return total


static func proxima_partida(carreira: Dictionary) -> Dictionary:
	var melhor: Dictionary = {}
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) >= 0:
			continue
		if p["mandanteId"] != carreira["clubeId"] and p["visitanteId"] != carreira["clubeId"]:
			continue
		if melhor.is_empty() or int(p["rodada"]) < int(melhor["rodada"]):
			melhor = p
	return melhor


# ---------- Titulares e força ----------

## Titulares anotados (_posicaoEscalada/_gerEfetivo/_numero). O clube do
## jogador usa a escalação dele (Lote 3); os outros, os melhores por
## posição na formação padrão.
static func titulares(mundo: Dictionary, clube_id: String,
		carreira: Dictionary = {}) -> Array:
	if not carreira.is_empty() and clube_id == str(carreira.get("clubeId", "")):
		return Gestao.titulares_escalados(carreira)
	var elenco := GeradorMundo.elenco_do_mundo(mundo, clube_id)
	var escolhidos: Array = []
	for formato in FORMACAO:
		var da_posicao: Array = []
		for j in elenco:
			if j["posicao"] == formato[0]:
				da_posicao.append(j)
		da_posicao.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return int(x["ger"]) > int(y["ger"]))
		for i in mini(int(formato[1]), da_posicao.size()):
			escolhidos.append(da_posicao[i])
	if escolhidos.size() < 11:
		var restantes: Array = []
		for j in elenco:
			if not escolhidos.has(j):
				restantes.append(j)
		restantes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return int(x["ger"]) > int(y["ger"]))
		for i in mini(11 - escolhidos.size(), restantes.size()):
			escolhidos.append(restantes[i])
	# anota posição escalada/GER efetivo/número conforme os slots padrão;
	# quem entrou fora da posição (elenco desfalcado) sofre a penalidade
	var lista_slots := Gestao.slots(Gestao.FORMACAO_PADRAO)
	var anotados: Array = []
	for i in escolhidos.size():
		var copia: Dictionary = escolhidos[i].duplicate()
		var posicao_slot := str(lista_slots[mini(i, 10)]["posicao"])
		copia["_posicaoEscalada"] = posicao_slot
		copia["_gerEfetivo"] = Gestao.ger_efetivo(escolhidos[i], posicao_slot)
		copia["_numero"] = int(lista_slots[mini(i, 10)]["numero"])
		anotados.append(copia)
	return anotados


static func _forca_titulares(tit: Array) -> float:
	if tit.is_empty():
		return 60.0
	var soma := 0
	for j in tit:
		soma += int(j.get("_gerEfetivo", j["ger"]))
	return float(soma) / float(tit.size())


# ---------- Simulação ----------

static func _poisson(rng: GeradorMundo.Rng, lambda_: float) -> int:
	var limite: float = exp(-lambda_)
	var k := 0
	var p := 1.0
	while true:
		k += 1
		p *= rng.proximo_double()
		if p <= limite or k >= 12:
			break
	return k - 1


static func _sortear_ponderado(rng: GeradorMundo.Rng, candidatos: Array,
		pesos_base: Dictionary, atributo: String) -> Dictionary:
	if candidatos.is_empty():
		return {}
	var pesos: Array = []
	var total := 0.0
	for j in candidatos:
		var w: float = maxf(0.001, float(pesos_base.get(
				j.get("_posicaoEscalada", j["posicao"]), 1.0)) *
			pow(float(j["atributos"].get(atributo, 50)) / 70.0, 2.0))
		pesos.append(w)
		total += w
	var sorteio: float = rng.proximo_double() * total
	for i in candidatos.size():
		sorteio -= float(pesos[i])
		if sorteio <= 0.0:
			return candidatos[i]
	return candidatos[candidatos.size() - 1]


static func _stats_de(carreira: Dictionary, jogador_id: String) -> Dictionary:
	if not carreira["stats"].has(jogador_id):
		carreira["stats"][jogador_id] = {"jogos": 0, "gols": 0, "assistencias": 0}
	return carreira["stats"][jogador_id]


# Retorna a lista de gols [{clubeId, jogadorId, assistenteId}] da partida.
static func _simular_partida(carreira: Dictionary, partida: Dictionary) -> Array:
	var mundo: Dictionary = carreira["mundo"]
	var rng := GeradorMundo.Rng.new(
		str(carreira["seedCarreira"]) + ":t" + str(carreira["temporada"]) +
		":s" + str(partida["rodada"]) + ":" + str(partida["mandanteId"]) +
		"x" + str(partida["visitanteId"]))
	var tit_m := titulares(mundo, str(partida["mandanteId"]), carreira)
	var tit_v := titulares(mundo, str(partida["visitanteId"]), carreira)
	var diferenca: float = _forca_titulares(tit_m) - _forca_titulares(tit_v)

	var lambda_m: float = minf(3.8, maxf(0.15, 1.35 + diferenca * 0.06 + 0.25))
	var lambda_v: float = minf(3.8, maxf(0.12, 1.10 - diferenca * 0.06))
	partida["golsMandante"] = _poisson(rng, lambda_m)
	partida["golsVisitante"] = _poisson(rng, lambda_v)

	for j in tit_m + tit_v:
		_stats_de(carreira, str(j["id"]))["jogos"] = int(_stats_de(carreira, str(j["id"]))["jogos"]) + 1

	var gols: Array = []
	gols.append_array(_registrar_gols(carreira, partida, tit_m, int(partida["golsMandante"]), rng))
	gols.append_array(_registrar_gols(carreira, partida, tit_v, int(partida["golsVisitante"]), rng))

	Carreiras.adicionar_evento(carreira, "resultado_partida", {
		"ligaId": str(partida["ligaId"]),
		"rodada": str(partida["rodada"]),
		"mandanteId": str(partida["mandanteId"]),
		"visitanteId": str(partida["visitanteId"]),
		"golsMandante": str(partida["golsMandante"]),
		"golsVisitante": str(partida["golsVisitante"]),
	})
	return gols


static func _registrar_gols(carreira: Dictionary, partida: Dictionary, tit: Array,
		gols: int, rng: GeradorMundo.Rng) -> Array:
	var registrados: Array = []
	for i in gols:
		var autor := _sortear_ponderado(rng, tit, PESO_GOL, "CHUT")
		if autor.is_empty():
			continue
		var st := _stats_de(carreira, str(autor["id"]))
		st["gols"] = int(st["gols"]) + 1

		var assistente: Dictionary = {}
		if rng.proximo_double() < 0.75:
			var outros: Array = []
			for j in tit:
				if j["id"] != autor["id"]:
					outros.append(j)
			assistente = _sortear_ponderado(rng, outros, PESO_ASSIST, "PASS")
			if not assistente.is_empty():
				var sta := _stats_de(carreira, str(assistente["id"]))
				sta["assistencias"] = int(sta["assistencias"]) + 1

		Carreiras.adicionar_evento(carreira, "gol", {
			"ligaId": str(partida["ligaId"]),
			"rodada": str(partida["rodada"]),
			"clubeId": str(autor["clubeId"]),
			"jogadorId": str(autor["id"]),
			"assistenteId": str(assistente.get("id", "")),
		})
		registrados.append({
			"clubeId": str(autor["clubeId"]),
			"jogadorId": str(autor["id"]),
			"nome": str(autor["nome"]),
			"assistenteId": str(assistente.get("id", "")),
			"assistenteNome": str(assistente.get("nome", "")),
		})
	return registrados


## Simula a semana atual em TODAS as ligas e avança o calendário.
## Retorna {partidas: [...], detalhe_usuario: {partida, gols:[...com minuto]}}
## (detalhe vazio se o clube do jogador não jogou nesta semana).
static func jogar_semana(carreira: Dictionary) -> Dictionary:
	var resultado: Dictionary = {"partidas": [], "detalhe_usuario": {}}
	if bool(carreira["temporadaEncerrada"]):
		return resultado
	# mercado antes das partidas: reforço contratado já joga a rodada
	resultado["mercado"] = Mercado.processar_semana(carreira)
	var da_semana: Array = []
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) < 0 and int(p["rodada"]) == int(carreira["semana"]):
			da_semana.append(p)
	for partida in da_semana:
		var gols := _simular_partida(carreira, partida)
		if partida["mandanteId"] == carreira["clubeId"] or \
				partida["visitanteId"] == carreira["clubeId"]:
			# minutos sorteados à parte: não mudam placar nem autores
			var rng_min := GeradorMundo.Rng.new(
				str(carreira["seedCarreira"]) + ":minutos:t" + str(carreira["temporada"]) +
				":s" + str(partida["rodada"]) + ":" + str(partida["mandanteId"]))
			var minutos: Array = []
			for i in gols.size():
				minutos.append(3 + rng_min.proximo_int(88)) # 3'–90'
			minutos.sort()
			for i in gols.size():
				gols[i]["minuto"] = minutos[i]
			resultado["detalhe_usuario"] = {"partida": partida, "gols": gols}
	resultado["partidas"] = da_semana
	resultado["treino"] = Gestao.processar_treino_semanal(carreira)
	if int(carreira["semana"]) >= total_semanas(carreira):
		_encerrar_temporada(carreira)
	else:
		carreira["semana"] = int(carreira["semana"]) + 1
	return resultado


# ---------- Tabela / artilharia ----------

static func tabela(carreira: Dictionary, liga_id: String) -> Array:
	var linhas: Dictionary = {}
	var ordem: Array = []
	for clube in GeradorMundo.clubes_do_pais(carreira["mundo"], liga_id):
		linhas[clube["id"]] = {
			"clubeId": clube["id"], "jogos": 0, "vitorias": 0, "empates": 0,
			"derrotas": 0, "golsPro": 0, "golsContra": 0,
		}
		ordem.append(clube["id"])
	for p in carreira["partidas"]:
		if p["ligaId"] != liga_id or int(p["golsMandante"]) < 0:
			continue
		if not linhas.has(p["mandanteId"]) or not linhas.has(p["visitanteId"]):
			continue
		var m: Dictionary = linhas[p["mandanteId"]]
		var v: Dictionary = linhas[p["visitanteId"]]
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
	var lista: Array = []
	for id in ordem:
		var linha: Dictionary = linhas[id]
		linha["pontos"] = int(linha["vitorias"]) * 3 + int(linha["empates"])
		linha["saldo"] = int(linha["golsPro"]) - int(linha["golsContra"])
		lista.append(linha)
	var mundo: Dictionary = carreira["mundo"]
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["pontos"]) != int(y["pontos"]):
			return int(x["pontos"]) > int(y["pontos"])
		if int(x["vitorias"]) != int(y["vitorias"]):
			return int(x["vitorias"]) > int(y["vitorias"])
		if int(x["saldo"]) != int(y["saldo"]):
			return int(x["saldo"]) > int(y["saldo"])
		if int(x["golsPro"]) != int(y["golsPro"]):
			return int(x["golsPro"]) > int(y["golsPro"])
		var nome_x := str(GeradorMundo.clube_do_mundo(mundo, str(x["clubeId"])).get("nome", x["clubeId"]))
		var nome_y := str(GeradorMundo.clube_do_mundo(mundo, str(y["clubeId"])).get("nome", y["clubeId"]))
		return nome_x < nome_y)
	return lista


static func posicao_na_liga(carreira: Dictionary, clube_id: String) -> int:
	var clube := GeradorMundo.clube_do_mundo(carreira["mundo"], clube_id)
	if clube.is_empty():
		return 0
	var tab := tabela(carreira, str(clube["paisId"]))
	for i in tab.size():
		if tab[i]["clubeId"] == clube_id:
			return i + 1
	return 0


## Jogadores da liga com stats: [{jogador, stats}] ordenados p/ artilharia.
static func artilharia(carreira: Dictionary, liga_id: String) -> Array:
	var clubes_liga: Dictionary = {}
	for c in GeradorMundo.clubes_do_pais(carreira["mundo"], liga_id):
		clubes_liga[c["id"]] = true
	var lista: Array = []
	for j in carreira["mundo"]["jogadores"]:
		if not clubes_liga.has(j["clubeId"]):
			continue
		var st: Dictionary = carreira["stats"].get(j["id"],
			{"jogos": 0, "gols": 0, "assistencias": 0})
		if int(st["gols"]) > 0 or int(st["assistencias"]) > 0:
			lista.append({"jogador": j, "stats": st})
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["stats"]["gols"]) != int(y["stats"]["gols"]):
			return int(x["stats"]["gols"]) > int(y["stats"]["gols"])
		if int(x["stats"]["assistencias"]) != int(y["stats"]["assistencias"]):
			return int(x["stats"]["assistencias"]) > int(y["stats"]["assistencias"])
		return str(x["jogador"]["nome"]) < str(y["jogador"]["nome"]))
	return lista


static func ultimos_resultados_liga(carreira: Dictionary, liga_id: String) -> Array:
	var ultima := 0
	for p in carreira["partidas"]:
		if p["ligaId"] == liga_id and int(p["golsMandante"]) >= 0:
			ultima = maxi(ultima, int(p["rodada"]))
	if ultima == 0:
		return []
	var lista: Array = []
	for p in carreira["partidas"]:
		if p["ligaId"] == liga_id and int(p["rodada"]) == ultima and int(p["golsMandante"]) >= 0:
			lista.append(p)
	return lista


# ---------- Fim de temporada / virada ----------

static func premio_por_posicao(posicao: int, total_clubes: int) -> int:
	if posicao <= 0 or total_clubes <= 0:
		return 0
	var base: int = (total_clubes - posicao + 1) * 4
	return base + (12 if posicao == 1 else 0)


static func _encerrar_temporada(carreira: Dictionary) -> void:
	carreira["temporadaEncerrada"] = true
	carreira["campeoes"].clear()
	for pais in carreira["mundo"]["paises"]:
		var tab := tabela(carreira, str(pais["id"]))
		if tab.is_empty():
			continue
		var campeao: Dictionary = tab[0]
		carreira["campeoes"][pais["id"]] = campeao["clubeId"]
		Carreiras.adicionar_evento(carreira, "campeao_liga", {
			"ligaId": str(pais["id"]),
			"clubeId": str(campeao["clubeId"]),
			"pontos": str(campeao["pontos"]),
		})
	Carreiras.adicionar_evento(carreira, "fim_temporada", {
		"temporada": str(carreira["temporada"]),
	})


static func resumo_fim(carreira: Dictionary) -> Dictionary:
	var clube := GeradorMundo.clube_do_mundo(carreira["mundo"], str(carreira["clubeId"]))
	var total := 0
	var campeao_id := ""
	if not clube.is_empty():
		total = GeradorMundo.clubes_do_pais(carreira["mundo"], str(clube["paisId"])).size()
		campeao_id = str(carreira["campeoes"].get(clube["paisId"], ""))
	var posicao := posicao_na_liga(carreira, str(carreira["clubeId"]))
	return {
		"temporada": int(carreira["temporada"]),
		"campeaoLigaId": campeao_id,
		"posicaoJogador": posicao,
		"totalClubesLiga": total,
		"premio": premio_por_posicao(posicao, total),
	}


## Virada: prêmio, envelhecimento, evolução, aposentadoria c/ reposição,
## stats zeradas e calendário novo. Retorna o prêmio do jogador.
static func iniciar_nova_temporada(carreira: Dictionary) -> int:
	if not bool(carreira["temporadaEncerrada"]):
		push_error("Temporada ainda não encerrou")
		return 0
	var mundo: Dictionary = carreira["mundo"]

	var premio_jogador := 0
	for pais in mundo["paises"]:
		var tab := tabela(carreira, str(pais["id"]))
		for i in tab.size():
			var premio := premio_por_posicao(i + 1, tab.size())
			var clube := GeradorMundo.clube_do_mundo(mundo, str(tab[i]["clubeId"]))
			if not clube.is_empty():
				clube["orcamento"] = int(clube["orcamento"]) + premio
			if tab[i]["clubeId"] == carreira["clubeId"]:
				premio_jogador = premio
	carreira["orcamento"] = int(carreira["orcamento"]) + premio_jogador

	var novos_jogadores: Array = []
	for jogador in mundo["jogadores"]:
		var rng := GeradorMundo.Rng.new(
			str(carreira["seedCarreira"]) + ":virada:" + str(carreira["temporada"]) +
			":" + str(jogador["id"]))
		jogador["idade"] = int(jogador["idade"]) + 1
		var aposenta: bool = int(jogador["idade"]) >= 38 or \
			(int(jogador["idade"]) >= 36 and rng.proximo_double() < 0.45) or \
			(int(jogador["idade"]) >= 35 and rng.proximo_double() < 0.18)
		if aposenta:
			Carreiras.adicionar_evento(carreira, "aposentadoria", {
				"jogadorId": str(jogador["id"]),
				"clubeId": str(jogador["clubeId"]),
				"idade": str(jogador["idade"]),
			})
			var clube := GeradorMundo.clube_do_mundo(mundo, str(jogador["clubeId"]))
			var jovem := GeradorMundo.gerar_jovem(
				rng, str(jogador["posicao"]),
				int(clube.get("forca", 65)),
				str(jogador["id"]) + "-T" + str(int(carreira["temporada"]) + 1),
				str(jogador["clubeId"]), str(jogador["paisId"]))
			novos_jogadores.append(jovem)
			Carreiras.adicionar_evento(carreira, "jovem_promovido", {
				"jogadorId": str(jovem["id"]),
				"clubeId": str(jovem["clubeId"]),
			})
		else:
			_evoluir(jogador, rng)
			novos_jogadores.append(jogador)
	mundo["jogadores"] = novos_jogadores

	for clube in mundo["clubes"]:
		var elenco := GeradorMundo.elenco_do_mundo(mundo, str(clube["id"]))
		if not elenco.is_empty():
			var soma := 0
			for j in elenco:
				soma += int(j["ger"])
			clube["gerMedio"] = roundf(float(soma) / float(elenco.size()) * 10.0) / 10.0

	carreira["temporada"] = int(carreira["temporada"]) + 1
	carreira["semana"] = 1
	# empréstimos vencidos retornam à origem na temporada nova;
	# propostas da temporada passada expiram
	Mercado.processar_retornos(carreira)
	carreira["propostasRecebidas"] = []
	carreira["stats"].clear()
	carreira["partidas"] = gerar_calendario(mundo)
	carreira["temporadaEncerrada"] = false
	Gestao.reparar(carreira)
	Carreiras.adicionar_evento(carreira, "virada_temporada", {
		"temporada": str(carreira["temporada"]),
		"premioJogador": str(premio_jogador),
	})
	return premio_jogador


static func _evoluir(jogador: Dictionary, rng: GeradorMundo.Rng) -> void:
	var margem: int = int(jogador["potencial"]) - int(jogador["ger"])
	var idade: int = int(jogador["idade"])
	var delta: int
	if idade <= 21:
		if margem >= 6:
			delta = 2 + rng.proximo_int(3)
		elif margem >= 2:
			delta = 1 + rng.proximo_int(3)
		else:
			delta = rng.proximo_int(2)
	elif idade <= 25:
		if margem >= 4:
			delta = 1 + rng.proximo_int(3)
		elif margem >= 1:
			delta = rng.proximo_int(3)
		else:
			delta = rng.proximo_int(2) - 1
	elif idade <= 29:
		delta = rng.proximo_int(3) - 1
	elif idade <= 32:
		delta = -rng.proximo_int(3)
	else:
		delta = -(1 + rng.proximo_int(3))
	jogador["ger"] = mini(96, maxi(40, int(jogador["ger"]) + delta))
	if idade >= 30:
		jogador["potencial"] = maxi(int(jogador["ger"]),
			int(jogador["potencial"]) - rng.proximo_int(3))
	elif int(jogador["potencial"]) < int(jogador["ger"]):
		jogador["potencial"] = jogador["ger"]
	var novos_atributos: Dictionary = {}
	for chave in jogador["atributos"]:
		var ruido: int = rng.proximo_int(3) - 1
		novos_atributos[chave] = mini(97, maxi(28,
			int(jogador["atributos"][chave]) + delta + ruido))
	jogador["atributos"] = novos_atributos
	jogador["valor"] = GeradorMundo.valor_mercado(
		int(jogador["ger"]), idade, int(jogador["potencial"]))
