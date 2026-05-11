# Agenda CLI em Elixir

Aplicação de linha de comando para gerenciamento de uma agenda de contatos pessoais.

## Requisitos

- Elixir instalado
- Mix instalado

## Instalação

Clone o repositório e entre na pasta do projeto:

```bash
cd agenda_cli
```

Instale as dependências:

```bash
mix deps.get
```

## Como executar

```bash
mix run -e "AgendaCli.main()"
```

A aplicação abrirá o prompt interativo:

```bash
agenda>
```

## Comandos disponíveis

### Adicionar contato

```bash
add --name Ana Lima --company Acme --phone 85912345678 --email ana.lima@acme.com
```

Todos os campos são obrigatórios no comando `add`.

### Editar contato

```bash
edit 1713516000000 --phone 85912345678
```

Também é possível editar mais de um campo no mesmo comando:

```bash
edit 1713516000000 --name Ana Silva --company Acme LTDA
```

### Remover contato

```bash
del 1713516000000
```

### Exibir contato específico

```bash
show 1713516000000
```

### Listar contatos

```bash
list
```

### Buscar contatos

Busca por nome, telefone ou e-mail. A busca é parcial e case-insensitive.

```bash
search --name ana
search --phone 85
search --email gmail
```

Apenas uma flag deve ser usada por vez no comando `search`.

### Encerrar aplicação

```bash
exit
```

## Persistência

Os contatos são salvos automaticamente no arquivo `contacts.json`, criado no diretório de execução da aplicação.

O arquivo é atualizado a cada operação de escrita:

- `add`
- `edit`
- `del`

Exemplo de estrutura gerada:

```json
[
  {
    "id": 1713516000000,
    "name": "Ana Lima",
    "company": "Acme Ltda",
    "phone": "85912345678",
    "email": "ana.lima@acme.com"
  }
]
```

## Arquitetura

O projeto foi organizado em três módulos principais:

| Módulo | Responsabilidade |
|---|---|
| `AgendaCli` | Ponto de entrada, loop interativo e parse de comandos |
| `AgendaCli.Contacts` | Funções puras para manipulação da lista de contatos |
| `AgendaCli.Store` | Leitura e escrita do arquivo JSON |

## Conceitos aplicados

- Imutabilidade na manipulação da lista de contatos
- Uso de `Enum` e pipe operator `|>`
- Pattern matching no parse dos comandos e flags
- Loop recursivo de cauda
- Persistência em JSON com a biblioteca `Jason`
- Separação do código em módulos com responsabilidades definidas

## Testes

Para executar os testes:

```bash
mix test
```
