class_name Estrutura
extends RefCounted

# Estrutura do clube (Lote 6): olheiros reformulados (função 3),
# academia juvenil nova (função 10) e nível de treinamento
# melhorável. Lógica pura sobre Dictionaries, textos em PT-BR.
#
# Modelo:
# - carreira["olheiros"] = [{id, nome, idade, avaliacaoPotencial,
#   jovens, experiencia (atributos 1–20), salario (mi/temporada),
#   missao: {tipo, posicao, regiao, paisId, perfil, idadeMax, gerMin,
#   potencialMin, duracao, semanasRestantes}, ultimoRelatorio: [...],
#   relatorioTemporada, relatorioSemana}] — máx. 5. Salário é debitado
#   na contratação (1ª temporada) e em cada virada; sem orçamento na
#   virada, o olheiro pede demissão. Missão concluída gera relatório
#   semanal e renova sozinha com a mesma configuração.
# - relatório: jogadores encontrados com potencial em FAIXA (min–max);
#   a faixa sempre contém o potencial real e estreita conforme a
#   avaliação de potencial/experiência do olheiro (e o atributo
#   "jovens" p/ quem tem até 21 anos).
# - carreira["academia"] = {nivel 1–20, promessas: [jogador + foco +
#   progresso], ultimaFornada}. Promessas NÃO estão em
#   mundo["jogadores"] até serem promovidas (aí entram no elenco,
#   pagando o custo de contrato). Vagas = 4 + nível/2. Fornada nova
#   a cada temporada; promessa com 20 anos sem promover é dispensada
#   na virada. Evolução semanal conforme nível/foco/idade.
# - carreira["nivelTreinamento"] 1–20: acelera o treino individual e
#   o conversor (fator em Gestao.fator_nivel_treinamento).
# - melhorar academia/treinamento e contratar custa orçamento;
#   sem dinheiro, nada acontece. Tudo vira evento + notícia quando
#   importa (relatório, promoção, fornada, demissão).

const MAX_OLHEIROS := 5
const NIVEL_MAXIMO := 20
const TIPOS_MISSAO: Array = ["regiao", "proximo_adversario", "livre"]
const PERFIS_MISSAO: Array = ["normal", "caca_joias", "pechincha", "substituto"]
const ROTULOS_TIPO_MISSAO: Dictionary = {
	"regiao": "Região", "proximo_adversario": "Próximo adversário",
	"livre": "Livre (mundo todo)",
}
const ROTULOS_PERFIL_MISSAO: Dictionary = {
	"normal": "Normal", "caca_joias": "Caça-joias",
	"pechincha": "Pechincha", "substituto": "Substituto",
}


# ---------- Utilidades ----------

static func _meu_clube(carreira: Dictionary) -> Dictionary:
	return GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))


static func _noticia(carreira: Dictionary, titulo: String, texto: String,
		tipo: String = "estrutura") -> void:
	Vida.reparar(carreira)
	var noticias: Array = carreira["noticias"]
	noticias.push_front({
		"temporada": int(carreira["temporada"]),
		"semana": int(carreira["semana"]),
		"titulo": titulo, "texto": texto, "tipo": tipo,
	})
	if noticias.size() > 80:
		noticias.resize(80)


## Debita do orçamento do usuário. False (sem debitar) se não couber.
static func _debitar(carreira: Dictionary, valor: int) -> bool:
	if valor <= 0:
		return true
	if int(carreira["orcamento"]) < valor:
		return false
	carreira["orcamento"] = int(carreira["orcamento"]) - valor
	var clube := _meu_clube(carreira)
	if not clube.is_empty():
		clube["orcamento"] = int(carreira["orcamento"])
	return true


static func _fmt(milhoes: float) -> String:
	if milhoes >= 100.0:
		return "%d mi" % int(roundf(milhoes))
	return ("%.1f" % milhoes).replace(".", ",") + " mi"


static func _nome_aleatorio(rng: GeradorMundo.Rng, pais_id: String) -> String:
	var pool_nomes := "en"
	for pais_def in BaseMundo.PAISES:
		if pais_def["id"] == pais_id:
			pool_nomes = str(pais_def["pool"])
			break
	var pool: Array = BaseMundo.NOMES.get(pool_nomes, BaseMundo.NOMES["en"])
	var prenomes: Array = pool[0]
	var sobrenomes: Array = pool[1]
	return str(prenomes[rng.proximo_int(prenomes.size())]) + " " + \
		str(sobrenomes[rng.proximo_int(sobrenomes.size())])


static func estrelas_de_nivel(nivel: int) -> int:
	return clampi(int(roundf(float(nivel) / 4.0)), 1, 5)


# ---------- Reparação / migração v7 ----------

static func nivel_treinamento_inicial(carreira: Dictionary) -> int:
	var clube := _meu_clube(carreira)
	var ger_medio := float(clube.get("gerMedio", 70.0))
	return clampi(int(roundf((ger_medio - 55.0) / 2.0)), 4, 16)


static func _olheiro_inicial(carreira: Dictionary) -> Dictionary:
	var clube := _meu_clube(carreira)
	var rng := GeradorMundo.Rng.new(
		str(carreira.get("seedCarreira", "top-soccer")) + ":olheiro-inicial")
	return {
		"id": "olheiro-inicial",
		"nome": _nome_aleatorio(rng, str(clube.get("paisId", ""))),
		"idade": 38 + rng.proximo_int(15),
		"avaliacaoPotencial": 10, "jovens": 9, "experiencia": 11,
		"salario": 1,
		"missao": {},
		"ultimoRelatorio": [],
		"relatorioTemporada": 0, "relatorioSemana": 0,
	}


## Garante campos do Lote 6 (migração v6->v7 e carreira nova).
## Save antigo ganha 1 olheiro inicial, academia nível 1 vazia
## (fornada liberada) e nível de treinamento pela força do clube.
static func reparar(carreira: Dictionary) -> void:
	if not carreira.has("nivelTreinamento") or \
			int(carreira.get("nivelTreinamento", 0)) <= 0:
		carreira["nivelTreinamento"] = nivel_treinamento_inicial(carreira)
	carreira["nivelTreinamento"] = clampi(
		int(carreira["nivelTreinamento"]), 1, NIVEL_MAXIMO)
	if not carreira.has("olheiros") or \
			typeof(carreira["olheiros"]) != TYPE_ARRAY:
		carreira["olheiros"] = [_olheiro_inicial(carreira)]
	for olheiro in carreira["olheiros"]:
		for campo in ["idade", "avaliacaoPotencial", "jovens",
				"experiencia", "salario", "relatorioTemporada",
				"relatorioSemana"]:
			olheiro[campo] = int(olheiro.get(campo, 0))
		if typeof(olheiro.get("missao")) != TYPE_DICTIONARY:
			olheiro["missao"] = {}
		if typeof(olheiro.get("ultimoRelatorio")) != TYPE_ARRAY:
			olheiro["ultimoRelatorio"] = []
	if not carreira.has("academia") or \
			typeof(carreira["academia"]) != TYPE_DICTIONARY:
		carreira["academia"] = {"nivel": 1, "promessas": [],
			"ultimaFornada": 0}
	var academia: Dictionary = carreira["academia"]
	academia["nivel"] = clampi(int(academia.get("nivel", 1)), 1, NIVEL_MAXIMO)
	academia["ultimaFornada"] = int(academia.get("ultimaFornada", 0))
	if typeof(academia.get("promessas")) != TYPE_ARRAY:
		academia["promessas"] = []
	for promessa in academia["promessas"]:
		promessa["idade"] = int(promessa.get("idade", 16))
		promessa["ger"] = int(promessa.get("ger", 50))
		promessa["potencial"] = int(promessa.get("potencial", 60))
		promessa["valor"] = float(promessa.get("valor", 0.1))
		promessa["progresso"] = float(promessa.get("progresso", 0.0))
		promessa["custoContrato"] = int(promessa.get("custoContrato", 1))
		if typeof(promessa.get("atributos")) != TYPE_DICTIONARY:
			promessa["atributos"] = {}
		for chave in promessa["atributos"]:
			promessa["atributos"][chave] = int(promessa["atributos"][chave])
		if not promessa.has("foco"):
			promessa["foco"] = ""
	if not carreira.has("resumoBaseSemana") or \
			typeof(carreira["resumoBaseSemana"]) != TYPE_ARRAY:
		carreira["resumoBaseSemana"] = []


# ---------- Níveis melhoráveis (academia e treinamento) ----------

static func nivel_academia(carreira: Dictionary) -> int:
	reparar(carreira)
	return int(carreira["academia"]["nivel"])


static func nivel_treinamento(carreira: Dictionary) -> int:
	reparar(carreira)
	return int(carreira["nivelTreinamento"])


## Custo p/ subir do nível atual p/ o próximo (milhões).
static func custo_melhorar_academia(nivel_atual: int) -> int:
	if nivel_atual >= NIVEL_MAXIMO:
		return 0
	return maxi(1, int(roundf(1.5 * pow(float(nivel_atual), 1.45))))


static func custo_melhorar_treinamento(nivel_atual: int) -> int:
	if nivel_atual >= NIVEL_MAXIMO:
		return 0
	return maxi(1, int(roundf(1.2 * pow(float(nivel_atual), 1.45))))


static func melhorar_academia(carreira: Dictionary) -> String:
	reparar(carreira)
	var nivel := int(carreira["academia"]["nivel"])
	if nivel >= NIVEL_MAXIMO:
		return "Academia já está no nível máximo (20/20)."
	var custo := custo_melhorar_academia(nivel)
	if not _debitar(carreira, custo):
		return "Orçamento insuficiente: melhorar a academia custa %s." % \
			_fmt(float(custo))
	carreira["academia"]["nivel"] = nivel + 1
	Carreiras.adicionar_evento(carreira, "academia_melhorada", {
		"nivel": str(nivel + 1), "custo": str(custo),
	})
	_noticia(carreira, "Academia melhorada",
		"A base do clube subiu p/ o nível %d/20 (custo de %s)." % [
			nivel + 1, _fmt(float(custo))])
	return ""


static func melhorar_treinamento(carreira: Dictionary) -> String:
	reparar(carreira)
	var nivel := int(carreira["nivelTreinamento"])
	if nivel >= NIVEL_MAXIMO:
		return "Treinamento já está no nível máximo (20/20)."
	var custo := custo_melhorar_treinamento(nivel)
	if not _debitar(carreira, custo):
		return "Orçamento insuficiente: melhorar o treinamento custa %s." % \
			_fmt(float(custo))
	carreira["nivelTreinamento"] = nivel + 1
	Carreiras.adicionar_evento(carreira, "treinamento_melhorado", {
		"nivel": str(nivel + 1), "custo": str(custo),
	})
	_noticia(carreira, "Centro de treinamento melhorado",
		"O treinamento do clube subiu p/ o nível %d/20: focos e " % (nivel + 1) +
		"conversões de posição andam mais rápido.")
	return ""


# ---------- Olheiros: contratar / demitir ----------

static func olheiro_por_id(carreira: Dictionary, olheiro_id: String) -> Dictionary:
	reparar(carreira)
	for olheiro in carreira["olheiros"]:
		if str(olheiro["id"]) == olheiro_id:
			return olheiro
	return {}


## Rede de observação: estrelas pela quantidade + qualidade da equipe.
static func rede_observacao(carreira: Dictionary) -> Dictionary:
	reparar(carreira)
	var olheiros: Array = carreira["olheiros"]
	if olheiros.is_empty():
		return {"estrelas": 0, "texto": "Sem olheiros contratados"}
	var soma := 0.0
	for o in olheiros:
		soma += float(int(o["avaliacaoPotencial"]) + int(o["jovens"]) +
			int(o["experiencia"])) / 3.0
	var media := soma / float(olheiros.size())
	var pontos := media + float(olheiros.size() - 1) * 1.6
	var estrelas := clampi(int(roundf(pontos / 4.0)), 1, 5)
	return {"estrelas": estrelas,
		"texto": "%d olheiro(s) · qualidade média %s/20" % [
			olheiros.size(), ("%.0f" % media)]}


## Candidatos a olheiro no mercado (determinísticos por semana).
static func candidatos_olheiro(carreira: Dictionary) -> Array:
	reparar(carreira)
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":candidatos-olheiro:t" + str(carreira["temporada"]) +
		":s" + str(carreira["semana"]))
	var continentes: Array = []
	for pais in carreira["mundo"]["paises"]:
		if not continentes.has(str(pais["continente"])):
			continentes.append(str(pais["continente"]))
	var lista: Array = []
	for i in 4:
		var avaliacao := 5 + rng.proximo_int(15)
		var jovens := 5 + rng.proximo_int(15)
		var experiencia := 5 + rng.proximo_int(15)
		var salario := clampi(int(roundf(
			float(avaliacao + jovens + experiencia) / 6.0)), 1, 9)
		lista.append({
			"id": "candidato-%d-%d-%d" % [int(carreira["temporada"]),
				int(carreira["semana"]), i],
			"nome": _nome_aleatorio(rng,
				str(carreira["mundo"]["paises"][
					rng.proximo_int(carreira["mundo"]["paises"].size())]["id"])),
			"idade": 32 + rng.proximo_int(27),
			"avaliacaoPotencial": avaliacao,
			"jovens": jovens,
			"experiencia": experiencia,
			"salario": salario,
			"custoContratacao": salario * 2,
			"especialidade": str(continentes[
				rng.proximo_int(continentes.size())]),
		})
	return lista


## Contrata um candidato: paga custo de contratação + 1ª temporada de
## salário. Retorna "" se ok, ou o motivo.
static func contratar_olheiro(carreira: Dictionary,
		candidato_id: String) -> String:
	reparar(carreira)
	if carreira["olheiros"].size() >= MAX_OLHEIROS:
		return "Limite de %d olheiros. Demita alguém antes." % MAX_OLHEIROS
	var candidato: Dictionary = {}
	for c in candidatos_olheiro(carreira):
		if str(c["id"]) == candidato_id:
			candidato = c
	if candidato.is_empty():
		return "Candidato não está mais disponível (a lista muda toda semana)."
	var total := int(candidato["custoContratacao"]) + int(candidato["salario"])
	if not _debitar(carreira, total):
		return "Orçamento insuficiente: contratação + salário custam %s." % \
			_fmt(float(total))
	carreira["olheiros"].append({
		"id": "olheiro-" + candidato_id,
		"nome": str(candidato["nome"]),
		"idade": int(candidato["idade"]),
		"avaliacaoPotencial": int(candidato["avaliacaoPotencial"]),
		"jovens": int(candidato["jovens"]),
		"experiencia": int(candidato["experiencia"]),
		"salario": int(candidato["salario"]),
		"missao": {},
		"ultimoRelatorio": [],
		"relatorioTemporada": 0, "relatorioSemana": 0,
	})
	Carreiras.adicionar_evento(carreira, "olheiro_contratado", {
		"nome": str(candidato["nome"]), "custo": str(total),
	})
	_noticia(carreira, "Novo olheiro contratado",
		"%s entra p/ a rede de observação (salário de %s/temporada)." % [
			str(candidato["nome"]), _fmt(float(candidato["salario"]))])
	return ""


static func demitir_olheiro(carreira: Dictionary, olheiro_id: String) -> String:
	reparar(carreira)
	for i in carreira["olheiros"].size():
		if str(carreira["olheiros"][i]["id"]) == olheiro_id:
			var nome := str(carreira["olheiros"][i]["nome"])
			carreira["olheiros"].remove_at(i)
			Carreiras.adicionar_evento(carreira, "olheiro_demitido",
				{"nome": nome})
			return ""
	return "Olheiro não encontrado."


# ---------- Olheiros: missões e relatórios ----------

static func missao_padrao() -> Dictionary:
	return {"tipo": "regiao", "posicao": "", "regiao": "", "paisId": "",
		"perfil": "normal", "idadeMax": 99, "gerMin": 0,
		"potencialMin": 0, "duracao": 2, "semanasRestantes": 2}


static func texto_missao(missao: Dictionary) -> String:
	if missao.is_empty():
		return "Sem missão"
	var partes: Array = [str(ROTULOS_TIPO_MISSAO.get(
		str(missao.get("tipo", "")), "Missão"))]
	if str(missao.get("posicao", "")) != "":
		partes.append(str(missao["posicao"]))
	if str(missao.get("regiao", "")) != "":
		partes.append(str(missao["regiao"]))
	if str(missao.get("perfil", "normal")) != "normal":
		partes.append(str(ROTULOS_PERFIL_MISSAO.get(
			str(missao["perfil"]), "")))
	return " · ".join(partes)


## Define a missão de um olheiro. Retorna "" se ok, ou o motivo.
static func definir_missao(carreira: Dictionary, olheiro_id: String,
		missao: Dictionary) -> String:
	var olheiro := olheiro_por_id(carreira, olheiro_id)
	if olheiro.is_empty():
		return "Olheiro não encontrado."
	var tipo := str(missao.get("tipo", "regiao"))
	if not TIPOS_MISSAO.has(tipo):
		return "Tipo de missão inválido."
	var perfil := str(missao.get("perfil", "normal"))
	if not PERFIS_MISSAO.has(perfil):
		return "Perfil de missão inválido."
	var posicao := str(missao.get("posicao", ""))
	if posicao != "" and not GeradorMundo.POSICOES.has(posicao):
		return "Posição inválida."
	var duracao := clampi(int(missao.get("duracao", 2)), 1, 4)
	olheiro["missao"] = {
		"tipo": tipo, "posicao": posicao,
		"regiao": str(missao.get("regiao", "")),
		"paisId": str(missao.get("paisId", "")),
		"perfil": perfil,
		"idadeMax": clampi(int(missao.get("idadeMax", 99)), 15, 99),
		"gerMin": clampi(int(missao.get("gerMin", 0)), 0, 96),
		"potencialMin": clampi(int(missao.get("potencialMin", 0)), 0, 96),
		"duracao": duracao, "semanasRestantes": duracao,
	}
	Carreiras.adicionar_evento(carreira, "missao_olheiro", {
		"olheiro": str(olheiro["nome"]), "missao": texto_missao(olheiro["missao"]),
	})
	return ""


static func cancelar_missao(carreira: Dictionary, olheiro_id: String) -> String:
	var olheiro := olheiro_por_id(carreira, olheiro_id)
	if olheiro.is_empty():
		return "Olheiro não encontrado."
	olheiro["missao"] = {}
	return ""


## Faixa estimada de potencial: sempre contém o potencial real;
## estreita com avaliação/experiência (e "jovens" p/ até 21 anos).
static func faixa_potencial(carreira: Dictionary, olheiro: Dictionary,
		jogador: Dictionary) -> Dictionary:
	var largura := 18.0 - float(olheiro.get("avaliacaoPotencial", 10)) * 0.55 \
		- float(olheiro.get("experiencia", 10)) * 0.18
	if int(jogador.get("idade", 99)) <= 21:
		largura -= float(olheiro.get("jovens", 10)) * 0.25
	largura = clampf(largura, 3.0, 16.0)
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":faixa:" + str(olheiro.get("id", "")) + ":" +
		str(jogador.get("id", "")) + ":t" + str(carreira["temporada"]))
	var potencial := int(jogador.get("potencial", 0))
	var minimo := maxi(40, potencial - int(rng.proximo_double() * largura))
	var maximo := mini(96, minimo + int(roundf(largura)))
	if maximo < potencial:
		maximo = potencial
	if minimo > potencial:
		minimo = potencial
	return {"min": minimo, "max": maximo, "largura": maximo - minimo}


static func _entrada_relatorio(carreira: Dictionary, olheiro: Dictionary,
		jogador: Dictionary) -> Dictionary:
	var clube := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(jogador["clubeId"]))
	var faixa := faixa_potencial(carreira, olheiro, jogador)
	return {
		"jogadorId": str(jogador["id"]),
		"nome": str(jogador["nome"]),
		"posicao": str(jogador["posicao"]),
		"idade": int(jogador["idade"]),
		"ger": int(jogador["ger"]),
		"potencialMin": int(faixa["min"]),
		"potencialMax": int(faixa["max"]),
		"valor": float(jogador.get("valor", 0.0)),
		"clubeId": str(jogador["clubeId"]),
		"clubeNome": str(clube.get("nome", "?")),
	}


## Posição mais carente do meu elenco (melhor GER mais baixo).
static func posicao_carente(carreira: Dictionary) -> String:
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	var alvo := "AT"
	var pior := 999
	for posicao in GeradorMundo.POSICOES:
		var melhor := 0
		for j in elenco:
			if str(j["posicao"]) == posicao:
				melhor = maxi(melhor, int(j["ger"]))
		if melhor < pior:
			pior = melhor
			alvo = str(posicao)
	return alvo


## Gera o relatório da missão atual do olheiro (lista de entradas).
static func gerar_relatorio(carreira: Dictionary,
		olheiro: Dictionary) -> Array:
	reparar(carreira)
	var missao: Dictionary = olheiro.get("missao", {})
	if missao.is_empty():
		return []
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":relatorio:" + str(olheiro["id"]) + ":t" +
		str(carreira["temporada"]) + ":s" + str(carreira["semana"]))
	var quantidade := 3 + int(olheiro.get("experiencia", 10)) / 6

	if str(missao.get("tipo", "")) == "proximo_adversario":
		var proxima := Temporada.proxima_partida(carreira)
		if proxima.is_empty():
			return []
		var adversario_id := str(proxima["visitanteId"]) if \
			str(proxima["mandanteId"]) == str(carreira["clubeId"]) \
			else str(proxima["mandanteId"])
		var titulares := Temporada.titulares(
			carreira["mundo"], adversario_id, carreira)
		var entradas: Array = []
		for j in titulares:
			entradas.append(_entrada_relatorio(carreira, olheiro, j))
		entradas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return int(x["ger"]) > int(y["ger"]))
		return entradas

	var posicao := str(missao.get("posicao", ""))
	var perfil := str(missao.get("perfil", "normal"))
	if perfil == "substituto" and posicao == "":
		posicao = posicao_carente(carreira)
	var idade_max := int(missao.get("idadeMax", 99))
	if perfil == "caca_joias":
		idade_max = mini(idade_max, 21)
	var regiao := str(missao.get("regiao", ""))
	var pais_id := str(missao.get("paisId", ""))
	var continente_do_clube: Dictionary = {}
	var pais_do_clube: Dictionary = {}
	for clube in carreira["mundo"]["clubes"]:
		pais_do_clube[str(clube["id"])] = str(clube["paisId"])
		var pais := GeradorMundo.pais_do_mundo(
			carreira["mundo"], str(clube["paisId"]))
		continente_do_clube[str(clube["id"])] = str(pais.get("continente", ""))

	var candidatos: Array = []
	for j in carreira["mundo"]["jogadores"]:
		if str(j["clubeId"]) == str(carreira["clubeId"]):
			continue
		if Mercado.esta_emprestado(carreira, str(j["id"])):
			continue
		if posicao != "" and str(j["posicao"]) != posicao:
			continue
		if int(j["idade"]) > idade_max:
			continue
		if int(j["ger"]) < int(missao.get("gerMin", 0)):
			continue
		if int(j["potencial"]) < int(missao.get("potencialMin", 0)):
			continue
		if regiao != "" and \
				str(continente_do_clube.get(str(j["clubeId"]), "")) != regiao:
			continue
		if pais_id != "" and \
				str(pais_do_clube.get(str(j["clubeId"]), "")) != pais_id:
			continue
		var margem := int(j["potencial"]) - int(j["ger"])
		if perfil == "caca_joias" and margem < 5:
			continue
		var nota: float
		match perfil:
			"caca_joias":
				nota = float(margem) * 3.0 + float(j["potencial"])
			"pechincha":
				nota = float(j["ger"]) * 2.0 - float(j["valor"]) * 1.5
			"substituto":
				nota = float(j["ger"]) * 1.6 + float(j["potencial"]) * 0.4
			_:
				nota = float(j["ger"]) + float(j["potencial"]) * 0.5
		# olheiro experiente erra menos na ordenação
		nota += rng.proximo_double() * float(
			20 - int(olheiro.get("experiencia", 10))) * 0.35
		candidatos.append({"jogador": j, "nota": nota})
	candidatos.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x["nota"]) > float(y["nota"]))
	var relatorio: Array = []
	for i in mini(quantidade, candidatos.size()):
		relatorio.append(_entrada_relatorio(
			carreira, olheiro, candidatos[i]["jogador"]))
	return relatorio


# ---------- Academia juvenil ----------

static func vagas_academia(carreira: Dictionary) -> int:
	return 4 + nivel_academia(carreira) / 2


static func promessas(carreira: Dictionary) -> Array:
	reparar(carreira)
	return carreira["academia"]["promessas"]


static func promessa_por_id(carreira: Dictionary,
		promessa_id: String) -> Dictionary:
	for p in promessas(carreira):
		if str(p["id"]) == promessa_id:
			return p
	return {}


static func custo_contrato_promessa(promessa: Dictionary) -> int:
	return maxi(1, int(roundf(float(promessa.get("valor", 0.1)) * 0.8 +
		float(maxi(0, int(promessa.get("potencial", 0)) -
			int(promessa.get("ger", 0)))) * 0.1)))


## Faixa de potencial da promessa conforme o nível da academia
## (base melhor avalia melhor). Contém o potencial real.
static func faixa_potencial_promessa(carreira: Dictionary,
		promessa: Dictionary) -> Dictionary:
	var largura := clampf(17.0 - float(nivel_academia(carreira)) * 0.6,
		4.0, 16.0)
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":faixa-base:" + str(promessa.get("id", "")))
	var potencial := int(promessa.get("potencial", 0))
	var minimo := maxi(40, potencial - int(rng.proximo_double() * largura))
	var maximo := mini(96, minimo + int(roundf(largura)))
	if maximo < potencial:
		maximo = potencial
	if minimo > potencial:
		minimo = potencial
	return {"min": minimo, "max": maximo}


## Nova fornada de promessas (1x por temporada, respeitando vagas).
## Retorna as promessas criadas ([] se já houve fornada/sem vaga).
static func gerar_fornada(carreira: Dictionary) -> Array:
	reparar(carreira)
	var academia: Dictionary = carreira["academia"]
	if int(academia["ultimaFornada"]) == int(carreira["temporada"]):
		return []
	var vagas_livres := vagas_academia(carreira) - \
		(academia["promessas"] as Array).size()
	if vagas_livres <= 0:
		return []
	var clube := _meu_clube(carreira)
	var nivel := int(academia["nivel"])
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":fornada:t" + str(carreira["temporada"]))
	var quantidade := mini(vagas_livres,
		2 + nivel / 5 + rng.proximo_int(2))
	var criadas: Array = []
	for i in quantidade:
		var posicao := str(GeradorMundo.POSICOES[
			rng.proximo_int(GeradorMundo.POSICOES.size())])
		var promessa := GeradorMundo.gerar_jovem(rng, posicao,
			int(clube.get("forca", 65)),
			"base-t%d-%d-%d" % [int(carreira["temporada"]),
				int(carreira["semana"]), i],
			str(carreira["clubeId"]), str(clube.get("paisId", "")))
		# base melhor = promessa chega mais pronta e com teto maior;
		# nível 1 gera garoto cru (GER ~52–66), nível 20 chega perto
		# do elenco principal
		promessa["idade"] = 15 + rng.proximo_int(4) # 15–18
		var bonus := int(roundf(float(nivel) * 0.35))
		promessa["ger"] = clampi(
			int(float(promessa["ger"]) * 0.85) - 4 + bonus,
			42, 60 + nivel)
		promessa["potencial"] = clampi(
			int(promessa["ger"]) + 8 + rng.proximo_int(13) + nivel / 4,
			int(promessa["ger"]), int(82.0 + float(nivel) * 0.7))
		for chave in promessa["atributos"]:
			promessa["atributos"][chave] = clampi(
				int(promessa["atributos"][chave]) - 12 + bonus, 28, 97)
		promessa["valor"] = GeradorMundo.valor_mercado(
			int(promessa["ger"]), int(promessa["idade"]),
			int(promessa["potencial"]))
		promessa["foco"] = ""
		promessa["progresso"] = 0.0
		promessa["custoContrato"] = custo_contrato_promessa(promessa)
		academia["promessas"].append(promessa)
		criadas.append(promessa)
	academia["ultimaFornada"] = int(carreira["temporada"])
	Carreiras.adicionar_evento(carreira, "fornada_academia", {
		"quantidade": str(criadas.size()), "nivel": str(nivel),
	})
	_noticia(carreira, "Nova fornada da base",
		"%d promessa(s) chegaram à academia (nível %d/20). " % [
			criadas.size(), nivel] +
		"Promova quem estiver pronto ou dispense p/ abrir vaga.")
	return criadas


static func definir_foco_promessa(carreira: Dictionary,
		promessa_id: String, foco: String) -> String:
	var promessa := promessa_por_id(carreira, promessa_id)
	if promessa.is_empty():
		return "Promessa não encontrada."
	if foco != "" and not GeradorMundo.ATRIBUTOS.has(foco):
		return "Atributo inválido."
	promessa["foco"] = foco
	return ""


## Promove a promessa ao elenco principal (paga custo de contrato).
static func promover_promessa(carreira: Dictionary,
		promessa_id: String) -> String:
	reparar(carreira)
	var promessa := promessa_por_id(carreira, promessa_id)
	if promessa.is_empty():
		return "Promessa não encontrada."
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if elenco.size() >= Mercado.ELENCO_MAXIMO:
		return "Elenco cheio (máx. %d). Venda ou empreste alguém antes." % \
			Mercado.ELENCO_MAXIMO
	var custo := custo_contrato_promessa(promessa)
	if not _debitar(carreira, custo):
		return "Orçamento insuficiente: o contrato custa %s." % \
			_fmt(float(custo))
	carreira["academia"]["promessas"].erase(promessa)
	var jogador := promessa.duplicate(true)
	jogador.erase("foco")
	jogador.erase("progresso")
	jogador.erase("custoContrato")
	jogador["clubeId"] = str(carreira["clubeId"])
	jogador["aVenda"] = false
	Vida.reparar_jogador(jogador)
	jogador["multa"] = Mercado.multa_de(jogador)
	carreira["mundo"]["jogadores"].append(jogador)
	Carreiras.adicionar_evento(carreira, "promocao_base", {
		"jogadorId": str(jogador["id"]), "nome": str(jogador["nome"]),
		"custo": str(custo),
	})
	_noticia(carreira, "Promovido da base",
		"%s (%s, %d anos, GER %d) assinou com o elenco principal por %s." % [
			str(jogador["nome"]), str(jogador["posicao"]),
			int(jogador["idade"]), int(jogador["ger"]), _fmt(float(custo))])
	Gestao.reparar(carreira)
	return ""


static func dispensar_promessa(carreira: Dictionary,
		promessa_id: String) -> String:
	reparar(carreira)
	var promessa := promessa_por_id(carreira, promessa_id)
	if promessa.is_empty():
		return "Promessa não encontrada."
	carreira["academia"]["promessas"].erase(promessa)
	Carreiras.adicionar_evento(carreira, "dispensa_base",
		{"nome": str(promessa["nome"])})
	return ""


# ---------- Semana e virada ----------

## Semana da estrutura: missões avançam (relatório ao concluir,
## missão renova) e promessas evoluem. Chamado ao jogar a rodada.
static func processar_semana(carreira: Dictionary) -> Array:
	reparar(carreira)
	var resumo: Array = []
	for olheiro in carreira["olheiros"]:
		var missao: Dictionary = olheiro.get("missao", {})
		if missao.is_empty():
			continue
		missao["semanasRestantes"] = int(missao.get("semanasRestantes", 1)) - 1
		if int(missao["semanasRestantes"]) > 0:
			continue
		var relatorio := gerar_relatorio(carreira, olheiro)
		olheiro["ultimoRelatorio"] = relatorio
		olheiro["relatorioTemporada"] = int(carreira["temporada"])
		olheiro["relatorioSemana"] = int(carreira["semana"])
		missao["semanasRestantes"] = int(missao.get("duracao", 2))
		Carreiras.adicionar_evento(carreira, "relatorio_olheiro", {
			"olheiro": str(olheiro["nome"]),
			"missao": texto_missao(missao),
			"encontrados": str(relatorio.size()),
		})
		if relatorio.is_empty():
			resumo.append("Olheiro %s voltou sem nomes (%s)." % [
				str(olheiro["nome"]), texto_missao(missao)])
		else:
			var destaque: Dictionary = relatorio[0]
			resumo.append("Relatório de %s: %d nome(s), destaque %s (%s, GER %d)." % [
				str(olheiro["nome"]), relatorio.size(),
				str(destaque["nome"]), str(destaque["posicao"]),
				int(destaque["ger"])])
			_noticia(carreira, "Relatório de olheiro",
				"%s concluiu a missão (%s) e trouxe %d nome(s). " % [
					str(olheiro["nome"]), texto_missao(missao),
					relatorio.size()] +
				"Destaque: %s (%s, %d anos, GER %d, potencial %d–%d)." % [
					str(destaque["nome"]), str(destaque["posicao"]),
					int(destaque["idade"]), int(destaque["ger"]),
					int(destaque["potencialMin"]),
					int(destaque["potencialMax"])])
	# evolução semanal das promessas
	var nivel := nivel_academia(carreira)
	for promessa in carreira["academia"]["promessas"]:
		var ritmo := 0.10 + float(nivel) * 0.008
		if str(promessa.get("foco", "")) != "":
			ritmo *= 1.25
		if int(promessa["idade"]) <= 17:
			ritmo *= 1.15
		promessa["progresso"] = float(promessa.get("progresso", 0.0)) + ritmo
		while float(promessa["progresso"]) >= 1.0:
			promessa["progresso"] = float(promessa["progresso"]) - 1.0
			if int(promessa["ger"]) < int(promessa["potencial"]):
				promessa["ger"] = int(promessa["ger"]) + 1
				var foco := str(promessa.get("foco", ""))
				if foco != "" and promessa["atributos"].has(foco):
					promessa["atributos"][foco] = clampi(
						int(promessa["atributos"][foco]) + 2, 28, 97)
				promessa["valor"] = GeradorMundo.valor_mercado(
					int(promessa["ger"]), int(promessa["idade"]),
					int(promessa["potencial"]))
				promessa["custoContrato"] = custo_contrato_promessa(promessa)
				resumo.append("Base: %s evoluiu p/ GER %d." % [
					str(promessa["nome"]), int(promessa["ger"])])
	carreira["resumoBaseSemana"] = resumo
	return resumo


## Virada de temporada (já na temporada nova): salários dos
## olheiros, promessas envelhecem (20+ sem promover sai) e fornada.
static func processar_virada(carreira: Dictionary) -> Array:
	reparar(carreira)
	var resumo: Array = []
	var ficam: Array = []
	for olheiro in carreira["olheiros"]:
		var salario := int(olheiro.get("salario", 0))
		if _debitar(carreira, salario):
			ficam.append(olheiro)
		else:
			resumo.append("Olheiro %s pediu demissão: sem orçamento " % \
				str(olheiro["nome"]) + "p/ o salário de %s." %
				_fmt(float(salario)))
			_noticia(carreira, "Olheiro pediu demissão",
				"%s deixou a rede de observação: o clube não tinha " % \
				str(olheiro["nome"]) +
				"orçamento p/ o salário de %s/temporada." %
				_fmt(float(salario)))
			Carreiras.adicionar_evento(carreira, "olheiro_demitido",
				{"nome": str(olheiro["nome"]), "motivo": "salario"})
	carreira["olheiros"] = ficam
	var promessas_ficam: Array = []
	for promessa in carreira["academia"]["promessas"]:
		promessa["idade"] = int(promessa["idade"]) + 1
		if int(promessa["idade"]) >= 20:
			resumo.append("Base: %s fez 20 anos sem promover e foi dispensado." %
				str(promessa["nome"]))
			Carreiras.adicionar_evento(carreira, "dispensa_base",
				{"nome": str(promessa["nome"]), "motivo": "idade"})
		else:
			promessas_ficam.append(promessa)
	carreira["academia"]["promessas"] = promessas_ficam
	gerar_fornada(carreira)
	return resumo
