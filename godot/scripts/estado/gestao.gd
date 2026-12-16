class_name Gestao
extends RefCounted

# Gestão do time (Lote 3): escalação/formação, duas escalações salvas
# (função 12), treino individual + conversor de posições (função 11) e
# novos visuais de gestão (função 7). Lógica pura sobre Dictionaries,
# no mesmo estilo do restante do estado.
#
# Modelo:
# - carreira["escalacao"] = {formacao: "4-3-3", titulares: [11 ids na
#   ordem dos slots da formação]}
# - carreira["escalacoesSalvas"] = {"A": {nome, formacao, titulares},
#   "B": {...}} (chave ausente = slot vazio)
# - carreira["treinos"] = {jogadorId: {tipo: "atributo"|"posicao",
#   alvo: "CHUT"|"MO", progresso: float, ganhos: int}}
#   progresso de atributo é fração rumo ao próximo +1; de conversão é %.
# - jogador pode ganhar "posicaoSecundaria": ao concluir uma conversão a
#   posição antiga vira secundária (penalidade mínima ao jogar nela).

const FORMACAO_PADRAO := "4-3-3"
const MAX_TREINOS_SIMULTANEOS := 5

# Slots de cada formação: posição escalada, coordenadas normalizadas do
# campo tático/partida (x: 0 = próprio gol, 1 = ataque; y: 0..1),
# setor p/ GER por setor e número de camisa sugerido.
const FORMACOES: Dictionary = {
	"4-3-3": [
		{"posicao": "GL", "x": 0.05, "y": 0.50, "setor": "defesa", "numero": 1},
		{"posicao": "LD", "x": 0.20, "y": 0.84, "setor": "defesa", "numero": 2},
		{"posicao": "ZG", "x": 0.16, "y": 0.63, "setor": "defesa", "numero": 3},
		{"posicao": "ZG", "x": 0.16, "y": 0.37, "setor": "defesa", "numero": 4},
		{"posicao": "LE", "x": 0.20, "y": 0.16, "setor": "defesa", "numero": 6},
		{"posicao": "VL", "x": 0.36, "y": 0.50, "setor": "meio", "numero": 5},
		{"posicao": "MO", "x": 0.50, "y": 0.68, "setor": "meio", "numero": 8},
		{"posicao": "MO", "x": 0.50, "y": 0.32, "setor": "meio", "numero": 10},
		{"posicao": "PD", "x": 0.70, "y": 0.84, "setor": "ataque", "numero": 7},
		{"posicao": "AT", "x": 0.74, "y": 0.50, "setor": "ataque", "numero": 9},
		{"posicao": "PE", "x": 0.70, "y": 0.16, "setor": "ataque", "numero": 11},
	],
	"4-4-2": [
		{"posicao": "GL", "x": 0.05, "y": 0.50, "setor": "defesa", "numero": 1},
		{"posicao": "LD", "x": 0.20, "y": 0.84, "setor": "defesa", "numero": 2},
		{"posicao": "ZG", "x": 0.16, "y": 0.63, "setor": "defesa", "numero": 3},
		{"posicao": "ZG", "x": 0.16, "y": 0.37, "setor": "defesa", "numero": 4},
		{"posicao": "LE", "x": 0.20, "y": 0.16, "setor": "defesa", "numero": 6},
		{"posicao": "PD", "x": 0.48, "y": 0.86, "setor": "meio", "numero": 7},
		{"posicao": "VL", "x": 0.40, "y": 0.63, "setor": "meio", "numero": 5},
		{"posicao": "MO", "x": 0.44, "y": 0.37, "setor": "meio", "numero": 8},
		{"posicao": "PE", "x": 0.48, "y": 0.14, "setor": "meio", "numero": 11},
		{"posicao": "AT", "x": 0.72, "y": 0.64, "setor": "ataque", "numero": 9},
		{"posicao": "AT", "x": 0.72, "y": 0.36, "setor": "ataque", "numero": 10},
	],
	"4-2-3-1": [
		{"posicao": "GL", "x": 0.05, "y": 0.50, "setor": "defesa", "numero": 1},
		{"posicao": "LD", "x": 0.20, "y": 0.84, "setor": "defesa", "numero": 2},
		{"posicao": "ZG", "x": 0.16, "y": 0.63, "setor": "defesa", "numero": 3},
		{"posicao": "ZG", "x": 0.16, "y": 0.37, "setor": "defesa", "numero": 4},
		{"posicao": "LE", "x": 0.20, "y": 0.16, "setor": "defesa", "numero": 6},
		{"posicao": "VL", "x": 0.36, "y": 0.64, "setor": "meio", "numero": 5},
		{"posicao": "VL", "x": 0.36, "y": 0.36, "setor": "meio", "numero": 8},
		{"posicao": "PD", "x": 0.58, "y": 0.84, "setor": "meio", "numero": 7},
		{"posicao": "MO", "x": 0.58, "y": 0.50, "setor": "meio", "numero": 10},
		{"posicao": "PE", "x": 0.58, "y": 0.16, "setor": "meio", "numero": 11},
		{"posicao": "AT", "x": 0.76, "y": 0.50, "setor": "ataque", "numero": 9},
	],
	"3-5-2": [
		{"posicao": "GL", "x": 0.05, "y": 0.50, "setor": "defesa", "numero": 1},
		{"posicao": "ZG", "x": 0.17, "y": 0.76, "setor": "defesa", "numero": 2},
		{"posicao": "ZG", "x": 0.14, "y": 0.50, "setor": "defesa", "numero": 3},
		{"posicao": "ZG", "x": 0.17, "y": 0.24, "setor": "defesa", "numero": 4},
		{"posicao": "PD", "x": 0.42, "y": 0.88, "setor": "meio", "numero": 7},
		{"posicao": "VL", "x": 0.38, "y": 0.66, "setor": "meio", "numero": 5},
		{"posicao": "MO", "x": 0.48, "y": 0.50, "setor": "meio", "numero": 10},
		{"posicao": "VL", "x": 0.38, "y": 0.34, "setor": "meio", "numero": 8},
		{"posicao": "PE", "x": 0.42, "y": 0.12, "setor": "meio", "numero": 11},
		{"posicao": "AT", "x": 0.72, "y": 0.64, "setor": "ataque", "numero": 9},
		{"posicao": "AT", "x": 0.72, "y": 0.36, "setor": "ataque", "numero": 10},
	],
	"5-3-2": [
		{"posicao": "GL", "x": 0.05, "y": 0.50, "setor": "defesa", "numero": 1},
		{"posicao": "LD", "x": 0.24, "y": 0.88, "setor": "defesa", "numero": 2},
		{"posicao": "ZG", "x": 0.16, "y": 0.70, "setor": "defesa", "numero": 3},
		{"posicao": "ZG", "x": 0.13, "y": 0.50, "setor": "defesa", "numero": 4},
		{"posicao": "ZG", "x": 0.16, "y": 0.30, "setor": "defesa", "numero": 5},
		{"posicao": "LE", "x": 0.24, "y": 0.12, "setor": "defesa", "numero": 6},
		{"posicao": "VL", "x": 0.42, "y": 0.68, "setor": "meio", "numero": 8},
		{"posicao": "MO", "x": 0.48, "y": 0.50, "setor": "meio", "numero": 10},
		{"posicao": "VL", "x": 0.42, "y": 0.32, "setor": "meio", "numero": 7},
		{"posicao": "AT", "x": 0.72, "y": 0.64, "setor": "ataque", "numero": 9},
		{"posicao": "AT", "x": 0.72, "y": 0.36, "setor": "ataque", "numero": 11},
	],
}

const NOMES_FORMACOES: Array = ["4-3-3", "4-4-2", "4-2-3-1", "3-5-2", "5-3-2"]

# Posições vizinhas: jogar numa delas custa pouco.
const VIZINHAS: Dictionary = {
	"GL": [],
	"LD": ["ZG", "PD", "VL"],
	"LE": ["ZG", "PE", "VL"],
	"ZG": ["LD", "LE", "VL"],
	"VL": ["ZG", "MO", "LD", "LE"],
	"MO": ["VL", "PE", "PD", "AT"],
	"PE": ["LE", "MO", "AT", "PD"],
	"PD": ["LD", "MO", "AT", "PE"],
	"AT": ["PE", "PD", "MO"],
}

# Setor grosseiro p/ distância: defesa 1, meio 2, ataque 3 (pontas no 2,5).
const SETOR_POSICAO: Dictionary = {
	"GL": 0.0, "LD": 1.0, "LE": 1.0, "ZG": 1.0,
	"VL": 2.0, "MO": 2.0, "PE": 2.5, "PD": 2.5, "AT": 3.0,
}


static func slots(formacao: String) -> Array:
	return FORMACOES.get(formacao, FORMACOES[FORMACAO_PADRAO])


## Penalidade de GER por jogar fora da posição natural.
static func penalidade(jogador: Dictionary, posicao_escalada: String) -> int:
	var natural := str(jogador.get("posicao", ""))
	if natural == posicao_escalada:
		return 0
	if str(jogador.get("posicaoSecundaria", "")) == posicao_escalada:
		return 1
	if natural == "GL" or posicao_escalada == "GL":
		return 12
	if (VIZINHAS.get(natural, []) as Array).has(posicao_escalada):
		return 2
	var distancia: float = absf(float(SETOR_POSICAO.get(natural, 2.0)) -
		float(SETOR_POSICAO.get(posicao_escalada, 2.0)))
	if distancia < 0.6:
		return 4
	if distancia < 1.6:
		return 6
	return 9


## GER efetivo = GER − penalidade de posição − penalidade de cansaço
## (Lote 4.5: energia baixa derruba o rendimento em campo).
static func ger_efetivo(jogador: Dictionary, posicao_escalada: String) -> int:
	return maxi(30, int(jogador.get("ger", 0)) -
		penalidade(jogador, posicao_escalada) -
		Vida.penalidade_cansaco(jogador))


static func jogador_do_elenco(elenco: Array, jogador_id: String) -> Dictionary:
	for j in elenco:
		if str(j["id"]) == jogador_id:
			return j
	return {}


# Escolhe os 11: primeiro quem é da posição natural do slot (melhor GER),
# depois completa os slots vagos pelo melhor GER efetivo. Sem isso o
# guloso slot-a-slot roubava jogador de outro slot e escalava vários
# fora de posição mesmo havendo naturais no banco. Lote 4.5: lesionado/
# suspenso só entra se não houver 11 disponíveis (elenco curto), e o
# cansaço pesa extra na escolha — é o que faz a IA rodar o elenco.
static func montar_ids(candidatos: Array, formacao: String) -> Array:
	return _montar_ids(candidatos, formacao)


static func _pontuacao_escolha(jogador: Dictionary, posicao_slot: String) -> float:
	var pontos := float(ger_efetivo(jogador, posicao_slot))
	pontos -= maxf(0.0, 75.0 - float(Vida.energia_de(jogador))) * 0.12
	if not Vida.disponivel(jogador):
		pontos -= 100.0
	return pontos


static func _montar_ids(candidatos: Array, formacao: String) -> Array:
	var lista_slots := slots(formacao)
	var ids: Array = []
	ids.resize(11)
	ids.fill("")
	var restantes := candidatos.duplicate()
	for passada in 2:
		for i in lista_slots.size():
			if ids[i] != "":
				continue
			var posicao_slot := str(lista_slots[i]["posicao"])
			var melhor: Dictionary = {}
			var melhor_ger := -1000.0
			for j in restantes:
				if passada == 0 and str(j["posicao"]) != posicao_slot and \
						str(j.get("posicaoSecundaria", "")) != posicao_slot:
					continue
				var ger := _pontuacao_escolha(j, posicao_slot)
				if ger > melhor_ger or (ger == melhor_ger and
						not melhor.is_empty() and int(j["ger"]) > int(melhor["ger"])):
					melhor = j
					melhor_ger = ger
			if not melhor.is_empty():
				ids[i] = str(melhor["id"])
				restantes.erase(melhor)
	ids = ids.filter(func(id: String) -> bool: return id != "")
	return ids


## Escalação padrão: melhores do elenco p/ a formação (migração/nova carreira).
static func escalacao_padrao(mundo: Dictionary, clube_id: String,
		formacao: String = FORMACAO_PADRAO) -> Dictionary:
	var elenco := GeradorMundo.elenco_do_mundo(mundo, clube_id)
	return {"formacao": formacao, "titulares": _montar_ids(elenco, formacao)}


static func _escalacao_valida(carreira: Dictionary, escalacao: Dictionary) -> bool:
	if escalacao.is_empty() or not FORMACOES.has(str(escalacao.get("formacao", ""))):
		return false
	var titulares: Array = escalacao.get("titulares", [])
	if titulares.size() != 11:
		return false
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var vistos: Dictionary = {}
	for id in titulares:
		if vistos.has(str(id)) or jogador_do_elenco(elenco, str(id)).is_empty():
			return false
		vistos[str(id)] = true
	return true


## Garante escalação/treinos íntegros (migração, virada c/ aposentadorias).
static func reparar(carreira: Dictionary) -> void:
	if not carreira.has("escalacoesSalvas") or \
			typeof(carreira["escalacoesSalvas"]) != TYPE_DICTIONARY:
		carreira["escalacoesSalvas"] = {}
	if not carreira.has("treinos") or typeof(carreira["treinos"]) != TYPE_DICTIONARY:
		carreira["treinos"] = {}
	if not carreira.has("resumoTreinoSemana"):
		carreira["resumoTreinoSemana"] = []
	if not _escalacao_valida(carreira, carreira.get("escalacao", {})):
		var formacao := str(carreira.get("escalacao", {}).get("formacao", FORMACAO_PADRAO))
		if not FORMACOES.has(formacao):
			formacao = FORMACAO_PADRAO
		carreira["escalacao"] = escalacao_padrao(
			carreira["mundo"], str(carreira["clubeId"]), formacao)
	else:
		# Lote 4.5: titular lesionado/suspenso sai e entra o melhor
		# reserva disponível (se houver; elenco curto mantém quem tem)
		var reparados := _reparar_ids(carreira, carreira["escalacao"], true)
		if reparados.size() == 11:
			carreira["escalacao"]["titulares"] = reparados
	# escalações salvas: repara ids que saíram do elenco (aposentadoria)
	for chave in carreira["escalacoesSalvas"].keys():
		var salva: Dictionary = carreira["escalacoesSalvas"][chave]
		if not _escalacao_valida(carreira, salva):
			var reparada := _reparar_ids(carreira, salva)
			if reparada.is_empty():
				carreira["escalacoesSalvas"].erase(chave)
			else:
				salva["titulares"] = reparada
	# treinos de quem saiu do elenco somem
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	for jogador_id in carreira["treinos"].keys():
		if jogador_do_elenco(elenco, str(jogador_id)).is_empty():
			carreira["treinos"].erase(jogador_id)


# Mantém os ids ainda válidos nos seus slots e completa os vagos com os
# melhores restantes. Com `trocar_indisponiveis`, titular lesionado/
# suspenso também sai do slot (só p/ a escalação atual; as salvas A/B
# guardam o time original). Retorna [] se nem a formação presta.
static func _reparar_ids(carreira: Dictionary, escalacao: Dictionary,
		trocar_indisponiveis: bool = false) -> Array:
	var formacao := str(escalacao.get("formacao", ""))
	if not FORMACOES.has(formacao):
		return []
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var antigos: Array = escalacao.get("titulares", [])
	var ids: Array = []
	var usados: Dictionary = {}
	for i in 11:
		var id := str(antigos[i]) if i < antigos.size() else ""
		var jogador_atual := jogador_do_elenco(elenco, id) if id != "" else {}
		if id != "" and not usados.has(id) and not jogador_atual.is_empty() and \
				(not trocar_indisponiveis or Vida.disponivel(jogador_atual)):
			ids.append(id)
			usados[id] = true
		else:
			ids.append("")
	var restantes: Array = []
	for j in elenco:
		if not usados.has(str(j["id"])):
			restantes.append(j)
	var lista_slots := slots(formacao)
	for i in 11:
		if ids[i] != "":
			continue
		var melhor: Dictionary = {}
		var melhor_ger := -1000.0
		for j in restantes:
			var ger := _pontuacao_escolha(j, str(lista_slots[i]["posicao"]))
			if ger > melhor_ger:
				melhor = j
				melhor_ger = ger
		if melhor.is_empty():
			# sem reserva p/ completar: devolve os antigos (elenco curto
			# joga com quem tem, mesmo indisponível)
			if trocar_indisponiveis and antigos.size() == 11:
				return antigos.duplicate()
			return []
		ids[i] = str(melhor["id"])
		restantes.erase(melhor)
	return ids


## Titulares do clube do jogador na ordem dos slots, anotados com
## _posicaoEscalada/_gerEfetivo/_numero (cópias: não sujam o save).
static func titulares_escalados(carreira: Dictionary) -> Array:
	reparar(carreira)
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var escalacao: Dictionary = carreira["escalacao"]
	var lista_slots := slots(str(escalacao["formacao"]))
	var titulares: Array = []
	for i in 11:
		var jogador := jogador_do_elenco(elenco, str(escalacao["titulares"][i]))
		var copia := jogador.duplicate()
		copia["_posicaoEscalada"] = str(lista_slots[i]["posicao"])
		copia["_gerEfetivo"] = ger_efetivo(jogador, str(lista_slots[i]["posicao"]))
		copia["_numero"] = int(lista_slots[i]["numero"])
		copia["_energia"] = Vida.energia_de(jogador)
		copia["_disponivel"] = Vida.disponivel(jogador)
		titulares.append(copia)
	return titulares


static func reservas(carreira: Dictionary) -> Array:
	reparar(carreira)
	var titulares_ids: Array = carreira["escalacao"]["titulares"]
	var lista: Array = []
	for j in GeradorMundo.elenco_do_mundo(carreira["mundo"], str(carreira["clubeId"])):
		if not titulares_ids.has(str(j["id"])):
			lista.append(j)
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var ox := int(GeradorMundo.ORDEM_POSICAO.get(x["posicao"], 9)) * 100 - int(x["ger"])
		var oy := int(GeradorMundo.ORDEM_POSICAO.get(y["posicao"], 9)) * 100 - int(y["ger"])
		if not Vida.disponivel(x):
			ox += 10000
		if not Vida.disponivel(y):
			oy += 10000
		return ox < oy)
	return lista


## GER do time e por setor (média do GER efetivo nos slots).
static func resumo_escalacao(carreira: Dictionary) -> Dictionary:
	var titulares := titulares_escalados(carreira)
	var lista_slots := slots(str(carreira["escalacao"]["formacao"]))
	var somas := {"defesa": 0.0, "meio": 0.0, "ataque": 0.0}
	var contagens := {"defesa": 0, "meio": 0, "ataque": 0}
	var total := 0.0
	for i in titulares.size():
		var ger := float(titulares[i]["_gerEfetivo"])
		total += ger
		var setor := str(lista_slots[i]["setor"])
		somas[setor] = float(somas[setor]) + ger
		contagens[setor] = int(contagens[setor]) + 1
	var resumo := {
		"ger": total / float(maxi(1, titulares.size())),
		"energia": Vida.energia_media(titulares),
	}
	for setor in somas:
		resumo[setor] = float(somas[setor]) / float(maxi(1, int(contagens[setor])))
	return resumo


## Troca o titular do slot pelo reserva indicado. Retorna sucesso.
static func trocar(carreira: Dictionary, indice_slot: int, reserva_id: String) -> bool:
	reparar(carreira)
	if indice_slot < 0 or indice_slot >= 11:
		return false
	var titulares: Array = carreira["escalacao"]["titulares"]
	if titulares.has(reserva_id):
		return false
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var reserva := jogador_do_elenco(elenco, reserva_id)
	if reserva.is_empty() or not Vida.disponivel(reserva):
		return false
	titulares[indice_slot] = reserva_id
	return true


## Muda a formação mantendo os mesmos 11 (remap p/ os novos slots).
static func mudar_formacao(carreira: Dictionary, nova_formacao: String) -> bool:
	reparar(carreira)
	if not FORMACOES.has(nova_formacao):
		return false
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var atuais: Array = []
	for id in carreira["escalacao"]["titulares"]:
		atuais.append(jogador_do_elenco(elenco, str(id)))
	carreira["escalacao"] = {
		"formacao": nova_formacao,
		"titulares": _montar_ids(atuais, nova_formacao),
	}
	return true


# ---------- Duas escalações salvas (função 12) ----------

static func salvar_escalacao(carreira: Dictionary, chave: String,
		nome: String = "") -> void:
	reparar(carreira)
	var nome_final := nome.strip_edges()
	if nome_final == "":
		nome_final = "Escalação " + chave
	carreira["escalacoesSalvas"][chave] = {
		"nome": nome_final,
		"formacao": str(carreira["escalacao"]["formacao"]),
		"titulares": (carreira["escalacao"]["titulares"] as Array).duplicate(),
	}
	Carreiras.adicionar_evento(carreira, "escalacao_salva", {"chave": chave})


static func aplicar_escalacao(carreira: Dictionary, chave: String) -> bool:
	reparar(carreira)
	if not carreira["escalacoesSalvas"].has(chave):
		return false
	var salva: Dictionary = carreira["escalacoesSalvas"][chave]
	carreira["escalacao"] = {
		"formacao": str(salva["formacao"]),
		"titulares": (salva["titulares"] as Array).duplicate(),
	}
	Carreiras.adicionar_evento(carreira, "escalacao_aplicada", {"chave": chave})
	return true


static func renomear_escalacao(carreira: Dictionary, chave: String,
		nome: String) -> bool:
	reparar(carreira)
	if not carreira["escalacoesSalvas"].has(chave) or nome.strip_edges() == "":
		return false
	carreira["escalacoesSalvas"][chave]["nome"] = nome.strip_edges()
	return true


# ---------- Treino individual + conversor (função 11) ----------

static func treino_de(carreira: Dictionary, jogador_id: String) -> Dictionary:
	return carreira.get("treinos", {}).get(jogador_id, {})


## Define (ou limpa, alvo="") o foco. Retorna "" se ok, ou o motivo.
static func definir_treino(carreira: Dictionary, jogador_id: String,
		tipo: String, alvo: String) -> String:
	reparar(carreira)
	if alvo == "":
		carreira["treinos"].erase(jogador_id)
		return ""
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var jogador := jogador_do_elenco(elenco, jogador_id)
	if jogador.is_empty():
		return "Jogador não está no seu elenco."
	if tipo == "atributo" and not GeradorMundo.ATRIBUTOS.has(alvo):
		return "Atributo inválido."
	if tipo == "posicao":
		if not GeradorMundo.POSICOES.has(alvo):
			return "Posição inválida."
		if alvo == str(jogador["posicao"]):
			return "Ele já joga nessa posição."
	if not carreira["treinos"].has(jogador_id) and \
			carreira["treinos"].size() >= MAX_TREINOS_SIMULTANEOS:
		return "Limite de %d focos de treino simultâneos." % MAX_TREINOS_SIMULTANEOS
	var atual: Dictionary = carreira["treinos"].get(jogador_id, {})
	if str(atual.get("tipo", "")) == tipo and str(atual.get("alvo", "")) == alvo:
		return ""
	carreira["treinos"][jogador_id] = {
		"tipo": tipo, "alvo": alvo, "progresso": 0.0, "ganhos": 0,
	}
	Carreiras.adicionar_evento(carreira, "treino_definido", {
		"jogadorId": jogador_id, "tipo": tipo, "alvo": alvo,
	})
	return ""


static func _fator_idade(idade: int) -> float:
	if idade <= 21:
		return 1.0
	if idade <= 25:
		return 0.75
	if idade <= 29:
		return 0.5
	if idade <= 32:
		return 0.3
	return 0.18


## Semanas estimadas p/ converter, conforme a distância da posição.
static func semanas_conversao(jogador: Dictionary, alvo: String) -> int:
	if str(jogador.get("posicaoSecundaria", "")) == alvo:
		return 2
	return 3 + penalidade(jogador, alvo)


## Fator do nível de treinamento do clube (Lote 6): nível 10 = 1,0
## (ritmo de antes), 20 = 1,3, 1 = 0,73. Acelera atributo e conversão.
static func fator_nivel_treinamento(carreira: Dictionary) -> float:
	return 0.7 + float(clampi(int(carreira.get("nivelTreinamento", 10)),
		1, 20)) * 0.03


## Progresso de uma semana de treino p/ todos os focos. Chamado ao jogar
## a rodada; grava o resumo em carreira["resumoTreinoSemana"].
static func processar_treino_semanal(carreira: Dictionary) -> Array:
	reparar(carreira)
	var resumo: Array = []
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	for jogador_id in carreira["treinos"].keys():
		var jogador := jogador_do_elenco(elenco, str(jogador_id))
		if jogador.is_empty() or Vida.esta_lesionado(jogador):
			continue # lesionado trata, não treina (Lote 4.5)
		var treino: Dictionary = carreira["treinos"][jogador_id]
		var fator := _fator_idade(int(jogador["idade"]))
		if str(treino["tipo"]) == "atributo":
			var atributo := str(treino["alvo"])
			var margem: int = int(jogador["potencial"]) - int(jogador["ger"])
			var ritmo := 0.34 * fator * fator_nivel_treinamento(carreira) * \
				(1.0 if margem > 0 else 0.45)
			treino["progresso"] = float(treino["progresso"]) + ritmo
			while float(treino["progresso"]) >= 1.0:
				treino["progresso"] = float(treino["progresso"]) - 1.0
				if int(jogador["atributos"].get(atributo, 0)) >= 97:
					break
				jogador["atributos"][atributo] = \
					int(jogador["atributos"][atributo]) + 1
				treino["ganhos"] = int(treino.get("ganhos", 0)) + 1
				# a cada 3 ganhos de atributo, +1 de GER (até o potencial)
				if int(treino["ganhos"]) % 3 == 0 and \
						int(jogador["ger"]) < int(jogador["potencial"]):
					jogador["ger"] = int(jogador["ger"]) + 1
				jogador["valor"] = GeradorMundo.valor_mercado(
					int(jogador["ger"]), int(jogador["idade"]),
					int(jogador["potencial"]))
				var texto := "%s +1 %s (agora %d)" % [
					str(jogador["nome"]),
					"FÔL" if atributo == "FOL" else atributo,
					int(jogador["atributos"][atributo])]
				resumo.append(texto)
				Carreiras.adicionar_evento(carreira, "treino_atributo", {
					"jogadorId": str(jogador_id), "atributo": atributo,
					"valor": str(jogador["atributos"][atributo]),
				})
		elif str(treino["tipo"]) == "posicao":
			var alvo := str(treino["alvo"])
			var semanas := semanas_conversao(jogador, alvo)
			treino["progresso"] = float(treino["progresso"]) + \
				100.0 / float(semanas) * (0.55 + 0.45 * fator) * \
				fator_nivel_treinamento(carreira)
			if float(treino["progresso"]) >= 100.0:
				var antiga := str(jogador["posicao"])
				jogador["posicaoSecundaria"] = antiga
				jogador["posicao"] = alvo
				carreira["treinos"].erase(jogador_id)
				resumo.append("%s agora joga de %s (antes %s)" % [
					str(jogador["nome"]),
					str(GeradorMundo.NOMES_POSICAO.get(alvo, alvo)),
					str(GeradorMundo.NOMES_POSICAO.get(antiga, antiga))])
				Carreiras.adicionar_evento(carreira, "conversao_posicao", {
					"jogadorId": str(jogador_id),
					"dePosicao": antiga, "paraPosicao": alvo,
				})
	carreira["resumoTreinoSemana"] = resumo
	return resumo
