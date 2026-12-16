# Dicionário de dados — Nexora RH Analytics

Este documento reproduz a estrutura física de [`nexora_rh_db.sql`](../nexora_rh_db.sql). As finalidades são interpretações documentais dos nomes e dados existentes; não representam funcionalidades adicionais.

## Convenções e configuração

- Schema original: `nexora_rh_db`; dump e servidor de origem: MySQL 8.0.46.
- Todas as tabelas: `ENGINE=InnoDB`, `CHARSET=utf8mb4`, `COLLATE=utf8mb4_0900_ai_ci`.
- Todas as PKs são `INT NOT NULL AUTO_INCREMENT`, sem `UNSIGNED` no DDL.
- `PK`: chave primária; `FK`: chave estrangeira; `UK`: chave única.
- `NOT NULL`: valor obrigatório. `DEFAULT NULL`: ausência permitida, com valor padrão nulo. “Não declarado” significa que não há cláusula `DEFAULT` explícita no dump.
- `DECIMAL(p,s)` usa precisão total `p` e `s` casas decimais. Os salários usam duas casas; o banco não armazena um código de moeda.
- A collation é insensível a maiúsculas/minúsculas e acentos, inclusive em comparações textuais e índices únicos. Veja o [manual de nomes de collation do MySQL](https://dev.mysql.com/doc/refman/8.0/en/charset-collation-names.html).

## `departamento` — 6 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_departamento` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador do departamento. |
| `nome` | `VARCHAR(100)` | `NOT NULL` | Não declarado | Sem UK | Nome do departamento. |

Índices: `PRIMARY (id_departamento)`. Não há FK nesta tabela.

Departamentos da amostra: Tecnologia, Comercial, Financeiro, Recursos Humanos, Marketing e Operações.

## `cargo` — 15 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_cargo` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador do cargo. |
| `nome` | `VARCHAR(50)` | `NOT NULL` | Não declarado | Sem UK | Nome do cargo. |
| `descricao` | `VARCHAR(250)` | Permite `NULL` | `NULL` | Sem restrição adicional | Descrição das atividades do cargo. |

Índices: `PRIMARY (id_cargo)`. Cargo não possui vínculo próprio com departamento.

## `funcionario` — 30 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_funcionario` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador interno do funcionário fictício. |
| `nome` | `VARCHAR(50)` | `NOT NULL` | Não declarado | Sem UK | Nome fictício. |
| `cpf` | `VARCHAR(11)` | `NOT NULL` | Não declarado | UK `cpf` | Identificador textual fictício; preserva zeros iniciais. |
| `email` | `VARCHAR(50)` | Permite `NULL` | `NULL` | UK `email` | E-mail fictício opcional. |
| `telefone` | `VARCHAR(20)` | Permite `NULL` | `NULL` | Sem restrição adicional | Contato opcional; nulo em todos os registros da amostra. |
| `data_admissao` | `DATE` | `NOT NULL` | Não declarado | Sem CHECK de datas | Data de admissão cadastrada. |
| `status` | `VARCHAR(20)` | `NOT NULL` | `'Ativo'` | Sem ENUM ou CHECK | Situação atual do cadastro. |
| `id_departamento` | `INT` | `NOT NULL` | Não declarado | FK `funcionario_ibfk_1` | Departamento atual. |
| `id_cargo` | `INT` | `NOT NULL` | Não declarado | FK `funcionario_ibfk_2` | Cargo atual. |

Índices: `PRIMARY (id_funcionario)`, `UNIQUE cpf (cpf)`, `UNIQUE email (email)`, `KEY id_departamento (id_departamento)` e `KEY id_cargo (id_cargo)`.

Todos os funcionários da amostra têm status `Ativo`. O DDL permite outros textos. `VARCHAR(11)` define tamanho máximo para o CPF, sem obrigar 11 dígitos nem validar seu formato. `NOT NULL` não impede texto vazio. O índice único de e-mail permite múltiplos `NULL`; não valida o formato do endereço. Os e-mails simulados usam o domínio `nexora.example`.

## `registro_salarial` — 45 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_registro_salarial` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador da vigência salarial. |
| `id_funcionario` | `INT` | `NOT NULL` | Não declarado | FK `registro_salarial_ibfk_1` | Funcionário ao qual pertence o salário. |
| `valor_salario` | `DECIMAL(10,2)` | `NOT NULL` | Não declarado | Sem CHECK de positividade | Valor de salário-base usado na simulação. |
| `data_inicio` | `DATE` | `NOT NULL` | Não declarado | Sem UK ou CHECK | Início da vigência. |
| `data_fim` | `DATE` | Permite `NULL` | `NULL` | Sem CHECK de intervalo | Fim da vigência; nulo representa período aberto na análise. |

Índices: `PRIMARY (id_registro_salarial)` e `KEY id_funcionario (id_funcionario)`. O modelo permite múltiplos períodos abertos e sobreposições; as consultas auditam essas situações. Não há coluna de competência ou pagamento realizado.

## `frequencia` — 660 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_frequencia` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador do registro diário. |
| `id_funcionario` | `INT` | `NOT NULL` | Não declarado | FK `frequencia_ibfk_1`; parte da UK composta | Funcionário com frequência registrada. |
| `data_frequencia` | `DATE` | `NOT NULL` | Não declarado | Parte da UK composta | Dia do registro. |
| `hora_entrada` | `TIME` | Permite `NULL` | `NULL` | Sem CHECK | Horário de entrada informado. |
| `hora_saida` | `TIME` | Permite `NULL` | `NULL` | Sem CHECK | Horário de saída informado. |
| `status` | `VARCHAR(20)` | `NOT NULL` | Não declarado | Sem ENUM ou CHECK | Situação diária informada. |

Índices: `PRIMARY (id_frequencia)` e **`UNIQUE id_funcionario (id_funcionario, data_frequencia)`**. O nome do índice é `id_funcionario`, mas a unicidade abrange as duas colunas em conjunto.

Valores observados: `Presente`, `Falta` e `Atraso`. Há 22 registros por funcionário, entre 02/03/2026 e 31/03/2026. Faltas têm horários nulos; isso é uma característica da amostra, sem restrição no banco. Não existe escala ou horário contratual para inferir atraso de forma geral.

## `ferias` — 20 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_ferias` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador do período de férias. |
| `id_funcionario` | `INT` | `NOT NULL` | Não declarado | FK `ferias_ibfk_1` | Funcionário relacionado ao período. |
| `data_inicio` | `DATE` | `NOT NULL` | Não declarado | Sem CHECK | Primeiro dia cadastrado. |
| `data_fim` | `DATE` | `NOT NULL` | Não declarado | Sem CHECK | Último dia cadastrado. |
| `status` | `VARCHAR(20)` | `NOT NULL` | Não declarado | Sem ENUM ou CHECK | Situação informada das férias. |

Índices: `PRIMARY (id_ferias)` e `KEY id_funcionario (id_funcionario)`. Status observados: `Concluidas` (10 períodos em setembro de 2026) e `Agendadas` (10 períodos em janeiro de 2027). Não há restrição de sobreposição, saldo ou duração.

## `avaliacao_desempenho` — 60 registros

| Atributo | Tipo | Nulidade | Default explícito | Chaves e restrições | Finalidade |
| --- | --- | --- | --- | --- | --- |
| `id_avaliacao` | `INT` | `NOT NULL` | Não declarado | PK, `AUTO_INCREMENT` | Identificador da avaliação. |
| `id_funcionario` | `INT` | `NOT NULL` | Não declarado | FK `avaliacao_desempenho_ibfk_1` | Funcionário avaliado. |
| `data_avaliacao` | `DATE` | `NOT NULL` | Não declarado | Sem UK | Data da avaliação. |
| `nota` | `DECIMAL(4,2)` | `NOT NULL` | Não declarado | CHECK `avaliacao_desempenho_chk_1` | Nota entre 0 e 10, inclusive. |
| `observacao` | `VARCHAR(500)` | Permite `NULL` | `NULL` | Sem restrição adicional | Comentário opcional da avaliação. |

Índices: `PRIMARY (id_avaliacao)` e `KEY id_funcionario (id_funcionario)`. Expressão do CHECK: `nota BETWEEN 0 AND 10`. A amostra tem uma avaliação por funcionário em 30/06/2026 e outra em 10/12/2026. Não há identificação de avaliador, tipo ou ciclo formal.

## Chaves estrangeiras e ações referenciais

| Nome da restrição | Origem | Destino |
| --- | --- | --- |
| `funcionario_ibfk_1` | `funcionario.id_departamento` | `departamento.id_departamento` |
| `funcionario_ibfk_2` | `funcionario.id_cargo` | `cargo.id_cargo` |
| `registro_salarial_ibfk_1` | `registro_salarial.id_funcionario` | `funcionario.id_funcionario` |
| `frequencia_ibfk_1` | `frequencia.id_funcionario` | `funcionario.id_funcionario` |
| `ferias_ibfk_1` | `ferias.id_funcionario` | `funcionario.id_funcionario` |
| `avaliacao_desempenho_ibfk_1` | `avaliacao_desempenho.id_funcionario` | `funcionario.id_funcionario` |

Todas as FKs são obrigatórias no registro filho. Não há `ON DELETE` ou `ON UPDATE` explícitos. Com verificações referenciais ativas, InnoDB usa o comportamento padrão `NO ACTION`, equivalente a `RESTRICT`: não há exclusão nem atualização em cascata. Veja o [manual de FKs do MySQL](https://dev.mysql.com/doc/refman/8.0/en/create-table-foreign-keys.html).

O dump desativa temporariamente `FOREIGN_KEY_CHECKS` e `UNIQUE_CHECKS` durante a carga e restaura os valores ao final. A carga deve ser acompanhada por auditoria dos dados, como a Q26; restaurar a opção não equivale a validar retroativamente cada linha carregada.

## Metadados de AUTO_INCREMENT

| Tabela | Linhas no dump | Valor AUTO_INCREMENT declarado |
| --- | ---: | ---: |
| `avaliacao_desempenho` | 60 | 64 |
| `cargo` | 15 | 16 |
| `departamento` | 6 | 7 |
| `ferias` | 20 | 125 |
| `frequencia` | 660 | 1027 |
| `funcionario` | 30 | 31 |
| `registro_salarial` | 45 | 49 |

O contador de geração de IDs não informa a quantidade de linhas. Esses valores não são divergências de volume e, isoladamente, não permitem afirmar por que houve lacunas. A Q14 usa `COUNT(*)`.

O dump contém sete tabelas e seus dados. Não há views, triggers, procedimentos, funções armazenadas ou eventos definidos. As regras não implementadas por restrições estão detalhadas em [regras de negócio](regras_de_negocio.md).
