# Resultados e validação — Nexora RH Analytics

Resultados obtidos a partir de [`nexora_rh_db.sql`](../nexora_rh_db.sql), com as consultas de [`consultas.sql`](../consultas.sql). **Todos os dados são fictícios.** As informações abaixo descrevem a amostra do projeto, sem representar uma organização real.

## Ambiente e procedimento

Validação realizada em **16/12/2026**, com execução efetiva no **MySQL Community Server 8.0.46**, InnoDB, `ONLY_FULL_GROUP_BY` e `STRICT_TRANS_TABLES` ativos. A revisão não foi apenas estática.

1. O dump inteiro foi lido e os valores de todos os `INSERT` foram percorridos para conferir volume e estrutura.
2. Foi criada uma instância temporária independente, com diretório de dados próprio e porta local diferente da instância original. O banco original não foi acessado nem modificado.
3. A cópia de validação usou o schema `nexora_rh_validacao`. Os sete comandos `DROP TABLE IF EXISTS` foram retirados **em memória**, e somente o nome do schema foi adaptado. Nenhuma dessas mudanças foi gravada no dump original.
4. As **27 consultas** foram executadas contra a cópia, em transações de leitura, com as variáveis padrão. Seus resultados foram confrontados com contagens e cálculos da inspeção do arquivo.
5. Casos adicionais usaram parâmetros alternativos e inclusões temporárias na cópia de teste, revertidas ao final da transação. Foram testadas vigências e restrições sem executar exclusões de dados.
6. Foram conferidos os tipos, a nulidade e a cobertura dos 35 atributos no dicionário e no Mermaid, além das seis relações de FK.

O arquivo original manteve o mesmo SHA-256 antes e depois do trabalho:

```text
750b7d2a022114c34f91ad6321e64d0abe46f9482aa6461bc115e7b0a72438ba
```

## 1. Quantidades de registros — Q14

| Tabela | Informado | Conferido no MySQL | Situação |
| --- | --- | --- | --- |
| avaliacao_desempenho | 60 | 60 | OK |
| cargo | 15 | 15 | OK |
| departamento | 6 | 6 | OK |
| ferias | 20 | 20 | OK |
| frequencia | 660 | 660 | OK |
| funcionario | 30 | 30 | OK |
| registro_salarial | 45 | 45 | OK |
| TOTAL | 836 | 836 | OK |

**Não houve divergências em relação às quantidades informadas pelo autor.** Os valores `AUTO_INCREMENT` do dump não foram usados como contagem de linhas.

## 2. Quadro de pessoal e salários — Q02, Q04–Q07

Referência: **16/12/2026**. População: funcionários com status atual `Ativo` e admissão até essa data. Todos os 30 têm exatamente um salário vigente na referência; nenhum foi excluído por ausência ou conflito de vigência.

| Indicador | Valor verificado |
| --- | ---: |
| Funcionários ativos na referência | 30 |
| Custo mensal com salários-base | R$ 121.800,00 |
| Menor salário vigente | R$ 2.200,00 |
| Maior salário vigente | R$ 7.000,00 |
| Média salarial vigente | R$ 4.060,00 |

| Departamento | Funcionários ativos | Com vigência única | Média salarial (R$) |
| --- | --- | --- | --- |
| Tecnologia | 12 | 12 | 4.441,67 |
| Comercial | 6 | 6 | 3.533,33 |
| Financeiro | 3 | 3 | 3.866,67 |
| Recursos Humanos | 2 | 2 | 3.400,00 |
| Marketing | 3 | 3 | 4.066,67 |
| Operações | 4 | 4 | 4.175,00 |

O custo é a soma dos valores mensais vigentes na data, sem rateio dentro do mês. Não inclui encargos, benefícios, férias, descontos ou 13º salário. A apresentação em reais é uma convenção do cenário brasileiro; o modelo não armazena moeda. Departamento e status refletem o cadastro atual, sem histórico organizacional.

## 3. Frequência e absenteísmo — Q08–Q09

Filtro: **01/03/2026 a 31/03/2026**. As datas efetivamente registradas vão de **02/03/2026 a 31/03/2026**. Há 22 registros por funcionário, totalizando 660 dias-pessoa registrados.

| Categoria armazenada | Registros |
| --- | ---: |
| Presente | 536 |
| Falta | 37 |
| Atraso | 87 |
| Outros status | 0 |
| **Total** | **660** |

```text
taxa de absenteísmo = 100 × faltas / total de registros
                   = 100 × 37 / 660
                   = 5,61% (arredondado para duas casas)
```

`Presente` e `Atraso` são categorias distintas na contagem. Atrasos não entram no numerador de faltas. Não se presumem faltas em dias sem linha na base, nem se calcula absenteísmo por horas. Sem escala ou calendário, não é possível verificar uma jornada prevista. A taxa não deve ser generalizada para todo o ano.

## 4. Avaliações por departamento — Q10

Foram conferidas 60 avaliações: uma em **30/06/2026** e outra em **10/12/2026** para cada funcionário. A média geral por departamento considera todas as suas avaliações, na escala de 0 a 10.

| Departamento | Avaliações | Média geral (0 a 10) |
| --- | --- | --- |
| Tecnologia | 24 | 7,92 |
| Comercial | 12 | 7,75 |
| Financeiro | 6 | 8,00 |
| Recursos Humanos | 4 | 8,60 |
| Marketing | 6 | 8,05 |
| Operações | 8 | 8,70 |

## 5. Comparação entre períodos — Q11

Intervalos: **01/06/2026–30/06/2026** e **01/12/2026–31/12/2026**. A consulta calcula uma média por pessoa em cada período e compara somente quem aparece nos dois. Na amostra, são 30 pessoas comparáveis.

| Departamento | Pessoas comparáveis | Junho/2026 | Dezembro/2026 | Variação (pontos) |
| --- | --- | --- | --- | --- |
| Tecnologia | 12 | 7,87 | 7,97 | 0,10 |
| Comercial | 6 | 7,70 | 7,80 | 0,10 |
| Financeiro | 3 | 8,63 | 7,37 | -1,27 |
| Recursos Humanos | 2 | 8,55 | 8,65 | 0,10 |
| Marketing | 3 | 8,00 | 8,10 | 0,10 |
| Operações | 4 | 8,65 | 8,75 | 0,10 |

A variação é calculada antes de arredondar as médias exibidas. Por isso, a diferença das médias já arredondadas pode variar em 0,01 ponto em relação à coluna de variação. Os resultados registram mudanças nas notas simuladas; não estabelecem causas ou desempenho de uma empresa real.

## 6. Férias — Q12–Q13

| Status cadastrado | Períodos | Funcionários | Dias corridos cadastrados |
| --- | ---: | ---: | ---: |
| Concluidas | 10 | 10 | 150 |
| Agendadas | 10 | 10 | 150 |
| **Total** | **20** | **20** | **300** |

Cada período contém 15 dias corridos, incluindo o início e o fim. As férias concluídas estão em setembro de 2026; as agendadas, em janeiro de 2027. Esses números não representam saldo ou direito adquirido. A situação calculada pela referência não altera o status gravado.

## 7. Qualidade dos dados

| Verificação | Resultado na amostra |
| --- | --- |
| Contagens por tabela e total — Q14 | Todas as oito linhas retornaram `OK`. |
| Frequência duplicada por funcionário/data — Q15 | Nenhum caso. |
| Mesmo funcionário/início salarial — Q16 | Nenhum caso. |
| Mesmo funcionário/data de avaliação — Q17 | Nenhum caso. |
| Férias repetidas para pessoa e período — Q18 | Nenhum caso. |
| CPF e e-mail informado repetidos — Q19–Q20 | Nenhum caso, sem expor identificadores. |
| Nomes repetidos em cargo/departamento — Q21 | Nenhum caso. |
| Sobreposição salarial ou de férias — Q22–Q23 | Nenhum par encontrado. |
| Valores, intervalos, notas ou horários incoerentes — Q24 | Nenhum caso nos critérios examinados. |
| Status encontrados — Q25 | Ativo; Presente, Falta, Atraso; Concluidas, Agendadas. |
| Órfãos nas seis FKs — Q26 | Zero em cada relacionamento. |
| Eventos anteriores à admissão — Q27 | Zero nas quatro tabelas examinadas. |

A inspeção do arquivo também conferiu campos obrigatórios, PKs, chaves únicas e continuidade dos períodos salariais desde a admissão, sem encontrar violações na amostra. A ausência de problemas nesses critérios não comprova toda possível regra de negócio. As lacunas de proteção do DDL estão documentadas em [regras de negócio](../documentacao/regras_de_negocio.md).

## 8. Casos adicionais verificados

- Intervalo de frequência sem registros: contagem zero e taxa `NULL`, sem divisão por zero.
- Mudança salarial: o salário anterior vale até 14/02/2025 e o seguinte desde 15/02/2025 para a pessoa testada.
- Salário com início futuro: não é antecipado no custo da referência.
- Duas vigências na mesma referência: a pessoa é sinalizada e excluída da soma, evitando dupla contagem.
- Departamento sem funcionários: continua no resultado de contagem com zero.
- Comparação sem pessoas presentes nos dois períodos: zero pares e variação `NULL`.
- Nota 11 rejeitada pelo CHECK; funcionário inexistente rejeitado pela FK; repetição de funcionário/data rejeitada pelo UNIQUE da frequência.

Esses testes foram limitados à instância isolada. Não há infraestrutura de testes automatizados ou carga contínua entregue no repositório; as consultas de auditoria podem ser reexecutadas pelo Workbench.

## Reproduzir e acrescentar evidências

Siga o [guia de importação e execução](../README.md). Execute o bloco de parâmetros, depois Q14–Q27 e as consultas analíticas. Mantenha as datas padrão para comparar com estas tabelas.

Se desejar incluir capturas do Workbench ou exportações CSV nesta pasta, identifique a consulta, as datas e a versão do banco usadas. Prefira resultados agregados e retire informações de conexão das capturas. Os números apresentados aqui vieram da execução SQL, sem imagens ou dashboards adicionais.
