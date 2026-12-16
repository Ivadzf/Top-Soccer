package br.topsoccer.app.state

import android.content.Context
import br.topsoccer.app.data.Clube
import br.topsoccer.app.data.Jogador
import br.topsoccer.app.data.Mundo
import br.topsoccer.app.data.Pais
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.time.Instant

/*
 * Save em 3 slots, arquivos JSON no armazenamento interno do app.
 * Escrita segura: grava em .tmp, mantém .bak da versão anterior e só
 * então move para o arquivo definitivo. Se o definitivo corromper,
 * a leitura cai para o backup. JSON via org.json (framework Android,
 * sem biblioteca externa).
 */
class SaveManager(contexto: Context) {

    private val pasta: File = File(contexto.filesDir, "saves").apply { mkdirs() }

    data class SlotInfo(
        val slot: Int,
        val vazio: Boolean,
        val clubeNome: String? = null,
        val temporada: Int? = null,
        val semana: Int? = null,
        val atualizadoEm: String? = null
    )

    private fun arquivo(slot: Int) = File(pasta, "slot$slot.json")
    private fun arquivoTmp(slot: Int) = File(pasta, "slot$slot.json.tmp")
    private fun arquivoBak(slot: Int) = File(pasta, "slot$slot.json.bak")

    /* ---------- Escrita segura ---------- */

    fun salvar(carreira: Carreira) {
        carreira.atualizadoEm = Instant.now().toString()
        val json = carreiraParaJson(carreira).toString()
        val tmp = arquivoTmp(carreira.slot)
        FileOutputStream(tmp).use { out ->
            out.write(json.toByteArray(Charsets.UTF_8))
            out.flush()
            out.fd.sync()
        }
        val definitivo = arquivo(carreira.slot)
        if (definitivo.exists()) {
            definitivo.copyTo(arquivoBak(carreira.slot), overwrite = true)
        }
        if (!tmp.renameTo(definitivo)) {
            // rename pode falhar em alguns sistemas de arquivos: copia e apaga
            tmp.copyTo(definitivo, overwrite = true)
            tmp.delete()
        }
    }

    /* ---------- Leitura (com fallback p/ backup) ---------- */

    fun carregar(slot: Int): Carreira? {
        lerArquivo(arquivo(slot))?.let { return it }
        return lerArquivo(arquivoBak(slot))
    }

    private fun lerArquivo(arquivo: File): Carreira? {
        if (!arquivo.exists()) return null
        return try {
            val carreira = jsonParaCarreira(JSONObject(arquivo.readText(Charsets.UTF_8)))
            if (carreira.versao != Carreiras.VERSAO_SAVE) null else carreira
        } catch (e: Exception) {
            null
        }
    }

    fun apagar(slot: Int) {
        arquivo(slot).delete()
        arquivoBak(slot).delete()
        arquivoTmp(slot).delete()
    }

    /* ---------- Metadados dos slots (tela inicial) ---------- */

    fun listarSlots(): List<SlotInfo> = (1..TOTAL_SLOTS).map { slot ->
        val carreira = carregar(slot)
        if (carreira == null) {
            SlotInfo(slot = slot, vazio = true)
        } else {
            SlotInfo(
                slot = slot,
                vazio = false,
                clubeNome = carreira.mundo.clube(carreira.clubeId)?.nome ?: carreira.clubeId,
                temporada = carreira.temporada,
                semana = carreira.semana,
                atualizadoEm = carreira.atualizadoEm
            )
        }
    }

    fun primeiroSlotLivre(): Int? = listarSlots().firstOrNull { it.vazio }?.slot

    companion object {
        const val TOTAL_SLOTS = 3
    }

    /* ---------- Serialização JSON ---------- */

    private fun carreiraParaJson(c: Carreira): JSONObject {
        val obj = JSONObject()
        obj.put("versao", c.versao)
        obj.put("slot", c.slot)
        obj.put("criadoEm", c.criadoEm)
        obj.put("atualizadoEm", c.atualizadoEm)
        obj.put("temporada", c.temporada)
        obj.put("semana", c.semana)
        obj.put("clubeId", c.clubeId)
        obj.put("orcamento", c.orcamento)
        obj.put("mundo", mundoParaJson(c.mundo))
        val eventos = JSONArray()
        for (e in c.eventos) {
            val eo = JSONObject()
            eo.put("tipo", e.tipo)
            eo.put("temporada", e.temporada)
            eo.put("semana", e.semana)
            eo.put("em", e.em)
            val dados = JSONObject()
            for ((k, v) in e.dados) dados.put(k, v)
            eo.put("dados", dados)
            eventos.put(eo)
        }
        obj.put("eventos", eventos)
        return obj
    }

    private fun mundoParaJson(m: Mundo): JSONObject {
        val obj = JSONObject()
        obj.put("seed", m.seed)
        val paises = JSONArray()
        for (p in m.paises) {
            val po = JSONObject()
            po.put("id", p.id); po.put("nome", p.nome)
            po.put("continente", p.continente); po.put("forca", p.forca)
            paises.put(po)
        }
        obj.put("paises", paises)
        val clubes = JSONArray()
        for (c in m.clubes) {
            val co = JSONObject()
            co.put("id", c.id); co.put("nome", c.nome); co.put("paisId", c.paisId)
            co.put("corPrincipal", c.corPrincipal); co.put("corSecundaria", c.corSecundaria)
            co.put("forca", c.forca); co.put("gerMedio", c.gerMedio)
            co.put("orcamento", c.orcamento)
            clubes.put(co)
        }
        obj.put("clubes", clubes)
        val jogadores = JSONArray()
        for (j in m.jogadores) {
            val jo = JSONObject()
            jo.put("id", j.id); jo.put("nome", j.nome); jo.put("posicao", j.posicao)
            jo.put("idade", j.idade); jo.put("ger", j.ger); jo.put("potencial", j.potencial)
            val attrs = JSONObject()
            for ((k, v) in j.atributos) attrs.put(k, v)
            jo.put("atributos", attrs)
            jo.put("valor", j.valor); jo.put("clubeId", j.clubeId); jo.put("paisId", j.paisId)
            jogadores.put(jo)
        }
        obj.put("jogadores", jogadores)
        return obj
    }

    private fun jsonParaCarreira(obj: JSONObject): Carreira {
        val eventos = mutableListOf<Evento>()
        val eventosJson = obj.optJSONArray("eventos") ?: JSONArray()
        for (i in 0 until eventosJson.length()) {
            val eo = eventosJson.getJSONObject(i)
            val dados = LinkedHashMap<String, String>()
            val dadosJson = eo.optJSONObject("dados")
            if (dadosJson != null) {
                val chaves = dadosJson.keys()
                while (chaves.hasNext()) {
                    val k = chaves.next()
                    dados[k] = dadosJson.optString(k)
                }
            }
            eventos.add(
                Evento(
                    tipo = eo.getString("tipo"),
                    temporada = eo.getInt("temporada"),
                    semana = eo.getInt("semana"),
                    em = eo.getString("em"),
                    dados = dados
                )
            )
        }
        return Carreira(
            versao = obj.getInt("versao"),
            slot = obj.getInt("slot"),
            criadoEm = obj.getString("criadoEm"),
            atualizadoEm = obj.getString("atualizadoEm"),
            temporada = obj.getInt("temporada"),
            semana = obj.getInt("semana"),
            clubeId = obj.getString("clubeId"),
            orcamento = obj.getInt("orcamento"),
            mundo = jsonParaMundo(obj.getJSONObject("mundo")),
            eventos = eventos
        )
    }

    private fun jsonParaMundo(obj: JSONObject): Mundo {
        val paises = ArrayList<Pais>()
        val paisesJson = obj.getJSONArray("paises")
        for (i in 0 until paisesJson.length()) {
            val po = paisesJson.getJSONObject(i)
            paises.add(
                Pais(
                    id = po.getString("id"),
                    nome = po.getString("nome"),
                    continente = po.getString("continente"),
                    forca = po.getInt("forca")
                )
            )
        }
        val clubes = ArrayList<Clube>()
        val clubesJson = obj.getJSONArray("clubes")
        for (i in 0 until clubesJson.length()) {
            val co = clubesJson.getJSONObject(i)
            clubes.add(
                Clube(
                    id = co.getString("id"),
                    nome = co.getString("nome"),
                    paisId = co.getString("paisId"),
                    corPrincipal = co.getString("corPrincipal"),
                    corSecundaria = co.getString("corSecundaria"),
                    forca = co.getInt("forca"),
                    gerMedio = co.getDouble("gerMedio"),
                    orcamento = co.getInt("orcamento")
                )
            )
        }
        val jogadores = ArrayList<Jogador>()
        val jogadoresJson = obj.getJSONArray("jogadores")
        for (i in 0 until jogadoresJson.length()) {
            val jo = jogadoresJson.getJSONObject(i)
            val atributos = LinkedHashMap<String, Int>()
            val attrsJson = jo.getJSONObject("atributos")
            val chaves = attrsJson.keys()
            while (chaves.hasNext()) {
                val k = chaves.next()
                atributos[k] = attrsJson.getInt(k)
            }
            jogadores.add(
                Jogador(
                    id = jo.getString("id"),
                    nome = jo.getString("nome"),
                    posicao = jo.getString("posicao"),
                    idade = jo.getInt("idade"),
                    ger = jo.getInt("ger"),
                    potencial = jo.getInt("potencial"),
                    atributos = atributos,
                    valor = jo.getDouble("valor"),
                    clubeId = jo.getString("clubeId"),
                    paisId = jo.getString("paisId")
                )
            )
        }
        return Mundo(obj.getString("seed"), paises, clubes, jogadores)
    }
}
