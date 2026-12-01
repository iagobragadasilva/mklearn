# Bitwarden CLI: sessão e segredos locais (estudo)

> **Status:** nota de estudo. O laboratório não usa gerenciador de segredos; isto
> registra apenas o fluxo usado na máquina do autor para guardar o token do GHCR.

## Para que serve

Guardar e recuperar credenciais sem digitá-las no terminal nem deixá-las em
texto no histórico do shell ou em arquivos do repositório.

## Instalação sem root

O binário standalone (build OSS) vai para `~/.local/bin`, que já está no `PATH`:

```bash
curl -fL -o bw.zip \
  https://github.com/bitwarden/clients/releases/download/cli-v2026.11.1/bw-oss-linux-2026.11.1.zip
unzip -o bw.zip -d extract
install -m 755 extract/bw ~/.local/bin/bw
bw --version
```

Na primeira execução o `bw` cria `~/.config/Bitwarden CLI/data.json`: o cofre
cifrado local. Não é senha em claro; só abre com a master password.

## Os três estados

```
deslogado  --bw login-->  trancado  --bw unlock-->  destrancado
```

- **deslogado:** nunca autenticou nesta máquina.
- **trancado:** o cofre existe, mas está cifrado; leituras falham com
  *Vault is locked*.
- **destrancado:** existe uma `BW_SESSION` válida no shell atual.

`bw status | jq -r .status` mostra em qual estado está.

## A chave de sessão

`bw login` e `bw unlock` devolvem uma string longa: a chave de sessão. Ela vai
para a variável `BW_SESSION` (ou para o flag `--session` de cada comando).

O que ela **não** é: a master password. O que ela **é**: uma chave derivada que
destranca o cofre enquanto vale. Quem a tiver lê os segredos sem conhecer a
master password, até ela expirar ou o cofre ser travado.

## Por que não colocar no `.zshrc`

O `.zshrc` é texto plano no disco e costuma ser versionado em dotfiles. Guardar a
chave ali equivale a deixar o cofre destrancado para sempre — anula a cifra em
repouso.

Além disso, ela **não dura**: o próprio `bw unlock --help` avisa que *“after
unlocking, any previous session keys will no longer be valid”*. Ou seja, um
valor fixo no `.zshrc` morre no próximo `unlock` e vira erro silencioso.

O que cabe no `.zshrc` é a **lógica**, nunca o segredo:

```zsh
# Destranca o cofre só no terminal atual. Nenhum segredo vai para o disco.
bw-unlock() {
  local key
  key="$(bw unlock --raw)" || return 1
  [[ -n "$key" ]] || { echo "unlock falhou" >&2; return 1 }
  export BW_SESSION="$key"
  echo "cofre destrancado neste terminal"
}

# Roda um comando do bw, destrancando sob demanda.
bw-session() {
  [[ -n "$BW_SESSION" ]] || bw-unlock || return 1
  bw "$@"
}
```

Detalhe de sintaxe: `export VAR="$(cmd)"` devolve o status do `export`, não do
comando — por isso o `local key` separado antes do `export`.

## Usando no `docker login`

```bash
bw-session get password "GitHub PAT — mklearn GHCR" \
  | docker login ghcr.io -u iagobragadasilva --password-stdin
```

O segredo passa por pipe: não aparece no histórico nem em arquivo.

## Ciclo de vida

- `bw lock` encerra a sessão; `unset BW_SESSION` limpa o shell atual.
- `bw logout` apaga o cofre local (é preciso login de novo).
- `bw sync` puxa mudanças feitas no celular/web; o CLI não sincroniza sozinho.
- Sessões expiram sozinhas; o próximo comando pede `unlock`.
- Backup de `data.json` é inútil sem a master password. Sem ela não há
  recuperação — é o preço do cofre zero-knowledge.
