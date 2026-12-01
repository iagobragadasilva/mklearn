# README de perfil no GitHub

## Como o GitHub decide exibir

O README aparece na página do perfil quando existe um repositório **público**
com o **mesmo nome do usuário** e um `README.md` na raiz do branch padrão.

Exemplo: usuário `iagobragadasilva` → repositório
`iagobragadasilva/iagobragadasilva`.

O nome do repositório precisa ser igual ao **login**, não ao nome de exibição
do perfil.

## Conferir o login autenticado

```bash
gh api user --jq '.login'
```

## Criar e publicar

```bash
git init
git add README.md
git commit -m "docs: create profile README"
gh repo create <login> --public --source=. --remote=origin --push
```

## Corrigir repositório com nome errado

```bash
cd caminho/do/repositorio
gh repo rename <login>
```

Também é possível renomear em **Settings → Repository name** no GitHub.

## Validar

```bash
gh repo view <login>/<login> --json name,visibility,url,defaultBranchRef
```

- Precisa ser `PUBLIC`.
- O `README.md` precisa estar na raiz do branch padrão (`main`).
- O GitHub pode levar alguns minutos (cache) para exibir o README.

## Cards de estatísticas

Serviços usados no README do perfil:

- **Stats e top languages:** `github-stats-extended.vercel.app`
  (sucessor mantido do `github-readme-stats`; a instância pública antiga
  retornava `503`).
- **Streak:** `streak-stats.demolab.com`.
- **Activity graph:** `github-readme-activity-graph.ashutosh-dwivedi0710.workers.dev`
  (o domínio antigo `github-readme-activity-graph.vercel.app` foi desativado).

Teste rápido de um card:

```bash
curl -sS -o /dev/null -w '%{http_code}\n' \
  'https://github-stats-extended.vercel.app/api?username=<login>'
```

Se um card quebrar, confira o repositório upstream antes de trocar a URL.

## Erros comuns

- Repositório com nome diferente do login (ex.: `iagobradasilva` vs.
  `iagobragadasilva`).
- Repositório privado.
- `README.md` dentro de uma subpasta.
- Branch padrão diferente da que contém o README.
