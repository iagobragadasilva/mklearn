# Sintaxe de templates no OpenTofu/Terraform (HCL)

Referência apenas de sintaxe. A lógica de cada template fica a cargo do autor.

## Visão geral

Template é uma **string** com marcações. O OpenTofu avalia as marcações e
devolve outra string. A função que faz isso é:

```hcl
templatefile(caminho, variaveis)
```

- `caminho`: normalmente `${path.module}/templates/arquivo.tpl`.
- `variaveis`: mapa passado para dentro do template.
- Convenção: extensão `.tpl` ou `.tmpl` (qualquer extensão funciona).

```hcl
content = templatefile("${path.module}/templates/exemplo.tpl", {
  itens = var.itens
})
```

Dentro do template, a variável chega como `itens` (sem `var.`).

## Interpolação: `${ ... }`

Insere o valor de uma expressão:

```hcl
Nome: ${nome}
IP: ${endereco}
Primeiro: ${lista[0]}
```

Só cabem **expressões** dentro de `${}`. Não se escreve `if`, `for` ou
atribuição dentro da interpolação — para isso existem as diretivas.

## Diretivas: `%{ ... }`

Diretivas controlam a estrutura do texto. São sempre abertas e fechadas.

### `if`

```hcl
%{ if condicao }
texto quando verdadeiro
%{ else }
texto quando falso
%{ endif }
```

`%{ else }` é opcional.

### `for`

```hcl
%{ for item in lista }
- ${item}
%{ endfor }
```

Com duas variáveis, a primeira recebe o índice (listas) ou a chave (mapas):

```hcl
%{ for indice, item in lista }
${indice}: ${item}
%{ endfor }

%{ for chave, valor in mapa }
${chave} = ${valor}
%{ endfor }
```

Diretivas podem ser aninhadas.

## Controle de espaço em branco: `~`

 O `~` logo após `%{` ou antes de `}` removes whitespace ao redor da diretiva:

```hcl
%{ for item in itens ~}
${item}
%{ endfor ~}
```

Sem `~`, cada diretiva deixa uma linha vazia no resultado. Com `~`, a quebra
de linha da própria diretiva é absorvida.

## Escape

Para imprimir a marcação literalmente, dobre o sinal:

| Quer imprimir | Escreva no template |
|---|---|
| `${x}` | `$${x}` |
| `%{ if }` | `%%{ if }` |

## Funções dentro das expressões

Qualquer função HCL vale dentro de `${}` e `%{ ... }`. Exemplos de sintaxe:

```hcl
${split("/", "192.168.122.200/24")[0]}   # "192.168.122.200"
${values(mapa)}                          # lista dos valores do mapa
${distinct(lista)}                       # lista sem repetidos
${trimspace(texto)}                      # sem espaços nas pontas
${upper(nome)}                           # MAIÚSCULAS
```

Indexação de listas começa em `0`. Acesso a atributos de mapa usa `.chave` ou
`["chave"]`.

## Arquivo inteiro como string (heredoc)

Quando o texto é curto, dá para escrever direto no `.tf`, sem arquivo `.tpl`:

```hcl
conteudo = <<-EOT
  linha 1
  valor: ${var.x}
EOT
```

O `-` depois de `<<` permite indentar o conteúdo sem incluir os espaços no
resultado.

## Onde a string resultante é usada

O caso mais comum é escrever em arquivo com o provider `local`:

```hcl
resource "local_file" "exemplo" {
  filename = "${path.module}/../ansible/inventory"
  content  = templatefile("${path.module}/templates/exemplo.tpl", {
    vms = var.vms
  })
}
```

O `content` é uma string como outra qualquer. O OpenTofu a compara com o
conteúdo atual do arquivo e só reporta mudança se divergir.

## Erros comuns de sintaxe

- `%{ if }` sem `%{ endif }`: erro de template não balanceado, apontando a
  linha de abertura.
- `%{ for }` sem `%{ endfor }`: mesmo tipo de erro.
- Variável referenciada no template mas não passada no mapa do `templatefile`:
  erro de variável indefinida.
- `~` em excesso: cola linhas que deveriam ficar separadas.
