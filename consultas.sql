-- Nexora RH Analytics | Consultas analíticas e de qualidade de dados
-- Compatibilidade: MySQL 8.0.16+ (o dump original foi exportado no 8.0.46).
-- Este arquivo só consulta dados e configura variáveis da sessão.
-- Execute primeiro este bloco de configuração e depois a consulta desejada.
-- As datas fixas reproduzem o cenário simulado, independentemente do dia atual.

USE nexora_rh_db;

SET @data_referencia = DATE('2026-12-16');
SET @frequencia_inicio = DATE('2026-03-01');
SET @frequencia_fim = DATE('2026-03-31');
SET @avaliacao_anterior_inicio = DATE('2026-06-01');
SET @avaliacao_anterior_fim = DATE('2026-06-30');
SET @avaliacao_atual_inicio = DATE('2026-12-01');
SET @avaliacao_atual_fim = DATE('2026-12-31');

-- ============================================================================
-- 1. QUADRO DE FUNCIONÁRIOS
-- ============================================================================

-- Q01 | Listar funcionários, cargos e departamentos do cadastro atual.
-- Não expõe CPF, e-mail ou telefone. O status é o cadastrado, sem histórico.
SELECT
    f.id_funcionario,
    f.nome AS funcionario,
    c.nome AS cargo,
    d.nome AS departamento,
    f.data_admissao,
    f.status
FROM funcionario AS f
INNER JOIN cargo AS c ON c.id_cargo = f.id_cargo
INNER JOIN departamento AS d ON d.id_departamento = f.id_departamento
ORDER BY d.nome, f.nome, f.id_funcionario;

-- Q02 | Contar funcionários cadastrados e ativos por departamento.
-- LEFT JOIN mantém departamentos sem funcionários no resultado.
SELECT
    d.id_departamento,
    d.nome AS departamento,
    COUNT(f.id_funcionario) AS funcionarios_cadastrados,
    SUM(CASE WHEN f.status = 'Ativo' THEN 1 ELSE 0 END) AS funcionarios_ativos
FROM departamento AS d
LEFT JOIN funcionario AS f ON f.id_departamento = d.id_departamento
GROUP BY d.id_departamento, d.nome
ORDER BY funcionarios_cadastrados DESC, d.id_departamento;

-- ============================================================================
-- 2. HISTÓRICO E INDICADORES SALARIAIS
-- ============================================================================

-- Q03 | Consultar todo o histórico salarial, inclusive períodos encerrados.
-- data_fim nula indica período aberto, mas a data_inicio ainda deve ser observada.
SELECT
    f.id_funcionario,
    f.nome AS funcionario,
    rs.id_registro_salarial,
    rs.valor_salario,
    rs.data_inicio,
    rs.data_fim
FROM funcionario AS f
INNER JOIN registro_salarial AS rs ON rs.id_funcionario = f.id_funcionario
ORDER BY f.id_funcionario, rs.data_inicio, rs.id_registro_salarial;

-- Q04 | Identificar salários vigentes na referência para funcionários ativos.
-- As duas extremidades da vigência são inclusivas.
-- LEFT JOIN exibe também funcionários sem salário vigente (valor nulo).
-- O contador deve ser 1 por funcionário. Zero indica falta de cobertura e
-- valores maiores que 1 indicam conflito de vigências, investigado na Q22.
SELECT
    @data_referencia AS data_referencia,
    f.id_funcionario,
    f.nome AS funcionario,
    rs.id_registro_salarial,
    rs.valor_salario,
    rs.data_inicio,
    rs.data_fim,
    COUNT(rs.id_registro_salarial) OVER (
        PARTITION BY f.id_funcionario
    ) AS quantidade_vigencias_na_referencia
FROM funcionario AS f
LEFT JOIN registro_salarial AS rs
    ON rs.id_funcionario = f.id_funcionario
    AND rs.data_inicio <= @data_referencia
    AND (rs.data_fim IS NULL OR rs.data_fim >= @data_referencia)
WHERE f.status = 'Ativo'
    AND f.data_admissao <= @data_referencia
ORDER BY f.id_funcionario, rs.id_registro_salarial;

-- Q05 | Estimar o custo mensal dos salários-base na data de referência.
-- A CTE (consulta nomeada com WITH) aceita apenas uma vigência por funcionário.
-- MAX recupera o valor dessa única linha, sem escolher entre salários conflitantes.
-- A coluna de cobertura evidencia funcionários excluídos por ausência ou conflito.
-- Este valor não inclui encargos, benefícios, descontos, férias ou 13º salário.
WITH salarios_vigentes_unicos AS (
    SELECT id_funcionario, MAX(valor_salario) AS valor_salario
    FROM registro_salarial
    WHERE data_inicio <= @data_referencia
        AND (data_fim IS NULL OR data_fim >= @data_referencia)
    GROUP BY id_funcionario
    HAVING COUNT(*) = 1
)
SELECT
    @data_referencia AS data_referencia,
    COUNT(f.id_funcionario) AS funcionarios_ativos_na_referencia,
    COUNT(sv.id_funcionario) AS funcionarios_com_salario_unico,
    COUNT(f.id_funcionario) - COUNT(sv.id_funcionario) AS sem_vigencia_unica,
    COALESCE(SUM(sv.valor_salario), 0.00) AS custo_mensal_salarios_base
FROM funcionario AS f
LEFT JOIN salarios_vigentes_unicos AS sv ON sv.id_funcionario = f.id_funcionario
WHERE f.status = 'Ativo'
    AND f.data_admissao <= @data_referencia;

-- Q06 | Calcular a média salarial por departamento, com a mesma regra da Q05.
-- AVG ignora valores nulos. Sem salários válidos, a média permanece nula.
-- Cargo, departamento e status vêm do cadastro atual, mesmo ao alterar a data.
WITH salarios_vigentes_unicos AS (
    SELECT id_funcionario, MAX(valor_salario) AS valor_salario
    FROM registro_salarial
    WHERE data_inicio <= @data_referencia
        AND (data_fim IS NULL OR data_fim >= @data_referencia)
    GROUP BY id_funcionario
    HAVING COUNT(*) = 1
)
SELECT
    @data_referencia AS data_referencia,
    d.id_departamento,
    d.nome AS departamento,
    COUNT(f.id_funcionario) AS funcionarios_ativos_na_referencia,
    COUNT(sv.id_funcionario) AS funcionarios_com_salario_unico,
    COUNT(f.id_funcionario) - COUNT(sv.id_funcionario) AS sem_vigencia_unica,
    ROUND(AVG(sv.valor_salario), 2) AS media_salarial
FROM departamento AS d
LEFT JOIN funcionario AS f
    ON f.id_departamento = d.id_departamento
    AND f.status = 'Ativo'
    AND f.data_admissao <= @data_referencia
LEFT JOIN salarios_vigentes_unicos AS sv ON sv.id_funcionario = f.id_funcionario
GROUP BY d.id_departamento, d.nome
ORDER BY media_salarial DESC, d.id_departamento;

-- Q07 | Obter o menor, o maior e o salário médio da empresa na referência.
-- Reutiliza o critério de vigência única para não contar a mesma pessoa duas vezes.
WITH salarios_vigentes_unicos AS (
    SELECT id_funcionario, MAX(valor_salario) AS valor_salario
    FROM registro_salarial
    WHERE data_inicio <= @data_referencia
        AND (data_fim IS NULL OR data_fim >= @data_referencia)
    GROUP BY id_funcionario
    HAVING COUNT(*) = 1
)
SELECT
    @data_referencia AS data_referencia,
    COUNT(sv.id_funcionario) AS funcionarios_com_salario_unico,
    COUNT(f.id_funcionario) - COUNT(sv.id_funcionario) AS sem_vigencia_unica,
    MIN(sv.valor_salario) AS menor_salario,
    MAX(sv.valor_salario) AS maior_salario,
    ROUND(AVG(sv.valor_salario), 2) AS media_salarial
FROM funcionario AS f
LEFT JOIN salarios_vigentes_unicos AS sv ON sv.id_funcionario = f.id_funcionario
WHERE f.status = 'Ativo'
    AND f.data_admissao <= @data_referencia;

-- ============================================================================
-- 3. FREQUÊNCIA E ABSENTEÍSMO
-- ============================================================================

-- Q08 | Contar as situações de frequência no intervalo selecionado.
-- Presente e Atraso são categorias distintas. Atraso não é contado como Falta.
-- Outros status devem ser investigados antes de interpretar o absenteísmo.
SELECT
    @frequencia_inicio AS periodo_inicio,
    @frequencia_fim AS periodo_fim,
    COUNT(*) AS total_registros,
    COALESCE(SUM(CASE WHEN status = 'Presente' THEN 1 ELSE 0 END), 0) AS presencas,
    COALESCE(SUM(CASE WHEN status = 'Falta' THEN 1 ELSE 0 END), 0) AS faltas,
    COALESCE(SUM(CASE WHEN status = 'Atraso' THEN 1 ELSE 0 END), 0) AS atrasos,
    COALESCE(SUM(CASE WHEN status NOT IN ('Presente', 'Falta', 'Atraso')
        THEN 1 ELSE 0 END), 0) AS outros_status
FROM frequencia
WHERE data_frequencia BETWEEN @frequencia_inicio AND @frequencia_fim;

-- Q09 | Calcular absenteísmo por registros, adequado à amostra simulada.
-- Fórmula: 100 * registros com Falta / todos os registros do intervalo.
-- O denominador representa dias-pessoa registrados, sem estimar dias ausentes
-- da base. NULLIF evita divisão por zero e retorna NULL quando não há registros.
-- Não é um cálculo por horas: não há escala, jornada prevista ou justificativas.
SELECT
    MIN(data_frequencia) AS primeira_data_registrada,
    MAX(data_frequencia) AS ultima_data_registrada,
    COUNT(DISTINCT id_funcionario) AS funcionarios_com_registros,
    COUNT(*) AS total_registros,
    COALESCE(SUM(CASE WHEN status = 'Falta' THEN 1 ELSE 0 END), 0) AS faltas,
    ROUND(
        100.0 * COALESCE(SUM(CASE WHEN status = 'Falta' THEN 1 ELSE 0 END), 0)
        / NULLIF(COUNT(*), 0),
        2
    ) AS taxa_absenteismo_percentual
FROM frequencia
WHERE data_frequencia BETWEEN @frequencia_inicio AND @frequencia_fim;

-- ============================================================================
-- 4. AVALIAÇÕES DE DESEMPENHO
-- ============================================================================

-- Q10 | Calcular a média das avaliações por departamento em toda a amostra.
-- Cada avaliação tem o mesmo peso. Não confundir com média por funcionário
-- quando houver quantidades diferentes de avaliações por pessoa.
-- O departamento é o atual, pois não existe histórico de lotação.
SELECT
    d.id_departamento,
    d.nome AS departamento,
    COUNT(a.id_avaliacao) AS quantidade_avaliacoes,
    COUNT(DISTINCT a.id_funcionario) AS funcionarios_avaliados,
    ROUND(AVG(a.nota), 2) AS media_avaliacoes
FROM departamento AS d
LEFT JOIN funcionario AS f ON f.id_departamento = d.id_departamento
LEFT JOIN avaliacao_desempenho AS a ON a.id_funcionario = f.id_funcionario
GROUP BY d.id_departamento, d.nome
ORDER BY media_avaliacoes DESC, d.id_departamento;

-- Q11 | Comparar junho e dezembro de 2026 por departamento.
-- Primeiro calcula uma média por pessoa em cada período. Depois compara apenas
-- pessoas com avaliação nos dois períodos, dando peso igual a cada pessoa.
-- A diferença é em pontos da escala 0 a 10. Sem pares, as médias são nulas.
WITH medias_por_funcionario AS (
    SELECT
        id_funcionario,
        AVG(CASE WHEN data_avaliacao BETWEEN @avaliacao_anterior_inicio
            AND @avaliacao_anterior_fim THEN nota END) AS media_anterior,
        AVG(CASE WHEN data_avaliacao BETWEEN @avaliacao_atual_inicio
            AND @avaliacao_atual_fim THEN nota END) AS media_atual
    FROM avaliacao_desempenho
    WHERE data_avaliacao BETWEEN @avaliacao_anterior_inicio AND @avaliacao_anterior_fim
        OR data_avaliacao BETWEEN @avaliacao_atual_inicio AND @avaliacao_atual_fim
    GROUP BY id_funcionario
)
SELECT
    d.id_departamento,
    d.nome AS departamento,
    COUNT(m.media_anterior) AS avaliados_periodo_anterior,
    COUNT(m.media_atual) AS avaliados_periodo_atual,
    SUM(CASE WHEN m.media_anterior IS NOT NULL AND m.media_atual IS NOT NULL
        THEN 1 ELSE 0 END) AS funcionarios_comparaveis,
    ROUND(AVG(CASE WHEN m.media_anterior IS NOT NULL AND m.media_atual IS NOT NULL
        THEN m.media_anterior END), 2) AS media_anterior_mesmas_pessoas,
    ROUND(AVG(CASE WHEN m.media_anterior IS NOT NULL AND m.media_atual IS NOT NULL
        THEN m.media_atual END), 2) AS media_atual_mesmas_pessoas,
    ROUND(AVG(CASE WHEN m.media_anterior IS NOT NULL AND m.media_atual IS NOT NULL
        THEN m.media_atual - m.media_anterior END), 2) AS variacao_em_pontos
FROM departamento AS d
LEFT JOIN funcionario AS f ON f.id_departamento = d.id_departamento
LEFT JOIN medias_por_funcionario AS m ON m.id_funcionario = f.id_funcionario
GROUP BY d.id_departamento, d.nome
ORDER BY d.id_departamento;

-- ============================================================================
-- 5. CONTROLE DE FÉRIAS
-- ============================================================================

-- Q12 | Listar férias, duração em dias corridos e posição na referência.
-- DATEDIFF + 1 inclui os dias inicial e final. Não calcula direito ou saldo.
-- A situação por datas é analítica e não altera o status armazenado.
SELECT
    fe.id_ferias,
    f.id_funcionario,
    f.nome AS funcionario,
    d.nome AS departamento,
    fe.data_inicio,
    fe.data_fim,
    DATEDIFF(fe.data_fim, fe.data_inicio) + 1 AS dias_corridos_inclusivos,
    fe.status AS status_cadastrado,
    CASE
        WHEN fe.data_fim < fe.data_inicio THEN 'Intervalo invalido'
        WHEN @data_referencia < fe.data_inicio THEN 'Futuras'
        WHEN @data_referencia > fe.data_fim THEN 'Encerradas por data'
        ELSE 'Dentro do intervalo'
    END AS situacao_na_referencia
FROM ferias AS fe
INNER JOIN funcionario AS f ON f.id_funcionario = fe.id_funcionario
INNER JOIN departamento AS d ON d.id_departamento = f.id_departamento
ORDER BY fe.data_inicio, fe.id_ferias;

-- Q13 | Resumir os períodos de férias pelo status cadastrado.
-- Usa todas as férias do dump, inclusive as agendadas para 2027.
SELECT
    status,
    COUNT(*) AS periodos_ferias,
    COUNT(DISTINCT id_funcionario) AS funcionarios,
    SUM(DATEDIFF(data_fim, data_inicio) + 1) AS dias_corridos_cadastrados
FROM ferias
GROUP BY status
ORDER BY status;

-- ============================================================================
-- 6. VALIDAÇÃO DE VOLUME E DUPLICIDADES
-- ============================================================================

-- Q14 | Conferir as sete contagens e o total contra o dump original.
-- Quantidades esperadas são referências desta versão e não limites do sistema.
-- COUNT(*) conta linhas reais, ao contrário de AUTO_INCREMENT ou TABLE_ROWS.
WITH contagens AS (
    SELECT 'avaliacao_desempenho' AS tabela, COUNT(*) AS quantidade, 60 AS esperado
    FROM avaliacao_desempenho
    UNION ALL SELECT 'cargo', COUNT(*), 15 FROM cargo
    UNION ALL SELECT 'departamento', COUNT(*), 6 FROM departamento
    UNION ALL SELECT 'ferias', COUNT(*), 20 FROM ferias
    UNION ALL SELECT 'frequencia', COUNT(*), 660 FROM frequencia
    UNION ALL SELECT 'funcionario', COUNT(*), 30 FROM funcionario
    UNION ALL SELECT 'registro_salarial', COUNT(*), 45 FROM registro_salarial
), resumo AS (
    SELECT tabela, quantidade, esperado FROM contagens
    UNION ALL SELECT 'TOTAL', SUM(quantidade), SUM(esperado) FROM contagens
)
SELECT
    tabela, quantidade, esperado,
    quantidade - esperado AS diferenca,
    CASE WHEN quantidade = esperado THEN 'OK' ELSE 'DIVERGENTE' END AS validacao
FROM resumo
ORDER BY CASE WHEN tabela = 'TOTAL' THEN 1 ELSE 0 END, tabela;

-- Q15 | Detectar mais de uma frequência para a mesma pessoa e data.
-- O UNIQUE composto já impede isso em operações normais com restrições ativas.
-- Resultado vazio indica ausência de duplicidades neste critério.
SELECT id_funcionario, data_frequencia, COUNT(*) AS quantidade
FROM frequencia
GROUP BY id_funcionario, data_frequencia
HAVING COUNT(*) > 1;

-- Q16 | Sinalizar salários que começam na mesma data para a mesma pessoa.
-- O banco não possui UNIQUE para essa combinação. Investigar antes de corrigir.
SELECT id_funcionario, data_inicio, COUNT(*) AS quantidade
FROM registro_salarial
GROUP BY id_funcionario, data_inicio
HAVING COUNT(*) > 1;

-- Q17 | Sinalizar avaliações da mesma pessoa na mesma data.
-- É um possível duplicado de negócio: o modelo não identifica tipo ou ciclo.
SELECT id_funcionario, data_avaliacao, COUNT(*) AS quantidade
FROM avaliacao_desempenho
GROUP BY id_funcionario, data_avaliacao
HAVING COUNT(*) > 1;

-- Q18 | Detectar repetição do mesmo período de férias para a mesma pessoa.
SELECT id_funcionario, data_inicio, data_fim, COUNT(*) AS quantidade
FROM ferias
GROUP BY id_funcionario, data_inicio, data_fim
HAVING COUNT(*) > 1;

-- Q19 | Auditar duplicidades de CPF sem mostrar os identificadores individuais.
-- UNIQUE(cpf) já impede a duplicidade quando a restrição está ativa.
SELECT COUNT(*) AS quantidade_no_grupo
FROM funcionario
GROUP BY cpf
HAVING COUNT(*) > 1;

-- Q20 | Auditar e-mails repetidos, sem expor seus valores.
-- E-mail é opcional. NULL não é tratado como duplicidade neste critério.
SELECT COUNT(*) AS quantidade_no_grupo
FROM funcionario
WHERE email IS NOT NULL
GROUP BY email
HAVING COUNT(*) > 1;

-- Q21 | Sinalizar nomes repetidos nos cadastros de cargos e departamentos.
-- Nome repetido não viola uma restrição existente, mas merece revisão.
SELECT 'cargo' AS tabela, nome, COUNT(*) AS quantidade
FROM cargo
GROUP BY nome
HAVING COUNT(*) > 1
UNION ALL
SELECT 'departamento', nome, COUNT(*)
FROM departamento
GROUP BY nome
HAVING COUNT(*) > 1;

-- ============================================================================
-- 7. QUALIDADE DE DADOS E REGRAS NÃO GARANTIDAS PELO MODELO
-- ============================================================================

-- Q22 | Detectar sobreposição de vigências salariais da mesma pessoa.
-- Cada par aparece uma vez. NULL em data_fim é tratado como período aberto.
-- Dois períodos que compartilham um dia também se sobrepõem (limites inclusivos).
SELECT
    a.id_funcionario,
    a.id_registro_salarial AS registro_a,
    b.id_registro_salarial AS registro_b
FROM registro_salarial AS a
INNER JOIN registro_salarial AS b
    ON b.id_funcionario = a.id_funcionario
    AND a.id_registro_salarial < b.id_registro_salarial
    AND a.data_inicio <= COALESCE(b.data_fim, '9999-12-31')
    AND b.data_inicio <= COALESCE(a.data_fim, '9999-12-31')
ORDER BY a.id_funcionario, registro_a, registro_b;

-- Q23 | Detectar sobreposição de férias, considerando todos os status.
-- É um diagnóstico: o modelo não possui um domínio de status ou cancelamento.
SELECT
    a.id_funcionario,
    a.id_ferias AS ferias_a,
    b.id_ferias AS ferias_b
FROM ferias AS a
INNER JOIN ferias AS b
    ON b.id_funcionario = a.id_funcionario
    AND a.id_ferias < b.id_ferias
    AND a.data_inicio <= b.data_fim
    AND b.data_inicio <= a.data_fim
ORDER BY a.id_funcionario, ferias_a, ferias_b;

-- Q24 | Localizar valores ou intervalos incoerentes sem modificar registros.
-- Só a faixa da nota tem CHECK. As demais regras são decisões de negócio.
SELECT 'registro_salarial' AS tabela, id_registro_salarial AS id_registro,
    'Salario nao positivo ou intervalo invertido' AS problema
FROM registro_salarial
WHERE valor_salario <= 0 OR data_fim < data_inicio
UNION ALL
SELECT 'ferias', id_ferias, 'Intervalo invertido'
FROM ferias WHERE data_fim < data_inicio
UNION ALL
SELECT 'avaliacao_desempenho', id_avaliacao, 'Nota fora de 0 a 10'
FROM avaliacao_desempenho WHERE nota NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'frequencia', id_frequencia, 'Status ou horarios incoerentes com a simulacao'
FROM frequencia
WHERE status NOT IN ('Presente', 'Falta', 'Atraso')
    OR (status = 'Falta' AND (hora_entrada IS NOT NULL OR hora_saida IS NOT NULL))
    OR (status IN ('Presente', 'Atraso') AND
        (hora_entrada IS NULL OR hora_saida IS NULL OR hora_saida < hora_entrada));

-- Q25 | Inventariar os status reais, sem presumir que são ENUM ou CHECK.
-- Na amostra: funcionário Ativo, frequência Presente/Falta/Atraso,
-- férias Concluidas/Agendadas. Outros textos são permitidos pelo DDL.
SELECT 'funcionario' AS tabela, status, COUNT(*) AS quantidade
FROM funcionario GROUP BY status
UNION ALL
SELECT 'frequencia', status, COUNT(*) FROM frequencia GROUP BY status
UNION ALL
SELECT 'ferias', status, COUNT(*) FROM ferias GROUP BY status
ORDER BY tabela, status;

-- Q26 | Verificar registros órfãos nas seis chaves estrangeiras.
-- Útil após importar dumps que desativam FOREIGN_KEY_CHECKS temporariamente.
-- Todas as contagens devem ser zero na amostra original.
SELECT 'funcionario -> departamento' AS relacionamento, COUNT(*) AS orfaos
FROM funcionario AS f
LEFT JOIN departamento AS d ON d.id_departamento = f.id_departamento
WHERE d.id_departamento IS NULL
UNION ALL
SELECT 'funcionario -> cargo', COUNT(*)
FROM funcionario AS f LEFT JOIN cargo AS c ON c.id_cargo = f.id_cargo
WHERE c.id_cargo IS NULL
UNION ALL
SELECT 'registro_salarial -> funcionario', COUNT(*)
FROM registro_salarial AS rs
LEFT JOIN funcionario AS f ON f.id_funcionario = rs.id_funcionario
WHERE f.id_funcionario IS NULL
UNION ALL
SELECT 'frequencia -> funcionario', COUNT(*)
FROM frequencia AS fr LEFT JOIN funcionario AS f ON f.id_funcionario = fr.id_funcionario
WHERE f.id_funcionario IS NULL
UNION ALL
SELECT 'ferias -> funcionario', COUNT(*)
FROM ferias AS fe LEFT JOIN funcionario AS f ON f.id_funcionario = fe.id_funcionario
WHERE f.id_funcionario IS NULL
UNION ALL
SELECT 'avaliacao_desempenho -> funcionario', COUNT(*)
FROM avaliacao_desempenho AS a
LEFT JOIN funcionario AS f ON f.id_funcionario = a.id_funcionario
WHERE f.id_funcionario IS NULL;

-- Q27 | Contar eventos registrados antes da admissão.
-- A FK garante a existência da pessoa, mas não a coerência entre essas datas.
SELECT 'registro_salarial' AS tabela, COUNT(*) AS eventos_antes_da_admissao
FROM registro_salarial AS rs
INNER JOIN funcionario AS f ON f.id_funcionario = rs.id_funcionario
WHERE rs.data_inicio < f.data_admissao
UNION ALL
SELECT 'frequencia', COUNT(*)
FROM frequencia AS fr INNER JOIN funcionario AS f ON f.id_funcionario = fr.id_funcionario
WHERE fr.data_frequencia < f.data_admissao
UNION ALL
SELECT 'ferias', COUNT(*)
FROM ferias AS fe INNER JOIN funcionario AS f ON f.id_funcionario = fe.id_funcionario
WHERE fe.data_inicio < f.data_admissao
UNION ALL
SELECT 'avaliacao_desempenho', COUNT(*)
FROM avaliacao_desempenho AS a
INNER JOIN funcionario AS f ON f.id_funcionario = a.id_funcionario
WHERE a.data_avaliacao < f.data_admissao;
