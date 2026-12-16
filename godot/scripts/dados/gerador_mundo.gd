class_name GeradorMundo
extends RefCounted

# Geração procedural determinística da base (Lote 1), portada do Kotlin.
# Mesma seed = mesma base, sempre: hash FNV-1a + mulberry32 com overflow
# de 32 bits emulado (GDScript usa int de 64 bits, então mascaramos).
# Mundo, clubes e jogadores são Dictionaries (JSON nativo do save).

const SEED_PADRAO := "top-soccer-v1"
const MASCARA32 := 0xFFFFFFFF

const POSICOES: Array = ["GL", "LD", "LE", "ZG", "VL", "MO", "PE", "PD", "AT"]

const NOMES_POSICAO: Dictionary = {
	"GL": "Goleiro", "LD": "Lateral direito", "LE": "Lateral esquerdo",
	"ZG": "Zagueiro", "VL": "Volante", "MO": "Meia",
	"PE": "Ponta esquerda", "PD": "Ponta direita", "AT": "Atacante",
}

const ORDEM_POSICAO: Dictionary = {
	"GL": 0, "LD": 1, "LE": 2, "ZG": 3, "VL": 4,
	"MO": 5, "PE": 6, "PD": 7, "AT": 8,
}

const ATRIBUTOS: Array = ["VEL", "PASS", "CHUT", "DESA", "FOL"]

# composição do elenco de 22: [posição, quantidade]
const FORMATO_ELENCO: Array = [
	["GL", 2], ["LD", 2], ["LE", 2], ["ZG", 4], ["VL", 3],
	["MO", 3], ["PE", 2], ["PD", 2], ["AT", 2],
]

# perfil: desvio relativo de cada atributo por posição
const PERFIL_ATRIBUTOS: Dictionary = {
	"GL": {"VEL": -18, "PASS": -6, "CHUT": -38, "DESA": 2, "FOL": -4},
	"LD": {"VEL": 6, "PASS": 0, "CHUT": -14, "DESA": 4, "FOL": 5},
	"LE": {"VEL": 6, "PASS": 0, "CHUT": -14, "DESA": 4, "FOL": 5},
	"ZG": {"VEL": -6, "PASS": -4, "CHUT": -20, "DESA": 8, "FOL": 2},
	"VL": {"VEL": -2, "PASS": 5, "CHUT": -10, "DESA": 6, "FOL": 6},
	"MO": {"VEL": 0, "PASS": 8, "CHUT": 0, "DESA": -4, "FOL": 3},
	"PE": {"VEL": 9, "PASS": 3, "CHUT": 2, "DESA": -16, "FOL": 2},
	"PD": {"VEL": 9, "PASS": 3, "CHUT": 2, "DESA": -16, "FOL": 2},
	"AT": {"VEL": 5, "PASS": -2, "CHUT": 9, "DESA": -22, "FOL": 0},
}


class Rng:
	var a: int

	func _init(seed_texto: String) -> void:
		a = GeradorMundo.hash_seed(seed_texto)

	func proximo_double() -> float:
		a = (a + 0x6D2B79F5) & GeradorMundo.MASCARA32
		var t: int = ((a ^ (a >> 15)) * (1 | a)) & GeradorMundo.MASCARA32
		t = ((t + (((t ^ (t >> 7)) * (61 | t)) & GeradorMundo.MASCARA32)) ^ t) & GeradorMundo.MASCARA32
		return float((t ^ (t >> 14)) & GeradorMundo.MASCARA32) / 4294967296.0

	func proximo_int(limite: int) -> int:
		return int(proximo_double() * limite)


static func hash_seed(texto: String) -> int:
	var h: int = 2166136261 # offset FNV-1a 32 bits
	for i in texto.length():
		h = (h ^ texto.unicode_at(i)) & MASCARA32
		h = (h * 16777619) & MASCARA32 # primo FNV
	return h


# ---------- Balanceamento (igual ao Kotlin/protótipo) ----------

static func _clamp(v: float, min_v: float, max_v: float) -> float:
	return maxf(min_v, minf(max_v, v))


static func _arredondar1(v: float) -> float:
	return roundf(v * 10.0) / 10.0


## Valor de mercado estimado (milhões de euros) por GER/idade/potencial.
static func valor_mercado(ger: int, idade: int, potencial: int) -> float:
	var base: float = pow(float(maxi(0, ger - 52)), 2.15) / 42.0
	var fator_idade: float
	if idade <= 21:
		fator_idade = 1.45
	elif idade <= 24:
		fator_idade = 1.30
	elif idade <= 27:
		fator_idade = 1.15
	elif idade <= 30:
		fator_idade = 0.95
	elif idade <= 33:
		fator_idade = 0.62
	else:
		fator_idade = 0.34
	var fator_potencial: float = 1.0 + float(maxi(0, potencial - ger)) * 0.045
	return _arredondar1(maxf(0.1, base * fator_idade * fator_potencial))


## Orçamento inicial do clube (milhões) pela força do elenco.
static func orcamento_clube(ger_medio: float) -> int:
	return int(roundf(_clamp(pow(maxf(0.0, ger_medio - 55.0), 1.9) / 6.0, 2.0, 220.0)))


# ---------- Geração ----------

static func _gerar_jogador(rng: Rng, pool: Array, posicao: String, forca_clube: int,
		id: String, clube_id: String, pais_id: String) -> Dictionary:
	var r: float = rng.proximo_double()
	var idade: int
	if r < 0.22:
		idade = 17 + rng.proximo_int(5) # 17–21
	elif r < 0.72:
		idade = 22 + rng.proximo_int(8) # 22–29
	else:
		idade = 30 + rng.proximo_int(7) # 30–36
	var desvio: float = (rng.proximo_double() + rng.proximo_double() + rng.proximo_double()) / 3.0
	var ger: int = int(roundf(_clamp(float(forca_clube) - 9.0 + desvio * 17.0, 45.0, 94.0)))
	if idade <= 19:
		ger = mini(ger, forca_clube + 2)
	var margem_potencial: float
	if idade <= 21:
		margem_potencial = 4.0 + rng.proximo_double() * 11.0
	elif idade <= 25:
		margem_potencial = rng.proximo_double() * 7.0
	else:
		margem_potencial = rng.proximo_double() * 2.5
	var potencial: int = int(roundf(_clamp(float(ger) + margem_potencial, float(ger), 96.0)))

	var prenomes: Array = pool[0]
	var sobrenomes: Array = pool[1]
	var nome: String = str(prenomes[rng.proximo_int(prenomes.size())]) + " " + \
		str(sobrenomes[rng.proximo_int(sobrenomes.size())])

	var perfil: Dictionary = PERFIL_ATRIBUTOS[posicao]
	var atributos: Dictionary = {}
	for chave in ATRIBUTOS:
		var v: float = float(ger) + float(perfil[chave]) + (rng.proximo_double() * 12.0 - 6.0)
		atributos[chave] = int(roundf(_clamp(v, 28.0, 97.0)))

	return {
		"id": id, "nome": nome, "posicao": posicao, "idade": idade,
		"ger": ger, "potencial": potencial, "atributos": atributos,
		"valor": valor_mercado(ger, idade, potencial),
		"clubeId": clube_id, "paisId": pais_id,
	}


## Jovem p/ repor aposentado na virada (Lote 2): 17–19 anos, potencial alto.
static func gerar_jovem(rng: Rng, posicao: String, forca_clube: int,
		id: String, clube_id: String, pais_id: String) -> Dictionary:
	var pool_nomes := "en"
	for pais_def in BaseMundo.PAISES:
		if pais_def["id"] == pais_id:
			pool_nomes = pais_def["pool"]
			break
	var pool: Array = BaseMundo.NOMES.get(pool_nomes, BaseMundo.NOMES["en"])
	var idade: int = 17 + rng.proximo_int(3)
	var ger: int = int(roundf(_clamp(float(forca_clube) - 14.0 + rng.proximo_double() * 9.0, 42.0, 82.0)))
	var potencial: int = int(roundf(_clamp(
		float(ger) + 6.0 + rng.proximo_double() * 13.0, float(ger), 96.0)))
	var prenomes: Array = pool[0]
	var sobrenomes: Array = pool[1]
	var nome: String = str(prenomes[rng.proximo_int(prenomes.size())]) + " " + \
		str(sobrenomes[rng.proximo_int(sobrenomes.size())])
	var perfil: Dictionary = PERFIL_ATRIBUTOS[posicao]
	var atributos: Dictionary = {}
	for chave in ATRIBUTOS:
		var v: float = float(ger) + float(perfil[chave]) + (rng.proximo_double() * 12.0 - 6.0)
		atributos[chave] = int(roundf(_clamp(v, 28.0, 97.0)))
	return {
		"id": id, "nome": nome, "posicao": posicao, "idade": idade,
		"ger": ger, "potencial": potencial, "atributos": atributos,
		"valor": valor_mercado(ger, idade, potencial),
		"clubeId": clube_id, "paisId": pais_id,
	}


## Gera a base completa (países -> clubes -> elencos) de forma determinística.
static func gerar_mundo(seed_texto: String = SEED_PADRAO) -> Dictionary:
	var paises: Array = []
	var clubes: Array = []
	var jogadores: Array = []

	for pais_def in BaseMundo.PAISES:
		paises.append({
			"id": pais_def["id"], "nome": pais_def["nome"],
			"continente": pais_def["continente"], "forca": pais_def["forca"],
		})
		var pool: Array = BaseMundo.NOMES.get(pais_def["pool"], BaseMundo.NOMES["en"])
		var idx := 0
		for clube_def in pais_def["clubes"]:
			idx += 1
			var clube_id: String = str(pais_def["id"]) + "-" + str(idx)
			var forca_clube: int = int(pais_def["forca"]) + int(clube_def["ajuste"])
			var rng := Rng.new(seed_texto + ":" + clube_id)
			var elenco: Array = []
			for formato in FORMATO_ELENCO:
				for i in int(formato[1]):
					var jogador := _gerar_jogador(
						rng, pool, str(formato[0]), forca_clube,
						clube_id + "-J" + str(elenco.size() + 1), clube_id, str(pais_def["id"]))
					elenco.append(jogador)
					jogadores.append(jogador)
			var soma_ger := 0
			for j in elenco:
				soma_ger += int(j["ger"])
			var ger_medio: float = float(soma_ger) / float(elenco.size())
			clubes.append({
				"id": clube_id, "nome": clube_def["nome"], "paisId": pais_def["id"],
				"corPrincipal": clube_def["cor1"], "corSecundaria": clube_def["cor2"],
				"forca": forca_clube, "gerMedio": _arredondar1(ger_medio),
				"orcamento": orcamento_clube(ger_medio),
			})

	return {"seed": seed_texto, "paises": paises, "clubes": clubes, "jogadores": jogadores}


# ---------- Consultas ao mundo (dictionaries) ----------

static func clube_do_mundo(mundo: Dictionary, clube_id: String) -> Dictionary:
	for c in mundo["clubes"]:
		if c["id"] == clube_id:
			return c
	return {}


static func pais_do_mundo(mundo: Dictionary, pais_id: String) -> Dictionary:
	for p in mundo["paises"]:
		if p["id"] == pais_id:
			return p
	return {}


static func elenco_do_mundo(mundo: Dictionary, clube_id: String) -> Array:
	var elenco: Array = []
	for j in mundo["jogadores"]:
		if j["clubeId"] == clube_id:
			elenco.append(j)
	return elenco


static func clubes_do_pais(mundo: Dictionary, pais_id: String) -> Array:
	var clubes: Array = []
	for c in mundo["clubes"]:
		if c["paisId"] == pais_id:
			clubes.append(c)
	return clubes
