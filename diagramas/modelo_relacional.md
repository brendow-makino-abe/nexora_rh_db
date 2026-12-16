# Modelo relacional — Nexora RH Analytics

Diagrama ER derivado exclusivamente dos sete comandos `CREATE TABLE` de [`nexora_rh_db.sql`](../nexora_rh_db.sql). Os identificadores reproduzem os nomes físicos do banco.

```mermaid
erDiagram
    departamento ||..o{ funcionario : aloca
    cargo ||..o{ funcionario : classifica
    funcionario ||..o{ registro_salarial : possui
    funcionario ||..o{ frequencia : registra
    funcionario ||..o{ ferias : possui
    funcionario ||..o{ avaliacao_desempenho : recebe

    departamento {
        int id_departamento PK "NOT NULL, AUTO_INCREMENT"
        varchar(100) nome "NOT NULL"
    }

    cargo {
        int id_cargo PK "NOT NULL, AUTO_INCREMENT"
        varchar(50) nome "NOT NULL"
        varchar(250) descricao "NULL permitido"
    }

    funcionario {
        int id_funcionario PK "NOT NULL, AUTO_INCREMENT"
        varchar(50) nome "NOT NULL"
        varchar(11) cpf UK "NOT NULL"
        varchar(50) email UK "NULL permitido"
        varchar(20) telefone "NULL permitido"
        date data_admissao "NOT NULL"
        varchar(20) status "NOT NULL, DEFAULT Ativo"
        int id_departamento FK "NOT NULL"
        int id_cargo FK "NOT NULL"
    }

    registro_salarial {
        int id_registro_salarial PK "NOT NULL, AUTO_INCREMENT"
        int id_funcionario FK "NOT NULL"
        decimal valor_salario "DECIMAL(10,2), NOT NULL"
        date data_inicio "NOT NULL"
        date data_fim "NULL permitido"
    }

    frequencia {
        int id_frequencia PK "NOT NULL, AUTO_INCREMENT"
        int id_funcionario FK, UK "NOT NULL, parte do UNIQUE composto"
        date data_frequencia UK "NOT NULL, parte do UNIQUE composto"
        time hora_entrada "NULL permitido"
        time hora_saida "NULL permitido"
        varchar(20) status "NOT NULL"
    }

    ferias {
        int id_ferias PK "NOT NULL, AUTO_INCREMENT"
        int id_funcionario FK "NOT NULL"
        date data_inicio "NOT NULL"
        date data_fim "NOT NULL"
        varchar(20) status "NOT NULL"
    }

    avaliacao_desempenho {
        int id_avaliacao PK "NOT NULL, AUTO_INCREMENT"
        int id_funcionario FK "NOT NULL"
        date data_avaliacao "NOT NULL"
        decimal nota "DECIMAL(4,2), NOT NULL, CHECK entre 0 e 10"
        varchar(500) observacao "NULL permitido"
    }
```

## Leitura das cardinalidades

| Relação | Regra estrutural |
| --- | --- |
| `departamento` → `funcionario` | Um departamento pode ter zero ou muitos funcionários; cada funcionário tem exatamente um departamento. |
| `cargo` → `funcionario` | Um cargo pode ser associado a zero ou muitos funcionários; cada funcionário tem exatamente um cargo. |
| `funcionario` → `registro_salarial` | Um funcionário pode ter zero ou muitos salários históricos; cada registro pertence a um funcionário. |
| `funcionario` → `frequencia` | Um funcionário pode ter zero ou muitas frequências; cada registro pertence a um funcionário. |
| `funcionario` → `ferias` | Um funcionário pode ter zero ou muitos períodos de férias; cada período pertence a um funcionário. |
| `funcionario` → `avaliacao_desempenho` | Um funcionário pode ter zero ou muitas avaliações; cada avaliação pertence a um funcionário. |

`PK` indica chave primária, `FK` indica chave estrangeira e `UK` indica participação em chave única. Em `frequencia`, o `UNIQUE` é **composto por (`id_funcionario`, `data_frequencia`)**; nenhum desses dois atributos é único individualmente.

`||` significa exatamente um e `o{` significa zero ou muitos. As linhas pontilhadas representam relacionamentos não identificadores: as FKs não compõem a PK da tabela filha. A obrigatoriedade no lado filho vem das FKs `NOT NULL`. O fato de todos os funcionários da amostra terem salário não obriga novos funcionários a terem esse registro.

Os tipos decimais completos aparecem nos comentários dos atributos para facilitar a renderização Mermaid. Consulte o [dicionário de dados](../documentacao/dicionario_de_dados.md) para índices, defaults e nomes das restrições. Não existe FK entre cargo e departamento nem tabelas associativas adicionais.
