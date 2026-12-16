# Top Soccer — Godot

Manager de futebol em **Godot 4.8-stable** (GDScript), migrado do projeto
Kotlin nativo após os Lotes 1+2 aprovados no celular. Jogo completo em
construção, em lotes: telas caprichadas, partida visual 2D e as funções
dos lotes seguintes (gestão, mercado, prêmios, olheiros/academia,
datapacks).

No repositório `Ivadzf/Top-Soccer` este projeto mora na pasta `godot/`
(o Kotlin fica na raiz por enquanto).

## O que já tem (paridade Lotes 1+2 + partida 2D)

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
- Save JSON em `user://saves/` com escrita segura (`.tmp` → `.bak` →
  definitivo, fallback p/ backup) e registro de eventos desde o dia 1;
  mesmo formato v2 do Kotlin (save v1 migra na leitura)

## Estrutura

```
project.godot / main.tscn / icon.svg
export_presets.cfg        preset Android (br.topsoccer.app, arm64)
debug.keystore.b64        chave debug fixa em texto (ver abaixo)
scripts/
  dados/base_mundo.gd     48 países/137 clubes/pools de nomes
  dados/gerador_mundo.gd  RNG determinístico + geração de elencos
  estado/carreira.gd      criação da carreira + eventos
  estado/temporada.gd     calendário, simulação, tabela, virada
  estado/save_manager.gd  slots JSON com escrita segura
  ui/tema.gd              tema visual + escudo gerado por cores
  ui/main.gd              telas de gestão
  ui/partida_2d.gd        partida visual 2D
tests/teste_logica.gd     teste headless da lógica (paridade/temporada/save)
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
