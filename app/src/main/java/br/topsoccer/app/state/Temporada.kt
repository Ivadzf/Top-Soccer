package br.topsoccer.app.state

import br.topsoccer.app.data.GeradorMundo
import br.topsoccer.app.data.Jogador
import br.topsoccer.app.data.Mundo
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/*
 * Motor da temporada (Lote 2) — lógica pura, sem Android.
 *
 * Cada país é uma liga com os clubes dele (2–8), turno e returno
 * (round-robin duplo; número ímpar = folga por rodada). A semana é
 * global: "Jogar rodada" simula todas as ligas naquela semana, para o
 * mundo viver junto. Placar por força dos titulares + mando de campo,
 * Poisson com RNG semeado pela carreira (reprodutível). Gols e
 * assistências caem em jogadores reais do elenco e tudo vira evento.
 */

data class Partida(
    val ligaId: String, // paisId
    val rodada: Int, // 1..2*(n-1) dentro da liga; semana global = rodada
    val mandanteId: String,
    val visitanteId: String,
    var golsMandante: Int = -1, // -1 = não jogada
    var golsVisitante: Int = -1
) {
    val jogada: Boolean get() = golsMandante >= 0
}

data class StatsJogador(
    var jogos: Int = 0,
    var gols: Int = 0,
    var assistencias: Int = 0
)

data class LinhaTabela(
    val clubeId: String,
    var jogos: Int = 0,
    var vitorias: Int = 0,
    var empates: Int = 0,
    var derrotas: Int = 0,
    var golsPro: Int = 0,
    var golsContra: Int = 0
) {
    val pontos: Int get() = vitorias * 3 + empates
    val saldo: Int get() = golsPro - golsContra
}

data class ResumoFimTemporada(
    val temporada: Int,
    val campeaoLigaId: String?,
    val posicaoJogador: Int,
    val totalClubesLiga: Int,
    val premio: Int // milhões creditados ao clube do jogador
)

object Temporada {

    // formação simples p/ escolher titulares: 1-4-3-3 por posição
    private val FORMACAO = listOf(
        "GL" to 1, "LD" to 1, "LE" to 1, "ZG" to 2,
        "VL" to 2, "MO" to 1, "PE" to 1, "PD" to 1, "AT" to 1
    )

    private val PESO_GOL = mapOf(
        "GL" to 0.02, "LD" to 1.0, "LE" to 1.0, "ZG" to 0.8, "VL" to 1.5,
        "MO" to 4.0, "PE" to 6.0, "PD" to 6.0, "AT" to 10.0
    )

    private val PESO_ASSIST = mapOf(
        "GL" to 0.05, "LD" to 2.0, "LE" to 2.0, "ZG" to 0.7, "VL" to 3.0,
        "MO" to 6.0, "PE" to 5.0, "PD" to 5.0, "AT" to 3.5
    )

    /* ---------- Calendário round-robin duplo ---------- */

    /**
     * Calendário de todas as ligas. Método do círculo: com n clubes
     * (ímpar ganha folga), cada turno tem n-1 rodadas; o returno espelha
     * o turno com mando invertido. Rodada = semana global.
     */
    fun gerarCalendario(mundo: Mundo): MutableList<Partida> {
        val partidas = ArrayList<Partida>()
        for (pais in mundo.paises) {
            val clubes = mundo.clubesDoPais(pais.id).map { it.id }
            if (clubes.size < 2) continue
            partidas.addAll(calendarioLiga(pais.id, clubes))
        }
        return partidas
    }

    fun calendarioLiga(ligaId: String, clubeIds: List<String>): List<Partida> {
        val times = ArrayList<String?>()
        times.addAll(clubeIds)
        if (times.size % 2 == 1) times.add(null) // folga
        val n = times.size
        val rodadasTurno = n - 1
        val turno = ArrayList<Partida>()
        val circulo = ArrayList(times)
        for (rodada in 1..rodadasTurno) {
            for (i in 0 until n / 2) {
                val a = circulo[i]
                val b = circulo[n - 1 - i]
                if (a == null || b == null) continue // folga de um dos dois
                // alterna mando por rodada/par p/ equilibrar casa/fora
                val aEmCasa = (rodada + i) % 2 == 0
                turno.add(
                    if (aEmCasa) Partida(ligaId, rodada, a, b)
                    else Partida(ligaId, rodada, b, a)
                )
            }
            // gira o círculo mantendo o primeiro fixo
            val ultimo = circulo.removeAt(n - 1)
            circulo.add(1, ultimo)
        }
        val returno = turno.map {
            Partida(ligaId, it.rodada + rodadasTurno, it.visitanteId, it.mandanteId)
        }
        return turno + returno
    }

    fun totalSemanas(carreira: Carreira): Int =
        carreira.partidas.maxOfOrNull { it.rodada } ?: 0

    fun proximaPartida(carreira: Carreira): Partida? =
        carreira.partidas
            .filter { !it.jogada && (it.mandanteId == carreira.clubeId || it.visitanteId == carreira.clubeId) }
            .minByOrNull { it.rodada }

    /* ---------- Titulares e força ---------- */

    fun titulares(mundo: Mundo, clubeId: String): List<Jogador> {
        val elenco = mundo.elenco(clubeId)
        val escolhidos = ArrayList<Jogador>()
        for ((posicao, qtd) in FORMACAO) {
            val daPosicao = elenco.filter { it.posicao == posicao }
                .sortedByDescending { it.ger }
            escolhidos.addAll(daPosicao.take(qtd))
        }
        if (escolhidos.size < 11) { // completa com os melhores restantes
            val restantes = elenco.filter { it !in escolhidos }
                .sortedByDescending { it.ger }
            escolhidos.addAll(restantes.take(11 - escolhidos.size))
        }
        return escolhidos
    }

    private fun forcaTitulares(titulares: List<Jogador>): Double =
        if (titulares.isEmpty()) 60.0
        else titulares.sumOf { it.ger }.toDouble() / titulares.size

    /* ---------- Simulação ---------- */

    private fun poisson(rng: GeradorMundo.Rng, lambda: Double): Int {
        // Knuth: lambda pequeno (gols), rápido e simples
        val limite = exp(-lambda)
        var k = 0
        var p = 1.0
        do {
            k++
            p *= rng.proximoDouble()
        } while (p > limite && k < 12)
        return k - 1
    }

    private fun sortearPonderado(
        rng: GeradorMundo.Rng,
        candidatos: List<Jogador>,
        peso: (Jogador) -> Double
    ): Jogador? {
        if (candidatos.isEmpty()) return null
        var total = 0.0
        val pesos = candidatos.map { val w = max(0.001, peso(it)); total += w; w }
        var sorteio = rng.proximoDouble() * total
        for (i in candidatos.indices) {
            sorteio -= pesos[i]
            if (sorteio <= 0) return candidatos[i]
        }
        return candidatos.last()
    }

    private fun statsDe(carreira: Carreira, jogadorId: String): StatsJogador =
        carreira.stats.getOrPut(jogadorId) { StatsJogador() }

    private fun simularPartida(carreira: Carreira, partida: Partida) {
        val mundo = carreira.mundo
        val rng = GeradorMundo.Rng(
            carreira.seedCarreira + ":t" + carreira.temporada +
                ":s" + partida.rodada + ":" + partida.mandanteId + "x" + partida.visitanteId
        )
        val titularesMandante = titulares(mundo, partida.mandanteId)
        val titularesVisitante = titulares(mundo, partida.visitanteId)
        val forcaM = forcaTitulares(titularesMandante)
        val forcaV = forcaTitulares(titularesVisitante)
        val diferenca = forcaM - forcaV

        val lambdaM = min(3.8, max(0.15, 1.35 + diferenca * 0.06 + 0.25)) // mando
        val lambdaV = min(3.8, max(0.12, 1.10 - diferenca * 0.06))
        partida.golsMandante = poisson(rng, lambdaM)
        partida.golsVisitante = poisson(rng, lambdaV)

        for (j in titularesMandante + titularesVisitante) statsDe(carreira, j.id).jogos++

        registrarGols(carreira, partida, titularesMandante, partida.golsMandante, rng)
        registrarGols(carreira, partida, titularesVisitante, partida.golsVisitante, rng)

        carreira.adicionarEvento(
            "resultado_partida",
            mapOf(
                "ligaId" to partida.ligaId,
                "rodada" to partida.rodada.toString(),
                "mandanteId" to partida.mandanteId,
                "visitanteId" to partida.visitanteId,
                "golsMandante" to partida.golsMandante.toString(),
                "golsVisitante" to partida.golsVisitante.toString()
            )
        )
    }

    private fun registrarGols(
        carreira: Carreira,
        partida: Partida,
        titulares: List<Jogador>,
        gols: Int,
        rng: GeradorMundo.Rng
    ) {
        repeat(gols) {
            val autor = sortearPonderado(rng, titulares) { j ->
                (PESO_GOL[j.posicao] ?: 1.0) *
                    ((j.atributos["CHUT"] ?: 50).toDouble() / 70.0).pow(2.0)
            } ?: return@repeat
            statsDe(carreira, autor.id).gols++

            var assistente: Jogador? = null
            if (rng.proximoDouble() < 0.75) { // assistência na maioria dos gols
                assistente = sortearPonderado(rng, titulares.filter { it.id != autor.id }) { j ->
                    (PESO_ASSIST[j.posicao] ?: 1.0) *
                        ((j.atributos["PASS"] ?: 50).toDouble() / 70.0).pow(2.0)
                }
                if (assistente != null) statsDe(carreira, assistente.id).assistencias++
            }

            carreira.adicionarEvento(
                "gol",
                mapOf(
                    "ligaId" to partida.ligaId,
                    "rodada" to partida.rodada.toString(),
                    "clubeId" to autor.clubeId,
                    "jogadorId" to autor.id,
                    "assistenteId" to (assistente?.id ?: "")
                )
            )
        }
    }

    /**
     * Simula a semana atual em TODAS as ligas e avança o calendário.
     * Retorna as partidas jogadas nesta semana (todas as ligas).
     * Se era a última, encerra a temporada (campeões + eventos).
     */
    fun jogarSemana(carreira: Carreira): List<Partida> {
        if (carreira.temporadaEncerrada) return emptyList()
        val daSemana = carreira.partidas.filter { !it.jogada && it.rodada == carreira.semana }
        // ligas menores podem já ter acabado; semana sem jogos só avança
        for (partida in daSemana) simularPartida(carreira, partida)
        if (carreira.semana >= totalSemanas(carreira)) {
            encerrarTemporada(carreira)
        } else {
            carreira.semana++
        }
        return daSemana
    }

    /* ---------- Tabela / artilharia ---------- */

    fun tabela(carreira: Carreira, ligaId: String): List<LinhaTabela> {
        val linhas = LinkedHashMap<String, LinhaTabela>()
        for (clube in carreira.mundo.clubesDoPais(ligaId)) {
            linhas[clube.id] = LinhaTabela(clube.id)
        }
        for (p in carreira.partidas) {
            if (p.ligaId != ligaId || !p.jogada) continue
            val m = linhas[p.mandanteId] ?: continue
            val v = linhas[p.visitanteId] ?: continue
            m.jogos++; v.jogos++
            m.golsPro += p.golsMandante; m.golsContra += p.golsVisitante
            v.golsPro += p.golsVisitante; v.golsContra += p.golsMandante
            when {
                p.golsMandante > p.golsVisitante -> { m.vitorias++; v.derrotas++ }
                p.golsMandante < p.golsVisitante -> { v.vitorias++; m.derrotas++ }
                else -> { m.empates++; v.empates++ }
            }
        }
        return linhas.values.sortedWith(
            compareByDescending<LinhaTabela> { it.pontos }
                .thenByDescending { it.vitorias }
                .thenByDescending { it.saldo }
                .thenByDescending { it.golsPro }
                .thenBy { carreira.mundo.clube(it.clubeId)?.nome ?: it.clubeId }
        )
    }

    fun posicaoNaLiga(carreira: Carreira, clubeId: String): Int {
        val clube = carreira.mundo.clube(clubeId) ?: return 0
        val tabela = tabela(carreira, clube.paisId)
        val indice = tabela.indexOfFirst { it.clubeId == clubeId }
        return if (indice < 0) 0 else indice + 1
    }

    /** Jogadores da liga com stats, ordenados p/ artilharia. */
    fun artilharia(carreira: Carreira, ligaId: String): List<Pair<Jogador, StatsJogador>> {
        val clubesLiga = carreira.mundo.clubesDoPais(ligaId).map { it.id }.toSet()
        return carreira.mundo.jogadores
            .filter { it.clubeId in clubesLiga }
            .map { it to (carreira.stats[it.id] ?: StatsJogador()) }
            .filter { it.second.gols > 0 || it.second.assistencias > 0 }
            .sortedWith(
                compareByDescending<Pair<Jogador, StatsJogador>> { it.second.gols }
                    .thenByDescending { it.second.assistencias }
                    .thenBy { it.first.nome }
            )
    }

    fun ultimosResultadosLiga(carreira: Carreira, ligaId: String): List<Partida> {
        val jogadas = carreira.partidas.filter { it.ligaId == ligaId && it.jogada }
        val ultimaRodada = jogadas.maxOfOrNull { it.rodada } ?: return emptyList()
        return jogadas.filter { it.rodada == ultimaRodada }
    }

    /* ---------- Fim de temporada / virada ---------- */

    /** Prêmio simples por posição final (milhões), p/ qualquer clube. */
    fun premioPorPosicao(posicao: Int, totalClubes: Int): Int {
        if (posicao <= 0 || totalClubes <= 0) return 0
        val base = (totalClubes - posicao + 1) * 4
        return base + if (posicao == 1) 12 else 0
    }

    private fun encerrarTemporada(carreira: Carreira) {
        carreira.temporadaEncerrada = true
        carreira.campeoes.clear()
        for (pais in carreira.mundo.paises) {
            val tabela = tabela(carreira, pais.id)
            val campeao = tabela.firstOrNull() ?: continue
            carreira.campeoes[pais.id] = campeao.clubeId
            carreira.adicionarEvento(
                "campeao_liga",
                mapOf(
                    "ligaId" to pais.id,
                    "clubeId" to campeao.clubeId,
                    "pontos" to campeao.pontos.toString()
                )
            )
        }
        carreira.adicionarEvento(
            "fim_temporada",
            mapOf("temporada" to carreira.temporada.toString())
        )
    }

    fun resumoFim(carreira: Carreira): ResumoFimTemporada {
        val clube = carreira.mundo.clube(carreira.clubeId)
        val total = clube?.let { carreira.mundo.clubesDoPais(it.paisId).size } ?: 0
        val posicao = posicaoNaLiga(carreira, carreira.clubeId)
        return ResumoFimTemporada(
            temporada = carreira.temporada,
            campeaoLigaId = clube?.let { carreira.campeoes[it.paisId] },
            posicaoJogador = posicao,
            totalClubesLiga = total,
            premio = premioPorPosicao(posicao, total)
        )
    }

    /**
     * Virada: prêmio por posição, envelhecimento, evolução/regressão,
     * aposentadoria de veteranos com reposição por jovem (elenco em 22),
     * stats zeradas e calendário novo. Retorna o prêmio do jogador.
     */
    fun iniciarNovaTemporada(carreira: Carreira): Int {
        check(carreira.temporadaEncerrada) { "Temporada ainda não encerrou" }
        val mundo = carreira.mundo

        // prêmio por posição em todas as ligas (orçamento dos clubes)
        var premioJogador = 0
        for (pais in mundo.paises) {
            val tabela = tabela(carreira, pais.id)
            tabela.forEachIndexed { indice, linha ->
                val premio = premioPorPosicao(indice + 1, tabela.size)
                mundo.clube(linha.clubeId)?.let { it.orcamento += premio }
                if (linha.clubeId == carreira.clubeId) premioJogador = premio
            }
        }
        carreira.orcamento += premioJogador

        // envelhecimento + evolução/regressão + aposentadoria
        val novosJogadores = ArrayList<Jogador>(mundo.jogadores.size)
        for (jogador in mundo.jogadores) {
            val rng = GeradorMundo.Rng(
                carreira.seedCarreira + ":virada:" + carreira.temporada + ":" + jogador.id
            )
            jogador.idade++
            val aposenta = jogador.idade >= 38 ||
                (jogador.idade >= 36 && rng.proximoDouble() < 0.45) ||
                (jogador.idade >= 35 && rng.proximoDouble() < 0.18)
            if (aposenta) {
                carreira.adicionarEvento(
                    "aposentadoria",
                    mapOf(
                        "jogadorId" to jogador.id,
                        "clubeId" to jogador.clubeId,
                        "idade" to jogador.idade.toString()
                    )
                )
                val clube = mundo.clube(jogador.clubeId)
                val jovem = GeradorMundo.gerarJovem(
                    rng = rng,
                    posicao = jogador.posicao,
                    forcaClube = clube?.forca ?: 65,
                    id = jogador.id + "-T" + (carreira.temporada + 1),
                    clubeId = jogador.clubeId,
                    paisId = jogador.paisId
                )
                novosJogadores.add(jovem)
                carreira.adicionarEvento(
                    "jovem_promovido",
                    mapOf("jogadorId" to jovem.id, "clubeId" to jovem.clubeId)
                )
            } else {
                evoluir(jogador, rng)
                novosJogadores.add(jogador)
            }
        }
        mundo.jogadores = novosJogadores

        // GER médio dos clubes recalculado
        for (clube in mundo.clubes) {
            val elenco = mundo.elenco(clube.id)
            if (elenco.isNotEmpty()) {
                val media = elenco.sumOf { it.ger }.toDouble() / elenco.size
                clube.gerMedio = Math.round(media * 10.0) / 10.0
            }
        }

        carreira.temporada++
        carreira.semana = 1
        carreira.stats.clear()
        carreira.partidas = gerarCalendario(mundo)
        carreira.temporadaEncerrada = false
        carreira.adicionarEvento(
            "virada_temporada",
            mapOf(
                "temporada" to carreira.temporada.toString(),
                "premioJogador" to premioJogador.toString()
            )
        )
        return premioJogador
    }

    private fun evoluir(jogador: Jogador, rng: GeradorMundo.Rng) {
        val margem = jogador.potencial - jogador.ger
        val delta = when {
            jogador.idade <= 21 -> when {
                margem >= 6 -> 2 + rng.proximoInt(3) // +2..+4
                margem >= 2 -> 1 + rng.proximoInt(3) // +1..+3
                else -> rng.proximoInt(2) // 0..+1
            }
            jogador.idade <= 25 -> when {
                margem >= 4 -> 1 + rng.proximoInt(3) // +1..+3
                margem >= 1 -> rng.proximoInt(3) // 0..+2
                else -> rng.proximoInt(2) - 1 // -1..0
            }
            jogador.idade <= 29 -> rng.proximoInt(3) - 1 // -1..+1 (auge)
            jogador.idade <= 32 -> -(rng.proximoInt(3)) // 0..-2
            else -> -(1 + rng.proximoInt(3)) // -1..-3 (veterano)
        }
        jogador.ger = min(96, max(40, jogador.ger + delta))
        if (jogador.idade >= 30) {
            jogador.potencial = max(jogador.ger, jogador.potencial - rng.proximoInt(3))
        } else if (jogador.potencial < jogador.ger) {
            jogador.potencial = jogador.ger
        }
        // atributos acompanham o GER, com ruído pequeno
        val novosAtributos = LinkedHashMap<String, Int>()
        for ((chave, valor) in jogador.atributos) {
            val ruido = rng.proximoInt(3) - 1
            novosAtributos[chave] = min(97, max(28, valor + delta + ruido))
        }
        jogador.atributos = novosAtributos
        jogador.valor = GeradorMundo.valorMercado(jogador.ger, jogador.idade, jogador.potencial)
    }
}
