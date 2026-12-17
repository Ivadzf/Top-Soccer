class_name Temporada
extends RefCounted

# Motor da temporada (Lote 2 + vida do elenco do Lote 4.5 +
# calendário multi-competição do Lote 8A) — lógica pura, portada do
# Kotlin.
#
# Cada país é uma liga (2–8 clubes), turno e returno round-robin duplo
# (ímpar = folga). A semana é global e partida["rodada"] é a semana
# global (rodadaLiga guarda a rodada da liga): "Jogar rodada" simula
# TODAS as partidas da semana, de qualquer competição (liga, copa,
# continental, supercopa — ver competicoes.gd). Placar por força dos
# titulares + mando, Poisson com RNG semeado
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
		for partida in calendario_liga(str(pais["id"]), clubes):
			partida["id"] = "liga-" + str(pais["id"]) + ":r" + \
				str(partida["rodada"]) + ":" + str(partida["mandanteId"]) + \
				"x" + str(partida["visitanteId"])
			partida["competicaoId"] = "liga-" + str(pais["id"])
			partida["competicaoNome"] = "Liga — " + str(pais["nome"])
			partida["tipo"] = "liga"
			partida["fase"] = "Liga"
			partida["rodadaLiga"] = int(partida["rodada"])
			partida["grupo"] = ""
			partida["confrontoId"] = ""
			partida["perna"] = 0
			partida["vencedorId"] = ""
			partida["penaltisMandante"] = -1
			partida["penaltisVisitante"] = -1
			partida["agregadoMandante"] = -1
			partida["agregadoVisitante"] = -1
			partidas.append(partida)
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
	# inclui fases futuras ainda sem partida gerada (mata-mata/
	# supercopa) via totalSemanas/semanasFases das competições
	var total := int(carreira.get("totalSemanas", 0))
	for p in carreira["partidas"]:
		total = maxi(total, int(p["rodada"]))
	for comp in carreira.get("competicoes", []):
		for semana in comp.get("semanasFases", []):
			total = maxi(total, int(semana))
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
	# IA também cansa/lesiona/suspende: monta com disponíveis e o
	# cansaço pesa na escolha (rotação de elenco, Lote 4.5)
	var ids := Gestao.montar_ids(elenco, Gestao.FORMACAO_PADRAO)
	var lista_slots := Gestao.slots(Gestao.FORMACAO_PADRAO)
	var anotados: Array = []
	for i in ids.size():
		var jogador := Gestao.jogador_do_elenco(elenco, str(ids[i]))
		if jogador.is_empty():
			continue
		var copia: Dictionary = jogador.duplicate()
		var posicao_slot := str(lista_slots[mini(i, 10)]["posicao"])
		copia["_posicaoEscalada"] = posicao_slot
		copia["_gerEfetivo"] = Gestao.ger_efetivo(jogador, posicao_slot)
		copia["_numero"] = int(lista_slots[mini(i, 10)]["numero"])
		copia["_energia"] = Vida.energia_de(jogador)
		copia["_disponivel"] = Vida.disponivel(jogador)
		anotados.append(copia)
	return anotados


## Força por setor de qualquer clube (pré-jogo): {ger, defesa, meio,
## ataque, energia} a partir dos titulares que entrariam em campo.
static func resumo_forca(carreira: Dictionary, clube_id: String) -> Dictionary:
	var tit := titulares(carreira["mundo"], clube_id, carreira)
	var formacao := Gestao.FORMACAO_PADRAO
	if clube_id == str(carreira.get("clubeId", "")):
		formacao = str(carreira["escalacao"]["formacao"])
	var lista_slots := Gestao.slots(formacao)
	var somas := {"defesa": 0.0, "meio": 0.0, "ataque": 0.0}
	var contagens := {"defesa": 0, "meio": 0, "ataque": 0}
	var total := 0.0
	for i in tit.size():
		var ger := float(tit[i].get("_gerEfetivo", tit[i]["ger"]))
		total += ger
		var setor := str(lista_slots[mini(i, 10)]["setor"])
		somas[setor] = float(somas[setor]) + ger
		contagens[setor] = int(contagens[setor]) + 1
	var resumo := {
		"ger": total / float(maxi(1, tit.size())),
		"energia": Vida.energia_media(tit),
	}
	for setor in somas:
		resumo[setor] = float(somas[setor]) / float(maxi(1, int(contagens[setor])))
	return resumo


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
		carreira["stats"][jogador_id] = {
			"jogos": 0, "gols": 0, "assistencias": 0,
			"amarelos": 0, "vermelhos": 0,
		}
	var st: Dictionary = carreira["stats"][jogador_id]
	if not st.has("amarelos"):
		st["amarelos"] = 0
	if not st.has("vermelhos"):
		st["vermelhos"] = 0
	if not st.has("notaSoma"):
		st["notaSoma"] = 0.0
	if not st.has("mvps"):
		st["mvps"] = 0
	return st


# Retorna {gols, cartoes} da partida; posse/chutes ficam gravados na
# própria partida (pós-jogo). Mentalidade/pressão (Lote 4.5) mexem nos
# lambdas dos dois lados; moral do elenco do jogador também.
static func _simular_partida(carreira: Dictionary, partida: Dictionary) -> Dictionary:
	var mundo: Dictionary = carreira["mundo"]
	var rng := GeradorMundo.Rng.new(
		str(carreira["seedCarreira"]) + ":t" + str(carreira["temporada"]) +
		":s" + str(partida["rodada"]) + ":" + str(partida["mandanteId"]) +
		"x" + str(partida["visitanteId"]) +
		(":" + str(partida.get("competicaoId", "")) + ":" +
		str(partida.get("fase", "")) + ":" + str(partida.get("perna", 0))
		if str(partida.get("tipo", "liga")) != "liga" else ""))
	var tit_m := titulares(mundo, str(partida["mandanteId"]), carreira)
	var tit_v := titulares(mundo, str(partida["visitanteId"]), carreira)
	var diferenca: float = _forca_titulares(tit_m) - _forca_titulares(tit_v)

	var tatica_m := Vida.tatica_clube(carreira, str(partida["mandanteId"]))
	var tatica_v := Vida.tatica_clube(carreira, str(partida["visitanteId"]))
	var fatores_m := Vida.fatores_tatica(tatica_m)
	var fatores_v := Vida.fatores_tatica(tatica_v)
	var moral_fator_m := 1.0
	var moral_fator_v := 1.0
	if str(partida["mandanteId"]) == str(carreira["clubeId"]):
		moral_fator_m = 1.0 + float(carreira.get("moral", 0)) * 0.012
	if str(partida["visitanteId"]) == str(carreira["clubeId"]):
		moral_fator_v = 1.0 + float(carreira.get("moral", 0)) * 0.012

	var lambda_m: float = minf(3.9, maxf(0.15,
		(1.35 + diferenca * 0.06 + 0.25) *
		float(fatores_m["ataque"]) * float(fatores_v["exposicao"]) *
		moral_fator_m))
	var lambda_v: float = minf(3.9, maxf(0.12,
		(1.10 - diferenca * 0.06) *
		float(fatores_v["ataque"]) * float(fatores_m["exposicao"]) *
		moral_fator_v))
	partida["golsMandante"] = _poisson(rng, lambda_m)
	partida["golsVisitante"] = _poisson(rng, lambda_v)

	# posse e chutes derivados da força/tática (estatística pós-jogo)
	var posse_m := clampf(50.0 + diferenca * 0.9 +
		(3.0 if str(tatica_m["pressao"]) == "alta" else
		-2.0 if str(tatica_m["pressao"]) == "baixa" else 0.0) -
		(3.0 if str(tatica_v["pressao"]) == "alta" else
		-2.0 if str(tatica_v["pressao"]) == "baixa" else 0.0) +
		(rng.proximo_double() * 10.0 - 5.0), 28.0, 72.0)
	partida["posseMandante"] = int(roundf(posse_m))
	partida["chutesMandante"] = maxi(int(partida["golsMandante"]),
		int(roundf(lambda_m * 5.2 + rng.proximo_double() * 5.0)))
	partida["chutesVisitante"] = maxi(int(partida["golsVisitante"]),
		int(roundf(lambda_v * 5.2 + rng.proximo_double() * 5.0)))
	partida["chutesGolMandante"] = clampi(
		int(partida["golsMandante"]) + rng.proximo_int(4),
		int(partida["golsMandante"]), int(partida["chutesMandante"]))
	partida["chutesGolVisitante"] = clampi(
		int(partida["golsVisitante"]) + rng.proximo_int(4),
		int(partida["golsVisitante"]), int(partida["chutesVisitante"]))

	for j in tit_m + tit_v:
		_stats_de(carreira, str(j["id"]))["jogos"] = int(_stats_de(carreira, str(j["id"]))["jogos"]) + 1

	var gols: Array = []
	gols.append_array(_registrar_gols(carreira, partida, tit_m, int(partida["golsMandante"]), rng))
	gols.append_array(_registrar_gols(carreira, partida, tit_v, int(partida["golsVisitante"]), rng))

	Carreiras.adicionar_evento(carreira, "resultado_partida", {
		"ligaId": str(partida["ligaId"]),
		"competicaoId": str(partida.get("competicaoId", "")),
		"tipo": str(partida.get("tipo", "liga")),
		"fase": str(partida.get("fase", "")),
		"rodada": str(partida["rodada"]),
		"mandanteId": str(partida["mandanteId"]),
		"visitanteId": str(partida["visitanteId"]),
		"golsMandante": str(partida["golsMandante"]),
		"golsVisitante": str(partida["golsVisitante"]),
	})
	# energia gasta, cartões e lesões dos titulares (Lote 4.5)
	var vida := Vida.processar_partida(carreira, partida, tit_m, tit_v, rng)
	# nota 0–10 dos titulares + MVP da partida (Lote 5)
	var premios_partida := Premios.registrar_partida(
		carreira, partida, tit_m, tit_v, gols, vida["cartoes"])
	var titulares_ids: Array = []
	for j in tit_m + tit_v:
		titulares_ids.append(str(j["id"]))
	return {"gols": gols, "cartoes": vida["cartoes"],
		"titularesIds": titulares_ids,
		"mvp": premios_partida["mvp"], "notas": premios_partida["notas"]}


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
			"competicaoId": str(partida.get("competicaoId", "")),
			"tipo": str(partida.get("tipo", "liga")),
			"fase": str(partida.get("fase", "")),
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
## Retorna {partidas, detalhe_usuario: {partida, gols, cartoes}, mercado,
## treino, eventos, resumo_vida} (detalhe vazio se o clube do jogador
## não jogou nesta semana). Ordem da semana (Lote 4.5): mercado →
## evento aleatório → partidas (energia/cartões/lesões) → treino →
## recuperação/retornos. O pós-jogo fica em carreira["ultimoPosJogo"].
static func jogar_semana(carreira: Dictionary) -> Dictionary:
	var resultado: Dictionary = {"partidas": [], "detalhe_usuario": {}}
	if bool(carreira["temporadaEncerrada"]):
		return resultado
	Vida.reparar(carreira)
	# mercado antes das partidas: reforço contratado já joga a rodada
	resultado["mercado"] = Mercado.processar_semana(carreira)
	# evento aleatório da semana (festa, prodígio, patrocínio...)
	resultado["eventos"] = Vida.processar_evento_semanal(carreira)
	var snapshot := Vida.snapshot_indisponiveis(carreira)
	var clubes_que_jogaram: Dictionary = {}
	var titulares_ids: Dictionary = {}
	var da_semana: Array = []
	for p in carreira["partidas"]:
		if int(p["golsMandante"]) < 0 and int(p["rodada"]) == int(carreira["semana"]):
			da_semana.append(p)
	for partida in da_semana:
		clubes_que_jogaram[str(partida["mandanteId"])] = true
		clubes_que_jogaram[str(partida["visitanteId"])] = true
		var simulacao := _simular_partida(carreira, partida)
		var gols: Array = simulacao["gols"]
		var cartoes: Array = simulacao["cartoes"]
		# titulares que jogaram (p/ recuperação menor no fim da semana)
		for jogador_id in simulacao["titularesIds"]:
			titulares_ids[str(jogador_id)] = true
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
			resultado["detalhe_usuario"] = {
				"partida": partida, "gols": gols, "cartoes": cartoes,
				"mvp": simulacao.get("mvp", {}),
			}
			carreira["ultimoPosJogo"] = {
				"temporada": int(carreira["temporada"]),
				"rodada": int(partida["rodada"]),
				"rodadaLiga": int(partida.get("rodadaLiga", 0)),
				"ligaId": str(partida["ligaId"]),
				"competicaoId": str(partida.get("competicaoId", "")),
				"competicaoNome": str(partida.get("competicaoNome", "")),
				"tipo": str(partida.get("tipo", "liga")),
				"fase": str(partida.get("fase", "")),
				"grupo": str(partida.get("grupo", "")),
				"perna": int(partida.get("perna", 0)),
				"mandanteId": str(partida["mandanteId"]),
				"visitanteId": str(partida["visitanteId"]),
				"golsMandante": int(partida["golsMandante"]),
				"golsVisitante": int(partida["golsVisitante"]),
				"posseMandante": int(partida.get("posseMandante", 50)),
				"chutesMandante": int(partida.get("chutesMandante", 0)),
				"chutesVisitante": int(partida.get("chutesVisitante", 0)),
				"chutesGolMandante": int(partida.get("chutesGolMandante", 0)),
				"chutesGolVisitante": int(partida.get("chutesGolVisitante", 0)),
				"gols": gols.duplicate(true),
				"cartoes": cartoes.duplicate(true),
				"mvp": (simulacao.get("mvp", {}) as Dictionary).duplicate(true),
			}
	resultado["partidas"] = da_semana
	# mata-mata: pênaltis/agregado, próxima fase, campeões, supercopa
	resultado["competicoes"] = Competicoes.processar_semana(carreira)
	if not (resultado["detalhe_usuario"] as Dictionary).is_empty():
		var partida_usuario: Dictionary = resultado["detalhe_usuario"]["partida"]
		carreira["ultimoPosJogo"]["vencedorId"] = \
			str(partida_usuario.get("vencedorId", ""))
		carreira["ultimoPosJogo"]["penaltisMandante"] = \
			int(partida_usuario.get("penaltisMandante", -1))
		carreira["ultimoPosJogo"]["penaltisVisitante"] = \
			int(partida_usuario.get("penaltisVisitante", -1))
		carreira["ultimoPosJogo"]["agregadoMandante"] = \
			int(partida_usuario.get("agregadoMandante", -1))
		carreira["ultimoPosJogo"]["agregadoVisitante"] = \
			int(partida_usuario.get("agregadoVisitante", -1))
	resultado["treino"] = Gestao.processar_treino_semanal(carreira)
	# olheiros concluem missões e promessas evoluem (Lote 6)
	resultado["base"] = Estrutura.processar_semana(carreira)
	# recuperação de energia + lesão/suspensão cumprida + moral esfria
	Vida.encerrar_semana(carreira, snapshot, clubes_que_jogaram, titulares_ids)
	# titular que se lesionou/foi suspenso sai da escalação já
	Gestao.reparar(carreira)
	resultado["resumo_vida"] = carreira["resumoVidaSemana"].duplicate()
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
		# só liga entra na tabela (copa/continental não contaminam)
		if str(p.get("tipo", "liga")) != "liga":
			continue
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


## Artilharia DA LIGA: gols/assistências só de partidas de liga
## (eventos "gol" da temporada; copa/continental não contaminam o
## ranking). jogos/cartões/nota/MVP do stats são da temporada
## inteira (todas as competições), como nos prêmios.
static func artilharia(carreira: Dictionary, liga_id: String) -> Array:
	var clubes_liga: Dictionary = {}
	for c in GeradorMundo.clubes_do_pais(carreira["mundo"], liga_id):
		clubes_liga[c["id"]] = true
	var contagem: Dictionary = {}
	for evento in carreira.get("eventos", []):
		if str(evento.get("tipo", "")) != "gol" or \
				int(evento.get("temporada", 0)) != int(carreira["temporada"]):
			continue
		var dados: Dictionary = evento.get("dados", {})
		# evento antigo sem tipo = liga (save pré-Lote 8)
		if str(dados.get("tipo", "liga")) != "liga" or \
				str(dados.get("ligaId", "")) != liga_id:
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
	for j in carreira["mundo"]["jogadores"]:
		# quem marcou na liga entra mesmo se foi transferido depois
		if not clubes_liga.has(j["clubeId"]) and not contagem.has(j["id"]):
			continue
		var feitos: Dictionary = contagem.get(j["id"],
			{"gols": 0, "assistencias": 0})
		if int(feitos["gols"]) <= 0 and int(feitos["assistencias"]) <= 0:
			continue
		var st: Dictionary = (carreira["stats"].get(j["id"],
			{"jogos": 0, "gols": 0, "assistencias": 0,
			"amarelos": 0, "vermelhos": 0}) as Dictionary).duplicate()
		st["gols"] = int(feitos["gols"])
		st["assistencias"] = int(feitos["assistencias"])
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
		if str(p.get("tipo", "liga")) == "liga" and p["ligaId"] == liga_id and int(p["golsMandante"]) >= 0:
			ultima = maxi(ultima, int(p["rodada"]))
	if ultima == 0:
		return []
	var lista: Array = []
	for p in carreira["partidas"]:
		if str(p.get("tipo", "liga")) == "liga" and p["ligaId"] == liga_id and int(p["rodada"]) == ultima and int(p["golsMandante"]) >= 0:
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
	# cerimônia: prêmios/seleções/coeficientes fechados no histórico
	Premios.fechar_temporada(carreira)


static func resumo_fim(carreira: Dictionary) -> Dictionary:
	var clube := GeradorMundo.clube_do_mundo(carreira["mundo"], str(carreira["clubeId"]))
	var total := 0
	var campeao_id := ""
	if not clube.is_empty():
		total = GeradorMundo.clubes_do_pais(carreira["mundo"], str(clube["paisId"])).size()
		campeao_id = str(carreira["campeoes"].get(clube["paisId"], ""))
	var posicao := posicao_na_liga(carreira, str(carreira["clubeId"]))
	var campeao_copa := ""
	var campeao_supercopa := ""
	var campeao_continental := ""
	if not clube.is_empty():
		var copa := Competicoes.competicao_por_id(carreira,
			"copa-" + str(clube["paisId"]))
		campeao_copa = str(copa.get("campeaoId", ""))
		var supercopa := Competicoes.competicao_por_id(carreira,
			"supercopa-" + str(clube["paisId"]))
		campeao_supercopa = str(supercopa.get("campeaoId", ""))
		var pais := GeradorMundo.pais_do_mundo(carreira["mundo"],
			str(clube["paisId"]))
		var continental := Competicoes.competicao_por_id(carreira,
			"continental-" + Competicoes.slug(
				Competicoes.continente_competicao(
					str(pais.get("continente", "")))))
		campeao_continental = str(continental.get("campeaoId", ""))
	return {
		"temporada": int(carreira["temporada"]),
		"campeaoLigaId": campeao_id,
		"campeaoCopaId": campeao_copa,
		"campeaoSupercopaId": campeao_supercopa,
		"campeaoContinentalId": campeao_continental,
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
	# vagas continentais da próxima temporada saem desta tabela
	carreira["classificacaoAnterior"] = \
		Competicoes.capturar_classificacao(carreira)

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
	# salários de olheiros, promessas envelhecem e fornada (Lote 6)
	Estrutura.processar_virada(carreira)
	carreira["propostasRecebidas"] = []
	carreira["stats"].clear()
	# férias: energia cheia, lesão/suspensão/cartões zerados (Lote 4.5)
	Vida.resetar_virada(carreira)
	carreira["partidas"] = gerar_calendario(mundo)
	# copa/continental/supercopa da temporada nova (vagas pelo
	# coeficiente atualizado + classificação que acabou de capturar)
	Competicoes.gerar_temporada(carreira, 1, "anterior")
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
