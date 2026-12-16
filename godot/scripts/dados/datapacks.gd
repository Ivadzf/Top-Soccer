class_name Datapacks
extends RefCounted

# Datapacks múltiplos (Lote 7, função 8 do beta): vários packs
# instalados ao mesmo tempo em user://datapacks/, escolha na criação
# da carreira, editor no jogo e importar/exportar em JSON.
# Formato próprio documentado no README ("Formato do datapack").
# Pack parcial sobrepõe a base padrão (renomear clubes, mudar
# forças/cores, trocar elencos); pack completo substitui a base.
# Pack inválido é rejeitado com mensagens claras e nunca quebra o
# jogo: a lista mostra o erro e ele não pode ser usado.

const PASTA := "user://datapacks"
const PASTA_IMPORTAR := "user://datapacks/importar"
const PASTA_EXPORTAR := "user://datapacks/exportados"
const ID_PADRAO := "padrao"
const FORMATO := "top-soccer-datapack"
const VERSAO_FORMATO := 1
const CONTINENTES: Array = ["América do Sul", "América do Norte",
	"Europa", "África", "Ásia", "Oceania"]


# ---------- Identidade / metadados ----------

static func slug(texto: String) -> String:
	var limpo := texto.to_lower()
	var trocas := {"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e",
		"ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u",
		"ç": "c", "ñ": "n"}
	for de in trocas:
		limpo = limpo.replace(de, trocas[de])
	var saida := ""
	for i in limpo.length():
		var ch := limpo[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			saida += ch
		elif saida != "" and not saida.ends_with("-"):
			saida += "-"
	return saida.strip_edges().trim_suffix("-").left(48)


static func meta(pack: Dictionary, origem: String) -> Dictionary:
	var clubes := 0
	var jogadores := 0
	for pais in pack.get("paises", []):
		for clube in pais.get("clubes", []):
			clubes += 1
			jogadores += (clube.get("jogadores", []) as Array).size()
	return {
		"id": str(pack.get("id", "")), "nome": str(pack.get("nome", "")),
		"autor": str(pack.get("autor", "")), "versao": str(pack.get("versao", "1.0")),
		"descricao": str(pack.get("descricao", "")),
		"modo": str(pack.get("modo", "parcial")), "origem": origem,
		"paises": (pack.get("paises", []) as Array).size(),
		"clubes": clubes, "jogadores": jogadores, "invalido": false, "erro": "",
	}


static func pack_padrao() -> Dictionary:
	return {
		"formato": FORMATO, "versaoFormato": VERSAO_FORMATO,
		"id": ID_PADRAO, "nome": "Padrão do Top Soccer",
		"autor": "Top Soccer", "versao": "1.0", "modo": "padrao",
		"descricao": "Mundo todo, enxuto: 48 países com elencos gerados.",
		"paises": [],
	}


# ---------- Packs de exemplo (originais, gerados em código) ----------

static func exemplos() -> Array:
	# Brasil enxuto: só o Brasil, clubes com nomes fictícios próprios
	# e forças ajustadas (pack parcial — o resto do mundo fica igual).
	var brasil := {
		"formato": FORMATO, "versaoFormato": VERSAO_FORMATO,
		"id": "brasil-enxuto", "nome": "Brasil enxuto",
		"autor": "Top Soccer", "versao": "1.0", "modo": "parcial",
		"descricao": "Clubes brasileiros com nomes fictícios e forças "
			+ "próprias; o resto do mundo continua o padrão.",
		"paises": [{
			"id": "BRA", "nome": "Brasil", "clubes": [
				{"id": "BRA-1", "nome": "Águia Rubra", "corPrincipal": "#b03030",
					"corSecundaria": "#1a1a1a", "forca": 82},
				{"id": "BRA-2", "nome": "Verde do Parque", "corPrincipal": "#1e7a46",
					"corSecundaria": "#f2f2f2", "forca": 82},
				{"id": "BRA-3", "nome": "Operário da Capital", "corPrincipal": "#222222",
					"corSecundaria": "#f2f2f2", "forca": 79},
				{"id": "BRA-4", "nome": "Tricolor do Morro", "corPrincipal": "#c0392b",
					"corSecundaria": "#222222", "forca": 79},
				{"id": "BRA-5", "nome": "Galo da Serra", "corPrincipal": "#222222",
					"corSecundaria": "#f2f2f2", "forca": 78},
				{"id": "BRA-6", "nome": "Azul do Sul", "corPrincipal": "#1f6fb2",
					"corSecundaria": "#222222", "forca": 77},
				{"id": "BRA-7", "nome": "Colorado Gaúcho", "corPrincipal": "#c22a2a",
					"corSecundaria": "#f2f2f2", "forca": 77},
				{"id": "BRA-8", "nome": "Estrela Solitária", "corPrincipal": "#222222",
					"corSecundaria": "#f2f2f2", "forca": 78},
			],
		}],
	}
	# Mundo clássico: forças niveladas — ninguém dispara, zebra é regra.
	var paises_classico: Array = []
	for pais_def in BaseMundo.PAISES:
		var clubes: Array = []
		var idx := 0
		for clube_def in pais_def["clubes"]:
			idx += 1
			var forca_original: int = int(pais_def["forca"]) + int(clube_def["ajuste"])
			var nivelada: int = int(roundf(72.0 + float(forca_original - 72) * 0.35))
			clubes.append({"id": str(pais_def["id"]) + "-" + str(idx),
				"forca": clampi(nivelada, 62, 80)})
		paises_classico.append({"id": pais_def["id"], "clubes": clubes})
	var classico := {
		"formato": FORMATO, "versaoFormato": VERSAO_FORMATO,
		"id": "mundo-classico", "nome": "Mundo clássico",
		"autor": "Top Soccer", "versao": "1.0", "modo": "parcial",
		"descricao": "Forças de todos os clubes niveladas: liga "
			+ "equilibrada e zebra toda semana.",
		"paises": paises_classico,
	}
	return [brasil, classico]


## Pack completo equivalente à base padrão (sem jogadores: os
## elencos são gerados). É o ponto de partida do editor.
static func pack_completo_do_padrao(nome: String = "Meu datapack") -> Dictionary:
	var paises: Array = []
	for pais_def in BaseMundo.PAISES:
		var clubes: Array = []
		var idx := 0
		for clube_def in pais_def["clubes"]:
			idx += 1
			clubes.append({
				"id": str(pais_def["id"]) + "-" + str(idx),
				"nome": clube_def["nome"],
				"corPrincipal": clube_def["cor1"],
				"corSecundaria": clube_def["cor2"],
				"forca": int(pais_def["forca"]) + int(clube_def["ajuste"]),
			})
		paises.append({
			"id": pais_def["id"], "nome": pais_def["nome"],
			"continente": pais_def["continente"], "forca": pais_def["forca"],
			"pool": pais_def["pool"], "clubes": clubes,
		})
	return {
		"formato": FORMATO, "versaoFormato": VERSAO_FORMATO,
		"id": slug(nome), "nome": nome, "autor": "", "versao": "1.0",
		"modo": "completo",
		"descricao": "Criado a partir do padrão no editor do jogo.",
		"paises": paises,
	}


# ---------- Validação ----------

static func _cor_valida(cor: String) -> bool:
	if cor.length() != 7 or not cor.begins_with("#"):
		return false
	for i in range(1, 7):
		var ch := cor[i].to_lower()
		if not ((ch >= "0" and ch <= "9") or (ch >= "a" and ch <= "f")):
			return false
	return true


## {ok, erros, avisos} — mensagens em PT-BR p/ mostrar na tela.
static func validar(pack: Variant) -> Dictionary:
	var erros: Array = []
	var avisos: Array = []
	if typeof(pack) != TYPE_DICTIONARY:
		return {"ok": false, "erros": ["O arquivo não é um datapack (JSON inválido)."],
			"avisos": []}
	var p: Dictionary = pack
	if p.has("formato") and str(p["formato"]) != FORMATO:
		erros.append("Formato desconhecido: " + str(p["formato"]))
	if int(p.get("versaoFormato", 1)) > VERSAO_FORMATO:
		erros.append("Datapack de uma versão mais nova do jogo.")
	if str(p.get("nome", "")).strip_edges() == "":
		erros.append("Falta o nome do datapack.")
	var modo := str(p.get("modo", "parcial"))
	if modo not in ["parcial", "completo"]:
		erros.append("Modo deve ser \"parcial\" ou \"completo\".")
	var paises: Variant = p.get("paises", [])
	if typeof(paises) != TYPE_ARRAY:
		erros.append("\"paises\" deve ser uma lista.")
		return {"ok": false, "erros": erros, "avisos": avisos}
	if modo == "completo" and paises.is_empty():
		erros.append("Pack completo precisa de pelo menos 1 país.")
	if modo == "parcial" and paises.is_empty():
		avisos.append("Pack parcial vazio: igual ao padrão.")
	var ids_paises := {}
	var ids_clubes := {}
	for pais in paises:
		if typeof(pais) != TYPE_DICTIONARY:
			erros.append("País inválido na lista.")
			continue
		var pais_id := str(pais.get("id", "")).strip_edges().to_upper()
		if pais_id == "":
			erros.append("País sem \"id\" (ex.: \"BRA\").")
			continue
		if ids_paises.has(pais_id):
			erros.append("País repetido: " + pais_id)
		ids_paises[pais_id] = true
		if pais.has("forca") and (int(pais["forca"]) < 30 or int(pais["forca"]) > 99):
			erros.append(pais_id + ": força do país fora de 30–99.")
		var clubes: Variant = pais.get("clubes", [])
		if typeof(clubes) != TYPE_ARRAY:
			erros.append(pais_id + ": \"clubes\" deve ser uma lista.")
			continue
		if modo == "completo" and clubes.size() < 2:
			erros.append(pais_id + ": liga precisa de pelo menos 2 clubes.")
		for clube in clubes:
			if typeof(clube) != TYPE_DICTIONARY:
				erros.append(pais_id + ": clube inválido na lista.")
				continue
			var clube_id := str(clube.get("id", ""))
			if clube_id != "":
				if ids_clubes.has(clube_id):
					erros.append("Clube com id repetido: " + clube_id)
				ids_clubes[clube_id] = true
			var rotulo: String = str(clube.get("nome", clube_id))
			if modo == "completo" and str(clube.get("nome", "")).strip_edges() == "":
				erros.append(pais_id + ": clube sem nome.")
			if clube_id == "" and str(clube.get("nome", "")).strip_edges() == "":
				erros.append(pais_id + ": clube sem id nem nome.")
			for campo_cor in ["corPrincipal", "corSecundaria"]:
				if clube.has(campo_cor) and not _cor_valida(str(clube[campo_cor])):
					erros.append(rotulo + ": " + campo_cor + " deve ser \"#rrggbb\".")
			if clube.has("forca") and (int(clube["forca"]) < 30 or int(clube["forca"]) > 99):
				erros.append(rotulo + ": força fora de 30–99.")
			if clube.has("orcamento") and (int(clube["orcamento"]) < 0
					or int(clube["orcamento"]) > 999):
				erros.append(rotulo + ": orçamento fora de 0–999.")
			var jogadores: Variant = clube.get("jogadores", [])
			if typeof(jogadores) != TYPE_ARRAY:
				erros.append(rotulo + ": \"jogadores\" deve ser uma lista.")
				continue
			if jogadores.size() > 40:
				erros.append(rotulo + ": elenco com mais de 40 jogadores.")
			for j in jogadores:
				if typeof(j) != TYPE_DICTIONARY:
					erros.append(rotulo + ": jogador inválido na lista.")
					continue
				if str(j.get("nome", "")).strip_edges() == "":
					erros.append(rotulo + ": jogador sem nome.")
				if str(j.get("posicao", "")) not in GeradorMundo.POSICOES:
					erros.append(rotulo + ": posição inválida \""
						+ str(j.get("posicao", "")) + "\" (use GL, LD, LE, ZG, VL, MO, PE, PD ou AT).")
				if j.has("idade") and (int(j["idade"]) < 14 or int(j["idade"]) > 50):
					erros.append(rotulo + ": idade fora de 14–50.")
				if j.has("ger") and (int(j["ger"]) < 30 or int(j["ger"]) > 99):
					erros.append(rotulo + ": GER fora de 30–99.")
				if j.has("potencial") and (int(j["potencial"]) < int(j.get("ger", 30))
						or int(j["potencial"]) > 99):
					erros.append(rotulo + ": potencial deve ser >= GER e <= 99.")
	return {"ok": erros.is_empty(), "erros": erros, "avisos": avisos}


# ---------- Geração do mundo a partir do pack ----------

static func _defs_do_padrao() -> Array:
	var paises: Array = []
	for pais_def in BaseMundo.PAISES:
		var clubes: Array = []
		var idx := 0
		for clube_def in pais_def["clubes"]:
			idx += 1
			clubes.append({
				"id": str(pais_def["id"]) + "-" + str(idx),
				"nome": clube_def["nome"], "corPrincipal": clube_def["cor1"],
				"corSecundaria": clube_def["cor2"],
				"forca": int(pais_def["forca"]) + int(clube_def["ajuste"]),
				"orcamento": -1, "jogadores": [],
			})
		paises.append({
			"id": pais_def["id"], "nome": pais_def["nome"],
			"continente": pais_def["continente"], "forca": pais_def["forca"],
			"pool": pais_def["pool"], "clubes": clubes,
		})
	return paises


static func _aplicar_overlay(defs: Array, pack: Dictionary) -> Array:
	for pais_pack in pack.get("paises", []):
		var pais_id := str(pais_pack.get("id", "")).to_upper()
		var pais_def: Dictionary = {}
		for d in defs:
			if str(d["id"]) == pais_id:
				pais_def = d
				break
		if pais_def.is_empty():
			pais_def = {
				"id": pais_id, "nome": str(pais_pack.get("nome", pais_id)),
				"continente": str(pais_pack.get("continente", "Europa")),
				"forca": int(pais_pack.get("forca", 65)),
				"pool": str(pais_pack.get("pool", "en")), "clubes": [],
			}
			defs.append(pais_def)
		if pais_pack.has("nome"):
			pais_def["nome"] = str(pais_pack["nome"])
		if pais_pack.has("continente"):
			pais_def["continente"] = str(pais_pack["continente"])
		if pais_pack.has("forca"):
			pais_def["forca"] = int(pais_pack["forca"])
		for clube_pack in pais_pack.get("clubes", []):
			var clube_def: Dictionary = {}
			for d in pais_def["clubes"]:
				if str(clube_pack.get("id", "")) != "" \
						and str(d["id"]) == str(clube_pack["id"]):
					clube_def = d
					break
				if str(clube_pack.get("id", "")) == "" \
						and str(d["nome"]).to_lower() \
						== str(clube_pack.get("nome", "")).to_lower():
					clube_def = d
					break
			if clube_def.is_empty():
				var novo_id := str(clube_pack.get("id", ""))
				if novo_id == "":
					novo_id = pais_id + "-" + str(pais_def["clubes"].size() + 1)
				clube_def = {
					"id": novo_id, "nome": str(clube_pack.get("nome", novo_id)),
					"corPrincipal": "#2c4f73", "corSecundaria": "#f2f2f2",
					"forca": int(pais_def["forca"]), "orcamento": -1,
					"jogadores": [],
				}
				pais_def["clubes"].append(clube_def)
			for campo in ["nome", "corPrincipal", "corSecundaria"]:
				if clube_pack.has(campo):
					clube_def[campo] = str(clube_pack[campo])
			if clube_pack.has("forca"):
				clube_def["forca"] = int(clube_pack["forca"])
			elif clube_pack.has("ajuste"):
				clube_def["forca"] = int(pais_def["forca"]) + int(clube_pack["ajuste"])
			if clube_pack.has("orcamento"):
				clube_def["orcamento"] = int(clube_pack["orcamento"])
			if clube_pack.has("jogadores"):
				clube_def["jogadores"] = clube_pack["jogadores"]
	return defs


static func _jogador_definido(rng: GeradorMundo.Rng, def: Dictionary,
		id: String, clube_id: String, pais_id: String) -> Dictionary:
	var posicao := str(def.get("posicao", "MO"))
	var ger := clampi(int(def.get("ger", 65)), 30, 99)
	var potencial := clampi(int(def.get("potencial", ger)), ger, 99)
	var atributos: Dictionary = {}
	var perfil: Dictionary = GeradorMundo.PERFIL_ATRIBUTOS[posicao]
	for chave in GeradorMundo.ATRIBUTOS:
		if def.get("atributos", {}).has(chave):
			atributos[chave] = clampi(int(def["atributos"][chave]), 20, 99)
		else:
			var v: float = float(ger) + float(perfil[chave]) \
				+ (rng.proximo_double() * 12.0 - 6.0)
			atributos[chave] = int(roundf(clampf(v, 28.0, 97.0)))
	var idade := clampi(int(def.get("idade", 25)), 14, 50)
	return {
		"id": id, "nome": str(def.get("nome", "Jogador")),
		"posicao": posicao, "idade": idade, "ger": ger,
		"potencial": potencial, "atributos": atributos,
		"valor": GeradorMundo.valor_mercado(ger, idade, potencial),
		"clubeId": clube_id, "paisId": str(def.get("paisId", pais_id)),
	}


static func _mundo_das_defs(defs: Array, seed_texto: String) -> Dictionary:
	var paises: Array = []
	var clubes: Array = []
	var jogadores: Array = []
	for pais_def in defs:
		paises.append({
			"id": pais_def["id"], "nome": pais_def["nome"],
			"continente": pais_def["continente"], "forca": int(pais_def["forca"]),
		})
		var pool: Array = BaseMundo.NOMES.get(
			str(pais_def.get("pool", "en")), BaseMundo.NOMES["en"])
		for clube_def in pais_def["clubes"]:
			var clube_id := str(clube_def["id"])
			var forca := clampi(int(clube_def["forca"]), 30, 99)
			var rng := GeradorMundo.Rng.new(seed_texto + ":" + clube_id)
			var elenco: Array = []
			for jdef in clube_def.get("jogadores", []):
				var j := _jogador_definido(rng, jdef,
					clube_id + "-J" + str(elenco.size() + 1),
					clube_id, str(pais_def["id"]))
				elenco.append(j)
				jogadores.append(j)
			# completa o elenco até o formato padrão (22, todas as
			# posições) com jogadores gerados — pack parcial pode
			# definir só os craques
			for formato in GeradorMundo.FORMATO_ELENCO:
				var tem := 0
				for j in elenco:
					if str(j["posicao"]) == str(formato[0]):
						tem += 1
				while tem < int(formato[1]):
					var j := GeradorMundo._gerar_jogador(rng, pool,
						str(formato[0]), forca,
						clube_id + "-J" + str(elenco.size() + 1),
						clube_id, str(pais_def["id"]))
					elenco.append(j)
					jogadores.append(j)
					tem += 1
			var soma := 0
			for j in elenco:
				soma += int(j["ger"])
			var ger_medio := float(soma) / float(maxi(1, elenco.size()))
			var orcamento := int(clube_def.get("orcamento", -1))
			if orcamento < 0:
				orcamento = GeradorMundo.orcamento_clube(ger_medio)
			clubes.append({
				"id": clube_id, "nome": clube_def["nome"],
				"paisId": pais_def["id"],
				"corPrincipal": clube_def["corPrincipal"],
				"corSecundaria": clube_def["corSecundaria"],
				"forca": forca,
				"gerMedio": roundf(ger_medio * 10.0) / 10.0,
				"orcamento": orcamento,
			})
	return {"seed": seed_texto, "paises": paises, "clubes": clubes,
		"jogadores": jogadores}


## Mundo jogável do pack. Parcial mantém a seed padrão (renomear um
## clube não troca os jogadores gerados); completo tem seed própria.
static func gerar_mundo(pack: Dictionary) -> Dictionary:
	if str(pack.get("modo", "")) == "padrao" or str(pack.get("id", "")) == ID_PADRAO:
		return GeradorMundo.gerar_mundo()
	if str(pack.get("modo", "parcial")) == "completo":
		var defs: Array = []
		for pais_pack in pack.get("paises", []):
			var clubes: Array = []
			var idx := 0
			for clube_pack in pais_pack.get("clubes", []):
				idx += 1
				clubes.append({
					"id": str(clube_pack.get("id",
						str(pais_pack["id"]).to_upper() + "-" + str(idx))),
					"nome": str(clube_pack.get("nome", "Clube")),
					"corPrincipal": str(clube_pack.get("corPrincipal", "#2c4f73")),
					"corSecundaria": str(clube_pack.get("corSecundaria", "#f2f2f2")),
					"forca": int(clube_pack.get("forca",
						int(pais_pack.get("forca", 65))
						+ int(clube_pack.get("ajuste", 0)))),
					"orcamento": int(clube_pack.get("orcamento", -1)),
					"jogadores": clube_pack.get("jogadores", []),
				})
			defs.append({
				"id": str(pais_pack["id"]).to_upper(),
				"nome": str(pais_pack.get("nome", pais_pack["id"])),
				"continente": str(pais_pack.get("continente", "Europa")),
				"forca": int(pais_pack.get("forca", 65)),
				"pool": str(pais_pack.get("pool", "en")), "clubes": clubes,
			})
		return _mundo_das_defs(defs, "pack:" + str(pack.get("id", "sem-id")))
	return _mundo_das_defs(_aplicar_overlay(_defs_do_padrao(), pack),
		GeradorMundo.SEED_PADRAO)


# ---------- Armazenamento (user://datapacks/) ----------

static func _garantir_pastas() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	DirAccess.make_dir_recursive_absolute(PASTA_IMPORTAR)
	DirAccess.make_dir_recursive_absolute(PASTA_EXPORTAR)


static func _caminho(id: String) -> String:
	return PASTA + "/" + id + ".json"


static func _ler_pack_arquivo(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {}
	var texto := arquivo.get_as_text()
	arquivo.close()
	var parsed: Variant = JSON.parse_string(texto)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"_erro": "JSON inválido."}
	return parsed


static func _ids_ocupados() -> Dictionary:
	var ocupados := {ID_PADRAO: true}
	for ex in exemplos():
		ocupados[str(ex["id"])] = true
	_garantir_pastas()
	var dir := DirAccess.open(PASTA)
	if dir != null:
		for arquivo in dir.get_files():
			if arquivo.ends_with(".json"):
				ocupados[arquivo.trim_suffix(".json")] = true
	return ocupados


static func _id_unico(base: String) -> String:
	var ocupados := _ids_ocupados()
	var candidato := slug(base)
	if candidato == "":
		candidato = "meu-datapack"
	if not ocupados.has(candidato):
		return candidato
	var n := 2
	while ocupados.has(candidato + "-" + str(n)):
		n += 1
	return candidato + "-" + str(n)


## Todos os packs: padrão + exemplos + do usuário (inválidos entram
## com "invalido"/"erro" p/ a tela mostrar, sem poder usar).
static func listar() -> Array:
	_garantir_pastas()
	var lista: Array = [meta(pack_padrao(), "jogo")]
	for ex in exemplos():
		lista.append(meta(ex, "exemplo"))
	var dir := DirAccess.open(PASTA)
	if dir != null:
		var arquivos := dir.get_files()
		arquivos.sort()
		for arquivo in arquivos:
			if not arquivo.ends_with(".json"):
				continue
			var pack := _ler_pack_arquivo(PASTA + "/" + arquivo)
			var id := arquivo.trim_suffix(".json")
			if pack.has("_erro"):
				lista.append({"id": id, "nome": arquivo, "autor": "",
					"versao": "", "descricao": "", "modo": "", "origem": "usuario",
					"paises": 0, "clubes": 0, "jogadores": 0,
					"invalido": true, "erro": str(pack["_erro"])})
				continue
			pack["id"] = id
			var v := validar(pack)
			var m := meta(pack, "usuario")
			m["invalido"] = not bool(v["ok"])
			m["erro"] = "; ".join(v["erros"])
			lista.append(m)
	return lista


static func carregar(id: String) -> Dictionary:
	if id == ID_PADRAO:
		return pack_padrao()
	for ex in exemplos():
		if str(ex["id"]) == id:
			return ex.duplicate(true)
	var caminho := _caminho(id)
	if not FileAccess.file_exists(caminho):
		return {}
	var pack := _ler_pack_arquivo(caminho)
	if pack.has("_erro") or not bool(validar(pack)["ok"]):
		return {}
	pack["id"] = id
	return pack


## Salva pack do usuário. Sem sobrescrever, id colidindo ganha
## sufixo. Retorna {ok, id, erro}.
static func salvar(pack: Dictionary, sobrescrever: bool = false) -> Dictionary:
	_garantir_pastas()
	var copia := pack.duplicate(true)
	copia["formato"] = FORMATO
	copia["versaoFormato"] = VERSAO_FORMATO
	if str(copia.get("id", "")) == "" or str(copia["id"]) == ID_PADRAO:
		copia["id"] = _id_unico(str(copia.get("nome", "meu-datapack")))
	elif not sobrescrever and FileAccess.file_exists(_caminho(str(copia["id"]))):
		copia["id"] = _id_unico(str(copia["id"]))
	var v := validar(copia)
	if not bool(v["ok"]):
		return {"ok": false, "id": "", "erro": "; ".join(v["erros"])}
	var arquivo := FileAccess.open(_caminho(str(copia["id"])), FileAccess.WRITE)
	if arquivo == null:
		return {"ok": false, "id": "", "erro": "Não consegui gravar o datapack."}
	arquivo.store_string(JSON.stringify(copia, "\t"))
	arquivo.close()
	return {"ok": true, "id": str(copia["id"]), "erro": ""}


static func excluir(id: String) -> bool:
	if id == ID_PADRAO:
		return false
	var caminho := _caminho(id)
	if not FileAccess.file_exists(caminho):
		return false
	if pack_ativo() == id:
		definir_ativo(ID_PADRAO)
	return DirAccess.remove_absolute(caminho) == OK


## Duplica qualquer pack p/ um pack do usuário editável.
static func duplicar(id: String) -> Dictionary:
	var pack: Dictionary
	if id == ID_PADRAO:
		pack = pack_completo_do_padrao("Cópia do padrão")
	else:
		pack = carregar(id)
		if pack.is_empty():
			return {"ok": false, "id": "", "erro": "Datapack não encontrado."}
		pack["nome"] = str(pack.get("nome", "Datapack")) + " (cópia)"
	pack["id"] = _id_unico(str(pack["nome"]))
	return salvar(pack)


# ---------- Pack ativo p/ nova carreira ----------

static func pack_ativo() -> String:
	_garantir_pastas()
	var caminho := PASTA + "/ativo.txt"
	if FileAccess.file_exists(caminho):
		var arquivo := FileAccess.open(caminho, FileAccess.READ)
		if arquivo != null:
			var id := arquivo.get_as_text().strip_edges()
			arquivo.close()
			if id != "" and not carregar(id).is_empty():
				return id
	return ID_PADRAO


static func definir_ativo(id: String) -> void:
	_garantir_pastas()
	var arquivo := FileAccess.open(PASTA + "/ativo.txt", FileAccess.WRITE)
	if arquivo != null:
		arquivo.store_string(id)
		arquivo.close()


# ---------- Importar / exportar ----------

static func exportar(id: String) -> Dictionary:
	_garantir_pastas()
	var pack := carregar(id)
	if pack.is_empty():
		return {"ok": false, "caminho": "", "erro": "Datapack não encontrado."}
	if id == ID_PADRAO:
		pack = pack_completo_do_padrao("Padrão do Top Soccer")
	var caminho := PASTA_EXPORTAR + "/" + str(pack["id"]) + ".json"
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return {"ok": false, "caminho": "", "erro": "Não consegui exportar."}
	arquivo.store_string(JSON.stringify(pack, "\t"))
	arquivo.close()
	return {"ok": true, "caminho": caminho,
		"caminhoAbsoluto": ProjectSettings.globalize_path(caminho), "erro": ""}


static func importar_texto(texto: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(texto)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "id": "", "erro": "Texto não é um JSON de datapack."}
	var pack: Dictionary = parsed
	var v := validar(pack)
	if not bool(v["ok"]):
		return {"ok": false, "id": "", "erro": "; ".join(v["erros"])}
	pack["id"] = _id_unico(str(pack.get("id", pack.get("nome", "importado"))))
	return salvar(pack)


## Pastas vasculhadas na importação: a do app e Documentos/TopSoccer
## (acessível pelo gerenciador de arquivos, sem root).
static func pastas_importacao() -> Array:
	_garantir_pastas()
	var pastas: Array = [PASTA_IMPORTAR]
	var documentos := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if documentos != "":
		pastas.append(documentos + "/TopSoccer/datapacks")
	return pastas


static func importar_arquivos() -> Array:
	var resultados: Array = []
	for pasta in pastas_importacao():
		var dir := DirAccess.open(pasta)
		if dir == null:
			continue
		for arquivo in dir.get_files():
			if not arquivo.ends_with(".json"):
				continue
			var f := FileAccess.open(pasta + "/" + arquivo, FileAccess.READ)
			if f == null:
				continue
			var texto := f.get_as_text()
			f.close()
			var r := importar_texto(texto)
			r["arquivo"] = arquivo
			resultados.append(r)
	return resultados
