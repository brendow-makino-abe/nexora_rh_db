# Nexora RH Analytics

**Banco de dados relacional e análises de Recursos Humanos com MySQL.**

Projeto acadêmico de portfólio desenvolvido por **Brendow Hiromiti Makino Abe**, estudante de **Análise e Desenvolvimento de Sistemas na Universidade Positivo**, com foco em oportunidades de **Analista de Dados Júnior**.

A Nexora é uma empresa fictícia de tecnologia. O projeto organiza seus cadastros de funcionários, departamentos e cargos e relaciona históricos salariais, frequência, férias e avaliações de desempenho. A partir dessa base, consultas SQL respondem a perguntas sobre quadro de pessoal, salários, assiduidade e desempenho.

> Todos os dados de funcionários são fictícios e destinados ao estudo. O projeto não representa uma empresa real nem uma experiência profissional.

## Objetivos

- Demonstrar modelagem relacional, integridade referencial e documentação de dados.
- Explorar indicadores de RH com consultas compreensíveis e reproduzíveis.
- Aplicar `JOIN`, agregações, `CASE`, CTEs e funções de janela no MySQL 8.
- Verificar volume, duplicidades, relacionamentos e consistência temporal antes de interpretar resultados.

## Tecnologias utilizadas

| Tecnologia | Aplicação no projeto |
| --- | --- |
| BRModelo Web | Modelagem inicial informada pelo autor |
| MySQL Workbench | Desenvolvimento e exportação do banco; importação e execução das consultas |
| MySQL 8.0 / InnoDB | Tabelas relacionais, chaves e restrições; validação executada no MySQL 8.0.46 |
| SQL | Análise exploratória e consultas de qualidade de dados |
| Markdown e Mermaid | Documentação e diagrama ER versionáveis no GitHub |

A versão de referência é **MySQL 8.0.46**, indicada no dump e utilizada nos testes. Para respeitar a restrição `CHECK` das notas, utilize MySQL **8.0.16 ou superior**. Veja a [documentação oficial de CHECK](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html).

## Estrutura do repositório

```text
nexora_rh_db/
├── README.md
├── nexora_rh_db.sql
├── consultas.sql
├── .gitignore
├── diagramas/
│   └── modelo_relacional.md
├── documentacao/
│   ├── requisitos.md
│   ├── dicionario_de_dados.md
│   └── regras_de_negocio.md
└── resultados/
    └── README.md
```

O arquivo [`nexora_rh_db.sql`](nexora_rh_db.sql) é o dump original e a fonte oficial da estrutura e dos dados. Ele foi preservado sem alterações. As análises estão em [`consultas.sql`](consultas.sql).

## Base de dados e modelagem

A inspeção integral do dump confirmou as quantidades informadas, **sem divergências**:

| Tabela | Registros | Finalidade |
| --- | ---: | --- |
| `funcionario` | 30 | Cadastro e vínculo atual com cargo e departamento |
| `departamento` | 6 | Departamentos da empresa fictícia |
| `cargo` | 15 | Catálogo de cargos |
| `registro_salarial` | 45 | Valores de salário-base e períodos de vigência |
| `frequencia` | 660 | Registros diários de presença, falta e atraso |
| `ferias` | 20 | Períodos de férias cadastrados |
| `avaliacao_desempenho` | 60 | Notas e observações de avaliações |
| **Total** | **836** | **7 tabelas** |

São **35 atributos, 7 chaves primárias e 6 chaves estrangeiras**. Cada funcionário pertence a exatamente um cargo e um departamento. Um funcionário pode ter vários registros salariais, frequências, férias e avaliações; as tabelas permitem que ele ainda não tenha esses registros.

O banco implementa unicidade de CPF, de e-mail não nulo e da combinação funcionário/data na frequência. As notas têm `CHECK` de 0 a 10. Todas as tabelas usam InnoDB e `utf8mb4_0900_ai_ci`.

Consulte o [diagrama ER em Mermaid](diagramas/modelo_relacional.md), o [dicionário de dados](documentacao/dicionario_de_dados.md), os [requisitos](documentacao/requisitos.md) e as [regras de negócio](documentacao/regras_de_negocio.md).

## Indicadores de RH

| Pergunta | Consulta | Critério |
| --- | --- | --- |
| Quem trabalha em cada cargo e departamento? | Q01–Q02 | Cadastro atual, com contagem de ativos separada |
| Como os salários evoluíram? | Q03 | Histórico completo, ordenado pela data de início |
| Qual salário está vigente e qual o custo mensal? | Q04–Q07 | Referência em 16/12/2026, ativos cadastrados e uma vigência por pessoa |
| Quantos registros são de presença, falta ou atraso? | Q08 | Frequências entre 01/03/2026 e 31/03/2026 |
| Qual a taxa de absenteísmo na amostra? | Q09 | Faltas ÷ total de registros × 100 |
| Qual a média das avaliações por departamento? | Q10 | Todas as avaliações, agrupadas pelo departamento atual |
| Como as notas mudaram entre períodos? | Q11 | Junho × dezembro de 2026, comparando as mesmas pessoas |
| Quais férias estão cadastradas? | Q12–Q13 | Datas, status informado e duração em dias corridos inclusivos |
| Os dados têm inconsistências? | Q14–Q27 | Contagens, possíveis duplicados, sobreposições e integridade |

Resultados efetivamente conferidos no MySQL: **R$ 121.800,00** de custo mensal com salários-base e **R$ 4.060,00** de média salarial na referência; **536 presenças, 37 faltas e 87 atrasos**, com **5,61%** de absenteísmo nos registros de março. Os detalhes e as ressalvas estão em [`resultados/README.md`](resultados/README.md).

Esses números descrevem somente os dados simulados. O custo representa salários-base, sem encargos ou benefícios. O absenteísmo usa dias-pessoa registrados, sem estimar uma jornada que não existe no modelo.

## Importar no MySQL Workbench

1. Tenha o MySQL Server e o MySQL Workbench instalados e uma conexão de desenvolvimento disponível. Utilize preferencialmente a versão de referência 8.0.46.
2. **Escolha uma instância de estudo na qual o schema `nexora_rh_db` ainda não exista.** O dump contém `CREATE DATABASE`, `USE nexora_rh_db` e `DROP TABLE IF EXISTS`. Importá-lo em um schema existente pode recriar tabelas e substituir seus dados. Escolher outro schema no assistente não neutraliza o `USE` do arquivo.
3. Abra essa conexão no Workbench e acesse **Server → Data Import** (ou **Administration → Data Import/Restore**).
4. Selecione **Import from Self-Contained File** e indique `nexora_rh_db.sql`.
5. Utilize a opção de importar estrutura e dados (**Dump Structure and Data**, quando exibida) e clique em **Start Import**. Não edite o dump original.
6. Confira o relatório de importação e atualize **Schemas**. Abra `nexora_rh_db` e confirme as sete tabelas.
7. Execute Q14 de `consultas.sql` para conferir as contagens reais.

A conexão precisa das permissões necessárias para criar o schema, tabelas e carregar os registros, inclusive para os comandos de bloqueio presentes no dump. Credenciais devem ser configuradas localmente no Workbench, sem serem adicionadas ao repositório. Consulte o [assistente oficial de importação do Workbench](https://dev.mysql.com/doc/workbench/en/wb-admin-export-import-management.html).

## Executar as consultas

1. Na conexão que recebeu a base de estudo, use **File → Open SQL Script** para abrir `consultas.sql`.
2. Execute primeiro o bloco inicial com `USE nexora_rh_db` e todos os comandos `SET`. As variáveis pertencem à conexão atual.
3. Execute Q14 e as auditorias Q15–Q27. Depois selecione a consulta analítica desejada e execute-a pelo botão de raio. Também é possível executar o arquivo completo.
4. Mantenha as datas padrão para reproduzir os resultados documentados. Para explorar outros intervalos, altere as variáveis e execute novamente o bloco de configuração.
5. Ao selecionar uma consulta com `WITH`, inclua toda a CTE até o `SELECT` final e o ponto e vírgula.

O script não cria, altera nem exclui tabelas ou registros. Há **27 consultas comentadas**, organizadas em sete categorias. Resultado vazio nas consultas de duplicidades e sobreposições significa que nenhum caso foi encontrado naquele critério.

## Conhecimentos desenvolvidos

- Tradução de um cenário de negócio em entidades, atributos e relacionamentos.
- Uso de PK, FK, `UNIQUE`, `NOT NULL`, `DEFAULT` e `CHECK`.
- Consultas com `INNER JOIN` e `LEFT JOIN`, mantendo grupos sem movimentação.
- Agregações com `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `GROUP BY` e `HAVING`.
- Tratamento de nulos, datas, vigências e divisão por zero.
- CTEs, função de janela e comparação de períodos com população comparável.
- Definição de indicadores, análise de qualidade e documentação técnica para portfólio.

## Validação e limitações

As **27 consultas foram executadas no MySQL 8.0.46**, em uma instância temporária isolada e no schema `nexora_rh_validacao`, com `ONLY_FULL_GROUP_BY` e modo estrito ativos. O banco original não foi acessado. Na cópia de teste, os comandos `DROP TABLE` foram removidos em memória e apenas o nome do schema foi adaptado. O SQL original permaneceu intacto. Veja o [registro de validação](resultados/README.md).

- Não há histórico de departamento, cargo ou status, nem data de desligamento. Alterar a referência salarial não reconstrói o quadro de pessoal passado.
- A frequência cobre apenas março de 2026: 22 dias registrados por funcionário. Não existe calendário de trabalho, escala ou classificação de faltas justificadas.
- O modelo não calcula folha de pagamento completa, saldo de férias ou direitos trabalhistas.
- Datas coerentes, salários positivos e ausência de sobreposição são verificações analíticas, sem restrições específicas no DDL original.
- Os campos `status` são textos livres. Os valores presentes na amostra não constituem domínios obrigatórios no banco.
- Os dados são pequenos e simulados; não sustentam inferências sobre organizações reais ou causalidade.
- Não há aplicação, API, dashboard ou automação de carga implementados neste repositório.

## Versionamento e publicação

O projeto possui histórico Git local por etapas. Para consultar os commits e o estado da pasta:

```bash
git log --oneline
git status
```

Para publicar por sua conta, crie um repositório vazio no GitHub e associe a URL a ele. Substitua `URL_DO_REPOSITORIO` pelo endereço do seu repositório:

```bash
git remote add origin URL_DO_REPOSITORIO
git push -u origin main
```

Esses comandos de publicação são apenas instruções: nenhum envio ao GitHub foi realizado automaticamente. Uma licença de uso e capturas dos resultados podem ser adicionadas posteriormente, conforme sua preferência.

## Autor

**Brendow Hiromiti Makino Abe**

Estudante de Análise e Desenvolvimento de Sistemas — Universidade Positivo

Portfólio voltado à análise de dados e oportunidades de Analista de Dados Júnior.
