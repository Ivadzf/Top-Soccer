class_name Mercado
extends RefCounted

# Mercado de transferências (Lote 4): busca com filtros + multa
# rescisória (função 6), emprestar os próprios jogadores (função 5),
# vender os próprios, transferências da IA e histórico global de todos
# os times (função 2) a partir do registro de eventos.
#
# Modelo:
# - jogador ganha "multa" (float, milhões; recalculada do valor/idade/
#   potencial) e "aVenda" (bool).
# - carreira["emprestimos"] = {jogadorId: {clubeOrigemId, clubeDestinoId,
#   temporadaRetorno, taxa}} — o jogador joga no destino (clubeId muda),
#   mas continua pertencendo à origem; retorna na virada p/ a temporada
#   de retorno. Emprestado não pode ser vendido nem emprestado de novo.
# - carreira["propostasRecebidas"] = [{id, jogadorId, clubeCompradorId,
#   valor, temporada, semana, expiraSemana}] — propostas da IA pelos
#   jogadores do usuário (principalmente os listados à venda).
# - carreira["observados"] = [jogadorId] (minha lista do mercado).
# - toda movimentação vira evento "transferencia" com nomes gravados
#   (histórico sobrevive a aposentadoria) e tipo compra/venda/ia/multa/
#   emprestimo/retorno_emprestimo/venda_rapida.
# - dinheiro: orçamento do usuário é carreira["orcamento"] (espelhado no
#   clube); clubes da IA usam clube["orcamento"]. Ninguém compra sem
#   dinheiro. Valores de negociação são inteiros (milhões).
#
# Janela: semanas 1–4 (pré-temporada) e 12–15 (meio da temporada de
# 26 semanas do Lote 8A); com a temporada encerrada a janela também
# abre (negociar antes da virada). Fora da janela é só consulta.

const SEMANAS_JANELA_INICIAL := [1, 2, 3, 4]
const SEMANAS_JANELA_MEIO := [12, 13, 14, 15]
const ELENCO_MINIMO := 16
const ELENCO_MAXIMO := 30
const ELENCO_MINIMO_IA := 18
const ELENCO_MAXIMO_IA := 26
const MAX_TRANSFERENCIAS_IA_SEMANA := 8


# ---------- Janela ----------

static func janela_aberta(carreira: Dictionary) -> bool:
	if bool(carreira.get("temporadaEncerrada", false)):
		return true
	var semana := int(carreira.get("semana", 1))
	return SEMANAS_JANELA_INICIAL.has(semana) or SEMANAS_JANELA_MEIO.has(semana)


static func texto_janela(carreira: Dictionary) -> String:
	if bool(carreira.get("temporadaEncerrada", false)):
		return "Janela aberta (fim de temporada)"
	var semana := int(carreira.get("semana", 1))
	if SEMANAS_JANELA_INICIAL.has(semana):
		return "Janela aberta até a semana 4"
	if SEMANAS_JANELA_MEIO.has(semana):
		return "Janela do meio da temporada aberta até a semana 15"
	if semana < 12:
		return "Janela fechada — reabre na semana 12 (só consulta)"
	return "Janela fechada — reabre na próxima temporada (só consulta)"


# ---------- Valores: multa e preço pedido ----------

static func _arredondar1(v: float) -> float:
	return roundf(v * 10.0) / 10.0


## Multa rescisória: pagar = contratar na hora, sem negociação.
## Escala com valor (GER/idade/potencial já estão no valor) e idade:
## jovem promissor tem multa proporcionalmente maior.
static func multa_de(jogador: Dictionary) -> float:
	var idade := int(jogador.get("idade", 25))
	var fator: float
	if idade <= 23:
		fator = 2.2
	elif idade <= 27:
		fator = 1.9
	elif idade <= 30:
		fator = 1.6
	else:
		fator = 1.3
	var margem := maxi(0, int(jogador.get("potencial", 0)) - int(jogador.get("ger", 0)))
	fator += float(margem) * 0.03
	return _arredondar1(maxf(0.2, float(jogador.get("valor", 0.0)) * fator))


## O jogador é titular/peça importante do clube atual? (top 11 por GER)
static func _eh_importante(carreira: Dictionary, jogador: Dictionary) -> bool:
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(jogador["clubeId"]))
	var acima := 0
	for j in elenco:
		if int(j["ger"]) > int(jogador["ger"]):
			acima += 1
	return acima < 11


## Preço que o clube vendedor pede numa negociação normal (< multa).
static func preco_pedido(carreira: Dictionary, jogador: Dictionary) -> float:
	var fator := 1.12
	if _eh_importante(carreira, jogador):
		fator += 0.28
	var margem := int(jogador.get("potencial", 0)) - int(jogador.get("ger", 0))
	if int(jogador.get("idade", 99)) <= 23 and margem >= 6:
		fator += 0.18
	if bool(jogador.get("aVenda", false)):
		fator -= 0.18
	var pedido := float(jogador.get("valor", 0.0)) * fator
	return _arredondar1(minf(pedido, multa_de(jogador) * 0.98))


# ---------- Consultas ----------

static func jogador_por_id(mundo: Dictionary, jogador_id: String) -> Dictionary:
	for j in mundo.get("jogadores", []):
		if str(j["id"]) == jogador_id:
			return j
	return {}


static func emprestimo_de(carreira: Dictionary, jogador_id: String) -> Dictionary:
	return carreira.get("emprestimos", {}).get(jogador_id, {})


static func esta_emprestado(carreira: Dictionary, jogador_id: String) -> bool:
	return not emprestimo_de(carreira, jogador_id).is_empty()


static func orcamento_de(carreira: Dictionary, clube_id: String) -> int:
	if clube_id == str(carreira.get("clubeId", "")):
		return int(carreira.get("orcamento", 0))
	var clube := GeradorMundo.clube_do_mundo(carreira["mundo"], clube_id)
	return int(clube.get("orcamento", 0))


static func _mover_dinheiro(carreira: Dictionary, de_clube_id: String,
		para_clube_id: String, valor: int) -> void:
	# para_clube paga valor a de_clube
	if valor == 0:
		return
	if para_clube_id == str(carreira["clubeId"]):
		carreira["orcamento"] = int(carreira["orcamento"]) - valor
	else:
		var pagante := GeradorMundo.clube_do_mundo(carreira["mundo"], para_clube_id)
		if not pagante.is_empty():
			pagante["orcamento"] = int(pagante["orcamento"]) - valor
	if de_clube_id == str(carreira["clubeId"]):
		carreira["orcamento"] = int(carreira["orcamento"]) + valor
	else:
		var recebedor := GeradorMundo.clube_do_mundo(carreira["mundo"], de_clube_id)
		if not recebedor.is_empty():
			recebedor["orcamento"] = int(recebedor["orcamento"]) + valor
	# espelha o orçamento do usuário no clube dele
	var meu := GeradorMundo.clube_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if not meu.is_empty():
		meu["orcamento"] = int(carreira["orcamento"])


## Busca no mercado (função 6). Filtros opcionais: nome, posicao,
## idadeMax, gerMin, valorMax, paisId, apenasAVenda, apenasObservados,
## ordenacao ("ger"|"valor"|"idade"|"potencial"), limite.
## Não lista o elenco do usuário; emprestados de terceiros aparecem
## (marcados na UI) mas não podem ser negociados.
static func buscar(carreira: Dictionary, filtros: Dictionary = {}) -> Array:
	var nome_busca := str(filtros.get("nome", "")).to_lower().strip_edges()
	var posicao := str(filtros.get("posicao", ""))
	var idade_max := int(filtros.get("idadeMax", 99))
	var ger_min := int(filtros.get("gerMin", 0))
	var valor_max := float(filtros.get("valorMax", 999999.0))
	var pais_id := str(filtros.get("paisId", ""))
	var apenas_a_venda := bool(filtros.get("apenasAVenda", false))
	var apenas_observados := bool(filtros.get("apenasObservados", false))
	var ordenacao := str(filtros.get("ordenacao", "ger"))
	var limite := int(filtros.get("limite", 60))
	var observados: Array = carreira.get("observados", [])
	var pais_do_clube: Dictionary = {}
	if pais_id != "":
		for clube in carreira["mundo"]["clubes"]:
			pais_do_clube[str(clube["id"])] = str(clube["paisId"])

	var lista: Array = []
	for j in carreira["mundo"]["jogadores"]:
		if str(j["clubeId"]) == str(carreira["clubeId"]):
			continue
		if nome_busca != "" and not str(j["nome"]).to_lower().contains(nome_busca):
			continue
		if posicao != "" and str(j["posicao"]) != posicao:
			continue
		if int(j["idade"]) > idade_max or int(j["ger"]) < ger_min:
			continue
		if float(j["valor"]) > valor_max:
			continue
		if pais_id != "" and str(pais_do_clube.get(str(j["clubeId"]), "")) != pais_id:
			continue
		if apenas_a_venda and not bool(j.get("aVenda", false)):
			continue
		if apenas_observados and not observados.has(str(j["id"])):
			continue
		lista.append(j)

	match ordenacao:
		"valor":
			lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				return float(x["valor"]) > float(y["valor"]))
		"idade":
			lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				if int(x["idade"]) != int(y["idade"]):
					return int(x["idade"]) < int(y["idade"])
				return int(x["ger"]) > int(y["ger"]))
		"potencial":
			lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				if int(x["potencial"]) != int(y["potencial"]):
					return int(x["potencial"]) > int(y["potencial"])
				return int(x["ger"]) > int(y["ger"]))
		_:
			lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				if int(x["ger"]) != int(y["ger"]):
					return int(x["ger"]) > int(y["ger"])
				return float(x["valor"]) > float(y["valor"]))
	if lista.size() > limite:
		lista.resize(limite)
	return lista


# ---------- Transferência (execução) ----------

## Move o jogador e o dinheiro, registra o evento e repara a escalação.
## Quem chama já validou janela/orçamento/elenco.
static func executar_transferencia(carreira: Dictionary, jogador: Dictionary,
		para_clube_id: String, valor: int, tipo: String) -> void:
	var de_clube_id := str(jogador["clubeId"])
	var de_clube := GeradorMundo.clube_do_mundo(carreira["mundo"], de_clube_id)
	var para_clube := GeradorMundo.clube_do_mundo(carreira["mundo"], para_clube_id)
	_mover_dinheiro(carreira, de_clube_id, para_clube_id, valor)
	jogador["clubeId"] = para_clube_id
	jogador["aVenda"] = false
	jogador["multa"] = multa_de(jogador)
	if de_clube_id == str(carreira["clubeId"]):
		carreira.get("treinos", {}).erase(str(jogador["id"]))
		# propostas pendentes por quem saiu perdem o sentido
		var restantes: Array = []
		for proposta in carreira.get("propostasRecebidas", []):
			if str(proposta["jogadorId"]) != str(jogador["id"]):
				restantes.append(proposta)
		carreira["propostasRecebidas"] = restantes
	Carreiras.adicionar_evento(carreira, "transferencia", {
		"jogadorId": str(jogador["id"]),
		"jogadorNome": str(jogador["nome"]),
		"posicao": str(jogador["posicao"]),
		"deClubeId": de_clube_id,
		"deClubeNome": str(de_clube.get("nome", de_clube_id)),
		"paraClubeId": para_clube_id,
		"paraClubeNome": str(para_clube.get("nome", para_clube_id)),
		"valor": str(valor),
		"tipo": tipo,
	})
	Gestao.reparar(carreira)


static func _erro(mensagem: String) -> Dictionary:
	return {"status": "erro", "mensagem": mensagem}


static func _validar_compra(carreira: Dictionary, jogador: Dictionary,
		valor: int) -> String:
	if jogador.is_empty():
		return "Jogador não encontrado."
	if not janela_aberta(carreira):
		return "Janela fechada: " + texto_janela(carreira).to_lower() + "."
	if str(jogador["clubeId"]) == str(carreira["clubeId"]):
		return "Ele já é do seu clube."
	if esta_emprestado(carreira, str(jogador["id"])):
		return "Jogador emprestado não pode ser negociado."
	if valor <= 0:
		return "Oferta inválida."
	if valor > int(carreira["orcamento"]):
		return "Orçamento insuficiente (%s)." % _fmt(float(carreira["orcamento"]))
	var meu_elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if meu_elenco.size() >= ELENCO_MAXIMO:
		return "Elenco cheio (máx. %d). Venda ou empreste alguém antes." % ELENCO_MAXIMO
	var elenco_vendedor := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(jogador["clubeId"]))
	if elenco_vendedor.size() <= ELENCO_MINIMO_IA:
		return "O clube vendedor não pode ficar com menos de %d jogadores." % ELENCO_MINIMO_IA
	return ""


static func _fmt(milhoes: float) -> String:
	if milhoes >= 100.0:
		return "%d mi" % int(roundf(milhoes))
	return "" + ("%.1f" % milhoes).replace(".", ",") + " mi"


## Proposta de compra do usuário. Retorna {status, mensagem, ...}:
## aceita (já executou), contraproposta (com "contraproposta"),
## recusada ou erro. Pagar a multa é caminho separado (pagar_multa).
static func propor_compra(carreira: Dictionary, jogador_id: String,
		oferta: int) -> Dictionary:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	var problema := _validar_compra(carreira, jogador, oferta)
	if problema != "":
		return _erro(problema)
	var multa := multa_de(jogador)
	if float(oferta) >= multa:
		executar_transferencia(carreira, jogador, str(carreira["clubeId"]),
			int(ceilf(multa)), "multa")
		return {"status": "aceita", "valor": int(ceilf(multa)),
			"mensagem": "Multa paga: %s é seu!" % str(jogador["nome"])}
	var pedido := preco_pedido(carreira, jogador)
	if float(oferta) >= pedido:
		executar_transferencia(carreira, jogador, str(carreira["clubeId"]),
			oferta, "compra")
		return {"status": "aceita", "valor": oferta,
			"mensagem": "Proposta aceita: %s contratado por %s!" % [
				str(jogador["nome"]), _fmt(float(oferta))]}
	if float(oferta) >= pedido * 0.78:
		var contra := maxi(oferta + 1,
			int(ceilf((float(oferta) + pedido) / 2.0)))
		contra = mini(contra, int(ceilf(multa)))
		return {"status": "contraproposta", "contraproposta": contra,
			"mensagem": "O clube pede %s por %s." % [
				_fmt(float(contra)), str(jogador["nome"])]}
	return {"status": "recusada",
		"mensagem": "Proposta recusada: muito abaixo do que o clube pede por %s (multa de %s)." % [
			str(jogador["nome"]), _fmt(multa)]}


## Fecha a compra no valor combinado (aceite de contraproposta):
## sem nova rodada de negociação, só valida janela/orçamento/elenco.
static func fechar_compra(carreira: Dictionary, jogador_id: String,
		valor: int) -> Dictionary:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	var problema := _validar_compra(carreira, jogador, valor)
	if problema != "":
		return _erro(problema)
	executar_transferencia(carreira, jogador, str(carreira["clubeId"]),
		valor, "compra")
	return {"status": "aceita", "valor": valor,
		"mensagem": "Negócio fechado: %s contratado por %s!" % [
			str(jogador["nome"]), _fmt(float(valor))]}


## Pagar a multa rescisória: contratação direta, sem negociação.
static func pagar_multa(carreira: Dictionary, jogador_id: String) -> Dictionary:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	if jogador.is_empty():
		return _erro("Jogador não encontrado.")
	var valor := int(ceilf(multa_de(jogador)))
	var problema := _validar_compra(carreira, jogador, valor)
	if problema != "":
		return _erro(problema)
	executar_transferencia(carreira, jogador, str(carreira["clubeId"]),
		valor, "multa")
	return {"status": "aceita", "valor": valor,
		"mensagem": "Multa de %s paga: %s é seu!" % [
			_fmt(float(valor)), str(jogador["nome"])]}


# ---------- Vender os próprios ----------

## Liga/desliga "à venda". Retorna "" se ok, ou o motivo.
static func alternar_a_venda(carreira: Dictionary, jogador_id: String) -> String:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	if jogador.is_empty() or str(jogador["clubeId"]) != str(carreira["clubeId"]):
		return "Jogador não está no seu elenco."
	if esta_emprestado(carreira, jogador_id):
		return "Jogador emprestado não pode ser vendido."
	jogador["aVenda"] = not bool(jogador.get("aVenda", false))
	Carreiras.adicionar_evento(carreira,
		"listado_venda" if bool(jogador["aVenda"]) else "retirado_venda",
		{"jogadorId": jogador_id})
	return ""


## Melhor oferta instantânea da IA pelo seu jogador (venda rápida).
## Determinística por semana: {clubeId, clubeNome, valor} ou {}.
static func oferta_venda_rapida(carreira: Dictionary,
		jogador: Dictionary) -> Dictionary:
	if jogador.is_empty() or str(jogador["clubeId"]) != str(carreira["clubeId"]):
		return {}
	if esta_emprestado(carreira, str(jogador["id"])):
		return {}
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) + ":vendarapida:" +
		str(carreira["temporada"]) + ":" + str(carreira["semana"]) + ":" +
		str(jogador["id"]))
	var melhor: Dictionary = {}
	for clube in carreira["mundo"]["clubes"]:
		if str(clube["id"]) == str(carreira["clubeId"]):
			continue
		var elenco := GeradorMundo.elenco_do_mundo(carreira["mundo"], str(clube["id"]))
		if elenco.size() >= ELENCO_MAXIMO_IA:
			continue
		# interesse: precisa da posição ou o jogador é forte p/ o clube
		var melhor_posicao := 0
		for j in elenco:
			if str(j["posicao"]) == str(jogador["posicao"]):
				melhor_posicao = maxi(melhor_posicao, int(j["ger"]))
		var interesse := int(jogador["ger"]) - melhor_posicao
		if interesse < -4 and rng.proximo_double() < 0.7:
			continue
		var valor := int(roundf(float(jogador["valor"]) *
			(0.82 + rng.proximo_double() * 0.23) +
			float(maxi(0, interesse)) * 0.4))
		valor = maxi(1, mini(valor, int(clube["orcamento"])))
		if valor > int(melhor.get("valor", 0)):
			melhor = {"clubeId": str(clube["id"]),
				"clubeNome": str(clube["nome"]), "valor": valor}
	return melhor


static func vender_rapido(carreira: Dictionary, jogador_id: String) -> Dictionary:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	if jogador.is_empty() or str(jogador["clubeId"]) != str(carreira["clubeId"]):
		return _erro("Jogador não está no seu elenco.")
	if not janela_aberta(carreira):
		return _erro("Janela fechada: " + texto_janela(carreira).to_lower() + ".")
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if elenco.size() <= ELENCO_MINIMO:
		return _erro("Elenco no mínimo (%d): não dá p/ vender." % ELENCO_MINIMO)
	var oferta := oferta_venda_rapida(carreira, jogador)
	if oferta.is_empty():
		return _erro("Nenhum clube fez oferta agora.")
	executar_transferencia(carreira, jogador, str(oferta["clubeId"]),
		int(oferta["valor"]), "venda_rapida")
	return {"status": "aceita", "valor": int(oferta["valor"]),
		"mensagem": "%s vendido ao %s por %s." % [
			str(jogador["nome"]), str(oferta["clubeNome"]),
			_fmt(float(oferta["valor"]))]}


# ---------- Empréstimos (função 5) ----------

static func taxa_emprestimo(jogador: Dictionary, temporadas: int) -> int:
	return maxi(1, int(ceilf(float(jogador.get("valor", 0.0)) * 0.09 *
		float(temporadas))))


## Clubes interessados em receber seu jogador emprestado (top 6 por
## necessidade na posição + orçamento), com taxa sugerida/temporada.
static func interessados_emprestimo(carreira: Dictionary,
		jogador: Dictionary) -> Array:
	var lista: Array = []
	for clube in carreira["mundo"]["clubes"]:
		if str(clube["id"]) == str(jogador["clubeId"]):
			continue
		var elenco := GeradorMundo.elenco_do_mundo(carreira["mundo"], str(clube["id"]))
		if elenco.size() >= ELENCO_MAXIMO_IA:
			continue
		var melhor_posicao := 0
		for j in elenco:
			if str(j["posicao"]) == str(jogador["posicao"]):
				melhor_posicao = maxi(melhor_posicao, int(j["ger"]))
		var necessidade := int(jogador["ger"]) - melhor_posicao
		lista.append({
			"clubeId": str(clube["id"]), "clubeNome": str(clube["nome"]),
			"paisId": str(clube["paisId"]),
			"necessidade": necessidade,
			"orcamento": int(clube["orcamento"]),
			"taxaPorTemporada": taxa_emprestimo(jogador, 1),
		})
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["necessidade"]) != int(y["necessidade"]):
			return int(x["necessidade"]) > int(y["necessidade"])
		return int(x["orcamento"]) > int(y["orcamento"]))
	if lista.size() > 6:
		lista.resize(6)
	return lista


## Empresta do clube atual p/ o destino por 1–2 temporadas; o destino
## paga a taxa à origem. Retorna "" se ok, ou o motivo.
static func emprestar(carreira: Dictionary, jogador_id: String,
		destino_id: String, temporadas: int, taxa: int) -> String:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	if jogador.is_empty():
		return "Jogador não encontrado."
	if not janela_aberta(carreira):
		return "Janela fechada: " + texto_janela(carreira).to_lower() + "."
	if esta_emprestado(carreira, jogador_id):
		return "Jogador já está emprestado."
	if temporadas < 1 or temporadas > 2:
		return "Empréstimo é de 1 ou 2 temporadas."
	var origem_id := str(jogador["clubeId"])
	if destino_id == origem_id:
		return "Destino é o clube atual."
	var destino := GeradorMundo.clube_do_mundo(carreira["mundo"], destino_id)
	if destino.is_empty():
		return "Clube destino não encontrado."
	if taxa > orcamento_de(carreira, destino_id):
		return "O destino não tem orçamento p/ a taxa."
	var elenco_origem := GeradorMundo.elenco_do_mundo(carreira["mundo"], origem_id)
	var minimo := ELENCO_MINIMO if origem_id == str(carreira["clubeId"]) \
		else ELENCO_MINIMO_IA
	if elenco_origem.size() <= minimo:
		return "Elenco da origem no mínimo: não dá p/ emprestar."
	var elenco_destino := GeradorMundo.elenco_do_mundo(carreira["mundo"], destino_id)
	var maximo := ELENCO_MAXIMO if destino_id == str(carreira["clubeId"]) \
		else ELENCO_MAXIMO_IA
	if elenco_destino.size() >= maximo:
		return "Elenco do destino cheio."
	_mover_dinheiro(carreira, origem_id, destino_id, taxa)
	carreira["emprestimos"][jogador_id] = {
		"clubeOrigemId": origem_id,
		"clubeDestinoId": destino_id,
		"temporadaRetorno": int(carreira["temporada"]) + temporadas,
		"taxa": taxa,
	}
	jogador["clubeId"] = destino_id
	jogador["aVenda"] = false
	if origem_id == str(carreira["clubeId"]):
		carreira.get("treinos", {}).erase(jogador_id)
	var origem := GeradorMundo.clube_do_mundo(carreira["mundo"], origem_id)
	Carreiras.adicionar_evento(carreira, "transferencia", {
		"jogadorId": jogador_id,
		"jogadorNome": str(jogador["nome"]),
		"posicao": str(jogador["posicao"]),
		"deClubeId": origem_id,
		"deClubeNome": str(origem.get("nome", origem_id)),
		"paraClubeId": destino_id,
		"paraClubeNome": str(destino.get("nome", destino_id)),
		"valor": str(taxa),
		"tipo": "emprestimo",
		"temporadas": str(temporadas),
	})
	Gestao.reparar(carreira)
	return ""


## Pedir um jogador emprestado p/ o seu clube (1 temporada).
static func pedir_emprestimo(carreira: Dictionary, jogador_id: String) -> Dictionary:
	var jogador := jogador_por_id(carreira["mundo"], jogador_id)
	if jogador.is_empty():
		return _erro("Jogador não encontrado.")
	if str(jogador["clubeId"]) == str(carreira["clubeId"]):
		return _erro("Ele já é do seu clube.")
	# clube não empresta peça importante em alta (salvo se listado)
	if _eh_importante(carreira, jogador) and not bool(jogador.get("aVenda", false)) \
			and int(jogador["idade"]) >= 24:
		return _erro("O clube não quer emprestar %s: é peça importante lá." %
			str(jogador["nome"]))
	var taxa := taxa_emprestimo(jogador, 1)
	var problema := emprestar(carreira, jogador_id,
		str(carreira["clubeId"]), 1, taxa)
	if problema != "":
		return _erro(problema)
	return {"status": "aceita", "valor": taxa,
		"mensagem": "%s chega emprestado por 1 temporada (taxa de %s)." % [
			str(jogador["nome"]), _fmt(float(taxa))]}


## Retornos de empréstimo na virada (chamado já na temporada nova).
## Retorna linhas de resumo p/ o usuário.
static func processar_retornos(carreira: Dictionary) -> Array:
	var resumo: Array = []
	for jogador_id in carreira.get("emprestimos", {}).keys():
		var emp: Dictionary = carreira["emprestimos"][jogador_id]
		if int(emp.get("temporadaRetorno", 0)) > int(carreira["temporada"]):
			continue
		var jogador := jogador_por_id(carreira["mundo"], str(jogador_id))
		carreira["emprestimos"].erase(jogador_id)
		if jogador.is_empty():
			continue # aposentou durante o empréstimo
		var destino_id := str(jogador["clubeId"])
		var origem_id := str(emp["clubeOrigemId"])
		jogador["clubeId"] = origem_id
		var origem := GeradorMundo.clube_do_mundo(carreira["mundo"], origem_id)
		var destino := GeradorMundo.clube_do_mundo(carreira["mundo"], destino_id)
		Carreiras.adicionar_evento(carreira, "transferencia", {
			"jogadorId": str(jogador_id),
			"jogadorNome": str(jogador["nome"]),
			"posicao": str(jogador["posicao"]),
			"deClubeId": destino_id,
			"deClubeNome": str(destino.get("nome", destino_id)),
			"paraClubeId": origem_id,
			"paraClubeNome": str(origem.get("nome", origem_id)),
			"valor": "0",
			"tipo": "retorno_emprestimo",
		})
		if origem_id == str(carreira["clubeId"]):
			resumo.append("↩ %s voltou de empréstimo do %s." % [
				str(jogador["nome"]), str(destino.get("nome", destino_id))])
		elif destino_id == str(carreira["clubeId"]):
			resumo.append("↩ %s voltou ao %s (fim do empréstimo)." % [
				str(jogador["nome"]), str(origem.get("nome", origem_id))])
	Gestao.reparar(carreira)
	return resumo


# ---------- Propostas recebidas ----------

static func aceitar_proposta(carreira: Dictionary, proposta_id: String) -> Dictionary:
	var proposta: Dictionary = {}
	for p in carreira.get("propostasRecebidas", []):
		if str(p["id"]) == proposta_id:
			proposta = p
	if proposta.is_empty():
		return _erro("Proposta não encontrada (pode ter expirado).")
	if not janela_aberta(carreira):
		return _erro("Janela fechada: " + texto_janela(carreira).to_lower() + ".")
	var jogador := jogador_por_id(carreira["mundo"], str(proposta["jogadorId"]))
	if jogador.is_empty() or str(jogador["clubeId"]) != str(carreira["clubeId"]):
		return _erro("Jogador não está mais no seu elenco.")
	if esta_emprestado(carreira, str(jogador["id"])):
		return _erro("Jogador emprestado não pode ser vendido.")
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if elenco.size() <= ELENCO_MINIMO:
		return _erro("Elenco no mínimo (%d): não dá p/ vender." % ELENCO_MINIMO)
	var comprador_id := str(proposta["clubeCompradorId"])
	var valor := int(proposta["valor"])
	if valor > orcamento_de(carreira, comprador_id):
		return _erro("O comprador não tem mais orçamento p/ essa proposta.")
	var comprador := GeradorMundo.clube_do_mundo(carreira["mundo"], comprador_id)
	executar_transferencia(carreira, jogador, comprador_id, valor, "venda")
	return {"status": "aceita", "valor": valor,
		"mensagem": "%s vendido ao %s por %s." % [
			str(jogador["nome"]), str(comprador.get("nome", comprador_id)),
			_fmt(float(valor))]}


static func recusar_proposta(carreira: Dictionary, proposta_id: String) -> bool:
	var restantes: Array = []
	var achou := false
	for p in carreira.get("propostasRecebidas", []):
		if str(p["id"]) == proposta_id:
			achou = true
		else:
			restantes.append(p)
	carreira["propostasRecebidas"] = restantes
	return achou


# ---------- Negociar a venda (Lote 6, fotos do Davi) ----------
#
# Ao receber proposta, além de aceitar/recusar dá p/ contrapropor
# pedindo mais, em passos de valor, com as CHANCES % de aceite
# mostradas (verde/amarelo/vermelho): pedir o valor da proposta é
# 100%, cada ~1% a mais derruba ~7,6 pontos de chance (nas fotos:
# +4,6% → 65%, +18% → 0%). Se o clube recusar a contraproposta, a
# proposta cai. Mesmo espírito na compra: chances_compra estima a
# chance da sua oferta antes de propor.

## Passo de negociação (milhões) p/ um valor de proposta.
static func passo_negociacao(valor: int) -> int:
	return maxi(1, int(roundf(float(valor) * 0.02)))


static func proposta_por_id(carreira: Dictionary,
		proposta_id: String) -> Dictionary:
	for p in carreira.get("propostasRecebidas", []):
		if str(p["id"]) == proposta_id:
			return p
	return {}


## Chances % (0–100) de o comprador aceitar o valor pedido.
static func chances_contraproposta(carreira: Dictionary,
		proposta: Dictionary, valor_pedido: int) -> int:
	if proposta.is_empty() or valor_pedido <= 0:
		return 0
	var oferta := int(proposta.get("valor", 0))
	if valor_pedido <= oferta:
		return 100
	if valor_pedido > orcamento_de(carreira,
			str(proposta.get("clubeCompradorId", ""))):
		return 0
	var jogador := jogador_por_id(carreira["mundo"],
		str(proposta.get("jogadorId", "")))
	var razao := float(valor_pedido) / float(maxi(1, oferta))
	var chance := 100.0 - (razao - 1.0) * 760.0
	if not jogador.is_empty():
		# peça importante/jovem promissor: comprador estica um pouco
		if _eh_importante(carreira, jogador):
			chance += 8.0
		if int(jogador.get("idade", 99)) <= 23 and \
				int(jogador.get("potencial", 0)) - int(jogador.get("ger", 0)) >= 6:
			chance += 6.0
		if bool(jogador.get("aVenda", false)):
			chance -= 6.0
	return clampi(int(roundf(chance)), 0, 100)


## Contrapropõe pedindo valor_pedido pela proposta recebida.
## Aceita: vende no valor pedido. Recusada: a proposta cai.
## Retorna {status: aceita|recusada|erro, mensagem, chances}.
static func contrapropor_venda(carreira: Dictionary, proposta_id: String,
		valor_pedido: int) -> Dictionary:
	var proposta := proposta_por_id(carreira, proposta_id)
	if proposta.is_empty():
		return _erro("Proposta não encontrada (pode ter expirado).")
	if not janela_aberta(carreira):
		return _erro("Janela fechada: " + texto_janela(carreira).to_lower() + ".")
	var jogador := jogador_por_id(carreira["mundo"], str(proposta["jogadorId"]))
	if jogador.is_empty() or str(jogador["clubeId"]) != str(carreira["clubeId"]):
		return _erro("Jogador não está mais no seu elenco.")
	if esta_emprestado(carreira, str(jogador["id"])):
		return _erro("Jogador emprestado não pode ser vendido.")
	var elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if elenco.size() <= ELENCO_MINIMO:
		return _erro("Elenco no mínimo (%d): não dá p/ vender." % ELENCO_MINIMO)
	if valor_pedido <= int(proposta["valor"]):
		return aceitar_proposta(carreira, proposta_id)
	var comprador_id := str(proposta["clubeCompradorId"])
	var comprador := GeradorMundo.clube_do_mundo(carreira["mundo"], comprador_id)
	var chances := chances_contraproposta(carreira, proposta, valor_pedido)
	var tentativas := int(proposta.get("tentativas", 0)) + 1
	proposta["tentativas"] = tentativas
	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) +
		":negociar-venda:" + proposta_id + ":" + str(valor_pedido) +
		":" + str(tentativas))
	if rng.proximo_double() * 100.0 < float(chances):
		executar_transferencia(carreira, jogador, comprador_id,
			valor_pedido, "venda_negociada")
		return {"status": "aceita", "valor": valor_pedido,
			"chances": chances,
			"mensagem": "Negociação fechada: %s vendido ao %s por %s (chances eram %d%%)." % [
				str(jogador["nome"]), str(comprador.get("nome", comprador_id)),
				_fmt(float(valor_pedido)), chances]}
	recusar_proposta(carreira, proposta_id)
	Carreiras.adicionar_evento(carreira, "negociacao_recusada", {
		"jogadorId": str(jogador["id"]),
		"clubeCompradorId": comprador_id,
		"valorPedido": str(valor_pedido),
		"chances": str(chances),
	})
	return {"status": "recusada", "chances": chances,
		"mensagem": "O %s recusou os %s pedidos por %s (chances de %d%%) e retirou a proposta." % [
			str(comprador.get("nome", comprador_id)),
			_fmt(float(valor_pedido)), str(jogador["nome"]), chances]}


## Chances % estimadas da sua oferta de compra (p/ mostrar na ficha
## antes de propor; a decisão segue as faixas de propor_compra).
static func chances_compra(carreira: Dictionary, jogador: Dictionary,
		oferta: int) -> int:
	if jogador.is_empty() or oferta <= 0:
		return 0
	if float(oferta) >= multa_de(jogador):
		return 100
	var pedido := preco_pedido(carreira, jogador)
	if float(oferta) >= pedido:
		return 100
	var razao := float(oferta) / maxf(0.1, pedido)
	if razao >= 0.78:
		return clampi(int(roundf(45.0 + (razao - 0.78) * 250.0)), 45, 99)
	return clampi(int(roundf(razao * 45.0)), 0, 44)


# ---------- Semana do mercado: IA transfere + propostas ----------

## Chamado ao jogar a rodada (antes das partidas, p/ reforço já jogar).
## Fora da janela só expira propostas. Retorna resumo p/ resultados.
static func processar_semana(carreira: Dictionary) -> Array:
	reparar(carreira)
	var resumo: Array = []
	# propostas expiradas somem
	var vigentes: Array = []
	for p in carreira["propostasRecebidas"]:
		if int(p["temporada"]) == int(carreira["temporada"]) and \
				int(carreira["semana"]) <= int(p["expiraSemana"]):
			vigentes.append(p)
	carreira["propostasRecebidas"] = vigentes
	if not janela_aberta(carreira):
		carreira["resumoMercadoSemana"] = resumo
		return resumo

	var rng := GeradorMundo.Rng.new(str(carreira["seedCarreira"]) + ":mercado:t" +
		str(carreira["temporada"]) + ":s" + str(carreira["semana"]))
	resumo.append_array(_transferencias_ia(carreira, rng))
	resumo.append_array(_gerar_propostas(carreira, rng))
	carreira["resumoMercadoSemana"] = resumo
	return resumo


static func _transferencias_ia(carreira: Dictionary,
		rng: GeradorMundo.Rng) -> Array:
	var resumo: Array = []
	var clubes: Array = carreira["mundo"]["clubes"]
	var feitas := 0
	var movidos: Dictionary = {} # ninguém muda de clube 2x na mesma semana
	for tentativa in 60:
		if feitas >= MAX_TRANSFERENCIAS_IA_SEMANA:
			break
		var comprador: Dictionary = clubes[rng.proximo_int(clubes.size())]
		if str(comprador["id"]) == str(carreira["clubeId"]):
			continue
		if int(comprador["orcamento"]) < 4:
			continue
		var elenco_comprador := GeradorMundo.elenco_do_mundo(
			carreira["mundo"], str(comprador["id"]))
		if elenco_comprador.size() >= ELENCO_MAXIMO_IA:
			continue
		# posição mais fraca do comprador (melhor GER por posição)
		var posicao_alvo := ""
		var pior_melhor := 999
		for posicao in GeradorMundo.POSICOES:
			var melhor := 0
			for j in elenco_comprador:
				if str(j["posicao"]) == posicao:
					melhor = maxi(melhor, int(j["ger"]))
			if melhor < pior_melhor:
				pior_melhor = melhor
				posicao_alvo = str(posicao)
		# alvo: reforço de verdade ou jovem com potencial, pagável
		var candidatos: Array = []
		for j in carreira["mundo"]["jogadores"]:
			if str(j["posicao"]) != posicao_alvo:
				continue
			if str(j["clubeId"]) == str(comprador["id"]) or \
					str(j["clubeId"]) == str(carreira["clubeId"]):
				continue
			if esta_emprestado(carreira, str(j["id"])) or movidos.has(str(j["id"])):
				continue
			var reforco := int(j["ger"]) - pior_melhor
			var jovem_promissor := int(j["idade"]) <= 22 and \
				int(j["potencial"]) - int(j["ger"]) >= 7
			if reforco < 1 and not jovem_promissor:
				continue
			var pedido := preco_pedido(carreira, j)
			if pedido > float(comprador["orcamento"]) * 0.55:
				continue
			candidatos.append({"jogador": j, "pedido": pedido,
				"nota": float(reforco) * 2.0 - pedido * 0.05 +
					rng.proximo_double() * 3.0})
		if candidatos.is_empty():
			continue
		candidatos.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return float(x["nota"]) > float(y["nota"]))
		var alvo: Dictionary = candidatos[0]["jogador"]
		var elenco_vendedor := GeradorMundo.elenco_do_mundo(
			carreira["mundo"], str(alvo["clubeId"]))
		if elenco_vendedor.size() <= ELENCO_MINIMO_IA:
			continue
		var preco := maxi(1, int(roundf(float(candidatos[0]["pedido"]) *
			(0.95 + rng.proximo_double() * 0.13))))
		preco = mini(preco, int(comprador["orcamento"]))
		var vendedor := GeradorMundo.clube_do_mundo(
			carreira["mundo"], str(alvo["clubeId"]))
		executar_transferencia(carreira, alvo, str(comprador["id"]), preco, "ia")
		movidos[str(alvo["id"])] = true
		feitas += 1
		if preco >= 15 or str(vendedor.get("paisId", "")) == \
				str(GeradorMundo.clube_do_mundo(carreira["mundo"],
					str(carreira["clubeId"])).get("paisId", "")):
			resumo.append("%s: %s → %s (%s)" % [
				str(alvo["nome"]), str(vendedor.get("nome", "?")),
				str(comprador["nome"]), _fmt(float(preco))])
	return resumo


static func _gerar_propostas(carreira: Dictionary,
		rng: GeradorMundo.Rng) -> Array:
	var resumo: Array = []
	var meu_elenco := GeradorMundo.elenco_do_mundo(
		carreira["mundo"], str(carreira["clubeId"]))
	if meu_elenco.size() <= ELENCO_MINIMO:
		return resumo
	var ja_tem_proposta: Dictionary = {}
	for p in carreira["propostasRecebidas"]:
		ja_tem_proposta[str(p["jogadorId"])] = true

	var alvos: Array = []
	for j in meu_elenco:
		if esta_emprestado(carreira, str(j["id"])) or \
				ja_tem_proposta.has(str(j["id"])):
			continue
		if bool(j.get("aVenda", false)):
			if rng.proximo_double() < 0.65:
				alvos.append(j)
	# interesse espontâneo por um destaque, de vez em quando
	if rng.proximo_double() < 0.30:
		var ordenado := meu_elenco.duplicate()
		ordenado.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return int(x["ger"]) > int(y["ger"]))
		for j in ordenado:
			if not esta_emprestado(carreira, str(j["id"])) and \
					not ja_tem_proposta.has(str(j["id"])) and \
					not alvos.has(j):
				alvos.append(j)
				break

	for jogador in alvos:
		if carreira["propostasRecebidas"].size() >= 4:
			break
		var oferta := oferta_venda_rapida(carreira, jogador)
		if oferta.is_empty():
			continue
		var fator := 1.05 + rng.proximo_double() * 0.30
		var valor := maxi(1, int(roundf(float(oferta["valor"]) * fator)))
		valor = mini(valor, orcamento_de(carreira, str(oferta["clubeId"])))
		if valor <= 0:
			continue
		carreira["propostasRecebidas"].append({
			"id": "prop-" + str(carreira["temporada"]) + "-" +
				str(carreira["semana"]) + "-" + str(jogador["id"]),
			"jogadorId": str(jogador["id"]),
			"clubeCompradorId": str(oferta["clubeId"]),
			"valor": valor,
			"temporada": int(carreira["temporada"]),
			"semana": int(carreira["semana"]),
			"expiraSemana": int(carreira["semana"]) + 2,
		})
		resumo.append("Proposta do %s por %s: %s (responda em Propostas e histórico)" % [
			str(oferta["clubeNome"]), str(jogador["nome"]), _fmt(float(valor))])
	return resumo


# ---------- Histórico global (função 2) ----------

## Transferências registradas nos eventos. filtro: "todas" | "meu".
## temporada 0 = todas. Mais recentes primeiro.
static func historico(carreira: Dictionary, filtro: String = "todas",
		temporada: int = 0) -> Array:
	var lista: Array = []
	for e in carreira.get("eventos", []):
		if str(e.get("tipo", "")) != "transferencia":
			continue
		if temporada > 0 and int(e["temporada"]) != temporada:
			continue
		var dados: Dictionary = e.get("dados", {})
		if filtro == "meu" and str(dados.get("deClubeId", "")) != \
				str(carreira["clubeId"]) and str(dados.get("paraClubeId", "")) != \
				str(carreira["clubeId"]):
			continue
		lista.append({
			"temporada": int(e["temporada"]),
			"semana": int(e["semana"]),
			"jogadorId": str(dados.get("jogadorId", "")),
			"jogadorNome": str(dados.get("jogadorNome", "?")),
			"posicao": str(dados.get("posicao", "")),
			"deClubeId": str(dados.get("deClubeId", "")),
			"deClubeNome": str(dados.get("deClubeNome", "?")),
			"paraClubeId": str(dados.get("paraClubeId", "")),
			"paraClubeNome": str(dados.get("paraClubeNome", "?")),
			"valor": float(dados.get("valor", "0")),
			"tipo": str(dados.get("tipo", "")),
		})
	lista.reverse()
	return lista


static func temporadas_com_transferencias(carreira: Dictionary) -> Array:
	var vistas: Dictionary = {}
	for e in carreira.get("eventos", []):
		if str(e.get("tipo", "")) == "transferencia":
			vistas[int(e["temporada"])] = true
	var lista: Array = vistas.keys()
	lista.sort()
	lista.reverse()
	return lista


## Entradas/saídas/saldo por clube na temporada (só quem movimentou).
## Empréstimo conta a taxa; retorno conta 0 (só movimentação).
static func resumo_por_clube(carreira: Dictionary, temporada: int) -> Array:
	var por_clube: Dictionary = {}
	for item in historico(carreira, "todas", temporada):
		for lado in ["de", "para"]:
			var clube_id := str(item[lado + "ClubeId"])
			if not por_clube.has(clube_id):
				por_clube[clube_id] = {
					"clubeId": clube_id,
					"clubeNome": str(item[lado + "ClubeNome"]),
					"entradas": 0, "saidas": 0,
					"gasto": 0.0, "recebido": 0.0,
				}
		var de: Dictionary = por_clube[str(item["deClubeId"])]
		var para: Dictionary = por_clube[str(item["paraClubeId"])]
		de["saidas"] = int(de["saidas"]) + 1
		de["recebido"] = float(de["recebido"]) + float(item["valor"])
		para["entradas"] = int(para["entradas"]) + 1
		para["gasto"] = float(para["gasto"]) + float(item["valor"])
	var lista: Array = []
	for clube_id in por_clube:
		var linha: Dictionary = por_clube[clube_id]
		linha["saldo"] = float(linha["recebido"]) - float(linha["gasto"])
		lista.append(linha)
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if float(x["saldo"]) != float(y["saldo"]):
			return float(x["saldo"]) > float(y["saldo"])
		return str(x["clubeNome"]) < str(y["clubeNome"]))
	return lista


# ---------- Integridade / migração ----------

## Garante campos do Lote 4 (migração v3->v4, nova carreira).
static func reparar(carreira: Dictionary) -> void:
	if not carreira.has("emprestimos") or \
			typeof(carreira["emprestimos"]) != TYPE_DICTIONARY:
		carreira["emprestimos"] = {}
	if not carreira.has("propostasRecebidas") or \
			typeof(carreira["propostasRecebidas"]) != TYPE_ARRAY:
		carreira["propostasRecebidas"] = []
	if not carreira.has("observados") or \
			typeof(carreira["observados"]) != TYPE_ARRAY:
		carreira["observados"] = []
	if not carreira.has("resumoMercadoSemana"):
		carreira["resumoMercadoSemana"] = []
	for j in carreira.get("mundo", {}).get("jogadores", []):
		if not j.has("aVenda"):
			j["aVenda"] = false
		j["multa"] = multa_de(j)
	# empréstimos/propostas de jogadores que sumiram (aposentadoria)
	for jogador_id in carreira["emprestimos"].keys():
		if jogador_por_id(carreira["mundo"], str(jogador_id)).is_empty():
			carreira["emprestimos"].erase(jogador_id)
	var propostas_validas: Array = []
	for p in carreira["propostasRecebidas"]:
		if not jogador_por_id(carreira["mundo"], str(p.get("jogadorId", ""))).is_empty():
			propostas_validas.append(p)
	carreira["propostasRecebidas"] = propostas_validas
