# `tofu console`: testar expressões HCL sem aplicar nada

## Para que serve

Abre um REPL para avaliar expressões OpenTofu. Ele carrega a configuração e o
estado atuais, mas **nunca modifica o estado** — é um laboratório de leitura.

## Quando usar

- Testar um `templatefile` antes de criar o recurso que o consome.
- Conferir o valor de `var.vms`, de uma função ou de um `output`.
- Entender um erro de interpolação sem rodar `plan` ou `apply`.

## Comando

```bash
cd platform/terraform

tofu console                  # interativo; sair com exit ou Ctrl-D
printf 'expressao\n' | tofu console -no-color   # não interativo
```

`-no-color` remove os códigos ANSI e é útil quando a saída vai para outro
comando (como `tail`). `-concise` reduz mensagens de progresso.

## Exemplo com template

```bash
printf 'templatefile("templates/exemplo.tpl", { itens = [1, 2] })\n' \
  | tofu console -no-color
```

Uma string de várias linhas aparece envolta em heredoc:

```text
<<EOT
- 1
- 2
EOT
```

Para usar as variáveis reais do `tfvars`, passe `var.vms` em vez de inventar um
mapa:

```bash
printf 'templatefile("templates/inventory.ini", { vms = var.vms })\n' \
  | tofu console -no-color
```

## Como ler erros de template

O console aponta o arquivo **de template**, não o `.tf`:

```text
Invalid value for "vars" parameter: vars map does not contain key "vm",
referenced at templates/inventory.ini:4,7-9.
```

Ou seja: a expressão chamou `templatefile` com um mapa que não tem a chave
exigida na linha 4 do template. Corrija o template e rode o mesmo comando de
novo — não precisa de `apply` para validar.

## Ressalva

O console não substitui `tofu validate` (sintaxe da configuração) nem
`tofu plan` (mudanças de infra). Ele responde só à pergunta: "o que essa
expressão produz agora?".
