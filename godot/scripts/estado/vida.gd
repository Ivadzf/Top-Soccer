class_name Vida
extends RefCounted

# Vida real do elenco (Lote 4.5) — ideia principal do Davi: jogadores
# cansam, se lesionam, tomam cartão e eventos aleatórios acontecem.
# Mais mentalidade/pressão da gestão (afetam simulação, energia e
# cartões). Lógica pura sobre Dictionaries, textos originais em PT-BR.
#
# Modelo:
# - jogador ganha "energia" (0–100), "lesaoSemanas" (semanas fora),
#   "suspensao" (jogos fora) e "amarelosAcumulados" (rumo à suspensão
#   por acúmulo). Ausente no save antigo = energia cheia, sem lesão.
# - carreira ganha "mentalidade" (defensiva|equilibrada|ofensiva),
#   "pressao" (baixa|media|alta), "moral" (-5..5, forma temporária do
#   elenco), "eventosSemana" (cartão do evento da semana),
#   "resumoVidaSemana" (lesões/cartões/retornos do clube do jogador),
#   "noticias" (histórico curto) e "ultimoPosJogo".
# - stats ganham "amarelos"/"vermelhos" por temporada.

const MENTALIDADES: Array = ["defensiva", "equilibrada", "ofensiva"]
const PRESSOES: Array = ["baixa", "media", "alta"]
const AMARELOS_PARA_SUSPENSAO := 3
const CHANCE_EVENTO_SEMANAL := 0.62

# Gasto de energia por partida conforme a posição escalada.
const GASTO_POSICAO: Dictionary = {
	"GL": 6, "LD": 16, "LE": 16, "ZG": 12, "VL": 17,
	"MO": 15, "PE": 16, "PD": 16, "AT": 14,
}

# Peso p/ receber cartão (quem marca mais, apanha mais do juiz).
const PESO_CARTAO: Dictionary = {
	"GL": 0.3, "LD": 2.2, "LE": 2.2, "ZG": 2.6, "VL": 3.0,
	"MO": 1.6, "PE": 1.0, "PD": 1.0, "AT": 1.1,
}


# ---------- Reparação / migração v5 ----------

static func reparar_jogador(jogador: Dictionary) -> void:
	if not jogador.has("energia"):
		jogador["energia"] = 100
	jogador["energia"] = clampi(int(jogador["energia"]), 0, 100)
	if not jogador.has("lesaoSemanas"):
		jogador["lesaoSemanas"] = 0
	if not jogador.has("suspensao"):
		jogador["suspensao"] = 0
	if not jogador.has("amarelosAcumulados"):
		jogador["amarelosAcumulados"] = 0


static func reparar(carreira: Dictionary) -> void:
	if not MENTALIDADES.has(str(carreira.get("mentalidade", ""))):
		carreira["mentalidade"] = "equilibrada"
	if not PRESSOES.has(str(carreira.get("pressao", ""))):
		carreira["pressao"] = "media"
	if not carreira.has("moral"):
		carreira["moral"] = 0
	carreira["moral"] = clampi(int(carreira["moral"]), -5, 5)
	for campo in ["eventosSemana", "resumoVidaSemana", "noticias"]:
		if not carreira.has(campo) or typeof(carreira[campo]) != TYPE_ARRAY:
			carreira[campo] = []
	if not carreira.has("ultimoPosJogo") or \
			typeof(carreira["ultimoPosJogo"]) != TYPE_DICTIONARY:
		carreira["ultimoPosJogo"] = {}
	for jogador in carreira.get("mundo", {}).get("jogadores", []):
		reparar_jogador(jogador)


# ---------- Consultas ----------

static func energia_de(jogador: Dictionary) -> int:
	return clampi(int(jogador.get("energia", 100)), 0, 100)


static func esta_lesionado(jogador: Dictionary) -> bool:
	return int(jogador.get("lesaoSemanas", 0)) > 0


static func esta_suspenso(jogador: Dictionary) -> bool:
	return int(jogador.get("suspensao", 0)) > 0


static func disponivel(jogador: Dictionary) -> bool:
	return not esta_lesionado(jogador) and not esta_suspenso(jogador)


## Texto curto de status p/ elenco/reservas/ficha ("" = tudo certo).
static func texto_status(jogador: Dictionary) -> String:
	if esta_lesionado(jogador):
		var semanas := int(jogador["lesaoSemanas"])
		return "Lesionado · %d semana%s" % [semanas, "s" if semanas > 1 else ""]
	if esta_suspenso(jogador):
		var jogos := int(jogador["suspensao"])
		return "Suspenso · %d jogo%s" % [jogos, "s" if jogos > 1 else ""]
	if energia_de(jogador) < 45:
		return "Muito cansado"
	return ""


## Penalidade de GER pelo cansaço (entra no GER efetivo da gestão).
static func penalidade_cansaco(jogador: Dictionary) -> int:
	var energia := energia_de(jogador)
	if energia >= 85:
		return 0
	if energia >= 70:
		return 1
	if energia >= 55:
		return 2
	if energia >= 40:
		return 4
	if energia >= 25:
		return 6
	return 8


static func energia_media(jogadores: Array) -> float:
	if jogadores.is_empty():
		return 100.0
	var soma := 0
	for j in jogadores:
		soma += energia_de(j)
	return float(soma) / float(jogadores.size())


static func indisponiveis(elenco: Array) -> Array:
	var lista: Array = []
	for j in elenco:
		if not disponivel(j):
			lista.append(j)
	return lista


# ---------- Tática: mentalidade e pressão ----------

static func definir_tatica(carreira: Dictionary, mentalidade: String,
		pressao: String) -> bool:
	reparar(carreira)
	if not MENTALIDADES.has(mentalidade) or not PRESSOES.has(pressao):
		return false
	carreira["mentalidade"] = mentalidade
	carreira["pressao"] = pressao
	Carreiras.adicionar_evento(carreira, "tatica_definida", {
		"mentalidade": mentalidade, "pressao": pressao,
	})
	return true


## Tática de um clube: a do jogador é a escolhida; a da IA é fixa por
## clube (derivada do id, sem gastar save).
static func tatica_clube(carreira: Dictionary, clube_id: String) -> Dictionary:
	if clube_id == str(carreira.get("clubeId", "")):
		return {
			"mentalidade": str(carreira.get("mentalidade", "equilibrada")),
			"pressao": str(carreira.get("pressao", "media")),
		}
	var h := GeradorMundo.hash_seed("tatica:" + clube_id)
	var mentalidades_ia := ["defensiva", "equilibrada", "equilibrada", "ofensiva"]
	var pressoes_ia := ["baixa", "media", "media", "alta"]
	return {
		"mentalidade": mentalidades_ia[h % 4],
		"pressao": pressoes_ia[(h / 7) % 4],
	}


## Fatores de lambda da simulação p/ quem ataca com esta tática contra
## um adversário com a tática dele: {ataque, exposicao} multiplicam o
## lambda próprio e o do adversário.
static func fatores_tatica(tatica: Dictionary) -> Dictionary:
	var ataque := 1.0
	var exposicao := 1.0
	match str(tatica.get("mentalidade", "equilibrada")):
		"ofensiva":
			ataque *= 1.18
			exposicao *= 1.12
		"defensiva":
			ataque *= 0.88
			exposicao *= 0.84
	match str(tatica.get("pressao", "media")):
		"alta":
			ataque *= 1.07
			exposicao *= 1.05
		"baixa":
			ataque *= 0.96
			exposicao *= 0.97
	return {"ataque": ataque, "exposicao": exposicao}


static func _gasto_extra_pressao(pressao: String) -> int:
	match pressao:
		"alta":
			return 4
		"baixa":
			return -3
	return 0


# ---------- Energia / lesões / cartões numa partida ----------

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


static func _jogador_real(carreira: Dictionary, anotado: Dictionary) -> Dictionary:
	# titulares vêm anotados (cópias); energia/lesão/cartão vão no original
	return Mercado.jogador_por_id(carreira["mundo"], str(anotado["id"]))


static func _resumo_usuario(carreira: Dictionary, texto: String) -> void:
	carreira["resumoVidaSemana"].append(texto)


static func _noticia(carreira: Dictionary, titulo: String, texto: String,
		tipo: String) -> void:
	var noticias: Array = carreira["noticias"]
	noticias.push_front({
		"temporada": int(carreira["temporada"]),
		"semana": int(carreira["semana"]),
		"titulo": titulo, "texto": texto, "tipo": tipo,
	})
	if noticias.size() > 80:
		noticias.resize(80)


## Aplica energia, cartões e lesões dos titulares de uma partida.
## Retorna {cartoes: [{clubeId, jogadorId, nome, tipo, minuto}]}.
static func processar_partida(carreira: Dictionary, partida: Dictionary,
		tit_m: Array, tit_v: Array, rng: GeradorMundo.Rng) -> Dictionary:
	reparar(carreira)
	var cartoes: Array = []
	var lados := [
		{"tit": tit_m, "clubeId": str(partida["mandanteId"])},
		{"tit": tit_v, "clubeId": str(partida["visitanteId"])},
	]
	for lado in lados:
		var tatica := tatica_clube(carreira, str(lado["clubeId"]))
		for anotado in lado["tit"]:
			var jogador := _jogador_real(carreira, anotado)
			if jogador.is_empty():
				continue
			_gastar_energia(jogador, str(anotado.get(
				"_posicaoEscalada", jogador["posicao"])), tatica, rng)
		cartoes.append_array(_sortear_cartoes(
			carreira, partida, lado["tit"], str(lado["clubeId"]), tatica, rng))
		_sortear_lesoes(carreira, partida, lado["tit"],
			str(lado["clubeId"]), tatica, rng)
	cartoes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["minuto"]) < int(y["minuto"]))
	return {"cartoes": cartoes}


static func _gastar_energia(jogador: Dictionary, posicao_escalada: String,
		tatica: Dictionary, rng: GeradorMundo.Rng) -> void:
	var gasto := int(GASTO_POSICAO.get(posicao_escalada, 14))
	gasto += _gasto_extra_pressao(str(tatica.get("pressao", "media")))
	if str(tatica.get("mentalidade", "")) == "ofensiva":
		gasto += 2
	elif str(tatica.get("mentalidade", "")) == "defensiva":
		gasto -= 1
	var idade := int(jogador["idade"])
	if idade >= 33:
		gasto += 3
	elif idade <= 21:
		gasto -= 2
	# fôlego alto aguenta mais; baixo cobra o preço
	var fol := int(jogador["atributos"].get("FOL", 70))
	gasto += clampi(int(roundf(float(70 - fol) / 10.0)), -3, 3)
	gasto += rng.proximo_int(5) - 2
	jogador["energia"] = clampi(energia_de(jogador) - maxi(2, gasto), 0, 100)


static func _sortear_ponderado_cartao(rng: GeradorMundo.Rng,
		candidatos: Array) -> Dictionary:
	var total := 0.0
	for j in candidatos:
		total += float(PESO_CARTAO.get(
			j.get("_posicaoEscalada", j["posicao"]), 1.0))
	var sorteio := rng.proximo_double() * total
	for j in candidatos:
		sorteio -= float(PESO_CARTAO.get(
			j.get("_posicaoEscalada", j["posicao"]), 1.0))
		if sorteio <= 0.0:
			return j
	return candidatos[candidatos.size() - 1]


static func _sortear_cartoes(carreira: Dictionary, partida: Dictionary,
		titulares: Array, clube_id: String, tatica: Dictionary,
		rng: GeradorMundo.Rng) -> Array:
	var cartoes: Array = []
	if titulares.is_empty():
		return cartoes
	var esperado := 1.8
	match str(tatica.get("pressao", "media")):
		"alta":
			esperado = 2.5
		"baixa":
			esperado = 1.3
	if str(tatica.get("mentalidade", "")) == "defensiva":
		esperado += 0.25
	# sorteio simples em torno do esperado (0–5 amarelos)
	var quantidade := 0
	var limite := exp(-esperado)
	var p := 1.0
	while true:
		quantidade += 1
		p *= rng.proximo_double()
		if p <= limite or quantidade >= 6:
			break
	quantidade -= 1

	var amarelos_na_partida: Dictionary = {}
	var expulsos: Dictionary = {}
	for i in quantidade:
		var anotado := _sortear_ponderado_cartao(rng, titulares)
		var jogador_id := str(anotado["id"])
		if expulsos.has(jogador_id):
			continue
		var minuto := 5 + rng.proximo_int(86)
		var ja_tem := int(amarelos_na_partida.get(jogador_id, 0))
		if ja_tem >= 1:
			# segundo amarelo = vermelho
			expulsos[jogador_id] = true
			_aplicar_cartao(carreira, partida, anotado, clube_id,
				"vermelho", minuto, cartoes)
		else:
			amarelos_na_partida[jogador_id] = ja_tem + 1
			_aplicar_cartao(carreira, partida, anotado, clube_id,
				"amarelo", minuto, cartoes)
	# vermelho direto, raro (mais comum com pressão alta)
	var chance_vermelho := 0.055
	if str(tatica.get("pressao", "")) == "alta":
		chance_vermelho = 0.09
	if rng.proximo_double() < chance_vermelho:
		var anotado := _sortear_ponderado_cartao(rng, titulares)
		if not expulsos.has(str(anotado["id"])):
			_aplicar_cartao(carreira, partida, anotado, clube_id,
				"vermelho", 10 + rng.proximo_int(81), cartoes)
	return cartoes


static func _aplicar_cartao(carreira: Dictionary, partida: Dictionary,
		anotado: Dictionary, clube_id: String, tipo: String, minuto: int,
		cartoes: Array) -> void:
	var jogador := _jogador_real(carreira, anotado)
	if jogador.is_empty():
		return
	reparar_jogador(jogador)
	var st := _stats_de(carreira, str(jogador["id"]))
	var suspensao_nova := 0
	if tipo == "amarelo":
		st["amarelos"] = int(st["amarelos"]) + 1
		jogador["amarelosAcumulados"] = int(jogador["amarelosAcumulados"]) + 1
		if int(jogador["amarelosAcumulados"]) >= AMARELOS_PARA_SUSPENSAO:
			jogador["amarelosAcumulados"] = 0
			suspensao_nova = 1
	else:
		st["vermelhos"] = int(st["vermelhos"]) + 1
		suspensao_nova = 1
	if suspensao_nova > 0:
		jogador["suspensao"] = int(jogador["suspensao"]) + suspensao_nova
		Carreiras.adicionar_evento(carreira, "suspensao", {
			"jogadorId": str(jogador["id"]), "clubeId": clube_id,
			"jogos": str(suspensao_nova), "motivo": tipo,
		})
	Carreiras.adicionar_evento(carreira,
		"cartao_amarelo" if tipo == "amarelo" else "cartao_vermelho", {
			"ligaId": str(partida["ligaId"]),
			"rodada": str(partida["rodada"]),
			"clubeId": clube_id,
			"jogadorId": str(jogador["id"]),
			"minuto": str(minuto),
		})
	cartoes.append({
		"clubeId": clube_id, "jogadorId": str(jogador["id"]),
		"nome": str(jogador["nome"]), "tipo": tipo, "minuto": minuto,
	})
	if clube_id == str(carreira["clubeId"]):
		if tipo == "vermelho":
			_resumo_usuario(carreira, "%s foi expulso aos %d' e está suspenso do próximo jogo." % [
				str(jogador["nome"]), minuto])
		elif suspensao_nova > 0:
			_resumo_usuario(carreira, "%s completou %d amarelos e está suspenso do próximo jogo." % [
				str(jogador["nome"]), AMARELOS_PARA_SUSPENSAO])


static func _sortear_lesoes(carreira: Dictionary, partida: Dictionary,
		titulares: Array, clube_id: String, tatica: Dictionary,
		rng: GeradorMundo.Rng) -> void:
	for anotado in titulares:
		var jogador := _jogador_real(carreira, anotado)
		if jogador.is_empty() or esta_lesionado(jogador):
			continue
		var chance := 0.012
		var energia := energia_de(jogador)
		if energia < 30:
			chance += 0.035
		elif energia < 50:
			chance += 0.02
		elif energia < 65:
			chance += 0.008
		if str(tatica.get("pressao", "")) == "alta":
			chance += 0.005
		if int(jogador["idade"]) >= 33:
			chance += 0.007
		if rng.proximo_double() >= chance:
			continue
		var sorteio := rng.proximo_double()
		var semanas: int
		var gravidade: String
		if sorteio < 0.60:
			semanas = 1 + rng.proximo_int(2) # leve: 1–2
			gravidade = "leve"
		elif sorteio < 0.90:
			semanas = 3 + rng.proximo_int(3) # moderada: 3–5
			gravidade = "moderada"
		else:
			semanas = 6 + rng.proximo_int(5) # grave: 6–10
			gravidade = "grave"
		jogador["lesaoSemanas"] = semanas
		Carreiras.adicionar_evento(carreira, "lesao", {
			"ligaId": str(partida["ligaId"]),
			"rodada": str(partida["rodada"]),
			"clubeId": clube_id,
			"jogadorId": str(jogador["id"]),
			"semanas": str(semanas),
			"gravidade": gravidade,
		})
		if clube_id == str(carreira["clubeId"]):
			var texto := "%s se lesionou (%s) e fica fora por %d semana%s." % [
				str(jogador["nome"]), gravidade, semanas,
				"s" if semanas > 1 else ""]
			_resumo_usuario(carreira, texto)
			if gravidade != "leve":
				_noticia(carreira, "Lesão no elenco", texto, "negativo")


# ---------- Semana: snapshot, recuperação e retornos ----------

## Quem já estava fora ANTES da rodada (p/ cumprir lesão/suspensão).
static func snapshot_indisponiveis(carreira: Dictionary) -> Dictionary:
	reparar(carreira)
	var snapshot: Dictionary = {}
	for j in carreira["mundo"]["jogadores"]:
		if not disponivel(j):
			snapshot[str(j["id"])] = {
				"lesaoSemanas": int(j["lesaoSemanas"]),
				"suspensao": int(j["suspensao"]),
				"clubeId": str(j["clubeId"]),
			}
	return snapshot


## Fim da semana: recuperação de energia de todo o mundo e contagem
## regressiva de quem já estava fora. Lesão conta toda semana;
## suspensão só conta se o clube jogou. Moral esfria rumo a zero.
static func encerrar_semana(carreira: Dictionary, snapshot: Dictionary,
		clubes_que_jogaram: Dictionary, titulares_ids: Dictionary) -> void:
	reparar(carreira)
	for jogador in carreira["mundo"]["jogadores"]:
		reparar_jogador(jogador)
		var clube_jogou: bool = clubes_que_jogaram.has(str(jogador["clubeId"]))
		var recuperacao: int
		if titulares_ids.has(str(jogador["id"])):
			recuperacao = 8 # jogou: descansa pouco até a próxima
		elif not clube_jogou:
			recuperacao = 26 # semana de folga do clube
		elif esta_lesionado(jogador):
			recuperacao = 12
		else:
			recuperacao = 20 # reserva descansou
		jogador["energia"] = clampi(energia_de(jogador) + recuperacao, 0, 100)

		var antes: Dictionary = snapshot.get(str(jogador["id"]), {})
		if antes.is_empty():
			continue
		var meu: bool = str(jogador["clubeId"]) == str(carreira["clubeId"])
		if int(antes.get("lesaoSemanas", 0)) > 0 and esta_lesionado(jogador):
			jogador["lesaoSemanas"] = int(jogador["lesaoSemanas"]) - 1
			if not esta_lesionado(jogador) and meu:
				_resumo_usuario(carreira,
					"%s se recuperou da lesão e está à disposição." %
					str(jogador["nome"]))
		if clube_jogou and int(antes.get("suspensao", 0)) > 0 and \
				esta_suspenso(jogador):
			jogador["suspensao"] = int(jogador["suspensao"]) - 1
			if not esta_suspenso(jogador) and meu:
				_resumo_usuario(carreira,
					"%s cumpriu a suspensão e está à disposição." %
					str(jogador["nome"]))
	var moral := int(carreira["moral"])
	if moral > 0:
		carreira["moral"] = moral - 1
	elif moral < 0:
		carreira["moral"] = moral + 1


## Virada de temporada: férias recuperam todo mundo.
static func resetar_virada(carreira: Dictionary) -> void:
	reparar(carreira)
	for jogador in carreira["mundo"]["jogadores"]:
		reparar_jogador(jogador)
		jogador["energia"] = 100
		jogador["lesaoSemanas"] = 0
		jogador["suspensao"] = 0
		jogador["amarelosAcumulados"] = 0
	carreira["moral"] = 0
	carreira["eventosSemana"] = []
	carreira["resumoVidaSemana"] = []


# ---------- Eventos aleatórios semanais ----------

# Catálogo original: id, título, tipo e peso do sorteio. O texto e o
# efeito são montados em aplicar_evento (dependem do elenco/momento).
const CATALOGO_EVENTOS: Array = [
	{"id": "festa_elenco", "titulo": "Noite de festa", "tipo": "negativo", "peso": 3},
	{"id": "prodigio", "titulo": "Prodígio no seu time", "tipo": "positivo", "peso": 2},
	{"id": "patrocinio", "titulo": "Patrocínio novo", "tipo": "positivo", "peso": 3},
	{"id": "torcida_embalada", "titulo": "Torcida embalada", "tipo": "positivo", "peso": 3},
	{"id": "gripe_vestiario", "titulo": "Gripe no vestiário", "tipo": "negativo", "peso": 2},
	{"id": "treino_extra", "titulo": "Treino extra", "tipo": "neutro", "peso": 3},
	{"id": "craque_motivado", "titulo": "Craque motivado", "tipo": "positivo", "peso": 3},
	{"id": "viagem_cansativa", "titulo": "Viagem cansativa", "tipo": "negativo", "peso": 3},
	{"id": "medico_milagre", "titulo": "Departamento médico voando", "tipo": "positivo", "peso": 2},
	{"id": "multa_federacao", "titulo": "Multa da federação", "tipo": "negativo", "peso": 2},
	{"id": "jovens_base", "titulo": "Base em alta", "tipo": "positivo", "peso": 2},
	{"id": "imprensa_pressao", "titulo": "Pressão da imprensa", "tipo": "negativo", "peso": 3},
	{"id": "churrasco_uniao", "titulo": "Churrasco da união", "tipo": "positivo", "peso": 3},
	{"id": "equipamento_novo", "titulo": "Equipamento novo", "tipo": "neutro", "peso": 2},
	{"id": "boato_transferencia", "titulo": "Boato de transferência", "tipo": "neutro", "peso": 3},
	{"id": "dia_livre", "titulo": "Dia livre merecido", "tipo": "positivo", "peso": 2},
	{"id": "campo_pesado", "titulo": "Campo pesado no treino", "tipo": "negativo", "peso": 2},
]


static func _meu_elenco(carreira: Dictionary) -> Array:
	return GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))


static func _ajustar_energia_elenco(carreira: Dictionary, delta: int) -> void:
	for j in _meu_elenco(carreira):
		reparar_jogador(j)
		j["energia"] = clampi(energia_de(j) + delta, 0, 100)


static func _ajustar_moral(carreira: Dictionary, delta: int) -> void:
	carreira["moral"] = clampi(int(carreira.get("moral", 0)) + delta, -5, 5)


static func _ajustar_orcamento(carreira: Dictionary, delta: int) -> void:
	carreira["orcamento"] = maxi(0, int(carreira["orcamento"]) + delta)
	var clube := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if not clube.is_empty():
		clube["orcamento"] = int(carreira["orcamento"])


static func _fmt_dinheiro(milhoes: int) -> String:
	return "%d mi" % milhoes


## Sorteia (ou não) o evento da semana do clube do jogador, aplica o
## efeito e guarda o cartão em carreira["eventosSemana"] + notícias.
## Chamado ao avançar a semana, antes das partidas.
static func processar_evento_semanal(carreira: Dictionary) -> Array:
	reparar(carreira)
	carreira["eventosSemana"] = []
	carreira["resumoVidaSemana"] = []
	var rng := GeradorMundo.Rng.new(
		str(carreira["seedCarreira"]) + ":evento:t" +
		str(carreira["temporada"]) + ":s" + str(carreira["semana"]))
	if rng.proximo_double() >= CHANCE_EVENTO_SEMANAL:
		return []
	var total := 0
	for item in CATALOGO_EVENTOS:
		total += int(item["peso"])
	var sorteio := rng.proximo_int(total)
	var escolhido: Dictionary = CATALOGO_EVENTOS[0]
	for item in CATALOGO_EVENTOS:
		sorteio -= int(item["peso"])
		if sorteio < 0:
			escolhido = item
			break
	var cartao := aplicar_evento(carreira, str(escolhido["id"]), rng)
	if not cartao.is_empty():
		carreira["eventosSemana"] = [cartao]
	return carreira["eventosSemana"]


## Aplica um evento pelo id e retorna o cartão {id, titulo, texto,
## tipo, efeito}. Público p/ teste forçar cada evento do catálogo.
static func aplicar_evento(carreira: Dictionary, evento_id: String,
		rng: GeradorMundo.Rng) -> Dictionary:
	reparar(carreira)
	var definicao: Dictionary = {}
	for item in CATALOGO_EVENTOS:
		if str(item["id"]) == evento_id:
			definicao = item
			break
	if definicao.is_empty():
		return {}
	var elenco := _meu_elenco(carreira)
	var clube := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var nome_clube := str(clube.get("nome", "seu clube"))
	var texto := ""
	var efeito := ""

	match evento_id:
		"festa_elenco":
			_ajustar_energia_elenco(carreira, -13)
			_ajustar_moral(carreira, -1)
			texto = "O elenco do %s foi a uma festa ontem à noite e chegou todo mundo cansado pro treino." % nome_clube
			efeito = "Energia do elenco −13 · moral −1"
		"prodigio":
			if elenco.size() < Mercado.ELENCO_MAXIMO:
				var jovem := _criar_prodigio(carreira, rng)
				texto = "Um prodígio decidiu entrar no seu time: %s, %s de %d anos, apareceu no treino e assinou na hora." % [
					str(jovem["nome"]),
					str(GeradorMundo.NOMES_POSICAO.get(
						jovem["posicao"], jovem["posicao"])).to_lower(),
					int(jovem["idade"])]
				efeito = "%s entrou no elenco (GER %d · potencial %d)" % [
					str(jovem["nome"]), int(jovem["ger"]),
					int(jovem["potencial"])]
			else:
				var jovem := _mais_jovem(elenco)
				if not jovem.is_empty():
					jovem["potencial"] = mini(96, int(jovem["potencial"]) + 4)
					texto = "Um prodígio da base do %s vem treinando com os profissionais e impressionando todo mundo." % nome_clube
					efeito = "Potencial de %s +4 (agora %d)" % [
						str(jovem["nome"]), int(jovem["potencial"])]
		"patrocinio":
			var valor := 2 + rng.proximo_int(7)
			_ajustar_orcamento(carreira, valor)
			texto = "Uma marca local fechou patrocínio com o %s e o dinheiro já caiu na conta." % nome_clube
			efeito = "Orçamento +%s" % _fmt_dinheiro(valor)
		"torcida_embalada":
			_ajustar_moral(carreira, 2)
			texto = "A torcida do %s lotou o treino aberto e empurrou o time a semana inteira." % nome_clube
			efeito = "Moral do elenco +2"
		"gripe_vestiario":
			var atingidos: Array = []
			var copia := elenco.duplicate()
			for i in mini(3, copia.size()):
				var indice := rng.proximo_int(copia.size())
				atingidos.append(copia[indice])
				copia.remove_at(indice)
			var nomes: Array = []
			for j in atingidos:
				j["energia"] = clampi(energia_de(j) - 22, 0, 100)
				nomes.append(str(j["nome"]))
			texto = "Uma gripe pegou o vestiário do %s: %s passaram a semana bem abatidos." % [
				nome_clube, ", ".join(nomes)]
			efeito = "Energia de %d jogadores −22" % atingidos.size()
		"treino_extra":
			_ajustar_energia_elenco(carreira, -6)
			_ajustar_moral(carreira, 1)
			var jovem := _mais_jovem(elenco)
			var extra := ""
			if not jovem.is_empty():
				var atributo := str(GeradorMundo.ATRIBUTOS[
					rng.proximo_int(GeradorMundo.ATRIBUTOS.size())])
				jovem["atributos"][atributo] = mini(97,
					int(jovem["atributos"][atributo]) + 1)
				extra = " · %s +1 %s" % [str(jovem["nome"]),
					"FÔL" if atributo == "FOL" else atributo]
			texto = "Você puxou um treino extra puxado no %s. O time cansou, mas saiu mais afiado." % nome_clube
			efeito = "Energia −6 · moral +1" + extra
		"craque_motivado":
			var craque := _melhor(elenco)
			if not craque.is_empty():
				craque["energia"] = clampi(energia_de(craque) + 12, 0, 100)
				_ajustar_moral(carreira, 1)
				texto = "%s chamou a responsabilidade no vestiário do %s e puxou o grupo pra cima." % [
					str(craque["nome"]), nome_clube]
				efeito = "Energia de %s +12 · moral +1" % str(craque["nome"])
		"viagem_cansativa":
			_ajustar_energia_elenco(carreira, -9)
			texto = "A viagem do %s foi longa, com atraso e estrada ruim. O elenco chegou moído." % nome_clube
			efeito = "Energia do elenco −9"
		"medico_milagre":
			var lesionados: Array = []
			for j in elenco:
				if esta_lesionado(j):
					lesionados.append(j)
			if not lesionados.is_empty():
				lesionados.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
					return int(x["lesaoSemanas"]) > int(y["lesaoSemanas"]))
				var paciente: Dictionary = lesionados[0]
				var antes := int(paciente["lesaoSemanas"])
				paciente["lesaoSemanas"] = maxi(0, antes - 2)
				texto = "O departamento médico do %s acelerou a recuperação de %s." % [
					nome_clube, str(paciente["nome"])]
				efeito = "Lesão de %s: %d → %d semana(s)" % [
					str(paciente["nome"]), antes, int(paciente["lesaoSemanas"])]
			else:
				_ajustar_energia_elenco(carreira, 8)
				texto = "O departamento médico do %s caprichou na recuperação física da semana." % nome_clube
				efeito = "Energia do elenco +8"
		"multa_federacao":
			var valor := mini(int(carreira["orcamento"]), 1 + rng.proximo_int(4))
			_ajustar_orcamento(carreira, -valor)
			texto = "A federação multou o %s por atraso na entrega da súmula e confusão na beira do campo." % nome_clube
			efeito = "Orçamento −%s" % _fmt_dinheiro(valor)
		"jovens_base":
			var jovem := _mais_jovem(elenco)
			if not jovem.is_empty():
				jovem["potencial"] = mini(96, int(jovem["potencial"]) + 3)
				jovem["energia"] = clampi(energia_de(jovem) + 10, 0, 100)
				texto = "A base do %s está rendendo: %s vem evoluindo acima do esperado." % [
					nome_clube, str(jovem["nome"])]
				efeito = "Potencial de %s +3 · energia +10" % str(jovem["nome"])
		"imprensa_pressao":
			_ajustar_moral(carreira, -2)
			texto = "A imprensa pegou no pé do %s a semana inteira e o clima pesou no vestiário." % nome_clube
			efeito = "Moral do elenco −2"
		"churrasco_uniao":
			_ajustar_moral(carreira, 2)
			_ajustar_energia_elenco(carreira, 5)
			texto = "Churrasco da união no %s: elenco junto, resenha boa e cabeça leve pra rodada." % nome_clube
			efeito = "Moral +2 · energia +5"
		"equipamento_novo":
			_ajustar_energia_elenco(carreira, 6)
			_ajustar_moral(carreira, 1)
			texto = "Chegou equipamento novo de treino e recuperação no %s. O elenco aprovou." % nome_clube
			efeito = "Energia +6 · moral +1"
		"boato_transferencia":
			var craque := _melhor(elenco)
			if not craque.is_empty():
				craque["energia"] = clampi(energia_de(craque) - 6, 0, 100)
				_ajustar_moral(carreira, -1)
				texto = "Saiu boato de que %s pode deixar o %s. Nada confirmado, mas o assunto rendeu no vestiário." % [
					str(craque["nome"]), nome_clube]
				efeito = "Energia de %s −6 · moral −1" % str(craque["nome"])
		"dia_livre":
			_ajustar_energia_elenco(carreira, 15)
			texto = "Você deu um dia livre pro elenco do %s. Todo mundo voltou descansado." % nome_clube
			efeito = "Energia do elenco +15"
		"campo_pesado":
			_ajustar_energia_elenco(carreira, -6)
			var azarado: Dictionary = elenco[rng.proximo_int(elenco.size())] \
				if not elenco.is_empty() else {}
			var extra := ""
			if not azarado.is_empty() and disponivel(azarado) and \
					rng.proximo_double() < 0.5:
				azarado["lesaoSemanas"] = 1
				extra = " · %s torceu o tornozelo (1 semana fora)" % \
					str(azarado["nome"])
			texto = "Chuva forte deixou o campo de treino do %s pesado a semana toda." % nome_clube
			efeito = "Energia do elenco −6" + extra

	var cartao := {
		"id": evento_id,
		"titulo": str(definicao["titulo"]),
		"texto": texto,
		"tipo": str(definicao["tipo"]),
		"efeito": efeito,
		"temporada": int(carreira["temporada"]),
		"semana": int(carreira["semana"]),
	}
	Carreiras.adicionar_evento(carreira, "evento_aleatorio", {
		"eventoId": evento_id, "titulo": str(definicao["titulo"]),
		"efeito": efeito,
	})
	_noticia(carreira, str(definicao["titulo"]),
		texto + " (" + efeito + ")", str(definicao["tipo"]))
	return cartao


static func _melhor(elenco: Array) -> Dictionary:
	var melhor: Dictionary = {}
	for j in elenco:
		if melhor.is_empty() or int(j["ger"]) > int(melhor["ger"]):
			melhor = j
	return melhor


static func _mais_jovem(elenco: Array) -> Dictionary:
	var jovem: Dictionary = {}
	for j in elenco:
		if jovem.is_empty() or int(j["idade"]) < int(jovem["idade"]) or \
				(int(j["idade"]) == int(jovem["idade"]) and
				int(j["potencial"]) > int(jovem["potencial"])):
			jovem = j
	return jovem


static func _criar_prodigio(carreira: Dictionary,
		rng: GeradorMundo.Rng) -> Dictionary:
	var clube := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var posicoes_campo := ["LD", "LE", "ZG", "VL", "MO", "PE", "PD", "AT"]
	var posicao := str(posicoes_campo[rng.proximo_int(posicoes_campo.size())])
	var id := "%s-PROD-T%dS%d-%d" % [str(carreira["clubeId"]),
		int(carreira["temporada"]), int(carreira["semana"]),
		carreira["mundo"]["jogadores"].size()]
	var jovem := GeradorMundo.gerar_jovem(rng, posicao,
		int(clube.get("forca", 65)) + 6, id,
		str(carreira["clubeId"]), str(clube.get("paisId", "")))
	# prodígio de verdade: GER já respeitável e teto alto
	jovem["idade"] = 16 + rng.proximo_int(3)
	jovem["ger"] = clampi(int(jovem["ger"]) + 6, 55, 84)
	jovem["potencial"] = clampi(int(jovem["ger"]) + 10 +
		rng.proximo_int(8), int(jovem["ger"]), 96)
	jovem["valor"] = GeradorMundo.valor_mercado(
		int(jovem["ger"]), int(jovem["idade"]), int(jovem["potencial"]))
	reparar_jogador(jovem)
	jovem["multa"] = Mercado.multa_de(jovem)
	carreira["mundo"]["jogadores"].append(jovem)
	Carreiras.adicionar_evento(carreira, "prodigio_entrou", {
		"jogadorId": id, "clubeId": str(carreira["clubeId"]),
	})
	return jovem
