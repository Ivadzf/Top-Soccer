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
const PASTA_LOGOS := "user://datapacks/logos"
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
	# pack cosmético de ZIP guarda os nomes renomeados fora dos
	# clubes (nomesJogadores); conta p/ a lista não mostrar 0
	if typeof(pack.get("nomesJogadores")) == TYPE_ARRAY:
		jogadores += (pack["nomesJogadores"] as Array).size()
	if typeof(pack.get("paises")) == TYPE_ARRAY:
		for pais in pack["paises"]:
			if typeof(pais) != TYPE_DICTIONARY \
					or typeof(pais.get("clubes")) != TYPE_ARRAY:
				continue
			for clube in pais["clubes"]:
				if typeof(clube) != TYPE_DICTIONARY:
					continue
				clubes += 1
				if typeof(clube.get("jogadores")) == TYPE_ARRAY:
					jogadores += (clube["jogadores"] as Array).size()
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


## Resultado da validação com a lista de erros limitada: pack
## muito quebrado gera centenas de erros repetidos e a mensagem
## na tela viraria um paredão — mostra os primeiros e resume.
static func _resultado_validacao(erros: Array, avisos: Array) -> Dictionary:
	if erros.size() > 12:
		var total := erros.size()
		erros = erros.slice(0, 12)
		erros.append("… e mais %d erro(s) do mesmo tipo." % (total - 12))
	return {"ok": erros.is_empty(), "erros": erros, "avisos": avisos}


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
	var modo := str(p.get("modo", "parcial")).strip_edges().to_lower()
	if modo not in ["parcial", "completo"]:
		erros.append("Modo deve ser \"parcial\" ou \"completo\".")
	var paises: Variant = p.get("paises", [])
	if typeof(paises) != TYPE_ARRAY:
		erros.append("\"paises\" deve ser uma lista.")
		return _resultado_validacao(erros, avisos)
	if modo == "completo" and paises.is_empty():
		erros.append("Pack completo precisa de pelo menos 1 país.")
	if modo == "parcial" and paises.is_empty():
		avisos.append("Pack parcial vazio: igual ao padrão.")
	if p.has("nomesJogadores") and typeof(p["nomesJogadores"]) != TYPE_ARRAY:
		erros.append("\"nomesJogadores\" deve ser uma lista de nomes.")
	if p.has("logos") and typeof(p["logos"]) != TYPE_DICTIONARY:
		erros.append("\"logos\" deve ser um mapa clube -> arquivo.")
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
	return _resultado_validacao(erros, avisos)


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
## Cosmético de pack importado de ZIP: nomes de jogadores na ordem
## da base e logos por clube. Só renomeia/troca imagem — atributos,
## posições e estrutura continuam os gerados.
static func _aplicar_cosmetico(mundo: Dictionary, pack: Dictionary) -> Dictionary:
	var nomes: Array = pack.get("nomesJogadores", []) \
		if typeof(pack.get("nomesJogadores")) == TYPE_ARRAY else []
	for i in mini(nomes.size(), mundo["jogadores"].size()):
		var nome := str(nomes[i]).strip_edges()
		if nome != "":
			mundo["jogadores"][i]["nome"] = nome
	var logos: Dictionary = pack.get("logos", {}) \
		if typeof(pack.get("logos")) == TYPE_DICTIONARY else {}
	for clube in mundo["clubes"]:
		if logos.has(str(clube["id"])):
			clube["logo"] = str(logos[str(clube["id"])])
	return mundo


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
		return _aplicar_cosmetico(
			_mundo_das_defs(defs, "pack:" + str(pack.get("id", "sem-id"))), pack)
	return _aplicar_cosmetico(_mundo_das_defs(
		_aplicar_overlay(_defs_do_padrao(), pack),
		GeradorMundo.SEED_PADRAO), pack)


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
	var json := JSON.new()
	if json.parse(texto.trim_prefix("\ufeff")) != OK:
		return {"_erro": "JSON quebrado na linha %d: %s"
			% [json.get_error_line() + 1, json.get_error_message()]}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {"_erro": "O arquivo não é um datapack (JSON sem objeto)."}
	return json.data


static func _ids_ocupados() -> Dictionary:
	var ocupados := {ID_PADRAO: true}
	for ex in exemplos():
		ocupados[str(ex["id"])] = true
	_garantir_pastas()
	var dir := DirAccess.open(PASTA)
	if dir != null:
		for arquivo in dir.get_files():
			if arquivo.to_lower().ends_with(".json"):
				ocupados[arquivo.get_basename()] = true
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
			if not arquivo.to_lower().ends_with(".json"):
				continue
			var pack := _ler_pack_arquivo(PASTA + "/" + arquivo)
			var id := arquivo.get_basename()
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
	# nome/id vindos de arquivo estranho (SAF sem nome, JSON com
	# id "Meu Pack!" ou "../x") nunca podem gerar pack inválido
	# nem caminho fora da pasta: nome vazio deriva do id, id vira
	# slug (só a-z, 0-9 e "-")
	copia["nome"] = str(copia.get("nome", "")).strip_edges()
	if str(copia["nome"]) == "":
		var do_id := str(copia.get("id", "")).replace("-", " ") \
			.replace("_", " ").strip_edges()
		copia["nome"] = do_id if do_id != "" else "Meu datapack"
	if copia.has("modo"):
		copia["modo"] = str(copia["modo"]).strip_edges().to_lower()
	var id_slug := slug(str(copia.get("id", "")))
	if id_slug == "" or id_slug == ID_PADRAO:
		copia["id"] = _id_unico(str(copia["nome"]))
	elif not sobrescrever and FileAccess.file_exists(_caminho(id_slug)):
		copia["id"] = _id_unico(id_slug)
	else:
		copia["id"] = id_slug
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
	_apagar_pasta(PASTA_LOGOS + "/" + id)
	return DirAccess.remove_absolute(caminho) == OK


static func _apagar_pasta(caminho: String) -> void:
	var dir := DirAccess.open(caminho)
	if dir == null:
		return
	for arquivo in dir.get_files():
		DirAccess.remove_absolute(caminho + "/" + arquivo)
	for sub in dir.get_directories():
		_apagar_pasta(caminho + "/" + sub)
	DirAccess.remove_absolute(caminho)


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
	var id_antigo := str(pack.get("id", ""))
	pack["id"] = _id_unico(str(pack["nome"]))
	var r := salvar(pack)
	# logos importados de ZIP acompanham a cópia (pasta própria)
	if bool(r["ok"]) and pack.has("logos"):
		var origem := PASTA_LOGOS + "/" + id_antigo
		var destino := PASTA_LOGOS + "/" + str(r["id"])
		var dir := DirAccess.open(origem)
		if dir != null:
			DirAccess.make_dir_recursive_absolute(destino)
			for arquivo in dir.get_files():
				DirAccess.copy_absolute(origem + "/" + arquivo,
					destino + "/" + arquivo)
			var copia := carregar(str(r["id"]))
			var logos: Dictionary = copia.get("logos", {})
			for clube_id in logos:
				logos[clube_id] = str(logos[clube_id]).replace(
					"/" + id_antigo + "/", "/" + str(r["id"]) + "/")
			copia["logos"] = logos
			salvar(copia, true)
	return r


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
	# BOM colado de editor/arquivo Windows quebra o parse; fora ele
	var limpo := texto.strip_edges().trim_prefix("\ufeff").strip_edges()
	if limpo == "":
		return {"ok": false, "id": "", "nome": "",
			"erro": "Nada p/ importar: o texto está vazio."}
	var json := JSON.new()
	if json.parse(limpo) != OK:
		return {"ok": false, "id": "", "nome": "",
			"erro": "JSON quebrado na linha %d: %s"
				% [json.get_error_line() + 1, json.get_error_message()]}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "id": "", "nome": "",
			"erro": "O texto é JSON, mas não um datapack (falta o objeto {…})."}
	var pack: Dictionary = json.data
	if str(pack.get("nome", "")).strip_edges() == "" \
			and str(pack.get("id", "")).strip_edges() != "":
		pack["nome"] = str(pack["id"]).replace("-", " ").replace("_", " ")
	var v := validar(pack)
	if not bool(v["ok"]):
		return {"ok": false, "id": "", "erro": "; ".join(v["erros"])}
	pack["id"] = _id_unico(str(pack.get("id", pack.get("nome", "importado"))))
	var r := salvar(pack)
	r["nome"] = str(pack.get("nome", "Datapack"))
	return r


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
			if arquivo.to_lower().ends_with(".zip"):
				var rz := importar_zip(pasta + "/" + arquivo)
				rz["arquivo"] = arquivo
				resultados.append(rz)
				continue
			if not arquivo.to_lower().ends_with(".json"):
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


## Nome de exibição derivado do caminho/URI escolhido. No SAF do
## Android (Godot 4.6+) o seletor devolve uma URI content://, não
## um caminho: vindo do armazenamento ela traz o nome codificado
## (…/document/primary%3ADownload%2FBRAZIL_2014.zip), mas vindo
## de Downloads/WhatsApp ela é opaca, sem nome nem extensão
## (…/document/msf%3A123456). Extrai o que der; o resto do
## pipeline não pode depender desse nome.
static func _nome_exibicao(caminho: String) -> String:
	var decodificado := caminho.uri_decode().replace("\\", "/")
	# fragmento/query da URI não fazem parte do nome
	for corte in ["#", "?"]:
		var pos := decodificado.find(corte)
		if pos >= 0:
			decodificado = decodificado.substr(0, pos)
	var nome := decodificado.get_file()
	# "msf:123456" / "primary:Download" sem arquivo no fim: o que
	# sobra depois do último ":" é id opaco ou pasta, não nome
	if nome.contains(":"):
		nome = nome.substr(nome.rfind(":") + 1)
	return nome.strip_edges()


## Nome aproveitável p/ batizar o pack? Id opaco do SAF (só
## dígitos), nome só de símbolos ou vazio não servem.
static func _nome_aproveitavel(nome: String) -> bool:
	var base := nome.get_basename()
	if base.strip_edges() == "":
		return false
	var tem_letra := false
	var so_digitos := true
	for i in base.length():
		var codigo := base.unicode_at(i)
		if (codigo >= 65 and codigo <= 90) or (codigo >= 97 and codigo <= 122) \
				or (codigo > 127 and not (codigo >= 0x2000
					and codigo <= 0x2BFF)):
			# >127 cobre acento/CJK; 2000–2BFF é pontuação/símbolo
			# (⚽ etc.), que sozinho não batiza pack
			tem_letra = true
		if codigo < 48 or codigo > 57:
			so_digitos = false
	if tem_letra:
		return true
	# "2014.zip" é nome de verdade; "1566307961577" é id/cópia do SAF
	return so_digitos and base.length() <= 12 \
		and nome.get_extension().to_lower() in ["zip", "json"]


## Nome seguro p/ a cópia temporária na pasta do app: sem
## caracteres que o sistema de arquivos rejeita, sem passar do
## limite de nome (255 bytes no Android) e com a extensão certa
## do conteúdo farejado, não a do nome que veio do seletor.
static func _nome_copia(nome_exibicao: String, extensao: String) -> String:
	var base := ""
	if _nome_aproveitavel(nome_exibicao):
		base = nome_exibicao.get_basename()
	for proibido in ["<", ">", ":", "\"", "/", "\\", "|", "?", "*"]:
		base = base.replace(proibido, " ")
	base = base.strip_edges().left(80).strip_edges()
	if base == "":
		base = "datapack-importado"
	return base + "." + extensao

## Caminho livre na pasta de importação p/ cópia temporária:
## nunca sobrescreve (nem apaga depois) um arquivo que o usuário
## já tinha colocado lá com o mesmo nome.
static func _caminho_copia_livre(nome_copia: String) -> String:
	var candidato := PASTA_IMPORTAR + "/" + nome_copia
	if not FileAccess.file_exists(candidato):
		return candidato
	var base := nome_copia.get_basename()
	var ext := nome_copia.get_extension()
	var n := 2
	while FileAccess.file_exists(
			PASTA_IMPORTAR + "/" + base + " (" + str(n) + ")." + ext):
		n += 1
	return PASTA_IMPORTAR + "/" + base + " (" + str(n) + ")." + ext

## Lê o arquivo inteiro em blocos. Não usa get_length(): numa URI
## content:// o tamanho pode vir 0/desconhecido mesmo com o
## arquivo cheio, e get_buffer(0) rejeitaria um pack válido como
## "vazio".
static func _ler_bytes(origem: FileAccess) -> PackedByteArray:
	var bytes := PackedByteArray()
	while not origem.eof_reached():
		var bloco := origem.get_buffer(1024 * 1024)
		if bloco.is_empty():
			break
		bytes.append_array(bloco)
	return bytes


static func _eh_zip(bytes: PackedByteArray) -> bool:
	# PK\x03\x04 (normal), PK\x05\x06 (vazio), PK\x07\x08 (dividido)
	return bytes.size() >= 4 and bytes[0] == 0x50 and bytes[1] == 0x4B \
		and bytes[2] in [0x03, 0x05, 0x07] and bytes[3] in [0x04, 0x06, 0x08]


## Importa um arquivo escolhido pelo seletor nativo (SAF no
## Android), de qualquer pasta (Downloads etc.), sem permissão
## ampla de armazenamento. No Android o Godot entrega uma URI
## content:// que o FileAccess lê direto, mas que pode não ter
## nome nem extensão (Downloads/WhatsApp) — por isso NÃO
## rejeitamos pela extensão: lemos os bytes primeiro e farejamos
## o conteúdo (assinatura ZIP ou JSON). Copiamos p/ a pasta do
## app antes de importar e apagamos a cópia depois, assim o
## pipeline é o mesmo do "Buscar arquivos" e não depende do
## arquivo original continuar acessível.
static func importar_caminho(caminho: String) -> Dictionary:
	var nome_exibicao := _nome_exibicao(caminho)
	var rotulo := nome_exibicao if _nome_aproveitavel(nome_exibicao) \
		else "arquivo escolhido"
	var origem := FileAccess.open(caminho, FileAccess.READ)
	if origem == null:
		return {"ok": false, "id": "", "nome": "", "arquivo": nome_exibicao,
			"erro": "Não consegui ler o " + rotulo + " (erro %d). "
				% FileAccess.get_open_error()
				+ "Tente de novo pelo seletor, ou copie o pack p/ a "
				+ "pasta Downloads e escolha de lá."}
	var bytes := _ler_bytes(origem)
	origem.close()
	if bytes.is_empty():
		return {"ok": false, "id": "", "nome": "", "arquivo": nome_exibicao,
			"erro": "O " + rotulo + " está vazio (0 bytes)."}
	var extensao_original := nome_exibicao.get_extension().to_lower()
	var tipo := ""
	if _eh_zip(bytes):
		tipo = "zip"
	else:
		var texto := _decodificar_texto(bytes.slice(0, 4096)) \
			.strip_edges().trim_prefix("\ufeff").strip_edges()
		if texto.begins_with("{"):
			tipo = "json"
	if tipo == "":
		var detalhe := "não é um ZIP da comunidade nem um JSON do Top Soccer"
		if extensao_original == "zip":
			detalhe = "tem extensão .zip mas não é um ZIP válido " \
				+ "(arquivo corrompido ou download incompleto)"
		elif extensao_original == "json":
			detalhe = "tem extensão .json mas o conteúdo não é JSON"
		return {"ok": false, "id": "", "nome": "", "arquivo": nome_exibicao,
			"erro": "O " + rotulo + " " + detalhe + ". Escolha um "
				+ ".zip da comunidade ou um .json do Top Soccer."}
	_garantir_pastas()
	var nome_copia := _nome_copia(nome_exibicao, tipo)
	var copia := _caminho_copia_livre(nome_copia)
	var destino := FileAccess.open(copia, FileAccess.WRITE)
	if destino == null:
		return {"ok": false, "id": "", "nome": "", "arquivo": nome_exibicao,
			"erro": "Não consegui copiar o " + rotulo
				+ " p/ a pasta do jogo (erro %d)."
				% FileAccess.get_open_error()}
	destino.store_buffer(bytes)
	destino.close()
	var r: Dictionary
	if tipo == "zip":
		r = importar_zip(copia)
	else:
		r = importar_texto(_decodificar_texto(bytes))
	DirAccess.remove_absolute(copia)
	r["arquivo"] = nome_exibicao if _nome_aproveitavel(nome_exibicao) \
		else nome_copia
	if not r.has("nome"):
		r["nome"] = ""
	return r


# ---------- Importar ZIP da comunidade (formato WSC) ----------
#
# Os datapacks que circulam são ZIP com CSVs sem cabeçalho, só
# "ID,Nome" (clubs.csv, players.csv, settings.csv) e imagens em
# club_logos/<id>.webp. Não há atributo nenhum: no jogo original o
# pack só renomeia entidades do template e troca imagens. Como não
# temos o template de IDs nem atributos, a conversão é cosmética:
# clubes e jogadores do CSV, ordenados por ID, renomeiam os da
# nossa base na ordem dela (o i-ésimo nome vai p/ o i-ésimo clube/
# jogador gerado), e o logo club_logos/<id> vira o escudo do clube
# correspondente. Força, posição, idade e estrutura não mudam.

## Decodifica texto de arquivo da comunidade sem perder acento:
## UTF-8 (com ou sem BOM), UTF-16 do Excel ("Unicode") e
## Latin-1/Windows-1252 de pack antigo — get_string_from_utf8()
## sozinho troca o acento latin1 por "�".
static func _decodificar_texto(bytes: PackedByteArray) -> String:
	if bytes.size() >= 2 and ((bytes[0] == 0xFF and bytes[1] == 0xFE)
			or (bytes[0] == 0xFE and bytes[1] == 0xFF)):
		return bytes.get_string_from_utf16().trim_prefix("\ufeff")
	if not _utf8_valido_amostra(bytes):
		return bytes.get_string_from_ascii().trim_prefix("\ufeff")
	var texto := bytes.get_string_from_utf8()
	if texto.contains("�"):
		# acento latin1 só depois da amostra: redecodifica tudo
		# (o "�" legítimo num nome não existe na prática)
		texto = bytes.get_string_from_ascii()
	return texto.trim_prefix("\ufeff")


## UTF-8 válido nos primeiros 8 KB? Evita tentar decodificar
## latin1 como UTF-8 (e o monte de erro de parse no log).
static func _utf8_valido_amostra(bytes: PackedByteArray) -> bool:
	var limite := mini(bytes.size(), 8192)
	var i := 0
	while i < limite:
		var b := bytes[i]
		if b < 0x80:
			i += 1
			continue
		var extras := 0
		if b >= 0xC2 and b <= 0xDF:
			extras = 1
		elif b >= 0xE0 and b <= 0xEF:
			extras = 2
		elif b >= 0xF0 and b <= 0xF4:
			extras = 3
		else:
			return false
		if i + extras >= limite:
			return true # sequência cortada na amostra: não condena
		for j in range(1, extras + 1):
			if bytes[i + j] < 0x80 or bytes[i + j] > 0xBF:
				return false
		i += extras + 1
	return true


## ID de linha de CSV: aceita aspas, espaços e o "20.0" que o
## Excel gera. -1 se não for número (cabeçalho, linha estranha).
static func _id_csv(texto: String) -> int:
	var limpo := texto.strip_edges().trim_prefix("\ufeff").strip_edges()
	if limpo.length() >= 2 and limpo.begins_with("\"") \
			and limpo.ends_with("\""):
		limpo = limpo.substr(1, limpo.length() - 2).strip_edges()
	if limpo.is_valid_int():
		return int(limpo)
	if limpo.is_valid_float() and float(limpo) == floorf(float(limpo)):
		return int(float(limpo))
	return -1


static func _sem_aspas(texto: String) -> String:
	var limpo := texto.strip_edges()
	if limpo.length() >= 2 and limpo.begins_with("\"") \
			and limpo.ends_with("\""):
		limpo = limpo.substr(1, limpo.length() - 2).replace("\"\"", "\"")
	return limpo.strip_edges()


## "ID,Nome" por linha, tolerando separador "," ";" ou tab (o
## Excel em PT-BR salva com ";"), cabeçalho, aspas, separador
## dentro do nome (com ou sem aspas), CRLF e linhas vazias.
## Ordenado por ID, ID repetido mantém o primeiro, nome vazio é
## ignorado. O separador é o primeiro candidato cujo lado
## esquerdo é um ID — assim "10;Clube, Dez" e "10,Clube; Dez"
## os dois parseiam certo.
static func _parse_csv_id_nome(texto: String) -> Array:
	var por_id := {}
	for linha_bruta in texto.split("\n"):
		var linha := linha_bruta.strip_edges()
		if linha == "":
			continue
		var candidatos: Array = []
		for separador in [",", ";", "\t"]:
			var pos := linha.find(separador)
			if pos >= 0:
				candidatos.append(pos)
		candidatos.sort()
		for pos in candidatos:
			var id := _id_csv(linha.substr(0, pos))
			if id < 0:
				continue
			var nome := _sem_aspas(linha.substr(pos + 1))
			if nome != "" and not por_id.has(id):
				por_id[id] = nome
			break
	var ids := por_id.keys()
	ids.sort()
	var saida: Array = []
	for id in ids:
		saida.append({"id": id, "nome": por_id[id]})
	return saida


## settings.csv "Chave,Valor": tolera separador , ; = ou tab,
## chave com caixa/espaço diferente ("datapackauthor",
## "Data Pack Author"), valor entre aspas, chaves extras e
## qualquer ordem. Normaliza as chaves conhecidas p/ o nome
## canônico e mantém as extras como vieram.
static func _parse_settings(texto: String) -> Dictionary:
	var canonicas := {
		"datapackid": "DataPackID", "id": "DataPackID",
		"templatename": "TemplateName", "template": "TemplateName",
		"datapackauthor": "DataPackAuthor", "author": "DataPackAuthor",
		"autor": "DataPackAuthor",
		"datapacknotes": "DataPackNotes", "notes": "DataPackNotes",
		"datapackname": "DataPackName", "name": "DataPackName",
		"nome": "DataPackName", "title": "DataPackName",
	}
	var settings := {}
	for linha_bruta in texto.split("\n"):
		var linha := linha_bruta.strip_edges()
		if linha == "":
			continue
		var pos := -1
		for separador in [",", ";", "=", "\t"]:
			var achou := linha.find(separador)
			if achou >= 0 and (pos < 0 or achou < pos):
				pos = achou
		if pos < 0:
			continue
		var chave := linha.substr(0, pos).strip_edges() \
			.trim_prefix("\ufeff").strip_edges()
		var valor := _sem_aspas(linha.substr(pos + 1))
		if chave == "":
			continue
		settings[chave] = valor
		var normalizada := chave.to_lower().replace(" ", "") \
			.replace("_", "").replace("-", "")
		if canonicas.has(normalizada):
			settings[canonicas[normalizada]] = valor
	return settings


## Lê o ZIP sem salvar nada: {ok, erro, settings, clubes,
## jogadores, logosPorId, zipsInternos} — clubes/jogadores já
## ordenados por ID, logosPorId mapeia o ID do CSV p/ o caminho
## da imagem no ZIP. Tolera pasta raiz, CSV em subpasta, caixa
## diferente, barra invertida de zip feito no Windows, lixo
## __MACOSX e nomes em PT (clubes.csv/jogadores.csv). Se houver
## mais de um clubs.csv, vale o mais raso (o da raiz do pack).
static func ler_zip_comunidade(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {"ok": false,
			"erro": "Arquivo não encontrado: " + caminho.get_file()}
	var leitor := ZIPReader.new()
	if leitor.open(caminho) != OK:
		return {"ok": false,
			"erro": "Arquivo ZIP corrompido ou ilegível: "
				+ caminho.get_file()
				+ " (download incompleto ou não é um ZIP)."}
	var aliases := {
		"clubs.csv": "clubs.csv", "clubes.csv": "clubs.csv",
		"players.csv": "players.csv", "jogadores.csv": "players.csv",
		"settings.csv": "settings.csv",
		"configuracoes.csv": "settings.csv",
	}
	var por_base := {}
	var profundidade := {}
	var logos_por_id := {}
	var zips_internos: Array = []
	var csvs_achados: Array = []
	for entrada in leitor.get_files():
		var normalizada := entrada.replace("\\", "/")
		var partes := normalizada.split("/")
		if "__MACOSX" in partes:
			continue
		var base := normalizada.get_file().to_lower()
		if base.begins_with("._"):
			continue
		if base.ends_with(".zip"):
			zips_internos.append(entrada)
		if base.ends_with(".csv"):
			csvs_achados.append(normalizada.get_file())
		if aliases.has(base):
			var canonico: String = aliases[base]
			if not por_base.has(canonico) \
					or partes.size() < int(profundidade[canonico]):
				por_base[canonico] = entrada
				profundidade[canonico] = partes.size()
		if partes.size() >= 2:
			var pasta := str(partes[partes.size() - 2]).to_lower()
			if pasta in ["club_logos", "club logos", "logos", "escudos"]:
				var arquivo := normalizada.get_file()
				var ext := arquivo.get_extension().to_lower()
				if ext in ["webp", "png", "jpg", "jpeg"]:
					# "10.webp", "0010.webp" ou "logo_10.webp"
					var digitos := ""
					var grupos := 0
					var atual := ""
					for i in arquivo.get_basename().length():
						var ch := arquivo.get_basename()[i]
						if ch >= "0" and ch <= "9":
							atual += ch
						elif atual != "":
							grupos += 1
							digitos = atual
							atual = ""
					if atual != "":
						grupos += 1
						digitos = atual
					if grupos == 1 and not logos_por_id.has(int(digitos)):
						logos_por_id[int(digitos)] = entrada
	if not por_base.has("clubs.csv"):
		leitor.close()
		var detalhe := "não achei nenhum CSV dentro dele"
		if not csvs_achados.is_empty():
			detalhe = "achei " + ", ".join(csvs_achados.slice(0, 6)) \
				+ ", mas nenhum clubs.csv"
		return {"ok": false, "zipsInternos": zips_internos,
			"erro": "ZIP sem clubs.csv (" + detalhe + ") — não parece "
				+ "um datapack da comunidade: " + caminho.get_file()}
	var texto_clubes := _decodificar_texto(
		leitor.read_file(por_base["clubs.csv"]))
	var clubes := _parse_csv_id_nome(texto_clubes)
	var jogadores: Array = []
	if por_base.has("players.csv"):
		jogadores = _parse_csv_id_nome(_decodificar_texto(
			leitor.read_file(por_base["players.csv"])))
	var settings := {}
	if por_base.has("settings.csv"):
		settings = _parse_settings(_decodificar_texto(
			leitor.read_file(por_base["settings.csv"])))
	leitor.close()
	if clubes.is_empty():
		var linhas := 0
		var primeira := ""
		for linha in texto_clubes.split("\n"):
			if linha.strip_edges() != "":
				linhas += 1
				if primeira == "":
					primeira = linha.strip_edges().left(60)
		return {"ok": false, "zipsInternos": zips_internos,
			"erro": "clubs.csv sem nenhuma linha \"ID,Nome\" válida "
				+ "(%d linha(s), primeira: \"%s\") em %s."
				% [linhas, primeira, caminho.get_file()]}
	return {"ok": true, "erro": "", "settings": settings,
		"clubes": clubes, "jogadores": jogadores,
		"logosPorId": logos_por_id, "zipsInternos": zips_internos}


## Clubes da base na ordem em que o mundo é gerado.
static func _clubes_base_ordenados() -> Array:
	var saida: Array = []
	for pais_def in BaseMundo.PAISES:
		var idx := 0
		for clube_def in pais_def["clubes"]:
			idx += 1
			saida.append({"paisId": str(pais_def["id"]),
				"clubeId": str(pais_def["id"]) + "-" + str(idx)})
	return saida


## Nome do pack importado a partir do nome do arquivo, com
## fallback p/ o settings e por fim um nome genérico — nome só
## de símbolos/dígitos de id opaco ou settings com DataPackID
## vazio/"pro" (template) nunca gera pack sem nome (inválido).
static func _nome_pack_importado(nome_arquivo: String,
		settings: Dictionary) -> String:
	var nome := nome_arquivo.get_file().get_basename() \
		.replace("_", " ").replace("-", " ").strip_edges()
	# colapsa espaços repetidos vindos de "__"/" - "
	while nome.contains("  "):
		nome = nome.replace("  ", " ")
	if nome.to_lower() == "datapack importado":
		return "Datapack importado"
	if _nome_aproveitavel(nome + ".zip"):
		return nome.left(80).strip_edges()
	for chave in ["DataPackName", "DataPackID"]:
		var do_settings := str(settings.get(chave, "")).strip_edges()
		if do_settings != "" and do_settings.to_lower() \
				not in ["pro", "default", "template"]:
			return do_settings.replace("_", " ").replace("-", " ") \
				.left(80).strip_edges()
	return "Datapack importado"


## Importa um .zip da comunidade e salva como pack parcial
## cosmético do usuário. Retorna {ok, id, nome, erro,
## clubesRenomeados, jogadoresRenomeados, logos}. ZIP que só
## contém outro ZIP (download re-zipado) é aberto um nível.
static func importar_zip(caminho: String, nome_sugerido: String = "",
		_profundidade: int = 0) -> Dictionary:
	var lido := ler_zip_comunidade(caminho)
	if not bool(lido["ok"]):
		var internos: Array = lido.get("zipsInternos", [])
		if _profundidade < 2 and not internos.is_empty():
			var leitor := ZIPReader.new()
			if leitor.open(caminho) == OK:
				var entrada := str(internos[0])
				var bytes := leitor.read_file(entrada)
				leitor.close()
				if _eh_zip(bytes):
					_garantir_pastas()
					var temp := _caminho_copia_livre(
						_nome_copia(entrada.get_file(), "zip"))
					var arquivo := FileAccess.open(temp, FileAccess.WRITE)
					if arquivo != null:
						arquivo.store_buffer(bytes)
						arquivo.close()
						var sugestao := nome_sugerido
						if sugestao == "":
							sugestao = caminho.get_file() \
								if _nome_aproveitavel(caminho.get_file()) \
								else entrada.get_file()
						var r_interno := importar_zip(temp, sugestao,
							_profundidade + 1)
						DirAccess.remove_absolute(temp)
						if bool(r_interno["ok"]):
							return r_interno
						return {"ok": false, "id": "", "nome": "",
							"erro": "O ZIP de fora não tem clubs.csv e "
								+ "o ZIP de dentro (" + entrada.get_file()
								+ ") também não serviu: "
								+ str(r_interno["erro"]),
							"clubesRenomeados": 0,
							"jogadoresRenomeados": 0, "logos": 0}
		return {"ok": false, "id": "", "nome": "", "erro": str(lido["erro"]),
			"clubesRenomeados": 0, "jogadoresRenomeados": 0, "logos": 0}
	var settings: Dictionary = lido["settings"]
	var clubes_csv: Array = lido["clubes"]
	var jogadores_csv: Array = lido["jogadores"]
	var base := _clubes_base_ordenados()
	var total_jogadores_base := base.size() * 22

	# renomeia clubes da base na ordem, agrupado por país (overlay)
	var paises_por_id := {}
	var ordem_paises: Array = []
	var renomeados := 0
	for i in mini(clubes_csv.size(), base.size()):
		var pais_id := str(base[i]["paisId"])
		if not paises_por_id.has(pais_id):
			paises_por_id[pais_id] = {"id": pais_id, "clubes": []}
			ordem_paises.append(pais_id)
		paises_por_id[pais_id]["clubes"].append({
			"id": str(base[i]["clubeId"]),
			"nome": str(clubes_csv[i]["nome"])})
		renomeados += 1
	var paises: Array = []
	for pais_id in ordem_paises:
		paises.append(paises_por_id[pais_id])

	var nomes_jogadores: Array = []
	for i in mini(jogadores_csv.size(), total_jogadores_base):
		nomes_jogadores.append(str(jogadores_csv[i]["nome"]))

	var nome_pack := _nome_pack_importado(
		nome_sugerido if nome_sugerido != "" else caminho.get_file(),
		settings)
	var pack := {
		"formato": FORMATO, "versaoFormato": VERSAO_FORMATO,
		"id": _id_unico(nome_pack), "nome": nome_pack,
		"autor": str(settings.get("DataPackAuthor", "")),
		"versao": "1.0", "modo": "parcial",
		"descricao": "Importado de ZIP da comunidade (conversão "
			+ "cosmética: só nomes de clubes/jogadores e logos, na "
			+ "ordem dos IDs do arquivo; sem atributos nem estrutura "
			+ "do original).",
		"paises": paises, "nomesJogadores": nomes_jogadores,
	}
	var r := salvar(pack)
	if not bool(r["ok"]):
		return {"ok": false, "id": "", "nome": nome_pack,
			"erro": "Li o ZIP (%d clubes), mas não consegui salvar "
				% clubes_csv.size() + "o pack: " + str(r["erro"]),
			"clubesRenomeados": 0, "jogadoresRenomeados": 0, "logos": 0}
	var pack_id := str(r["id"])

	# logos: club_logos/<id do CSV> -> escudo do clube mapeado
	var logos_por_id: Dictionary = lido["logosPorId"]
	var logos := {}
	if not logos_por_id.is_empty():
		var leitor := ZIPReader.new()
		if leitor.open(caminho) == OK:
			var pasta := PASTA_LOGOS + "/" + pack_id
			DirAccess.make_dir_recursive_absolute(pasta)
			for i in mini(clubes_csv.size(), base.size()):
				var csv_id := int(clubes_csv[i]["id"])
				if not logos_por_id.has(csv_id):
					continue
				var entrada := str(logos_por_id[csv_id])
				var bytes := leitor.read_file(entrada)
				if bytes.is_empty():
					continue
				var destino := pasta + "/" + str(base[i]["clubeId"]) \
					+ "." + entrada.get_extension().to_lower()
				var arquivo := FileAccess.open(destino, FileAccess.WRITE)
				if arquivo == null:
					continue
				arquivo.store_buffer(bytes)
				arquivo.close()
				logos[str(base[i]["clubeId"])] = destino
			leitor.close()
	var aviso := ""
	if not logos.is_empty():
		var salvo := carregar(pack_id)
		salvo["logos"] = logos
		var r_logos := salvar(salvo, true)
		if not bool(r_logos["ok"]):
			# pack já salvo sem logos continua válido; avisa em
			# vez de fingir que os escudos entraram
			aviso = "Pack importado, mas os logos não gravaram: " \
				+ str(r_logos["erro"])
			logos = {}
	return {"ok": true, "id": pack_id, "erro": "", "nome": nome_pack,
		"aviso": aviso,
		"clubesRenomeados": renomeados,
		"jogadoresRenomeados": nomes_jogadores.size(),
		"logos": logos.size()}
