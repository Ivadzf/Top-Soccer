package br.topsoccer.app.ui

import android.app.Activity
import android.app.AlertDialog
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import br.topsoccer.app.data.Clube
import br.topsoccer.app.data.GeradorMundo
import br.topsoccer.app.data.Jogador
import br.topsoccer.app.data.Mundo
import br.topsoccer.app.state.Carreira
import br.topsoccer.app.state.Carreiras
import br.topsoccer.app.state.SaveManager
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/*
 * Top Soccer — Lote 1 nativo.
 * Uma Activity só, telas construídas com Views programáticas do
 * framework (sem AndroidX/Compose): início com 3 slots, escolha de
 * país/clube, tela da carreira e elenco ordenável com ficha.
 */
class MainActivity : Activity() {

    private enum class Tela { INICIO, PAISES, CLUBES, CARREIRA, ELENCO }

    private lateinit var saves: SaveManager
    private var mundoBase: Mundo? = null
    private var carreira: Carreira? = null
    private var telaAtual: Tela = Tela.INICIO
    private var slotPendente: Int = 1
    private var paisPendenteId: String? = null
    private var ordemChave: String = "posicao"
    private var ordemDir: Int = 1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        saves = SaveManager(this)
        mostrarInicio()
    }

    override fun onConfigurationChanged(novaConfig: Configuration) {
        super.onConfigurationChanged(novaConfig)
        // retrato/paisagem: redesenha a tela atual com a nova largura
        when (telaAtual) {
            Tela.INICIO -> mostrarInicio()
            Tela.PAISES -> mostrarPaises()
            Tela.CLUBES -> paisPendenteId?.let { mostrarClubes(it) } ?: mostrarPaises()
            Tela.CARREIRA -> mostrarCarreira()
            Tela.ELENCO -> mostrarElenco()
        }
    }

    @Deprecated("Navegação interna entre telas do Lote 1")
    override fun onBackPressed() {
        when (telaAtual) {
            Tela.PAISES -> mostrarInicio()
            Tela.CLUBES -> mostrarPaises()
            Tela.ELENCO -> mostrarCarreira()
            Tela.CARREIRA -> mostrarInicio()
            Tela.INICIO -> super.onBackPressed()
        }
    }

    /* ================= Estrutura / componentes ================= */

    /** Raiz rolável com coluna centralizada (largura máx. em paisagem). */
    private fun novaTela(): LinearLayout {
        val larguraTela = resources.displayMetrics.widthPixels
        val margemLateral = maxOf(dp(16), (larguraTela - dp(760)) / 2)
        val coluna = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(margemLateral, dp(20), margemLateral, dp(32))
        }
        val rolagem = ScrollView(this).apply {
            setBackgroundColor(Tema.FUNDO)
            isFillViewport = true
            addView(coluna, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        }
        setContentView(rolagem)
        return coluna
    }

    private fun LinearLayout.adicionar(view: View, margemTopoDp: Int = 0): View {
        val params = view.layoutParams as? LinearLayout.LayoutParams
            ?: LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT)
        params.topMargin = dp(margemTopoDp)
        view.layoutParams = params
        addView(view)
        return view
    }

    private fun titulo(texto: String, tamanhoSp: Float = 26f): TextView =
        TextView(this).apply {
            text = texto
            textSize = tamanhoSp
            setTextColor(Tema.TEXTO)
            setTypeface(typeface, Typeface.BOLD)
        }

    private fun texto(texto: String, tamanhoSp: Float = 15f, cor: Int = Tema.TEXTO_SUAVE): TextView =
        TextView(this).apply {
            text = texto
            textSize = tamanhoSp
            setTextColor(cor)
        }

    private fun botao(texto: String, primario: Boolean = false, perigo: Boolean = false, aoClicar: () -> Unit): Button =
        Button(this).apply {
            text = texto
            textSize = 16f
            isAllCaps = false
            minHeight = dp(52)
            setTextColor(
                when {
                    primario -> Tema.DESTAQUE_TEXTO
                    perigo -> Color.WHITE
                    else -> Tema.TEXTO
                }
            )
            background = fundoArredondado(
                when {
                    primario -> Tema.DESTAQUE
                    perigo -> Tema.PERIGO
                    else -> Tema.CARTAO_CLARO
                },
                dp(12).toFloat()
            )
            setOnClickListener { aoClicar() }
        }

    private fun cartao(): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        background = fundoArredondado(Tema.CARTAO, dp(14).toFloat(), Tema.BORDA, dp(1))
        setPadding(dp(16), dp(14), dp(16), dp(14))
    }

    private fun linha(): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
    }

    private fun selo(texto: String, corFundo: Int, tamanhoSp: Float = 14f): TextView =
        TextView(this).apply {
            text = texto
            textSize = tamanhoSp
            setTextColor(Color.WHITE)
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(dp(8), dp(3), dp(8), dp(3))
            background = fundoArredondado(corFundo, dp(8).toFloat())
        }

    private fun confirmar(titulo: String, mensagem: String, aoConfirmar: () -> Unit) {
        AlertDialog.Builder(this)
            .setTitle(titulo)
            .setMessage(mensagem)
            .setPositiveButton("Confirmar") { _, _ -> aoConfirmar() }
            .setNegativeButton("Cancelar", null)
            .show()
    }

    private fun formatarData(iso: String): String = try {
        val formato = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm", Locale("pt", "BR"))
        Instant.parse(iso).atZone(ZoneId.systemDefault()).format(formato)
    } catch (e: Exception) {
        iso
    }

    /* ================= Tela inicial / slots ================= */

    private fun mostrarInicio() {
        telaAtual = Tela.INICIO
        val coluna = novaTela()
        val slots = saves.listarSlots()
        val primeiroSave = slots.firstOrNull { !it.vazio }

        coluna.adicionar(titulo("⚽ Top Soccer", 34f))
        coluna.adicionar(texto("Manager de futebol — mundo todo, carreira sua."), 4)

        if (primeiroSave != null) {
            coluna.adicionar(
                botao("Continuar — ${primeiroSave.clubeNome}", primario = true) {
                    abrirSlot(primeiroSave.slot)
                }, 24
            )
        }
        coluna.adicionar(
            botao("Nova carreira", primario = primeiroSave == null) {
                val livre = saves.primeiroSlotLivre()
                if (livre == null) {
                    Toast.makeText(
                        this, "Slots cheios: apague uma carreira para começar outra.",
                        Toast.LENGTH_LONG
                    ).show()
                } else {
                    iniciarNovaCarreira(livre)
                }
            }, 12
        )

        coluna.adicionar(titulo("Carreiras salvas", 19f), 28)
        for (slot in slots) {
            val cartao = cartao()
            if (slot.vazio) {
                cartao.adicionar(titulo("Slot ${slot.slot}", 17f))
                cartao.adicionar(texto("Vazio"), 2)
                cartao.adicionar(botao("Nova carreira") { iniciarNovaCarreira(slot.slot) }, 12)
            } else {
                cartao.adicionar(titulo(slot.clubeNome ?: "Clube", 19f))
                cartao.adicionar(
                    texto("Temporada ${slot.temporada} · Semana ${slot.semana}"), 2
                )
                cartao.adicionar(
                    texto("Salvo em ${formatarData(slot.atualizadoEm ?: "")}", 13f), 2
                )
                val acoes = linha()
                acoes.addView(
                    botao("Continuar", primario = true) { abrirSlot(slot.slot) },
                    LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f)
                )
                acoes.addView(
                    botao("Apagar", perigo = true) {
                        confirmar(
                            "Apagar carreira do slot ${slot.slot}?",
                            "Isso apaga o save definitivamente. Não dá para desfazer."
                        ) {
                            saves.apagar(slot.slot)
                            mostrarInicio()
                        }
                    },
                    LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply {
                        leftMargin = dp(10)
                    }
                )
                cartao.adicionar(acoes, 12)
            }
            coluna.adicionar(cartao, 12)
        }
    }

    private fun abrirSlot(slot: Int) {
        val carregada = saves.carregar(slot)
        if (carregada == null) {
            Toast.makeText(this, "Não foi possível abrir o save do slot $slot.", Toast.LENGTH_LONG).show()
            mostrarInicio()
            return
        }
        carreira = carregada
        mostrarCarreira()
    }

    /* ================= Escolha de país / clube ================= */

    private fun iniciarNovaCarreira(slot: Int) {
        slotPendente = slot
        if (mundoBase == null) mundoBase = GeradorMundo.gerarMundo()
        mostrarPaises()
    }

    private fun mostrarPaises() {
        telaAtual = Tela.PAISES
        val mundo = mundoBase ?: GeradorMundo.gerarMundo().also { mundoBase = it }
        val coluna = novaTela()
        coluna.adicionar(botao("‹ Voltar") { mostrarInicio() })
        coluna.adicionar(titulo("Escolha o país"), 16)

        val continentes = mundo.paises.map { it.continente }.distinct()
        for (continente in continentes) {
            coluna.adicionar(titulo(continente, 17f), 20)
            val paises = mundo.paises.filter { it.continente == continente }
            for (par in paises.chunked(2)) {
                val linhaPaises = linha()
                for ((indice, pais) in par.withIndex()) {
                    val qtd = mundo.clubesDoPais(pais.id).size
                    val btn = botao("${pais.nome}\n$qtd clubes") { mostrarClubes(pais.id) }
                    btn.minHeight = dp(64)
                    linhaPaises.addView(
                        btn,
                        LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply {
                            if (indice > 0) leftMargin = dp(10)
                        }
                    )
                }
                if (par.size == 1) {
                    linhaPaises.addView(View(this), LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
                }
                coluna.adicionar(linhaPaises, 10)
            }
        }
    }

    private fun mostrarClubes(paisId: String) {
        telaAtual = Tela.CLUBES
        paisPendenteId = paisId
        val mundo = mundoBase ?: GeradorMundo.gerarMundo().also { mundoBase = it }
        val pais = mundo.pais(paisId) ?: run { mostrarPaises(); return }
        val coluna = novaTela()
        coluna.adicionar(botao("‹ Voltar") { mostrarPaises() })
        coluna.adicionar(titulo("Clubes — ${pais.nome}"), 16)

        val clubes = mundo.clubesDoPais(paisId).sortedByDescending { it.gerMedio }
        for (clube in clubes) {
            val cartao = cartao()
            cartao.isClickable = true
            cartao.isFocusable = true
            val linhaClube = linha()
            linhaClube.addView(EscudoView(this, clube, 52))
            val info = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
            info.adicionar(titulo(clube.nome, 18f))
            info.adicionar(
                texto(
                    "GER médio ${formatarGerMedio(clube.gerMedio)} · " +
                        "Orçamento ${formatarDinheiro(clube.orcamento.toDouble())}"
                ), 2
            )
            linhaClube.addView(
                info,
                LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { leftMargin = dp(14) }
            )
            val gerArredondado = Math.round(clube.gerMedio).toInt()
            linhaClube.addView(selo(gerArredondado.toString(), corGer(gerArredondado), 16f))
            cartao.addView(linhaClube)
            cartao.setOnClickListener { confirmarClube(clube) }
            coluna.adicionar(cartao, 12)
        }
    }

    private fun confirmarClube(clube: Clube) {
        confirmar(
            "Assumir o ${clube.nome}?",
            "Você começa a temporada ${Carreiras.TEMPORADA_INICIAL} no comando do clube, " +
                "com orçamento de ${formatarDinheiro(clube.orcamento.toDouble())}. " +
                "A carreira será salva no slot $slotPendente."
        ) {
            // mundo novo por carreira (a base gerada é determinística e descartável)
            val mundo = GeradorMundo.gerarMundo()
            val nova = Carreiras.criar(mundo, clube.id, slotPendente)
            saves.salvar(nova)
            carreira = nova
            mostrarCarreira()
        }
    }

    /* ================= Tela da carreira ================= */

    private fun meuClube(): Clube? = carreira?.let { it.mundo.clube(it.clubeId) }

    private fun mostrarCarreira() {
        val atual = carreira ?: run { mostrarInicio(); return }
        val clube = meuClube() ?: run { mostrarInicio(); return }
        telaAtual = Tela.CARREIRA
        val pais = atual.mundo.pais(clube.paisId)
        val elenco = atual.mundo.elenco(clube.id)
        val gerMedio = if (elenco.isEmpty()) 0.0
            else elenco.sumOf { it.ger }.toDouble() / elenco.size
        val craque = elenco.maxByOrNull { it.ger }

        val coluna = novaTela()
        val cabecalho = linha()
        cabecalho.addView(EscudoView(this, clube, 72))
        val cabInfo = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        cabInfo.adicionar(titulo(clube.nome, 26f))
        cabInfo.adicionar(
            texto("${pais?.nome ?: ""} · Temporada ${atual.temporada} · Semana ${atual.semana}"), 2
        )
        cabecalho.addView(
            cabInfo,
            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { leftMargin = dp(16) }
        )
        coluna.adicionar(cabecalho)

        val cartoes = listOf(
            "Orçamento" to formatarDinheiro(atual.orcamento.toDouble()),
            "GER médio do elenco" to formatarGerMedio(gerMedio),
            "Jogadores" to elenco.size.toString(),
            "Craque do time" to (craque?.let { "${it.nome} (${it.ger})" } ?: "—")
        )
        for (par in cartoes.chunked(2)) {
            val linhaCartoes = linha()
            for ((indice, item) in par.withIndex()) {
                val cartao = cartao()
                cartao.adicionar(texto(item.first, 13f))
                cartao.adicionar(titulo(item.second, 19f), 4)
                linhaCartoes.addView(
                    cartao,
                    LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply {
                        if (indice > 0) leftMargin = dp(10)
                    }
                )
            }
            coluna.adicionar(linhaCartoes, 12)
        }

        coluna.adicionar(botao("Elenco", primario = true) { mostrarElenco() }, 24)
        coluna.adicionar(
            botao("Salvar agora") {
                saves.salvar(atual)
                Toast.makeText(this, "Carreira salva ✓", Toast.LENGTH_SHORT).show()
            }, 12
        )
        coluna.adicionar(botao("Menu inicial") { mostrarInicio() }, 12)
    }

    /* ================= Elenco / ficha ================= */

    private fun elencoOrdenado(elenco: List<Jogador>): List<Jogador> {
        val comparador: Comparator<Jogador> = when (ordemChave) {
            "nome" -> compareBy { it.nome.lowercase(Locale("pt", "BR")) }
            "idade" -> compareBy { it.idade }
            "ger" -> compareBy { it.ger }
            "potencial" -> compareBy { it.potencial }
            "valor" -> compareBy { it.valor }
            else -> compareBy<Jogador> { GeradorMundo.ORDEM_POSICAO[it.posicao] ?: 99 }
                .thenByDescending { it.ger }
        }
        val ordenado = elenco.sortedWith(comparador)
        return if (ordemDir == 1) ordenado else ordenado.reversed()
    }

    private fun mostrarElenco() {
        val atual = carreira ?: run { mostrarInicio(); return }
        val clube = meuClube() ?: run { mostrarInicio(); return }
        telaAtual = Tela.ELENCO
        val coluna = novaTela()
        coluna.adicionar(botao("‹ Voltar") { mostrarCarreira() })
        coluna.adicionar(titulo("Elenco — ${clube.nome}", 22f), 16)
        coluna.adicionar(texto("Toque num cabeçalho para ordenar; num jogador para ver a ficha."), 4)

        // cabeçalho ordenável
        val cabecalho = linha()
        val colunas = listOf(
            "posicao" to "Pos", "nome" to "Nome", "idade" to "Id",
            "ger" to "GER", "potencial" to "Pot", "valor" to "Valor"
        )
        for ((chave, rotulo) in colunas) {
            val ativo = chave == ordemChave
            val seta = if (ativo) (if (ordemDir == 1) " ▲" else " ▼") else ""
            val btn = botao(rotulo + seta, primario = ativo) {
                if (ordemChave == chave) {
                    ordemDir *= -1
                } else {
                    ordemChave = chave
                    ordemDir = if (chave == "posicao" || chave == "nome") 1 else -1
                }
                mostrarElenco()
            }
            btn.textSize = 13f
            btn.minHeight = dp(44)
            val peso = if (chave == "nome") 2.2f else 1f
            cabecalho.addView(btn, LinearLayout.LayoutParams(0, WRAP_CONTENT, peso).apply {
                leftMargin = dp(4); rightMargin = dp(4)
            })
        }
        coluna.adicionar(cabecalho, 14)

        val elenco = elencoOrdenado(atual.mundo.elenco(clube.id))
        for (jogador in elenco) {
            val linhaJogador = linha()
            linhaJogador.background =
                fundoArredondado(Tema.CARTAO, dp(10).toFloat(), Tema.BORDA, dp(1))
            linhaJogador.setPadding(dp(10), dp(10), dp(10), dp(10))
            linhaJogador.isClickable = true
            linhaJogador.isFocusable = true

            linhaJogador.addView(selo(jogador.posicao, corPosicao(jogador.posicao), 13f))
            val nomeView = texto(jogador.nome, 16f, Tema.TEXTO)
            linhaJogador.addView(
                nomeView,
                LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { leftMargin = dp(10) }
            )
            linhaJogador.addView(texto(jogador.idade.toString(), 15f, Tema.TEXTO))
            linhaJogador.addView(
                selo(jogador.ger.toString(), corGer(jogador.ger), 14f),
                LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { leftMargin = dp(10) }
            )
            linhaJogador.addView(
                texto(jogador.potencial.toString(), 15f, Tema.TEXTO),
                LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { leftMargin = dp(10) }
            )
            linhaJogador.addView(
                texto(formatarDinheiro(jogador.valor), 14f),
                LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { leftMargin = dp(10) }
            )
            linhaJogador.setOnClickListener { mostrarFicha(jogador, clube) }
            coluna.adicionar(linhaJogador, 8)
        }
    }

    private fun mostrarFicha(jogador: Jogador, clube: Clube) {
        val conteudo = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(16), dp(20), dp(8))
        }
        val cabecalho = linha()
        cabecalho.addView(selo(jogador.posicao, corPosicao(jogador.posicao), 14f))
        val info = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        info.adicionar(titulo(jogador.nome, 20f))
        info.adicionar(
            texto("${GeradorMundo.NOMES_POSICAO[jogador.posicao] ?: jogador.posicao} · ${clube.nome}"), 2
        )
        cabecalho.addView(
            info,
            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { leftMargin = dp(12) }
        )
        cabecalho.addView(selo(jogador.ger.toString(), corGer(jogador.ger), 20f))
        conteudo.adicionar(cabecalho)

        conteudo.adicionar(
            texto(
                "Idade: ${jogador.idade} anos · Potencial: ${jogador.potencial} · " +
                    "Valor estimado: ${formatarDinheiro(jogador.valor)}",
                15f, Tema.TEXTO
            ), 14
        )

        for (chave in GeradorMundo.ATRIBUTOS) {
            val valor = jogador.atributos[chave] ?: 0
            val rotulo = if (chave == "FOL") "FÔL" else chave
            val linhaAttr = linha()
            val rotuloView = texto(rotulo, 14f, Tema.TEXTO)
            rotuloView.layoutParams = LinearLayout.LayoutParams(dp(52), WRAP_CONTENT)
            linhaAttr.addView(rotuloView)

            val barra = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            barra.background = fundoArredondado(Color.parseColor("#D5DBDB"), dp(5).toFloat())
            val preenchido = View(this).apply {
                background = fundoArredondado(corGer(valor), dp(5).toFloat())
            }
            barra.addView(preenchido, LinearLayout.LayoutParams(0, dp(10), valor.toFloat()))
            barra.addView(View(this), LinearLayout.LayoutParams(0, dp(10), (100 - valor).toFloat()))
            linhaAttr.addView(
                barra,
                LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply {
                    leftMargin = dp(8); rightMargin = dp(8)
                }
            )
            linhaAttr.addView(texto(valor.toString(), 15f, Tema.TEXTO))
            conteudo.adicionar(linhaAttr, 10)
        }

        AlertDialog.Builder(this)
            .setView(conteudo)
            .setPositiveButton("Fechar", null)
            .show()
    }
}
