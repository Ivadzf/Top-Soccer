class_name Carreiras
extends RefCounted

# Estado da carreira (Dictionary serializável em JSON) + registro de
# eventos desde o dia 1 — alimentado por resultados, gols, campeões,
# aposentadorias e viradas (base das estatísticas globais e premiações
# dos lotes seguintes). Portado do Kotlin (Carreira.kt).

const VERSAO_SAVE := 9
const TEMPORADA_INICIAL := 2026


static func agora_iso() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


static func adicionar_evento(carreira: Dictionary, tipo: String, dados: Dictionary = {}) -> void:
	carreira["eventos"].append({
		"tipo": tipo,
		"temporada": carreira["temporada"],
		"semana": carreira["semana"],
		"em": agora_iso(),
		"dados": dados,
	})


static func criar(mundo: Dictionary, clube_id: String, slot: int,
		pack_id: String = Datapacks.ID_PADRAO,
		pack_nome: String = "Padrão do Top Soccer") -> Dictionary:
	var clube := GeradorMundo.clube_do_mundo(mundo, clube_id)
	if clube.is_empty():
		push_error("Clube não encontrado: " + clube_id)
		return {}
	var agora := agora_iso()
	var carreira: Dictionary = {
		"versao": VERSAO_SAVE,
		"slot": slot,
		"criadoEm": agora,
		"atualizadoEm": agora,
		"temporada": TEMPORADA_INICIAL,
		"semana": 1,
		"clubeId": clube_id,
		"packId": pack_id,
		"packNome": pack_nome,
		"orcamento": int(clube["orcamento"]),
		"mundo": mundo,
		"eventos": [],
		"seedCarreira": str(mundo["seed"]) + ":slot" + str(slot) + ":" + clube_id + ":" + agora,
		"partidas": Temporada.gerar_calendario(mundo),
		"stats": {},
		"temporadaEncerrada": false,
		"campeoes": {},
		"escalacao": Gestao.escalacao_padrao(mundo, clube_id),
		"escalacoesSalvas": {},
		"treinos": {},
		"resumoTreinoSemana": [],
		"emprestimos": {},
		"propostasRecebidas": [],
		"observados": [],
		"resumoMercadoSemana": [],
		"mentalidade": "equilibrada",
		"pressao": "media",
		"moral": 0,
		"eventosSemana": [],
		"resumoVidaSemana": [],
		"noticias": [],
		"ultimoPosJogo": {},
		"statsCarreira": {},
		"premiosHistorico": [],
		"coeficientes": {},
		"coeficientesPosAnterior": {},
		"resumoBaseSemana": [],
		"competicoes": [],
		"totalSemanas": 0,
		"calendarioResumo": {},
		"classificacaoAnterior": {},
	}
	Vida.reparar(carreira)
	Mercado.reparar(carreira)
	Premios.reparar(carreira)
	# Lote 8A: copa/continental/supercopa + calendário de 26 semanas
	# (vagas continentais da 1ª temporada pelo coeficiente inicial
	# = força do país, clubes pelo GER médio)
	Competicoes.gerar_temporada(carreira, 1, "forca")
	# Lote 6: 1 olheiro inicial, academia nível 1 com fornada,
	# nível de treinamento pela força do clube
	Estrutura.reparar(carreira)
	Estrutura.gerar_fornada(carreira)
	adicionar_evento(carreira, "carreira_criada", {
		"clubeId": clube_id,
		"clubeNome": str(clube["nome"]),
		"packId": pack_id,
		"packNome": pack_nome,
		"temporada": str(carreira["temporada"]),
	})
	return carreira
