package br.topsoccer.app.state

import br.topsoccer.app.data.Mundo
import java.time.Instant

/*
 * Estado da carreira (Lote 1).
 * Registro de eventos desde o dia 1: neste lote só a criação da
 * carreira, mas a estrutura já é a que os próximos lotes vão alimentar
 * (transferências, gols, prêmios, coeficientes).
 */

data class Evento(
    val tipo: String,
    val temporada: Int,
    val semana: Int,
    val em: String, // ISO-8601
    val dados: Map<String, String> = emptyMap()
)

data class Carreira(
    val versao: Int,
    val slot: Int,
    val criadoEm: String,
    var atualizadoEm: String,
    var temporada: Int,
    var semana: Int,
    val clubeId: String,
    var orcamento: Int,
    val mundo: Mundo, // mundo próprio da carreira (evolui nos próximos lotes)
    val eventos: MutableList<Evento> = mutableListOf()
) {
    fun adicionarEvento(tipo: String, dados: Map<String, String> = emptyMap()) {
        eventos.add(Evento(tipo, temporada, semana, Instant.now().toString(), dados))
    }
}

object Carreiras {

    const val VERSAO_SAVE = 1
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
            mundo = mundo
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
