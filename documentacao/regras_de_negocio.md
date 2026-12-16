# Regras de negócio — Nexora RH Analytics

As regras abaixo distinguem **restrições implementadas no SQL original**, **decisões adotadas nas consultas** e **validações desejáveis ainda não garantidas pelo banco**. Os dados observados não transformam uma convenção em restrição.

## 1. Regras implementadas no banco

Estas garantias pressupõem operações normais no MySQL compatível, com as verificações de integridade ativas.

| ID | Regra implementada | Mecanismo no dump |
| --- | --- | --- |
| RI01 | Cada linha tem um identificador primário único e obrigatório. | PK `INT NOT NULL AUTO_INCREMENT` nas sete tabelas. |
| RI02 | Cada funcionário referencia um cargo e um departamento existentes. | Duas FKs `NOT NULL` em `funcionario`. |
| RI03 | Salário, frequência, férias e avaliação pertencem a um funcionário existente. | Uma FK `NOT NULL` em cada uma das quatro tabelas. |
| RI04 | Não há dois funcionários com o mesmo CPF. | `UNIQUE cpf (cpf)` e `cpf NOT NULL`. Não valida formato nem dígitos. |
| RI05 | Um e-mail informado não se repete segundo a collation do banco. | `UNIQUE email (email)`; vários valores nulos são permitidos. |
| RI06 | Há no máximo um registro de frequência por funcionário e data. | `UNIQUE (id_funcionario, data_frequencia)`. Não garante que todos os dias tenham registro. |
| RI07 | A nota de avaliação está entre 0 e 10, inclusive. | `CHECK (nota BETWEEN 0 AND 10)` e `NOT NULL`, efetivos em MySQL 8.0.16+. |
| RI08 | Se o status do funcionário for omitido na inclusão, o padrão é `Ativo`. | `DEFAULT 'Ativo'`; outros textos continuam possíveis. |
| RI09 | Não há ações referenciais em cascata declaradas. | Ações padrão InnoDB `NO ACTION`/`RESTRICT`, com verificações ativas. |
| RI10 | Campos essenciais não aceitam nulos, e campos opcionais podem ser nulos. | `NOT NULL` e `DEFAULT NULL`, conforme o dicionário. Texto obrigatório pode ser vazio por falta de CHECK específico. |

Referências técnicas: [CHECK no MySQL](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html) e [ações referenciais de FKs](https://dev.mysql.com/doc/refman/8.0/en/create-table-foreign-keys.html).

## 2. Decisões analíticas implementadas em consultas

Estas regras orientam os indicadores em [`consultas.sql`](../consultas.sql), sem alterar o DDL ou os dados.

| ID | Decisão | Aplicação |
| --- | --- | --- |
| RA01 | Usar datas explícitas para reprodução. | Referência salarial e de férias: 16/12/2026; frequência: março/2026; comparação de notas: junho e dezembro/2026. |
| RA02 | Considerar as extremidades da vigência salarial inclusivas. | Salário vigente quando `data_inicio <= referência` e `data_fim >= referência` ou nula. Não basta procurar `data_fim IS NULL`. |
| RA03 | Usar o cadastro atual de ativos, com admissão até a referência. | Q04–Q07 filtram `status = 'Ativo'` e `data_admissao <= referência`. Não existe reconstrução de status passado. |
| RA04 | Contar no custo e nas estatísticas apenas salários com uma vigência na referência. | Q05–Q07 usam `HAVING COUNT(*) = 1` por pessoa. Ausência ou conflito gera exclusão do cálculo e aparece na coluna `sem_vigencia_unica`. Q04 e Q22 ajudam a investigar. |
| RA05 | Interpretar o custo como soma mensal de salários-base, sem rateio diário. | Q05 não considera encargos, benefícios, descontos, pagamentos ou alterações dentro do mês. Os resultados usam R$ como convenção de apresentação do cenário brasileiro; não existe campo de moeda. |
| RA06 | Calcular absenteísmo por registros. | Q09: `100 × faltas / total de frequências no intervalo`. Cada linha representa um dia-pessoa registrado. `Atraso` fica fora do numerador. |
| RA07 | Não estimar dias ou horas que não foram registrados. | Sem calendário ou escala, ausências de linhas não são classificadas como faltas. Se não houver registros, a taxa é `NULL`, sem divisão por zero. Status desconhecidos devem ser investigados na Q08/Q25. |
| RA08 | Usar departamento atual nas análises departamentais. | Não há histórico de lotação. Q10 dá peso igual a cada avaliação cadastrada. |
| RA09 | Comparar períodos com as mesmas pessoas e peso igual por funcionário. | Q11 calcula a média de cada pessoa em cada intervalo e considera somente pares completos. A variação é em pontos, calculada antes do arredondamento. |
| RA10 | Contar os dois dias extremos das férias. | Q12–Q13 usam `DATEDIFF(data_fim, data_inicio) + 1`, em dias corridos. A classificação por datas não atualiza `status`. |
| RA11 | Tratar repetição de chaves de negócio como sinal de revisão. | Q16–Q18 e Q21 indicam possíveis duplicados, sem excluir registros ou afirmar automaticamente que são erros. |
| RA12 | Auditar o conjunto antes de interpretar indicadores. | Q14 verifica volume; Q15–Q27 verificam critérios específicos de qualidade. Resultado vazio não prova que toda possível regra de negócio foi validada. |

## 3. Decisões de negócio ainda não garantidas pelo DDL

| ID | Regra desejável ou convenção da amostra | Situação atual |
| --- | --- | --- |
| RN01 | Salários-base devem ser positivos. | Não existe CHECK de positividade; Q24 identifica valores não positivos. |
| RN02 | O fim de um período não deve anteceder seu início. | Sem CHECK em salários e férias; Q24 faz o diagnóstico. |
| RN03 | Um funcionário não deve ter vigências salariais sobrepostas. | Sem restrição temporal ou UNIQUE de período; Q22 identifica sobreposição. |
| RN04 | Períodos de férias da mesma pessoa não devem se sobrepor. | Sem restrição temporal; Q23 verifica todos os status cadastrados. |
| RN05 | Status devem seguir um vocabulário controlado. | São `VARCHAR(20)`, sem ENUM ou CHECK. Valores observados não são um domínio obrigatório. |
| RN06 | Faltas devem ter horários nulos e presenças/atrasos devem ter horários coerentes na simulação. | Convenção dos dados; Q24 verifica nulos e ordem de horários no mesmo dia. Não cobre turnos noturnos ou escalas. |
| RN07 | Eventos do vínculo devem ocorrer a partir da admissão. | Sem validação entre tabelas; Q27 compara datas. |
| RN08 | Um funcionário ativo deve ter salário cobrindo a referência analisada. | A FK não exige linha salarial; a cobertura é evidenciada em Q04–Q07. |
| RN09 | Não deve haver lacunas indesejadas no histórico salarial. | Sem garantia de continuidade; a inspeção da amostra não encontrou lacunas desde a admissão. As auditorias SQL não implementam um verificador completo de continuidade. |
| RN10 | CPF e e-mail devem ter formato adequado. | Unicidade e tamanho máximo não validam formato; a amostra usa identificadores fictícios. |
| RN11 | Avaliações repetidas na mesma data precisam de contexto para classificação. | Não há ciclo/tipo de avaliação. Q17 é apenas um alerta de possível duplicidade. |

A ausência de violações na amostra não significa que o banco impeça novas violações dessas regras. Implementar restrições adicionais ou uma aplicação de validação seria uma evolução futura, fora desta entrega.

## 4. Características observadas na amostra

- Todos os 30 funcionários estão `Ativo`.
- Cada funcionário possui 22 frequências em março de 2026 e duas avaliações, uma em junho e outra em dezembro.
- Na referência de 16/12/2026, há exatamente um salário vigente por funcionário.
- As 20 férias possuem 15 dias corridos inclusivos cada; dez estão `Concluidas` e dez `Agendadas`.
- Não foram encontrados órfãos, violações das chaves únicas examinadas ou sobreposições salariais/de férias.

Esses fatos descrevem somente a versão do dump inspecionada. Não são limites ou exigências universais do modelo.
