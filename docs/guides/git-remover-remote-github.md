# Desvincular o repositório local do GitHub

## Comando

```bash
git remote remove github
```

## Para que serve

Remove o apelido `github` de `.git/config`. Depois disso, o Git local não tem
mais nenhum endereço apontando para o GitHub, então não é possível fazer push
por engano para lá.

## Quando usar

Quando o projeto publicado deve ficar **congelado** no GitHub, mas o trabalho
local continua — por exemplo, para manter o laboratório (Gitea/`origin`) como
único destino de push.

## Procedimento

```bash
# 1. confirmar o que existe hoje
git remote -v

# 2. remover apenas o remote do GitHub
git remote remove github

# 3. conferir o resultado
git remote -v
```

Se o branch já tem upstream no Gitea, o push normal continua indo para lá:

```bash
git status -sb          # deve mostrar ## main...origin/main
git branch --set-upstream-to=origin/main main   # só se o upstream não existir
git push                # agora vai para origin (Gitea)
```

## Cuidados

- O comando **não apaga nada do GitHub** e não apaga commits locais. Ele só
  remove o apelido no repositório local.
- O repo público permanece exatamente no commit em que estava. Commits futuros
  não aparecem lá.
- Se um dia quiser publicar de novo, basta recriar o remote:

  ```bash
  git remote add github git@github.com:<conta>/<repo>.git
  ```

- A autenticação do `gh` fica salva no keyring da máquina e vale para **todas**
  as contas/repositórios. Para remover essa credencial do computador, use
  `gh auth logout` — mas isso afeta outros projetos que usam a mesma conta.
