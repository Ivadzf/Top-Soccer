package br.topsoccer.app.data

import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/*
 * Geração procedural determinística da base (Lote 1).
 * Mesma seed = mesma base, sempre — a carreira salva continua válida
 * entre aberturas. Algoritmo portado do protótipo web (data.js):
 * hash FNV-1a + mulberry32, com overflow de 32 bits igual ao JS.
 */
object GeradorMundo {

    const val SEED_PADRAO = "top-soccer-v1"

    val POSICOES = listOf("GL", "LD", "LE", "ZG", "VL", "MO", "PE", "PD", "AT")

    val NOMES_POSICAO = mapOf(
        "GL" to "Goleiro", "LD" to "Lateral direito", "LE" to "Lateral esquerdo",
        "ZG" to "Zagueiro", "VL" to "Volante", "MO" to "Meia",
        "PE" to "Ponta esquerda", "PD" to "Ponta direita", "AT" to "Atacante"
    )

    // ordem de exibição do elenco (defesa -> ataque)
    val ORDEM_POSICAO = mapOf(
        "GL" to 0, "LD" to 1, "LE" to 2, "ZG" to 3, "VL" to 4,
        "MO" to 5, "PE" to 6, "PD" to 7, "AT" to 8
    )

    val ATRIBUTOS = listOf("VEL", "PASS", "CHUT", "DESA", "FOL")

    // composição do elenco de 22
    private val FORMATO_ELENCO = listOf(
        "GL" to 2, "LD" to 2, "LE" to 2, "ZG" to 4, "VL" to 3,
        "MO" to 3, "PE" to 2, "PD" to 2, "AT" to 2
    )

    // perfil: desvio relativo de cada atributo por posição
    private val PERFIL_ATRIBUTOS: Map<String, Map<String, Int>> = mapOf(
        "GL" to mapOf("VEL" to -18, "PASS" to -6, "CHUT" to -38, "DESA" to 2, "FOL" to -4),
        "LD" to mapOf("VEL" to 6, "PASS" to 0, "CHUT" to -14, "DESA" to 4, "FOL" to 5),
        "LE" to mapOf("VEL" to 6, "PASS" to 0, "CHUT" to -14, "DESA" to 4, "FOL" to 5),
        "ZG" to mapOf("VEL" to -6, "PASS" to -4, "CHUT" to -20, "DESA" to 8, "FOL" to 2),
        "VL" to mapOf("VEL" to -2, "PASS" to 5, "CHUT" to -10, "DESA" to 6, "FOL" to 6),
        "MO" to mapOf("VEL" to 0, "PASS" to 8, "CHUT" to 0, "DESA" to -4, "FOL" to 3),
        "PE" to mapOf("VEL" to 9, "PASS" to 3, "CHUT" to 2, "DESA" to -16, "FOL" to 2),
        "PD" to mapOf("VEL" to 9, "PASS" to 3, "CHUT" to 2, "DESA" to -16, "FOL" to 2),
        "AT" to mapOf("VEL" to 5, "PASS" to -2, "CHUT" to 9, "DESA" to -22, "FOL" to 0)
    )

    /* ---------- RNG determinístico (FNV-1a + mulberry32) ---------- */

    class Rng(seedTexto: String) {
        private var a: Int = hashSeed(seedTexto)

        fun proximoDouble(): Double {
            a += 0x6D2B79F5
            var t = (a xor (a ushr 15)) * (1 or a)
            t = (t + ((t xor (t ushr 7)) * (61 or t))) xor t
            return ((t xor (t ushr 14)).toLong() and 0xFFFFFFFFL).toDouble() / 4294967296.0
        }

        fun proximoInt(limite: Int): Int = (proximoDouble() * limite).toInt()
    }

    fun hashSeed(texto: String): Int {
        var h = 0x811C9DC5.toInt() // 2166136261, offset FNV-1a 32 bits
        for (c in texto) {
            h = h xor c.code
            h *= 16777619 // primo FNV
        }
        return h
    }

    /* ---------- Balanceamento (igual ao protótipo) ---------- */

    private fun clamp(v: Double, minV: Double, maxV: Double): Double = max(minV, min(maxV, v))
    private fun arredondar1(v: Double): Double = Math.round(v * 10.0) / 10.0

    /** Valor de mercado estimado (milhões de euros) por GER/idade/potencial. */
    fun valorMercado(ger: Int, idade: Int, potencial: Int): Double {
        val base = max(0, ger - 52).toDouble().pow(2.15) / 42.0 // curva íngreme no topo
        val fatorIdade = when {
            idade <= 21 -> 1.45
            idade <= 24 -> 1.30
            idade <= 27 -> 1.15
            idade <= 30 -> 0.95
            idade <= 33 -> 0.62
            else -> 0.34
        }
        val fatorPotencial = 1.0 + max(0, potencial - ger) * 0.045
        return arredondar1(max(0.1, base * fatorIdade * fatorPotencial))
    }

    /** Orçamento inicial do clube (milhões) pela força do elenco. */
    fun orcamentoClube(gerMedio: Double): Int =
        Math.round(clamp(max(0.0, gerMedio - 55.0).pow(1.9) / 6.0, 2.0, 220.0)).toInt()

    /* ---------- Geração ---------- */

    private fun gerarJogador(
        rng: Rng,
        pool: Pair<List<String>, List<String>>,
        posicao: String,
        forcaClube: Int,
        id: String,
        clubeId: String,
        paisId: String
    ): Jogador {
        // idade: mistura de jovens, auge e veteranos
        val r = rng.proximoDouble()
        val idade = when {
            r < 0.22 -> 17 + rng.proximoInt(5)  // 17–21
            r < 0.72 -> 22 + rng.proximoInt(8)  // 22–29
            else -> 30 + rng.proximoInt(7)      // 30–36
        }
        // GER em torno da força do clube, com cauda para craques e reservas
        val desvio = (rng.proximoDouble() + rng.proximoDouble() + rng.proximoDouble()) / 3.0
        var ger = Math.round(clamp(forcaClube - 9 + desvio * 17.0, 45.0, 94.0)).toInt()
        if (idade <= 19) ger = min(ger, forcaClube + 2)
        val margemPotencial = when {
            idade <= 21 -> 4.0 + rng.proximoDouble() * 11.0
            idade <= 25 -> rng.proximoDouble() * 7.0
            else -> rng.proximoDouble() * 2.5
        }
        val potencial = Math.round(clamp(ger + margemPotencial, ger.toDouble(), 96.0)).toInt()

        val nome = pool.first[rng.proximoInt(pool.first.size)] + " " +
            pool.second[rng.proximoInt(pool.second.size)]

        val perfil = PERFIL_ATRIBUTOS.getValue(posicao)
        val atributos = LinkedHashMap<String, Int>()
        for (chave in ATRIBUTOS) {
            val v = ger + perfil.getValue(chave) + (rng.proximoDouble() * 12.0 - 6.0)
            atributos[chave] = Math.round(clamp(v, 28.0, 97.0)).toInt()
        }

        return Jogador(
            id = id,
            nome = nome,
            posicao = posicao,
            idade = idade,
            ger = ger,
            potencial = potencial,
            atributos = atributos,
            valor = valorMercado(ger, idade, potencial),
            clubeId = clubeId,
            paisId = paisId
        )
    }

    /**
     * Jovem gerado p/ repor aposentado na virada de temporada (Lote 2):
     * 17–19 anos, GER abaixo da força do clube e potencial alto.
     * Nome do pool linguístico do país do clube.
     */
    fun gerarJovem(
        rng: Rng,
        posicao: String,
        forcaClube: Int,
        id: String,
        clubeId: String,
        paisId: String
    ): Jogador {
        val poolNomes = BaseMundo.PAISES.firstOrNull { it.id == paisId }?.poolNomes ?: "en"
        val pool = BaseMundo.NOMES[poolNomes] ?: BaseMundo.NOMES.getValue("en")
        val idade = 17 + rng.proximoInt(3)
        val ger = Math.round(clamp(forcaClube - 14 + rng.proximoDouble() * 9.0, 42.0, 82.0)).toInt()
        val potencial = Math.round(
            clamp(ger + 6.0 + rng.proximoDouble() * 13.0, ger.toDouble(), 96.0)
        ).toInt()
        val nome = pool.first[rng.proximoInt(pool.first.size)] + " " +
            pool.second[rng.proximoInt(pool.second.size)]
        val perfil = PERFIL_ATRIBUTOS.getValue(posicao)
        val atributos = LinkedHashMap<String, Int>()
        for (chave in ATRIBUTOS) {
            val v = ger + perfil.getValue(chave) + (rng.proximoDouble() * 12.0 - 6.0)
            atributos[chave] = Math.round(clamp(v, 28.0, 97.0)).toInt()
        }
        return Jogador(
            id = id,
            nome = nome,
            posicao = posicao,
            idade = idade,
            ger = ger,
            potencial = potencial,
            atributos = atributos,
            valor = valorMercado(ger, idade, potencial),
            clubeId = clubeId,
            paisId = paisId
        )
    }

    /** Gera a base completa (países -> clubes -> elencos) de forma determinística. */
    fun gerarMundo(seed: String = SEED_PADRAO): Mundo {
        val paises = ArrayList<Pais>()
        val clubes = ArrayList<Clube>()
        val jogadores = ArrayList<Jogador>()

        for (paisDef in BaseMundo.PAISES) {
            paises.add(Pais(paisDef.id, paisDef.nome, paisDef.continente, paisDef.forcaLiga))
            val pool = BaseMundo.NOMES[paisDef.poolNomes] ?: BaseMundo.NOMES.getValue("en")
            paisDef.clubes.forEachIndexed { idx, clubeDef ->
                val clubeId = paisDef.id + "-" + (idx + 1)
                val forcaClube = paisDef.forcaLiga + clubeDef.ajusteForca
                val rng = Rng(seed + ":" + clubeId)
                val elenco = ArrayList<Jogador>()
                for ((posicao, qtd) in FORMATO_ELENCO) {
                    repeat(qtd) {
                        val jogador = gerarJogador(
                            rng, pool, posicao, forcaClube,
                            clubeId + "-J" + (elenco.size + 1), clubeId, paisDef.id
                        )
                        elenco.add(jogador)
                        jogadores.add(jogador)
                    }
                }
                val gerMedio = elenco.sumOf { it.ger }.toDouble() / elenco.size
                clubes.add(
                    Clube(
                        id = clubeId,
                        nome = clubeDef.nome,
                        paisId = paisDef.id,
                        corPrincipal = clubeDef.corPrincipal,
                        corSecundaria = clubeDef.corSecundaria,
                        forca = forcaClube,
                        gerMedio = arredondar1(gerMedio),
                        orcamento = orcamentoClube(gerMedio)
                    )
                )
            }
        }

        return Mundo(seed, paises, clubes, jogadores)
    }
}
