package br.topsoccer.app.state

import br.topsoccer.app.data.Mundo
import java.time.Instant

/*
 * Estado da carreira (Lote 2: temporada viva).
 * Registro de eventos desde o dia 1 — agora alimentado por resultados,
 * gols, campeões, aposentadorias e viradas (base das estatísticas
 * globais e premiações dos lotes seguintes).
 */

data class Evento(
    val tipo: String,
    val temporada: Int,
    val semana: Int,
    val em: String, // ISO-8601
    val dados: Map<String, String> = emptyMap()
)

data class Carreira(
    var versao: Int,
    val slot: Int,
    val criadoEm: String,
    var atualizadoEm: String,
    var temporada: Int,
    var semana: Int,
    val clubeId: String,
    var orcamento: Int,
    val mundo: Mundo, // mundo próprio da carreira (evolui a cada temporada)
    val eventos: MutableList<Evento> = mutableListOf(),
    // ---- Lote 2 ----
    var seedCarreira: String = "",
    var partidas: MutableList<Partida> = mutableListOf(),
    val stats: MutableMap<String, StatsJogador> = mutableMapOf(),
    var temporadaEncerrada: Boolean = false,
    val campeoes: MutableMap<String, String> = mutableMapOf() // paisId -> clubeId
) {
    fun adicionarEvento(tipo: String, dados: Map<String, String> = emptyMap()) {
        eventos.add(Evento(tipo, temporada, semana, Instant.now().toString(), dados))
    }
}

object Carreiras {

    const val VERSAO_SAVE = 2
    const val TEMPORADA_INICIAL = 2026

    fun criar(mundo: Mundo, clubeId: String, slot: Int): Carreira {
        val clube = mundo.clube(clubeId)
            ?: throw IllegalArgumentException("Clube não encontrado: $clubeId")
        val agora = Instant.now().toString()
        val carreira = Carreira(
            versao = VERSAO_SAVE,
            slot = slot,
            criadoEm = agora,
            atualizadoEm = agora,
            temporada = TEMPORADA_INICIAL,
            semana = 1,
            clubeId = clubeId,
            orcamento = clube.orcamento,
            mundo = mundo,
            seedCarreira = mundo.seed + ":slot" + slot + ":" + clubeId + ":" + agora,
            partidas = Temporada.gerarCalendario(mundo)
        )
        carreira.adicionarEvento(
            "carreira_criada",
            mapOf(
                "clubeId" to clubeId,
                "clubeNome" to clube.nome,
                "temporada" to carreira.temporada.toString()
            )
        )
        return carreira
    }
}
