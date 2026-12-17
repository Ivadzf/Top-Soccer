# Top Soccer — Godot

Manager de futebol em **Godot 4.8-stable** (GDScript), migrado do projeto
Kotlin nativo após os Lotes 1+2 aprovados no celular. Jogo completo em
construção, em lotes: telas caprichadas, partida visual 2D e as funções
dos lotes seguintes (gestão, mercado, prêmios, olheiros/academia,
datapacks).

No repositório `Ivadzf/Top-Soccer` este projeto mora na pasta `godot/`
(o Kotlin fica na raiz por enquanto).

## O que já tem (Lotes 1–8A: gestão, mercado, vida do elenco, prêmios, olheiros/academia, datapacks, competições)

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
- **Vida do elenco (Lote 4.5)**: jogadores **cansam** (energia 0–100,
  barra no campo tático/elenco/ficha, GER efetivo cai com o cansaço,
  IA roda o elenco), **se lesionam** (leve/moderada/grave, semanas
  fora, titular sai da escalação com substituto), **tomam cartão**
  (amarelo/vermelho com minuto, suspensão por expulsão ou 3 amarelos
  acumulados, banner na partida 2D e expulso sai do campo) e
  **eventos aleatórios semanais** (17 no catálogo: festa do elenco,
  prodígio entra no time, patrocínio, gripe, multa, torcida... com
  efeitos reais em energia/moral/orçamento/elenco, cartão de notícia
  no hub/pós-jogo e histórico em Notícias & eventos);
  **mentalidade** (defensiva/equilibrada/ofensiva) e **pressão**
  (baixa/média/alta) na escalação afetam simulação, gasto de energia
  e cartões; **pré-jogo** com escalações/DEF-MEI-ATA/energia/
  desfalques dos dois times e **pós-jogo** com gols, cartões, posse
  e chutes derivados da simulação
- **Visual reformulado (Lote 4.5 + polimento 0.6.1 + correções do
  Lote 5, tudo do feedback do Davi no celular)**, no espírito dos
  managers das fotos dele com arte 100% própria: azul-marinho
  profundo e dessaturado, fundo decorativo desenhado em código,
  **hub em grade única 4×2 de cartões maiores com arrasto
  horizontal livre em qualquer parte da tela** (Próximo jogo |
  Gestão | Treinamento | Elenco, depois Calendário | Mercado |
  Notícias | Prêmios & Estatísticas), sem rolagem vertical nem
  barra visível, cartões em tom distinto do fundo; menu no
  cabeçalho (salvar/menu inicial com confirmação e legenda dos
  selos: vermelho = ação urgente, amarelo = atenção); hierarquia
  clara ("Jogar rodada" é o único verde chamativo), lesão em aviso
  próprio, posição em pílula, forma V/E/D, "Moral: Neutra",
  comparação DEF/MEI/ATA em escala relativa 60–100 com escudos nas
  pontas e delta colorido, gerais DEF/MEI/ATA em caixinhas,
  energias rotuladas (titulares × elenco), calendário com os
  próximos 3 jogos (casa/fora + competição), mercado como "Buscar
  jogadores"/"Propostas e histórico", **zero emoji** (ícones
  desenhados em código no mesmo set em todo o jogo), letras dos
  escudos contidas na faixa superior
- **Prêmios, estatísticas e coeficientes (Lote 5)**: **nota por
  partida 0–10** derivada da simulação (GER, resultado, gols,
  assistências, clean sheet/gols sofridos por posição, cartões,
  ruído determinístico por seed própria) e **craque do jogo (MVP)**
  de cada partida (pós-jogo, evento e contador); **seleção do
  campeonato** 4-3-3 por posição com nota média e MVP, parcial
  durante a temporada e fechada na **cerimônia de prêmios** do fim
  de temporada; **prêmios por liga** (MVP, artilheiro, garçom,
  melhor goleiro, revelação ≤21) e **mundiais** (Jogador do Ano,
  Chuteira de Ouro, Goleiro do Ano); **premiações históricas ano a
  ano** com "mais vezes" e campeões/prêmios da sua liga, em
  snapshots que sobrevivem a aposentadoria; **estatísticas de
  todos os jogadores** pesquisável (nome/escopo mundo-liga-elenco/
  posição/ordenação/temporada × carreira inteira) com cartões
  Artilheiro/Garçom/Craque/Maior Média (mínimo de jogos p/ média e
  craque) e tabela J/G/A/CA/CV/MVP/nota clicável p/ a ficha;
  **coeficientes de países** recalculados a cada fim de temporada
  (GER da liga + campeão + gols + bônus de prêmios mundiais,
  suavizado 65/35) com ranking, variação de posição e prestígio
  1–5 estrelas desenhadas (sem efeito mecânico em vagas por
  enquanto); **sala de troféus + dominação** (% de países e por
  continente) e **perfil do técnico** (temporadas, J/V/E/D, GF/GS,
  títulos, aproveitamento) derivados dos eventos
- **Olheiros e academia (Lote 6)**: **olheiros contratáveis** (máx. 5)
  com avaliação de potencial/olho p/ jovens/experiência (1–20),
  rede de observação em estrelas, **missões configuráveis** (tipo
  região/próximo adversário/livre, posição, região, perfil
  normal/caça-joias/pechincha/substituto, idade máx., GER/potencial
  mínimos, duração 1–4 semanas, renova sozinha) e **relatórios
  semanais** com potencial em **faixa** (sempre contém o real;
  olheiro melhor = faixa mais estreita), clicáveis p/ a ficha;
  salário por temporada (sem orçamento na virada, o olheiro sai);
  **academia juvenil** nível 1–20 melhorável com custo crescente,
  vagas 4 + nível/2, **fornada por temporada** de promessas 15–18
  anos (GER/potencial em faixa/foco de atributo), evolução semanal,
  **promover** ao elenco pagando contrato ou **dispensar** (20 anos
  sem promover sai na virada); **nível de treinamento** 1–20
  melhorável que acelera treino individual e conversor (nível 10 =
  ritmo de antes, 20 = 1,3×); tudo debita do orçamento, vira evento
  e notícia. Cards Olheiros/Academia no hub e nível x/20 no card
  Treinamento
- **Correções do feedback do Lote 5**: pré-jogo com **botões fixos
  no topo** (Jogar/Pular/Ajustar sempre visíveis, escalações rolando
  embaixo — antes o Jogar ficava fora da tela), **negociar venda**
  contrapropondo em passos com **chances %** verde/amarelo/vermelho
  (recusou, a proposta cai; compra mostra chances na ficha),
  redundância de alertas removida, comparação com tolerância
  (<1 ponto = empate cinza) e legenda você/adversário, calendário
  começando após o próximo jogo (competição no título, selo só
  "Fora"), cartões do hub com **tamanhos variados pela importância**
  em duas faixas com arrasto lateral livre, fundo bem escuro e
  cartões em **gradiente translúcido** desenhados em código
- **Datapacks múltiplos (Lote 7)**: vários packs instalados ao mesmo
  tempo em `user://datapacks/` (padrão do jogo sempre disponível +
  exemplos **Brasil enxuto** e **Mundo clássico** + packs seus),
  escolha do pack em cartões na criação da carreira, pack ativo,
  ativar/editar/duplicar/exportar/excluir na tela de datapacks,
  **editor no jogo** (criar a partir do padrão; editar país, clube
  — nome/cores/força/orçamento — e jogador — nome/posição/idade/
  GER/potencial; adicionar/remover país, clube e jogador) e
  **importar** pelo seletor de arquivos do celular (botão
  "Importar arquivo…", SAF: qualquer pasta, sem permissão ampla —
  a pasta Documentos é restrita em alguns aparelhos), buscando nas
  pastas conhecidas (`Documentos/TopSoccer/datapacks` ou pasta do
  app) ou colando o JSON; **ZIP da
  comunidade** (formato WSC: `clubs.csv`/`players.csv`/
  `settings.csv` só `ID,Nome` + `club_logos/`) também importa, como
  pack parcial **cosmético** — nomes ordenados por ID renomeiam
  clubes/jogadores da base na ordem dela e o logo vira o escudo do
  clube mapeado (sem atributos nem estrutura do original) Pack
  parcial sobrepõe a base, completo substitui; inválido é rejeitado
  com mensagens claras e não quebra o jogo. A carreira guarda o
  pack dela e saves de packs diferentes coexistem
- **Competições (Lote 8A)**: calendário **multi-competição de 26
  semanas** (14 de liga + 3 de copa + 8 de continental + 1 de
  supercopa, intercaladas; nenhum clube joga 2x na mesma semana;
  ligas menores espalham as rodadas pelas semanas de liga).
  **Copa nacional** mata-mata jogo único com pênaltis em todo país
  (2 clubes = final direta, 8 = quartas/semifinais/final).
  **Continental por continente** (Oceania entra na Ásia) com
  **vagas pelo coeficiente do país** e clubes classificados pela
  tabela da temporada anterior: Europa 16 (4 grupos de 4 →
  quartas/semifinais ida e volta com agregado → final), América do
  Sul 12 (grupos de 3 → quartas jogo único → semifinais ida/volta
  → final), Ásia e Oceania/África/América do Norte 8 (mata-mata
  ida/volta → final). **Supercopa** na última semana: campeão da
  liga × campeão da copa da mesma temporada (vice da liga se for o
  mesmo clube). Prêmio em dinheiro p/ campeão/vice, troféus na
  sala de troféus, notícia e bônus de coeficiente pela campanha
  continental; tabela/artilharia da liga só contam a liga, stats e
  prêmios contam todas as competições. Janela de mercado do meio
  da temporada agora nas semanas 12–15. Divisões D2–D4, estaduais
  e seleções ficam p/ o **Lote 8B** (base enxuta não sustenta)
- Save JSON em `user://saves/` com escrita segura (`.tmp` → `.bak` →
  definitivo, fallback p/ backup) e registro de eventos desde o dia 1;
  formato v9 (saves v1–v8 migram na leitura: escalação padrão dos
  melhores, treinos vazios, multa calculada, empréstimos vazios,
  energia cheia, sem lesão/suspensão, tática padrão, notas/MVP
  zerados, coeficientes iniciais = força do país, histórico de
  campeões reconstruído dos eventos, temporada já encerrada fecha
  os prêmios na migração, 1 olheiro inicial, academia nível 1 vazia
  com fornada liberada e nível de treinamento pela força do clube, carreira antiga = pack padrão;
  v8 em curso entra já em copa/continental/supercopa nas semanas
  restantes com a tabela intacta, temporada encerrada só na virada)

## Estrutura

```
project.godot / main.tscn / icon.svg
export_presets.cfg        preset Android (br.topsoccer.app, arm64)
debug.keystore.b64        chave debug fixa em texto (ver abaixo)
scripts/
  dados/base_mundo.gd     48 países/137 clubes/pools de nomes
  dados/gerador_mundo.gd  RNG determinístico + geração de elencos
  dados/datapacks.gd      packs múltiplos: formato/validação/overlay/import-export (7)
  estado/carreira.gd      criação da carreira + eventos
  estado/gestao.gd        escalação/formações, A/B, treino/conversor
  estado/mercado.gd       janela, negociação/multa, empréstimos, IA, histórico
  estado/vida.gd          energia, lesões, cartões, eventos, tática (4.5)
  estado/premios.gd       nota/MVP, seleção, prêmios, histórico, coeficientes, troféus (5)
  estado/competicoes.gd   calendário multi, copa/continental/supercopa, vagas, chaveamento (8A)
  estado/estrutura.gd     olheiros/missões/relatórios, academia/fornada, nível de treinamento (6)
  estado/temporada.gd     calendário, simulação, tabela, virada
  estado/save_manager.gd  slots JSON com escrita segura
  ui/tema.gd              tema visual + escudo gerado por cores
  ui/main.gd              telas de gestão
  ui/campo_tatico.gd      campo tático clicável da escalação
  ui/partida_2d.gd        partida visual 2D
tests/teste_logica.gd     teste headless da lógica (paridade/temporada/save)
tests/teste_lote3.gd      gestão: formações/troca/A-B/treino/migração
tests/teste_lote4.gd      mercado: filtros/negociação/empréstimo/IA/histórico
tests/teste_lote45.gd     vida do elenco: energia/lesão/cartão/eventos/migração
tests/teste_lote5.gd      prêmios: nota/MVP/seleção/histórico/coeficientes/migração v5→v6
tests/teste_lote6.gd      olheiros/academia/treinamento/negociação com chances/migração v6→v7
tests/teste_lote7.gd      datapacks: parcial/completo/inválido/coexistência/round-trip/editor/migração v7→v8
tests/teste_lote8.gd      competições: calendário 26 sem/copa/continental/supercopa/vagas/ida-volta/migração v8→v9
tests/teste_datapacks_layout.gd layout escolha/lista/editor de datapacks (+screenshots)
tests/teste_base_layout.gd layout olheiros/academia/treinamento/propostas/negociar (+screenshots)
tests/teste_hub_layout.gd layout hub (grade/arrasto/menu)/pré-jogo/pós-jogo (+screenshots)
tests/teste_premios_layout.gd layout cerimônia/prêmios/estatísticas/coeficientes/histórico/troféus
tests/teste_mercado_layout.gd layout mercado/transferências (+screenshot)
tests/teste_escalacao_layout.gd  layout da escalação (+screenshot Xvfb)
tests/teste_partida_layout.gd    layout da partida 2D (+screenshot Xvfb)
.github/workflows/build.yml  CI (vai p/ a raiz do repo; Davi cola manual)
```

Dados são Dictionaries (JSON nativo), sem classes de modelo — o save é o
próprio estado serializado.

## Formato do datapack

Um datapack é um arquivo **JSON** (UTF-8). Todos os campos de clube e
jogador são opcionais, exceto onde indicado:

```json
{
  "formato": "top-soccer-datapack",
  "versaoFormato": 1,
  "id": "meu-pack",
  "nome": "Meu pack",
  "autor": "Seu nome",
  "versao": "1.0",
  "descricao": "O que o pack muda.",
  "modo": "parcial",
  "paises": [
    {
      "id": "BRA", "nome": "Brasil", "continente": "América do Sul",
      "forca": 76,
      "clubes": [
        {
          "id": "BRA-1", "nome": "Clube Renomeado",
          "corPrincipal": "#b03030", "corSecundaria": "#1a1a1a",
          "forca": 82, "orcamento": 90,
          "jogadores": [
            {"nome": "Craque Exemplo", "posicao": "AT",
             "idade": 24, "ger": 91, "potencial": 94}
          ]
        }
      ]
    }
  ]
}
```

- **`modo: "parcial"`** sobrepõe a base padrão: país/clube casam por
  `id` (clube sem `id` casa pelo nome dentro do país); só os campos
  presentes mudam. País/clube novo é adicionado. Renomear não troca
  os jogadores gerados; mudar `forca` regenera o elenco na nova
  força. Serve p/ renomear clubes, nivelar forças, trocar um elenco.
- **`modo: "completo"`** substitui a base: só existem os países e
  clubes do pack (cada liga precisa de pelo menos 2 clubes).
- **Clube**: `nome`, `corPrincipal`/`corSecundaria` (`"#rrggbb"`),
  `forca` 30–99 (ou `ajuste` relativo à força do país), `orcamento`
  em milhões (omitido = automático pelo GER médio).
- **Jogadores**: se a lista existe, ela é o elenco definido do clube
  e o resto é completado com jogadores gerados até o formato padrão
  (22, todas as posições) — dá p/ definir só os craques. `posicao`:
  GL, LD, LE, ZG, VL, MO, PE, PD ou AT; `idade` 14–50; `ger` 30–99;
  `potencial` ≥ GER e ≤ 99; `atributos` opcional
  (`VEL/PASS/CHUT/DESA/FOL`), senão deriva do GER e da posição.
- **Importar**: na tela de datapacks, pelo seletor de arquivos do
  celular (SAF, qualquer pasta), por arquivo colocado em
  `Documentos/TopSoccer/datapacks` ou na pasta do app mostrada na
  tela, ou colando o texto JSON. Aceita `.json` (formato acima) e
  `.zip` da comunidade WSC (conversão cosmética de nomes/logos, ver
  acima). O seletor Android pode entregar o arquivo sem nome nem
  extensão (URI opaca de Downloads/WhatsApp): o jogo fareja o
  conteúdo (assinatura ZIP ou JSON) em vez de rejeitar pela
  extensão. O ZIP da comunidade tolera pasta raiz, CSV em subpasta,
  separador `;`/tab e cabeçalho (Excel), BOM, UTF-16, latin1, zip
  dentro de zip e settings com caixa/separador diferente; erro de
  importação sempre diz o motivo específico. Logos extraídos ficam
  em `user://datapacks/logos/<pack>/` e somem ao excluir o pack.
  **Exportar** grava o `.json` em `user://datapacks/exportados/` e
  mostra o caminho.
- Pack inválido (JSON quebrado, posição errada, cor fora do formato,
  liga com 1 clube no modo completo…) é rejeitado com a lista de
  erros e não entra no jogo.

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
