-- O SQL abaixo foi rodado 5 vezes alterando a clausula where referente aos estados de cada região
-- gerando assim, um arquivo para cada estado.

SELECT
  dados.ano AS ano,
  dados.sigla_uf AS sigla_uf,
  dados.sequencial_obito AS sequencial_obito,
  dados.tipo_obito AS tipo_obito,
  dados.causa_basica AS causa_basica,
  diretorio_causa_basica.descricao_categoria AS causa_basica_descricao_categoria,
  dados.data_obito AS data_obito,
  dados.idade AS idade,
  dados.sexo AS sexo,
  dados.raca_cor AS raca_cor,
  dados.dado_preliminar AS dado_preliminar
FROM
  `basedosdados.br_ms_sim.microdados` AS dados
LEFT JOIN (
  SELECT
    subcategoria,
    descricao_categoria
  FROM
    `basedosdados.br_bd_diretorios_brasil.cid_10`) AS diretorio_causa_basica
ON
  dados.causa_basica = diretorio_causa_basica.subcategoria
WHERE
  dados.ano >= 2020
  AND dados.sigla_uf IN ('AC', 'AP', 'AM', 'PA', 'RO', 'RR', 'TO')
  --ND dados.sigla_uf IN ('AL', 'BA', 'CE', 'MA', 'PB', 'PE', 'PI', 'RN', 'SE')
  --AND dados.sigla_uf IN ('DF', 'GO', 'MT', 'MS')
  --AND dados.sigla_uf IN ('ES', 'MG', 'RJ', 'SP')
  --AND dados.sigla_uf IN ('PR', 'RS', 'SC')