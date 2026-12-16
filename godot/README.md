# Top Soccer — Godot

Manager de futebol em **Godot 4.8-stable** (GDScript), migrado do projeto
Kotlin nativo após os Lotes 1+2 aprovados no celular. Jogo completo em
construção, em lotes: telas caprichadas, partida visual 2D e as funções
dos lotes seguintes (gestão, mercado, prêmios, olheiros/academia,
datapacks).

No repositório `Ivadzf/Top-Soccer` este projeto mora na pasta `godot/`
(o Kotlin fica na raiz por enquanto).

## O que já tem (Lotes 1+2 + partida 2D + Lote 3 gestão + Lote 4 mercado)

- Tela inicial com **3 slots** de save (continuar/nova/apagar)
- Nova carreira: país → clube (GER médio + orçamento)
- Base mundo todo enxuto: **48 países, 137 clubes, 3.014 jogadores**
  gerados com a mesma seed/algoritmo do Kotlin (FNV-1a + mulberry32) —
  base idêntica, provado em teste
- Tela da carreira, elenco ordenável + ficha do jogador com atributos
- Ligas por país, turno e returno; **jogar rodada** simula o mundo todo
- Resultados, tabela, artilharia, fim de temporada com campeão/prêmio e
  virada (envelhecimento, evolução, aposentadoria com reposição)
- **Partida visual 2D**: ao jogar a rodada, dá pra assistir ao jogo do
  seu clube — campo com faixas e linhas, 22 jogadores nas cores dos
  clubes se movendo em formação, bola circulando, relógio, placar,
  banner de gol com autor/assistência, velocidades 1x/2x/4x e pular.
  Os gols são os sorteados pela simulação (minuto sorteado à parte, sem
  mudar placar nem autores)
- **Gestão do time (Lote 3)**: tela de escalação com campo tático,
  formações 4-3-3/4-4-2/4-2-3-1/3-5-2/5-3-2, troca titular↔reserva
  tocando nos dois, GER do time e por setor, penalidade por jogar fora
  de posição (vizinha custa 2, longe até 9, GL no campo 12) aplicada na
  simulação e no posicionamento da partida 2D; **duas escalações salvas**
  A/B com nome, salvar/aplicar com um toque; **treino individual** na
  ficha (foco em atributo sobe devagar por idade/potencial; conversor
  de posições com % semanal conforme a distância — ao concluir, a
  posição antiga vira secundária, penalidade 1), máx. 5 focos, resumo
  do treino na tela de resultados e eventos registrados
- Partida 2D com contorno escuro forte + número da camisa nos jogadores
  (time verde não some mais no gramado)
- **Mercado (Lote 4)**: janela de transferências (semanas 1–4 e 8–10;
  fora dela, só consulta), busca por nome + filtros (posição, país,
  idade máx., GER mín., valor máx., só à venda, minha lista/observados)
  e ordenação, ficha do alvo com valor e **multa rescisória** (pagar =
  contratar na hora), proposta com aceite/recusa/**contraproposta**,
  **vender os próprios** (listar à venda atrai propostas da IA ao jogar
  rodadas, com notificação na carreira/resultados; venda rápida por
  oferta instantânea), **emprestar os próprios** por 1–2 temporadas
  escolhendo o destino entre interessados (taxa entra no orçamento,
  jogador evolui lá e retorna na virada; emprestado não vende nem
  empresta de novo) e pedir emprestado, **transferências da IA** entre
  clubes a cada semana de janela (orçamento/necessidade, ninguém compra
  sem dinheiro) e **histórico global de todos os times** (abas todas/
  meu clube/resumo por clube com entradas, saídas, gasto, recebido e
  saldo, por temporada) alimentado pelo registro de eventos
- Save JSON em `user://saves/` com escrita segura (`.tmp` → `.bak` →
  definitivo, fallback p/ backup) e registro de eventos desde o dia 1;
  formato v4 (saves v1–v3 migram na leitura: escalação padrão dos
  melhores, treinos vazios, multa calculada e empréstimos vazios)

## Estrutura

```
project.godot / main.tscn / icon.svg
export_presets.cfg        preset Android (br.topsoccer.app, arm64)
debug.keystore.b64        chave debug fixa em texto (ver abaixo)
scripts/
  dados/base_mundo.gd     48 países/137 clubes/pools de nomes
  dados/gerador_mundo.gd  RNG determinístico + geração de elencos
  estado/carreira.gd      criação da carreira + eventos
  estado/gestao.gd        escalação/formações, A/B, treino/conversor
  estado/mercado.gd       janela, negociação/multa, empréstimos, IA, histórico
  estado/temporada.gd     calendário, simulação, tabela, virada
  estado/save_manager.gd  slots JSON com escrita segura
  ui/tema.gd              tema visual + escudo gerado por cores
  ui/main.gd              telas de gestão
  ui/campo_tatico.gd      campo tático clicável da escalação
  ui/partida_2d.gd        partida visual 2D
tests/teste_logica.gd     teste headless da lógica (paridade/temporada/save)
tests/teste_lote3.gd      gestão: formações/troca/A-B/treino/migração
tests/teste_lote4.gd      mercado: filtros/negociação/empréstimo/IA/histórico
tests/teste_mercado_layout.gd layout mercado/transferências (+screenshot)
tests/teste_escalacao_layout.gd  layout da escalação (+screenshot Xvfb)
tests/teste_partida_layout.gd    layout da partida 2D (+screenshot Xvfb)
.github/workflows/build.yml  CI (vai p/ a raiz do repo; Davi cola manual)
```

Dados são Dictionaries (JSON nativo), sem classes de modelo — o save é o
próprio estado serializado.

## Decisões

- **Paisagem** (1280×720, stretch `canvas_items` + `expand`): manager e
  partida 2D pedem largura; as telas rolam na vertical e se adaptam a
  outras proporções. Retrato não é suportado nesta fase.
- **Assinatura debug fixa**: `debug.keystore.b64` é a chave debug do
  projeto em texto base64 (pública de propósito — é só debug, alias
  `androiddebugkey`, senha `android`). O CI reconstrói `debug.keystore`
  dela, então todo APK tem a mesma assinatura e **instala por cima sem
  desinstalar nem perder save**. A chave de release, um dia, será outra
  e secreta.
- Ícone próprio em SVG (`icon.svg`, bola desenhada) — sem binários no repo.

## Como compilar

CI (GitHub Actions): o workflow baixa Godot 4.8 + templates (com cache),
instala JDK 17/Android SDK, roda os testes de lógica e exporta o APK
debug como artifact `top-soccer-debug`. Tag `v*` também publica release.

Local: abrir a pasta no Godot 4.8, ou headless:

```bash
godot --headless --path . --import
godot --headless --path . -s tests/teste_logica.gd
godot --headless --path . --export-debug "Android" ../top-soccer-debug.apk
```

(export exige templates 4.8 + JDK 17 + Android SDK configurados.)

## Estado

Migração entregue localmente, **sem push** (o push e o workflow são
tratados à parte). Verificado com Godot 4.8 headless: import, sintaxe de
todos os scripts, cena principal rodando e teste de lógica completo
(paridade da base, temporada inteira, virada, save). O primeiro export
Android real é no CI; layout/toques e a partida 2D só o celular confirma.
