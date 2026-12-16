package br.topsoccer.app.data

/*
 * Modelo de dados do Top Soccer.
 * Classes puras (sem dependência Android) para a lógica poder ser
 * testada em JVM e crescer nos próximos lotes sem reescrever.
 */

data class Pais(
    val id: String,
    val nome: String,
    val continente: String,
    val forca: Int
)

data class Clube(
    val id: String,
    val nome: String,
    val paisId: String,
    val corPrincipal: String,
    val corSecundaria: String,
    val forca: Int,
    val gerMedio: Double,
    val orcamento: Int // milhões de euros
)

data class Jogador(
    val id: String,
    val nome: String,
    val posicao: String, // GL, LD, LE, ZG, VL, MO, PE, PD, AT
    val idade: Int,
    val ger: Int,
    val potencial: Int,
    val atributos: Map<String, Int>, // VEL, PASS, CHUT, DESA, FOL (FÔL)
    val valor: Double, // milhões de euros
    val clubeId: String,
    val paisId: String
)

data class Mundo(
    val seed: String,
    val paises: List<Pais>,
    val clubes: List<Clube>,
    val jogadores: List<Jogador>
) {
    fun clube(id: String): Clube? = clubes.firstOrNull { it.id == id }
    fun pais(id: String): Pais? = paises.firstOrNull { it.id == id }
    fun elenco(clubeId: String): List<Jogador> = jogadores.filter { it.clubeId == clubeId }
    fun clubesDoPais(paisId: String): List<Clube> = clubes.filter { it.paisId == paisId }
}
