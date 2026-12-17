class_name SaveManager
extends RefCounted

# Save em 3 slots, JSON em user://saves/. Escrita segura: grava .tmp,
# mantém .bak da versão anterior e só então move para o definitivo.
# Se o definitivo corromper, a leitura cai para o backup.
# Formato v9 (Lote 8A: competições/calendário multi-competição);
# saves v1–v8 migram na leitura (carreira antiga = pack padrão;
# v8 em curso entra já em copa/continental/supercopa nas semanas
# restantes, temporada encerrada só na virada — ver competicoes.gd).

const TOTAL_SLOTS := 3
const PASTA := "user://saves"


static func _caminho(slot: int, sufixo: String = "") -> String:
	return PASTA + "/slot" + str(slot) + ".json" + sufixo


static func salvar(carreira: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(PASTA)
	carreira["atualizadoEm"] = Carreiras.agora_iso()
	var json := JSON.stringify(carreira)
	var tmp := _caminho(int(carreira["slot"]), ".tmp")
	var arquivo := FileAccess.open(tmp, FileAccess.WRITE)
	if arquivo == null:
		push_error("Não consegui abrir o save temporário: " + tmp)
		return false
	arquivo.store_string(json)
	arquivo.flush()
	arquivo.close()

	var definitivo := _caminho(int(carreira["slot"]))
	var dir := DirAccess.open(PASTA)
	if dir == null:
		return false
	if FileAccess.file_exists(definitivo):
		dir.copy(definitivo, _caminho(int(carreira["slot"]), ".bak"))
	if dir.rename(tmp, definitivo) != OK:
		# rename pode falhar em alguns sistemas: copia e apaga
		if dir.copy(tmp, definitivo) != OK:
			return false
		dir.remove(tmp)
	return true


static func carregar(slot: int) -> Dictionary:
	var carreira := _ler_arquivo(_caminho(slot))
	if not carreira.is_empty():
		return carreira
	return _ler_arquivo(_caminho(slot, ".bak"))


static func _ler_arquivo(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {}
	var texto := arquivo.get_as_text()
	arquivo.close()
	var parsed: Variant = JSON.parse_string(texto)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var carreira: Dictionary = parsed
	_normalizar(carreira)
	if not _migrar_se_preciso(carreira):
		return {}
	return carreira


static func apagar(slot: int) -> void:
	var dir := DirAccess.open(PASTA)
	if dir == null:
		return
	for sufixo in ["", ".bak", ".tmp"]:
		var caminho := _caminho(slot, sufixo)
		if FileAccess.file_exists(caminho):
			dir.remove(caminho)


## Metadados dos slots p/ tela inicial: [{slot, vazio, clubeNome, ...}]
static func listar_slots() -> Array:
	var slots: Array = []
	for slot in range(1, TOTAL_SLOTS + 1):
		var carreira := carregar(slot)
		if carreira.is_empty():
			slots.append({"slot": slot, "vazio": true})
		else:
			var clube := GeradorMundo.clube_do_mundo(
				carreira["mundo"], str(carreira["clubeId"]))
			slots.append({
				"slot": slot, "vazio": false,
				"clubeNome": str(clube.get("nome", carreira["clubeId"])),
				"temporada": int(carreira["temporada"]),
				"semana": int(carreira["semana"]),
				"atualizadoEm": str(carreira["atualizadoEm"]),
			"packId": str(carreira.get("packId", Datapacks.ID_PADRAO)),
			"packNome": str(carreira.get("packNome", "Padrão do Top Soccer")),
			})
	return slots


static func primeiro_slot_livre() -> int:
	for info in listar_slots():
		if bool(info["vazio"]):
			return int(info["slot"])
	return 0


# JSON devolve números como float: volta os campos inteiros p/ int.
static func _normalizar(c: Dictionary) -> void:
	for campo in ["versao", "slot", "temporada", "semana", "orcamento",
			"moral", "nivelTreinamento", "totalSemanas"]:
		if c.has(campo):
			c[campo] = int(c[campo])
	var mundo: Dictionary = c.get("mundo", {})
	for pais in mundo.get("paises", []):
		pais["forca"] = int(pais["forca"])
	for clube in mundo.get("clubes", []):
		clube["forca"] = int(clube["forca"])
		clube["orcamento"] = int(clube["orcamento"])
		clube["gerMedio"] = float(clube["gerMedio"])
	for j in mundo.get("jogadores", []):
		j["idade"] = int(j["idade"])
		j["ger"] = int(j["ger"])
		j["potencial"] = int(j["potencial"])
		j["valor"] = float(j["valor"])
		for chave in j["atributos"]:
			j["atributos"][chave] = int(j["atributos"][chave])
	for p in c.get("partidas", []):
		p["rodada"] = int(p["rodada"])
		p["golsMandante"] = int(p["golsMandante"])
		p["golsVisitante"] = int(p["golsVisitante"])
		for campo_partida in ["rodadaLiga", "perna", "penaltisMandante",
				"penaltisVisitante", "agregadoMandante",
				"agregadoVisitante", "posseMandante", "chutesMandante",
				"chutesVisitante", "chutesGolMandante",
				"chutesGolVisitante"]:
			if p.has(campo_partida):
				p[campo_partida] = int(p[campo_partida])
	for comp in c.get("competicoes", []):
		for campo_comp in ["temporada", "faseIndice", "premioCampeao",
				"premioVice"]:
			comp[campo_comp] = int(comp.get(campo_comp, 0))
		comp["semanasFases"] = (comp.get("semanasFases", []) as Array).map(
			func(semana: Variant) -> int: return int(semana))
		for fase in comp.get("fases", []):
			fase["pernas"] = int(fase.get("pernas", 1))
			fase["semana"] = int(fase.get("semana", 0))
			fase["semanas"] = (fase.get("semanas", []) as Array).map(
				func(semana: Variant) -> int: return int(semana))
		for clube_id in comp.get("seeds", {}):
			comp["seeds"][clube_id] = int(comp["seeds"][clube_id])
		for pais_id in comp.get("vagas", {}):
			comp["vagas"][pais_id] = int(comp["vagas"][pais_id])
		for confronto in comp.get("chaveamento", []):
			for campo_conf in ["faseIndice", "chave", "agregadoA",
					"agregadoB"]:
				confronto[campo_conf] = int(confronto.get(campo_conf, 0))
	var resumo_calendario: Dictionary = c.get("calendarioResumo", {})
	for campo_resumo in ["semanaInicial", "totalSemanas", "semanaSupercopa"]:
		if resumo_calendario.has(campo_resumo):
			resumo_calendario[campo_resumo] = \
				int(resumo_calendario[campo_resumo])
	for campo_semanas in ["semanasLiga", "semanasCopa",
			"semanasContinental"]:
		if resumo_calendario.has(campo_semanas):
			resumo_calendario[campo_semanas] = \
				(resumo_calendario[campo_semanas] as Array).map(
					func(semana: Variant) -> int: return int(semana))
	for jogador_id in c.get("stats", {}):
		var st: Dictionary = c["stats"][jogador_id]
		st["jogos"] = int(st["jogos"])
		st["gols"] = int(st["gols"])
		st["assistencias"] = int(st["assistencias"])
		st["amarelos"] = int(st.get("amarelos", 0))
		st["vermelhos"] = int(st.get("vermelhos", 0))
		st["notaSoma"] = float(st.get("notaSoma", 0.0))
		st["mvps"] = int(st.get("mvps", 0))
	for jogador_id in c.get("statsCarreira", {}):
		var stc: Dictionary = c["statsCarreira"][jogador_id]
		for campo_st in ["jogos", "gols", "assistencias", "amarelos",
				"vermelhos", "mvps"]:
			stc[campo_st] = int(stc.get(campo_st, 0))
		stc["notaSoma"] = float(stc.get("notaSoma", 0.0))
	for pais_id in c.get("coeficientes", {}):
		c["coeficientes"][pais_id] = float(c["coeficientes"][pais_id])
	for pais_id in c.get("coeficientesPosAnterior", {}):
		c["coeficientesPosAnterior"][pais_id] = \
			int(c["coeficientesPosAnterior"][pais_id])
	for registro in c.get("premiosHistorico", []):
		registro["temporada"] = int(registro.get("temporada", 0))
	for e in c.get("eventos", []):
		e["temporada"] = int(e["temporada"])
		e["semana"] = int(e["semana"])
	for j in mundo.get("jogadores", []):
		if j.has("multa"):
			j["multa"] = float(j["multa"])
		for campo_vida in ["energia", "lesaoSemanas", "suspensao",
				"amarelosAcumulados"]:
			if j.has(campo_vida):
				j[campo_vida] = int(j[campo_vida])
	for jogador_id in c.get("emprestimos", {}):
		var emp: Dictionary = c["emprestimos"][jogador_id]
		emp["temporadaRetorno"] = int(emp.get("temporadaRetorno", 0))
		emp["taxa"] = int(emp.get("taxa", 0))
	for proposta in c.get("propostasRecebidas", []):
		proposta["valor"] = int(proposta.get("valor", 0))
		proposta["temporada"] = int(proposta.get("temporada", 0))
		proposta["semana"] = int(proposta.get("semana", 0))
		proposta["expiraSemana"] = int(proposta.get("expiraSemana", 0))
	for olheiro in c.get("olheiros", []):
		for campo_ol in ["idade", "avaliacaoPotencial", "jovens",
				"experiencia", "salario", "relatorioTemporada",
				"relatorioSemana"]:
			olheiro[campo_ol] = int(olheiro.get(campo_ol, 0))
		var missao: Dictionary = olheiro.get("missao", {})
		for campo_mi in ["idadeMax", "gerMin", "potencialMin",
				"duracao", "semanasRestantes"]:
			if missao.has(campo_mi):
				missao[campo_mi] = int(missao[campo_mi])
		for entrada in olheiro.get("ultimoRelatorio", []):
			for campo_en in ["idade", "ger", "potencialMin", "potencialMax"]:
				entrada[campo_en] = int(entrada.get(campo_en, 0))
			entrada["valor"] = float(entrada.get("valor", 0.0))
	var academia_save: Dictionary = c.get("academia", {})
	if not academia_save.is_empty():
		academia_save["nivel"] = int(academia_save.get("nivel", 1))
		academia_save["ultimaFornada"] = int(
			academia_save.get("ultimaFornada", 0))
		for promessa in academia_save.get("promessas", []):
			for campo_pr in ["idade", "ger", "potencial", "custoContrato"]:
				promessa[campo_pr] = int(promessa.get(campo_pr, 0))
			promessa["valor"] = float(promessa.get("valor", 0.0))
			promessa["progresso"] = float(promessa.get("progresso", 0.0))
			for chave_at in promessa.get("atributos", {}):
				promessa["atributos"][chave_at] = int(
					promessa["atributos"][chave_at])
	for jogador_id in c.get("treinos", {}):
		var treino: Dictionary = c["treinos"][jogador_id]
		treino["progresso"] = float(treino.get("progresso", 0.0))
		treino["ganhos"] = int(treino.get("ganhos", 0))


# v1 (Lote 1) ganha calendário/stats; outra versão é inválida.
static func _migrar_se_preciso(c: Dictionary) -> bool:
	var versao_arquivo: int = int(c.get("versao", 0))
	if versao_arquivo > Carreiras.VERSAO_SAVE or versao_arquivo < 1:
		return false
	if not c.has("seedCarreira") or str(c["seedCarreira"]) == "":
		c["seedCarreira"] = str(c["mundo"]["seed"]) + ":slot" + str(c["slot"]) + \
			":" + str(c["clubeId"]) + ":" + str(c["criadoEm"])
	if not c.has("partidas") or (c["partidas"] as Array).is_empty():
		c["partidas"] = Temporada.gerar_calendario(c["mundo"])
	if not c.has("stats"):
		c["stats"] = {}
	if not c.has("campeoes"):
		c["campeoes"] = {}
	if not c.has("temporadaEncerrada"):
		c["temporadaEncerrada"] = false
	# v3 (Lote 3): escalação padrão dos melhores + treinos vazios
	Gestao.reparar(c)
	# v4 (Lote 4): multa calculada, empréstimos/propostas vazios;
	# histórico nasce dos eventos de transferência daqui p/ frente
	Mercado.reparar(c)
	# v5 (Lote 4.5): energia cheia, sem lesão/suspensão, tática padrão,
	# eventos/notícias vazios — quem já tinha os campos mantém
	Vida.reparar(c)
	# v6 (Lote 5): notas/MVP zerados, coeficientes iniciais = força do
	# país, histórico de campeões reconstruído dos eventos quando dá
	Premios.reparar(c)
	# v7 (Lote 6): 1 olheiro inicial, academia nível 1 vazia
	# (fornada liberada), nível de treinamento pela força do clube
	Estrutura.reparar(c)
	# v8 (Lote 7): carreira antiga nasceu no pack padrão
	if not c.has("packId") or str(c["packId"]) == "":
		c["packId"] = Datapacks.ID_PADRAO
	if not c.has("packNome") or str(c["packNome"]) == "":
		c["packNome"] = "Padrão do Top Soccer"
	# v9 (Lote 8A): competições — em curso entra já (semanas
	# restantes remarcadas), encerrada só captura a classificação
	if versao_arquivo < 9:
		Competicoes.migrar(c)
	else:
		Competicoes.reparar(c)
	c["versao"] = Carreiras.VERSAO_SAVE
	if versao_arquivo < Carreiras.VERSAO_SAVE:
		Carreiras.adicionar_evento(c, "save_migrado", {
			"deVersao": str(versao_arquivo),
			"paraVersao": str(Carreiras.VERSAO_SAVE),
		})
	return true
