# MVP – Análise Exploratória e Pré-processamento: Mortalidade no Brasil (SIM/DATASUS), 2020–2024

## Identificação

| Campo | Informação |
|---|---|
| **Nome** | Sandy Rodrigues |
| **Matrícula** | 4052026000531 |
| **Disciplina** | Análise de Dados e Boas Práticas |

## Links

| Recurso | Link |
|---|---|
| **Repositório no GitHub** | https://github.com/scrrodrigues/analise-de-dados|
| **Base de dados (Base dos Dados – microdados do SIM)** | https://basedosdados.org/dataset/5beeec93-cbf3-43f6-9eea-9bee6a0d1683?table=dea823a5-cad7-4014-b77c-4aa33b3b0541 |

## Objetivo

Análise exploratória descritiva e preparação dos dados (sem treinamento de modelos) de Declarações de Óbito (DO) do SIM, de 2020 a 2024, para investigar:

- **H1:** a evolução temporal dos óbitos por COVID-19 e por dengue.
- **H2:** as diferenças por sexo e faixa etária entre COVID-19, dengue e violência/causas externas.
- **H3:** o perfil regional (UF/região) e por raça/cor desses grupos.

## Principais visualizações

Os gráficos abaixo vêm da execução final do notebook principal. As interpretações completas (achado, evidência e limites) estão no notebook.

### Série temporal mensal por grupo de causa (H1)
![Série mensal de óbitos por COVID-19, dengue e violência, 2020–2024](/graficos/grafico_1.png)

### Sexo e idade por grupo de causa (H2)
![Proporção por sexo e distribuição de idade por grupo de causa](/graficos/grafico_2.png)

### Perfil regional e raça/cor (H3)
![Óbitos por UF e composição por raça/cor por grupo de causa](/graficos/grafico_3.png)

## Estrutura do repositório

```
├── mvp_analise_de_dados.ipynb      
├── notebook_auxiliar_conversao.ipynb     
├── data/
│   ├── base_mortalidade_norte.parquet
│   ├── base_mortalidade_nordeste.parquet
│   ├── base_mortalidade_centro_oeste.parquet
│   ├── base_mortalidade_sudeste.parquet
│   ├── base_mortalidade_sul.parquet
│   └── relatorio_conversao.csv
├── graficos/
│   ├── grafico_1.png
│   ├── grafico_2.png
│   ├── grafico_3.png
└── README.md
```


## Por que a base foi filtrada e convertida

A base completa do SIM (microdados de 1996 a 2026, com mais de 80 colunas) é grande demais para ser versionada no GitHub e processada diretamente no Colab. Por isso, **foi necessário filtrar e converter a base antes de usá-la na análise**, em duas etapas:

1. **Filtro em SQL no BigQuery**: seleção das colunas necessárias, recorte de anos (≥ 2020) e geração de um arquivo CSV por região do Brasil.
2. **Conversão para Parquet** no notebook auxiliar (`notebook_auxiliar_conversao.ipynb`): remoção de registros preliminares, compactação de tipos e gravação em formato colunar com compressão `zstd`.

Ao final, foram mantidos **5 arquivos Parquet, um por região**, em vez de um único arquivo consolidado. Cada arquivo ficou abaixo do tamanho-alvo de 24 MB, o que permite o envio ao GitHub pelo navegador (limite de ≈ 25 MB por arquivo) sem Git LFS. O notebook principal lê os 5 arquivos e os concatena na carga.

## Etapa 1 – Filtro em SQL (BigQuery)

O arquivo `extracao.sql` foi executado no BigQuery para cada região. O que muda entre as execuções é apenas a lista de UFs na cláusula `sigla_uf IN (...)`. 

Listas de UFs usadas na cláusula `sigla_uf IN (...)`, uma execução por região:

| Região | UFs | Arquivo gerado |
|---|---|---|
| Norte | `('AC', 'AP', 'AM', 'PA', 'RO', 'RR', 'TO')` | `base_mortalidade_norte.parquet` |
| Nordeste | `('AL', 'BA', 'CE', 'MA', 'PB', 'PE', 'PI', 'RN', 'SE')` | `base_mortalidade_nordeste.parquet` |
| Centro-Oeste | `('DF', 'GO', 'MT', 'MS')` | `base_mortalidade_centro_oeste.parquet` |
| Sudeste | `('ES', 'MG', 'RJ', 'SP')` | `base_mortalidade_sudeste.parquet` |
| Sul | `('PR', 'RS', 'SC')` | `base_mortalidade_sul.parquet` |

O SQL não filtra registros preliminares nem o tipo de óbito: esses filtros são aplicados na etapa seguinte (conversão). Por isso os CSVs de entrada incluem os anos de 2025 e 2026, que são preliminares.

## Etapa 2 – Conversão para Parquet (`notebook_auxiliar_conversao.ipynb`)

Para cada CSV regional, o notebook auxiliar:

1. Lê o arquivo em partes de 200.000 linhas, como texto, mantendo só as colunas de interesse.
2. Remove registros **preliminares** (`dado_preliminar` = 1; nulo é tratado como definitivo) e aplica o filtro de óbitos não fetais (`tipo_obito` = `nao-fetal`).
3. Mede, antes de qualquer outra transformação, as chaves nulas e as duplicidades da chave `ano` + `sigla_uf` + `sequencial_obito`.
4. Descarta `sequencial_obito` e `dado_preliminar`, converte os tipos (`ano` em `int16`, `idade` em `float32`, `data_obito` em data, colunas de texto em categorias) e mantém o CID com até 4 caracteres.
5. Grava um Parquet intermediário (compressão `zstd`) e passa para a etapa de amostragem.

Resultado da conversão:

| Arquivo | Linhas lidas | Preliminares removidas | Não fetais removidos | Linhas após filtros | Chave nula | Chaves duplicadas | MB final | Fração | Linhas finais |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `base_mortalidade_centro_oeste` | 719.707 | 168.428 | 0 | 551.279 | 0 | 0 | 1,59 | 1,0 | 551.279 |
| `base_mortalidade_nordeste` | 2.674.633 | 636.158 | 0 | 2.038.475 | 0 | 0 | 5,71 | 1,0 | 2.038.475 |
| `base_mortalidade_norte` | 677.009 | 159.263 | 0 | 517.746 | 0 | 0 | 1,53 | 1,0 | 517.746 |
| `base_mortalidade_sudeste` | 4.698.795 | 1.100.582 | 0 | 3.598.213 | 0 | 0 | 9,73 | 1,0 | 3.598.213 |
| `base_mortalidade_sul` | 1.607.818 | 382.167 | 0 | 1.225.651 | 0 | 0 | 3,30 | 1,0 | 1.225.651 |
| **Total** | **10.377.962** | **2.446.598** | **0** | **7.931.364** | **0** | **0** | **21,86** | | **7.931.364** |

Os registros preliminares removidos correspondem aos anos de **2025** (1.534.588) e **2026** (912.010). Todos os registros de 2020 a 2024 são definitivos.

## Amostragem (função `gravar_amostra`)

A função `gravar_amostra(fracao)` aplica a **mesma fração de amostragem a todas as regiões**. A fração é calculada de forma que **o maior arquivo caiba no tamanho-alvo**, com margem de 5%:

```
fracao = min(1,0 ; min(24 MB × 0,95 / MB_intermediário de cada arquivo))
```

Como a fração é igual para todas as regiões, as proporções entre regiões, anos e UFs são mantidas, **sem necessidade de pesos**. A amostragem é estratificada por `ano` e `sigla_uf` e usa semente fixa (`SEED = 42`). Se algum arquivo ainda passar do alvo, a fração diminui 10% e a gravação é refeita (até 10 tentativas).

**Resultado:** `tentativa 1: fração = 1,0000 | maior arquivo = 9,73 MB` (arquivo do Sudeste). Como o maior arquivo já estava bem abaixo do tamanho-alvo, a fração permaneceu em **1,0 e nenhuma linha foi descartada**: a base final tem todos os registros não fetais e definitivos de 2020 a 2024 (**7.931.364 linhas**, 27 UFs). Os números do notebook principal são, portanto, contagens da base completa do período, e não de uma amostra.

## Colunas descartadas na conversão

### `sequencial_obito` (identificador do óbito)

- **Redução do tamanho do arquivo:** a coluna é, na prática, um identificador único com altíssima cardinalidade (valores quase nunca repetidos). Colunas assim tendem a compactar mal em formatos colunares como o Parquet e ocupam muito espaço em disco. Removê-la ajuda a manter os arquivos abaixo do limite do GitHub.
- **Privacidade:** um identificador sequencial pode servir como chave direta em cruzamentos com outras bases. Descartá-lo reduz o risco de reidentificação e é coerente com os princípios de minimização de dados da LGPD. A base de origem já é pública e anonimizada.
- **Verificação antes da remoção:** antes de descartar a coluna, a conversão mediu a unicidade da chave `ano` + `sigla_uf` + `sequencial_obito`, com **0 duplicidades e 0 chaves nulas** em todas as regiões (tabela acima). Por isso, as linhas idênticas que aparecem no notebook principal não são duplicatas da fonte: são óbitos distintos que coincidem nas colunas mantidas.

### `dado_preliminar` (indicador de registro preliminar)

A coluna serve para separar dados definitivos de dados ainda sujeitos a alterações pelo Ministério da Saúde. Depois que o conjunto é filtrado para manter apenas registros definitivos (valor 0 ou nulo), ela passa a ter valor único e constante e não acrescenta informação à análise. Por isso foi descartada, e o resultado do filtro está registrado na tabela acima (preliminares removidas por região).

## Colunas dos Parquets e nomes no notebook principal

O notebook principal renomeia as colunas ao carregar (`MAPA_COLUNAS_PARQUET`) e cria `regiao` a partir do arquivo de origem:

| Coluna no Parquet | Nome no notebook | Significado |
|---|---|---|
| `ano` | `ano_referencia` | Ano do óbito |
| `sigla_uf` | `uf_cd` | Sigla da UF |
| `tipo_obito` | `obito_tp` | Fetal ou não fetal (todos `nao-fetal`) |
| `causa_basica` | `causa_obito_cd` | Causa básica (CID-10, até 4 caracteres) |
| `causa_basica_descricao_categoria` | `causa_obito_ds` | Descrição da categoria do CID-10 |
| `data_obito` | `obito_dt` | Data do óbito |
| `idade` | `idade_nr` | Idade (anos, com frações para menores de 1 ano) |
| `sexo` | `genero_ds` | Sexo registrado |
| `raca_cor` | `raca_cor_ds` | Raça/cor registrada |
| — | `regiao` | Região (criada na carga) |

`sequencial_obito`, `dado_preliminar` e `sigla_uf_nome` não constam nos Parquets (os dois primeiros foram descartados na conversão e `sigla_uf_nome` não foi extraída no SQL).

## Resumo das funções utilizadas

### Notebook auxiliar (`notebook_auxiliar_conversao.ipynb`)

| Função | O que faz |
|---|---|
| `ler_em_partes(caminho)` | Lê o CSV em blocos de 200.000 linhas, como texto, apenas com as colunas de interesse e nomes em minúsculas. |
| `eh_definitivo(s)` | Devolve verdadeiro para registros definitivos (valor 0 ou nulo, conforme a regra da fonte). |
| `tipar_e_compactar(df)` | Converte tipos (`ano` em `int16`, `idade` em `float32`, `data_obito` em data), limita o CID a 4 caracteres e transforma colunas de texto em categorias. |
| `etapa1(caminho)` | Aplica os filtros (preliminares e não fetais), mede chaves nulas e duplicadas, descarta `sequencial_obito`, compacta e grava o Parquet intermediário; devolve as contagens da etapa. |
| `gravar_amostra(fracao)` | Lê cada Parquet intermediário, aplica a amostragem estratificada por `ano` e `sigla_uf` quando a fração é menor que 1 e grava o Parquet final com `zstd`; devolve linhas e tamanho em MB. |

### Notebook principal (`mvp_analise_de_dados.ipynb`)

| Função | O que faz |
|---|---|
| `carregar_particoes_regionais(...)` | Lê os 5 Parquets (caminho local ou URL do GitHub), renomeia colunas, cria `regiao` e concatena em `df_raw`. |
| `diagnosticar_dataset(df, chaves)` | Mostra dimensões e duplicidades, e devolve a tabela de tipos, ausências e valores únicos. |
| `limpar_causa_ausente(df, col_causa)` | Remove registros sem causa de óbito e informa quantos saíram. |
| `classificar_grupo_causa(serie_cid)` | Classifica o CID em COVID-19 (`B342`, `U07`, `B34`), Dengue (`A90`–`A92`), Violência/Causas Externas (`X85`–`Y09`), Mal definidas (`R95`–`R99`) e Outras causas. |
| `resumo_numerico(df, cols)` | Calcula mínimo, máximo, mediana, moda, média, desvio-padrão e ausências. |
| `metricas_alternativa(nome, d, n_raw)` | Calcula as métricas usadas na comparação das alternativas de tratamento da idade (D2). |
| `comparar_raw_clean(raw, clean)` | Compara `df_raw` e `df_clean` (linhas, colunas, células nulas, duplicatas). |
| `rotular_ausente(serie)` / `cores_para(colunas, paleta)` | Padronizam o rótulo de valores ausentes ("Ignorado/ausente") e associam as cores dos gráficos. |
| `plotar_top10_causas(df, col_causa)` | Exibe a tabela e o gráfico das 10 causas de óbito mais frequentes. |

## Como reproduzir

1. **(Opcional) Regenerar os dados:** execute o SQL no BigQuery uma vez por região, exporte os resultados em CSV (`base_mortalidade_<região>.csv`), ajuste as pastas na seção de configuração do notebook auxiliar e execute-o por completo. Isso gera os Parquets e o `relatorio_conversao.csv`.
2. **Executar a análise:** abra o notebook principal no Google Colab, em um ambiente novo, confirme que as URLs dos Parquets (`URLS_PARQUET_REGIOES`) apontam para a pasta `data/` do repositório e execute todas as células em ordem. Não são necessárias contas pessoais ou credenciais.
3. **Semente fixa:** `SEED = 42`.

## Dependências

`pandas 2.2.3`, `numpy 2.4.6`, `matplotlib 3.10.0`, `seaborn 0.13.2`, e `Python 3.13.18`.

## Uso de IA

- A IA foi utilizada para ajudar na escolha de qual base seria utilizada.
- Auxiliou na escolha dos tipos de gráficos mais adequados para as análises e nas paletas de cores. 
- Eventuais soluções de erros no código.
- Estruturação do README.md. 

## Fonte e condições de uso

- **Fonte primária:** Ministério da Saúde / DATASUS – Sistema de Informações sobre Mortalidade (SIM).
- **Distribuição:** Base dos Dados (`basedosdados.br_ms_sim.microdados` e diretório `basedosdados.br_bd_diretorios_brasil.cid_10`).
- **Condições de uso:** dados públicos e anonimizados.