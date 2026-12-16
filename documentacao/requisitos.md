# Requisitos — Nexora RH Analytics

## Contexto e escopo

A Nexora é uma empresa fictícia de tecnologia usada como cenário acadêmico para estudar dados de Recursos Humanos. O objetivo do repositório é demonstrar modelagem relacional, consultas analíticas e documentação em um portfólio para Analista de Dados Júnior.

A fonte oficial é [`nexora_rh_db.sql`](../nexora_rh_db.sql), exportado do MySQL Workbench em 16/12/2026 e identificado como MySQL 8.0.46. A documentação descreve o que o banco suporta e as consultas existentes; não pressupõe uma interface de usuário.

## Requisitos funcionais e evidências

| ID | Requisito | Implementação e limite |
| --- | --- | --- |
| RF01 | Armazenar departamentos e cargos. | Tabelas `departamento` e `cargo`; os nomes são obrigatórios, mas não únicos. |
| RF02 | Armazenar funcionários e seus vínculos organizacionais. | `funcionario`, com PK própria e FKs obrigatórias para cargo e departamento. Apenas a situação atual é armazenada. |
| RF03 | Identificar funcionários sem repetir CPF ou e-mail informado. | `UNIQUE(cpf)` e `UNIQUE(email)`; e-mail é opcional. Não há validação de dígitos de CPF ou formato de e-mail. |
| RF04 | Manter histórico salarial com valor e vigência. | `registro_salarial`; Q03 lista o histórico e Q04 identifica vigências na referência. Datas e sobreposições não são garantidas por restrições próprias. |
| RF05 | Registrar frequência diária por funcionário. | `frequencia`; uma linha por funcionário/data é garantida pelo índice único composto. |
| RF06 | Armazenar períodos e status de férias. | `ferias`; Q12–Q13 consultam datas e duração. Não há aprovação, cálculo de saldo ou aquisição de direito implementados. |
| RF07 | Registrar avaliações de desempenho. | `avaliacao_desempenho`; nota entre 0 e 10 e data obrigatórias; observação opcional. |
| RF08 | Consultar quadro de funcionários por cargo e departamento. | Q01–Q02 em `consultas.sql`. |
| RF09 | Analisar salários vigentes e custo mensal de salários-base. | Q04–Q07; data explícita, cadastro ativo e uma vigência por pessoa. |
| RF10 | Resumir frequência e calcular absenteísmo nos registros simulados. | Q08–Q09; intervalo configurável e fórmula por registros. |
| RF11 | Analisar avaliações por departamento e comparar períodos. | Q10–Q11; a comparação usa médias por pessoa e apenas pares presentes nos dois períodos. |
| RF12 | Auditar volumes e possíveis problemas de qualidade. | Q14–Q27; consultas de diagnóstico, sem correção automática. |

O armazenamento existe por meio de SQL. As consultas analíticas estão implementadas em [`consultas.sql`](../consultas.sql). Não existe um sistema de cadastro ou fluxo de telas neste projeto.

## Requisitos técnicos e de documentação

| ID | Requisito | Evidência |
| --- | --- | --- |
| RT01 | Preservar o dump original. | Arquivo mantido sem alterações; SHA-256 registrado em `resultados/README.md`. |
| RT02 | Usar MySQL 8 com integridade referencial. | Sete tabelas InnoDB, seis FKs e CHECK das notas; referência testada: 8.0.46. CHECK exige 8.0.16+. |
| RT03 | Documentar a estrutura física e suas limitações. | Diagrama ER, dicionário e regras de negócio, derivados do dump. |
| RT04 | Permitir reprodução dos indicadores. | Parâmetros de data fixos e consultas numeradas, com fórmulas descritas. |
| RT05 | Não incluir credenciais nos arquivos produzidos. | `.gitignore` cobre configurações locais; os documentos não contêm senhas ou strings de conexão. |
| RT06 | Validar sem modificar o banco original. | Execução em instância temporária e schema isolado, com adaptação em memória do dump. |

## Amostra e critérios de aceite

A base possui 7 tabelas e 836 registros: 30 funcionários, 6 departamentos, 15 cargos, 45 salários, 660 frequências, 20 férias e 60 avaliações. Essas quantidades são uma referência da versão, não limites de capacidade.

- Q14 deve retornar `OK` para as sete tabelas e o total no dump fornecido.
- Q15–Q24 devem retornar vazio na amostra original, conforme os critérios documentados.
- Q26 deve indicar zero órfãos em cada relacionamento e Q27 zero eventos anteriores à admissão.
- As 27 consultas devem executar sem erros em MySQL 8.0.46, inclusive com `ONLY_FULL_GROUP_BY` ativo.
- O diagrama e o dicionário devem cobrir todos os 35 atributos e as seis FKs.
- Resultados devem informar período, população e limitações; nenhuma métrica pode ser apresentada como dado de empresa real.

## Fora do escopo implementado

Aplicação ou API, autenticação, controle de acesso por perfil, folha de pagamento completa, encargos e benefícios, saldo de férias, calendário de trabalho, justificativas de ausência, histórico de lotação, desligamentos, dashboards, integrações e cargas automáticas não estão implementados.

## Rastreabilidade

- Estrutura e dados: [dump original](../nexora_rh_db.sql).
- Consultas: [consultas.sql](../consultas.sql).
- Restrições e decisões analíticas: [regras de negócio](regras_de_negocio.md).
- Evidências e resultados: [registro de validação](../resultados/README.md).
