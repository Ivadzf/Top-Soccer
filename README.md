# ⚽ Top Soccer

Manager de futebol Android **nativo em Kotlin**, inspirado no gênero
(World Soccer Champs e similares) — código, visual e base de dados
próprios, sem copiar telas, assets ou dados de nenhum jogo existente.

Base inicial "mundo todo, enxuto": **48 países, 137 clubes** e elencos
de 22 jogadores gerados proceduralmente com seed determinística
(3.014 jogadores; posição, idade, GER, potencial, atributos e valor de
mercado). Mesma seed = mesma base, sempre.

## Estado: Lote 1 (fundação jogável)

- Tela inicial com **3 slots** de carreira (Nova carreira / Continuar / Apagar)
- Escolha de país → clube (GER médio + orçamento inicial)
- Tela da carreira (clube, temporada/semana, orçamento, craque do time)
- Elenco ordenável (posição, nome, idade, GER, potencial, valor) com
  ficha do jogador e barras de atributos
- Save em JSON no armazenamento interno, **escrita segura**
  (`.tmp` → `.bak` → definitivo, com fallback para o backup)
- **Registro de eventos** na carreira desde o dia 1 (base para
  transferências globais, premiações históricas e coeficientes)

Critério do lote: abrir no celular, escolher um time, ver o elenco,
fechar e reabrir com a carreira salva.

Próximos lotes (plano completo fora do repo): temporada viva
(calendário/simulação/tabela), gestão e duas escalações, mercado e
empréstimos, prêmios e estatísticas, olheiros e academia, datapacks.

## Como compilar (CI)

O build é via **GitHub Actions**, sem gradle wrapper no repositório:

1. Push na `main` (ou disparo manual do workflow) roda
   `.github/workflows/build.yml`: JDK 17 + Gradle 8.7 via
   `gradle/actions/setup-gradle`, `gradle assembleDebug`.
2. O APK sai como artifact **`top-soccer-debug`**
   (`app-debug.apk`) — baixe e instale no celular.
3. Tag `v*` (ex.: `v0.1.0`) também publica uma **release** com o APK.

Versões fixas e compatíveis: **AGP 8.5.2 + Kotlin 2.0.20 + Gradle 8.7
+ JDK 17**, `compileSdk/targetSdk 34`, `minSdk 26`,
pacote `br.topsoccer.app`.

## Escolhas técnicas

- **Views programáticas do framework, zero AndroidX/Compose.**
  Compose exigiria várias dependências e acoplar versões do compilador;
  com Views do framework, as únicas dependências do build são o AGP e o
  plugin do Kotlin — o caminho mais robusto para compilar no CI sem
  fricção. JSON via `org.json` (framework), sem biblioteca externa.
- **Groovy DSL** nos `build.gradle` (o mais simples e estável para este
  tamanho de projeto).
- **Ícone adaptativo vetorial** (XML), sem arquivos binários no repo.
- Uma `Activity` só no Lote 1; telas redesenhadas por função, com
  suporte a retrato/paisagem e alvos de toque grandes.

## Estrutura

```
app/src/main/java/br/topsoccer/app/
  data/    Modelos.kt      — Pais, Clube, Jogador, Mundo (classes puras)
           BaseMundo.kt    — 48 países, 137 clubes, pools de nomes
           GeradorMundo.kt — RNG determinístico (FNV-1a + mulberry32),
                             geração de elencos e balanceamento
  state/   Carreira.kt     — estado da carreira + registro de eventos
           SaveManager.kt  — 3 slots JSON, escrita segura .tmp/.bak
  ui/      MainActivity.kt — telas do Lote 1
           Componentes.kt  — tema, escudos gerados, formatação
.github/workflows/build.yml — CI: assembleDebug + artifact (+ release em tag)
```
