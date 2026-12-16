package br.topsoccer.app.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.View
import br.topsoccer.app.data.Clube
import java.util.Locale

/*
 * Visual próprio do Top Soccer: tema verde-escuro, cartões arredondados,
 * escudos gerados por cores/iniciais (sem assets de nenhum jogo).
 * Só framework Android — nenhum AndroidX.
 */
object Tema {
    val FUNDO: Int = Color.parseColor("#0B1F17")
    val CARTAO: Int = Color.parseColor("#143528")
    val CARTAO_CLARO: Int = Color.parseColor("#1B4634")
    val TEXTO: Int = Color.parseColor("#F2F7F3")
    val TEXTO_SUAVE: Int = Color.parseColor("#A9C4B2")
    val DESTAQUE: Int = Color.parseColor("#2ECC71")
    val DESTAQUE_TEXTO: Int = Color.parseColor("#06281A")
    val PERIGO: Int = Color.parseColor("#E74C3C")
    val BORDA: Int = Color.parseColor("#245C43")
}

fun Context.dp(valor: Int): Int = (valor * resources.displayMetrics.density).toInt()

fun fundoArredondado(cor: Int, raioPx: Float, corBorda: Int? = null, bordaPx: Int = 0): GradientDrawable {
    val d = GradientDrawable()
    d.shape = GradientDrawable.RECTANGLE
    d.cornerRadius = raioPx
    d.setColor(cor)
    if (corBorda != null && bordaPx > 0) d.setStroke(bordaPx, corBorda)
    return d
}

/** Cor do selo de GER: elite/bom/médio/fraco. */
fun corGer(ger: Int): Int = when {
    ger >= 82 -> Color.parseColor("#F1C40F")
    ger >= 76 -> Color.parseColor("#2ECC71")
    ger >= 70 -> Color.parseColor("#F39C12")
    else -> Color.parseColor("#95A5A6")
}

/** Cor do selo de posição por setor do campo. */
fun corPosicao(posicao: String): Int = when (posicao) {
    "GL" -> Color.parseColor("#8E44AD")
    "LD", "LE", "ZG" -> Color.parseColor("#2471A3")
    "VL", "MO" -> Color.parseColor("#1E8449")
    else -> Color.parseColor("#C0392B") // PE, PD, AT
}

fun formatarDinheiro(milhoes: Double): String {
    return if (milhoes >= 1000) {
        "€ " + String.format(Locale("pt", "BR"), "%.2f", milhoes / 1000.0) + " bi"
    } else {
        val texto = if (milhoes == milhoes.toInt().toDouble()) {
            milhoes.toInt().toString()
        } else {
            String.format(Locale("pt", "BR"), "%.1f", milhoes)
        }
        "€ $texto mi"
    }
}

fun formatarGerMedio(gerMedio: Double): String =
    String.format(Locale("pt", "BR"), "%.1f", gerMedio)

fun iniciaisClube(nome: String): String {
    val palavras = nome.replace(Regex("[^A-Za-zÀ-ÿ ]"), "").split(" ")
        .filter { it.length > 2 }
    val iniciais = palavras.take(2).map { it.first() }.joinToString("")
    return (if (iniciais.isEmpty()) nome.take(2) else iniciais).uppercase(Locale("pt", "BR"))
}

/** Escudo gerado: círculo dividido nas duas cores do clube + iniciais. */
class EscudoView(contexto: Context, private val clube: Clube, tamanhoDp: Int) : View(contexto) {

    private val tinta = Paint(Paint.ANTI_ALIAS_FLAG)
    private val tintaTexto = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        textAlign = Paint.Align.CENTER
        setShadowLayer(3f, 0f, 1f, Color.argb(200, 0, 0, 0))
    }
    private val retangulo = RectF()

    init {
        val tamanho = contexto.dp(tamanhoDp)
        layoutParams = android.widget.LinearLayout.LayoutParams(tamanho, tamanho)
        tintaTexto.textSize = tamanho * 0.34f
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val largura = width.toFloat()
        val altura = height.toFloat()
        val margem = largura * 0.03f
        retangulo.set(margem, margem, largura - margem, altura - margem)

        tinta.style = Paint.Style.FILL
        tinta.color = corSegura(clube.corPrincipal)
        canvas.drawArc(retangulo, 90f, 180f, true, tinta) // metade esquerda
        tinta.color = corSegura(clube.corSecundaria)
        canvas.drawArc(retangulo, 270f, 180f, true, tinta) // metade direita

        tinta.style = Paint.Style.STROKE
        tinta.strokeWidth = largura * 0.035f
        tinta.color = Color.argb(160, 255, 255, 255)
        canvas.drawOval(retangulo, tinta)

        val centroY = altura / 2f - (tintaTexto.descent() + tintaTexto.ascent()) / 2f
        canvas.drawText(iniciaisClube(clube.nome), largura / 2f, centroY, tintaTexto)
    }

    private fun corSegura(hex: String): Int = try {
        Color.parseColor(hex)
    } catch (e: Exception) {
        Tema.CARTAO_CLARO
    }
}
