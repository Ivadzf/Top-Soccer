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
import br.topsoccer.app.state.Partida
import br.topsoccer.app.state.SaveManager
import br.topsoccer.app.state.Temporada
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/*
 * Top Soccer — Lote 2 (temporada viva).
 * Uma Activity só, telas construídas com Views programáticas do
 * framework (sem AndroidX/Compose): início com 3 slots, escolha de
 * país/clube, carreira com próxima partida e "Jogar rodada", tabela,
 * resultados, artilharia, elenco com ficha e fim de temporada.
 */
class MainActivity : Activity() {

    private enum class Tela { INICIO, PAISES, CLUBES, CARREIRA, ELENCO, TABELA, RESULTADOS, ARTILHARIA, FIM_TEMPORADA }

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
            Tela.TABELA -> mostrarTabela()
            Tela.RESULTADOS -> mostrarResultados()
            Tela.ARTILHARIA -> mostrarArtilharia()
            Tela.FIM_TEMPORADA -> mostrarFimTemporada()
        }
    }

    @Deprecated("Navegação interna entre telas do Lote 1")
    override fun onBackPressed() {
        when (telaAtual) {
            Tela.PAISES -> mostrarInicio()
            Tela.CLUBES -> mostrarPaises()
            Tela.ELENCO, Tela.TABELA, Tela.RESULTADOS,
            Tela.ARTILHARIA, Tela.FIM_TEMPORADA -> mostrarCarreira()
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

        // ---- Lote 2: posição, próxima partida e ações da temporada ----
        val posicao = Temporada.posicaoNaLiga(atual, clube.id)
        val totalLiga = atual.mundo.clubesDoPais(clube.paisId).size
        if (posicao > 0) {
            coluna.adicionar(
                texto("Posição na liga: ${posicao}º de $totalLiga", 16f, Tema.TEXTO), 16
            )
        }
        val cartaoProxima = cartao()
        if (atual.temporadaEncerrada) {
            cartaoProxima.adicionar(titulo("Temporada encerrada 🏆", 18f))
            cartaoProxima.adicionar(
                texto("Veja o resumo e inicie a temporada ${atual.temporada + 1}."), 4
            )
        } else {
            val proxima = Temporada.proximaPartida(atual)
            cartaoProxima.adicionar(titulo("Próxima partida", 18f))
            if (proxima != null) {
                val mandante = atual.mundo.clube(proxima.mandanteId)
                val visitante = atual.mundo.clube(proxima.visitanteId)
                val emCasa = proxima.mandanteId == clube.id
                cartaoProxima.adicionar(
                    texto(
                        "${mandante?.nome ?: "?"} x ${visitante?.nome ?: "?"} · " +
                            "Rodada ${proxima.rodada}" + if (emCasa) " · em casa" else " · fora",
                        16f, Tema.TEXTO
                    ), 4
                )
            } else {
                cartaoProxima.adicionar(
                    texto("Sua liga já acabou; jogue as rodadas restantes do mundo."), 4
                )
            }
        }
        coluna.adicionar(cartaoProxima, 12)

        if (atual.temporadaEncerrada) {
            coluna.adicionar(
                botao("Resumo da temporada", primario = true) { mostrarFimTemporada() }, 20
            )
        } else {
            coluna.adicionar(
                botao(rotuloJogarRodada(atual), primario = true) { jogarRodada() }, 20
            )
        }
        val linhaAcoes = linha()
        linhaAcoes.addView(
            botao("Tabela") { mostrarTabela() },
            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f)
        )
        linhaAcoes.addView(
            botao("Resultados") { mostrarResultados() },
            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { leftMargin = dp(10) }
        )
        linhaAcoes.addView(
            botao("Artilharia") { mostrarArtilharia() },
            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { leftMargin = dp(10) }
        )
        coluna.adicionar(linhaAcoes, 12)

        coluna.adicionar(botao("Elenco") { mostrarElenco() }, 12)
        coluna.adicionar(
            botao("Salvar agora") {
                saves.salvar(atual)
                Toast.makeText(this, "Carreira salva ✓", Toast.LENGTH_SHORT).show()
            }, 12
        )
        coluna.adicionar(botao("Menu inicial") { mostrarInicio() }, 12)
    }


    /* ================= Temporada (Lote 2) ================= */

    private fun jogarRodada() {
        val atual = carreira ?: run { mostrarInicio(); return }
        Temporada.jogarSemana(atual)
        // liga do jogador já acabou (ligas pequenas): simula o resto do
        // mundo de uma vez, sem cliques em semanas sem jogo do clube
        while (!atual.temporadaEncerrada && Temporada.proximaPartida(atual) == null) {
            Temporada.jogarSemana(atual)
        }
        saves.salvar(atual)
        if (atual.temporadaEncerrada) mostrarFimTemporada() else mostrarResultados()
    }

    private fun rotuloJogarRodada(atual: Carreira): String =
        if (Temporada.proximaPartida(atual) == null) {
            "▶ Simular até o fim da temporada"
        } else {
            "▶ Jogar rodada ${atual.semana}"
        }

    private fun linhaPartida(partida: Partida, destacarClubeId: String): LinearLayout {
        val atual = carreira!!
        val mandante = atual.mundo.clube(partida.mandanteId)
        val visitante = atual.mundo.clube(partida.visitanteId)
        val meuJogo = partida.mandanteId == destacarClubeId ||
            partida.visitanteId == destacarClubeId
        val linhaJogo = linha()
        linhaJogo.background = fundoArredondado(
            if (meuJogo) Tema.CARTAO_CLARO else Tema.CARTAO,
            dp(10).toFloat(), Tema.BORDA, dp(1)
        )
        linhaJogo.setPadding(dp(12), dp(10), dp(12), dp(10))
        val nomeM = texto(mandante?.nome ?: "?", 15f, Tema.TEXTO)
        nomeM.gravity = Gravity.END
        linhaJogo.addView(nomeM, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
        val placar = if (partida.jogada) {
            "${partida.golsMandante} x ${partida.golsVisitante}"
        } else {
            "x"
        }
        val placarView = titulo(placar, 16f)
        placarView.gravity = Gravity.CENTER
        linhaJogo.addView(
            placarView,
            LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply {
                leftMargin = dp(10); rightMargin = dp(10)
            }
        )
        linhaJogo.addView(
            texto(visitante?.nome ?: "?", 15f, Tema.TEXTO),
            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f)
        )
        return linhaJogo
    }

    private fun mostrarResultados() {
        val atual = carreira ?: run { mostrarInicio(); return }
        val clube = meuClube() ?: run { mostrarInicio(); return }
        telaAtual = Tela.RESULTADOS
        val coluna = novaTela()
        coluna.adicionar(botao("‹ Voltar") { mostrarCarreira() })
        val resultados = Temporada.ultimosResultadosLiga(atual, clube.paisId)
        if (resultados.isEmpty()) {
            coluna.adicionar(titulo("Resultados", 22f), 16)
            coluna.adicionar(texto("Nenhuma rodada jogada ainda. Jogue a primeira rodada!"), 6)
        } else {
            coluna.adicionar(titulo("Resultados — Rodada ${resultados.first().rodada}", 22f), 16)
            coluna.adicionar(texto("Liga: ${atual.mundo.pais(clube.paisId)?.nome ?: ""}"), 4)
            for (partida in resultados) {
                coluna.adicionar(linhaPartida(partida, clube.id), 8)
            }
        }
        // próximas partidas do clube (calendário)
        val proximas = atual.partidas
            .filter { !it.jogada && (it.mandanteId == clube.id || it.visitanteId == clube.id) }
            .sortedBy { it.rodada }
            .take(5)
        if (proximas.isNotEmpty()) {
            coluna.adicionar(titulo("Próximos jogos", 18f), 24)
            for (partida in proximas) {
                coluna.adicionar(texto("Rodada ${partida.rodada}"), 10)
                coluna.adicionar(linhaPartida(partida, clube.id), 4)
            }
        }
        if (!atual.temporadaEncerrada) {
            coluna.adicionar(
                botao(rotuloJogarRodada(atual), primario = true) { jogarRodada() }, 24
            )
        }
        coluna.adicionar(botao("Tabela") { mostrarTabela() }, 12)
    }

    private fun celulaTabela(textoCelula: String, peso: Float, negrito: Boolean = false): TextView {
        val celula = texto(textoCelula, 14f, Tema.TEXTO)
        celula.gravity = Gravity.CENTER
        if (negrito) celula.setTypeface(celula.typeface, Typeface.BOLD)
        celula.layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, peso)
        return celula
    }

    private fun mostrarTabela() {
        val atual = carreira ?: run { mostrarInicio(); return }
        val clube = meuClube() ?: run { mostrarInicio(); return }
        telaAtual = Tela.TABELA
        val coluna = novaTela()
        coluna.adicionar(botao("‹ Voltar") { mostrarCarreira() })
        coluna.adicionar(
            titulo("Tabela — ${atual.mundo.pais(clube.paisId)?.nome ?: ""}", 22f), 16
        )
        coluna.adicionar(texto("Temporada ${atual.temporada} · Semana ${atual.semana}"), 4)

        val cabecalho = linha()
        cabecalho.setPadding(dp(8), dp(8), dp(8), dp(4))
        cabecalho.addView(celulaTabela("#", 0.6f, true))
        val nomeCab = texto("Clube", 14f, Tema.TEXTO)
        nomeCab.setTypeface(nomeCab.typeface, Typeface.BOLD)
        nomeCab.layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, 3.2f)
        cabecalho.addView(nomeCab)
        for (rotulo in listOf("P", "J", "V", "E", "D", "GP", "GC", "SG")) {
            cabecalho.addView(celulaTabela(rotulo, 0.8f, true))
        }
        coluna.adicionar(cabecalho, 12)

        val tabela = Temporada.tabela(atual, clube.paisId)
        tabela.forEachIndexed { indice, linhaTab ->
            val clubeLinha = atual.mundo.clube(linhaTab.clubeId)
            val meu = linhaTab.clubeId == clube.id
            val linhaView = linha()
            linhaView.background = fundoArredondado(
                if (meu) Tema.CARTAO_CLARO else Tema.CARTAO,
                dp(8).toFloat(), Tema.BORDA, dp(1)
            )
            linhaView.setPadding(dp(8), dp(8), dp(8), dp(8))
            linhaView.addView(celulaTabela("${indice + 1}", 0.6f, meu))
            val nome = texto(clubeLinha?.nome ?: linhaTab.clubeId, 14f, Tema.TEXTO)
            if (meu) nome.setTypeface(nome.typeface, Typeface.BOLD)
            nome.layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, 3.2f)
            linhaView.addView(nome)
            linhaView.addView(celulaTabela(linhaTab.pontos.toString(), 0.8f, true))
            linhaView.addView(celulaTabela(linhaTab.jogos.toString(), 0.8f))
            linhaView.addView(celulaTabela(linhaTab.vitorias.toString(), 0.8f))
            linhaView.addView(celulaTabela(linhaTab.empates.toString(), 0.8f))
            linhaView.addView(celulaTabela(linhaTab.derrotas.toString(), 0.8f))
            linhaView.addView(celulaTabela(linhaTab.golsPro.toString(), 0.8f))
            linhaView.addView(celulaTabela(linhaTab.golsContra.toString(), 0.8f))
            linhaView.addView(celulaTabela(linhaTab.saldo.toString(), 0.8f))
            coluna.adicionar(linhaView, 6)
        }
        coluna.adicionar(botao("Artilharia") { mostrarArtilharia() }, 20)
    }

    private fun mostrarArtilharia() {
        val atual = carreira ?: run { mostrarInicio(); return }
        val clube = meuClube() ?: run { mostrarInicio(); return }
        telaAtual = Tela.ARTILHARIA
        val coluna = novaTela()
        coluna.adicionar(botao("‹ Voltar") { mostrarCarreira() })
        coluna.adicionar(
            titulo("Artilharia — ${atual.mundo.pais(clube.paisId)?.nome ?: ""}", 22f), 16
        )
        val artilharia = Temporada.artilharia(atual, clube.paisId).take(25)
        if (artilharia.isEmpty()) {
            coluna.adicionar(texto("Nenhum gol ainda nesta temporada."), 8)
            return
        }
        val cabecalho = linha()
        cabecalho.setPadding(dp(8), dp(8), dp(8), dp(4))
        cabecalho.addView(celulaTabela("#", 0.6f, true))
        val nomeCab = texto("Jogador", 14f, Tema.TEXTO)
        nomeCab.setTypeface(nomeCab.typeface, Typeface.BOLD)
        nomeCab.layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, 3.4f)
        cabecalho.addView(nomeCab)
        for (rotulo in listOf("J", "G", "A")) {
            cabecalho.addView(celulaTabela(rotulo, 0.8f, true))
        }
        coluna.adicionar(cabecalho, 12)

        artilharia.forEachIndexed { indice, (jogador, stats) ->
            val meu = jogador.clubeId == clube.id
            val linhaView = linha()
            linhaView.background = fundoArredondado(
                if (meu) Tema.CARTAO_CLARO else Tema.CARTAO,
                dp(8).toFloat(), Tema.BORDA, dp(1)
            )
            linhaView.setPadding(dp(8), dp(8), dp(8), dp(8))
            linhaView.addView(celulaTabela("${indice + 1}", 0.6f, meu))
            val nome = texto(
                "${jogador.nome} (${jogador.posicao}) · " +
                    (atual.mundo.clube(jogador.clubeId)?.nome ?: ""),
                14f, Tema.TEXTO
            )
            if (meu) nome.setTypeface(nome.typeface, Typeface.BOLD)
            nome.layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, 3.4f)
            linhaView.addView(nome)
            linhaView.addView(celulaTabela(stats.jogos.toString(), 0.8f))
            linhaView.addView(celulaTabela(stats.gols.toString(), 0.8f, true))
            linhaView.addView(celulaTabela(stats.assistencias.toString(), 0.8f))
            coluna.adicionar(linhaView, 6)
        }
    }

    private fun mostrarFimTemporada() {
        val atual = carreira ?: run { mostrarInicio(); return }
        val clube = meuClube() ?: run { mostrarInicio(); return }
        if (!atual.temporadaEncerrada) { mostrarCarreira(); return }
        telaAtual = Tela.FIM_TEMPORADA
        val resumo = Temporada.resumoFim(atual)
        val campeao = resumo.campeaoLigaId?.let { atual.mundo.clube(it) }
        val artilheiro = Temporada.artilharia(atual, clube.paisId).firstOrNull()

        val coluna = novaTela()
        coluna.adicionar(titulo("🏆 Fim da temporada ${resumo.temporada}", 26f))
        val cartao = cartao()
        cartao.adicionar(
            texto(
                "Campeão da liga: ${campeao?.nome ?: "—"}",
                17f, Tema.TEXTO
            )
        )
        cartao.adicionar(
            texto(
                "Sua posição: ${resumo.posicaoJogador}º de ${resumo.totalClubesLiga} " +
                    "(${clube.nome})",
                16f, Tema.TEXTO
            ), 8
        )
        if (artilheiro != null) {
            cartao.adicionar(
                texto(
                    "Artilheiro: ${artilheiro.first.nome} " +
                        "(${atual.mundo.clube(artilheiro.first.clubeId)?.nome ?: ""}) — " +
                        "${artilheiro.second.gols} gols",
                    16f, Tema.TEXTO
                ), 8
            )
        }
        cartao.adicionar(
            texto(
                "Prêmio por posição: ${formatarDinheiro(resumo.premio.toDouble())} " +
                    "(creditado ao iniciar a nova temporada)",
                16f, Tema.TEXTO
            ), 8
        )
        coluna.adicionar(cartao, 16)

        coluna.adicionar(botao("Tabela final") { mostrarTabela() }, 16)
        coluna.adicionar(
            botao("▶ Iniciar temporada ${atual.temporada + 1}", primario = true) {
                val premio = Temporada.iniciarNovaTemporada(atual)
                saves.salvar(atual)
                Toast.makeText(
                    this,
                    "Temporada ${atual.temporada} começou! Prêmio: " +
                        formatarDinheiro(premio.toDouble()),
                    Toast.LENGTH_LONG
                ).show()
                mostrarCarreira()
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
            val statsElenco = atual.stats[jogador.id]
            linhaJogador.addView(
                texto(
                    "${statsElenco?.gols ?: 0}G/${statsElenco?.assistencias ?: 0}A",
                    13f
                ),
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
        val statsJogador = carreira?.stats?.get(jogador.id)
        conteudo.adicionar(
            texto(
                "Na temporada: ${statsJogador?.jogos ?: 0} jogos · " +
                    "${statsJogador?.gols ?: 0} gols · " +
                    "${statsJogador?.assistencias ?: 0} assistências",
                15f, Tema.TEXTO
            ), 6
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
