# GitHub Actions + GHCR (estudo, ainda não adotado)

> **Status:** registro de estudo. Nada aqui foi validado no cluster nem adotado.
> O ADR 0008 decidiu manter Gitea + registry internos; o ADR 0010 congelou o
> GitHub em um snapshot sanitizado. Usar este fluxo exige decisão nova (ADR) e
> revisão desses dois registros.

## Para que serve

Substituir o runner auto-hospedado e o registry interno por:

- **GitHub Actions** (runner hospedado pelo GitHub) para build;
- **GHCR** (`ghcr.io`, GitHub Container Registry) para armazenar a imagem;
- **k3s** puxando a imagem de `ghcr.io` pela internet.

O ganho estrutural: nenhum componente do CI precisa alcançar a rede interna do
laboratório (`192.168.122.0/24`). O runner empurra para a internet e o cluster
puxa da internet.

## Como o fluxo se inverte

Antes (runner self-hosted):

```
Gitea -> runner na VM cloud -> docker push -> registry 192.168.122.200:30500
k3s -> mirror HTTP interno -> registry 192.168.122.200:30500
```

Depois (runner hospedado):

```
push no GitHub -> runner efêmero do GitHub -> docker push -> ghcr.io
k3s -> pull HTTPS -> ghcr.io
```

O cluster continua atrás de NAT: as duas conexões são de saída.

## Autenticação no CI (sem PAT)

O job recebe um `GITHUB_TOKEN` efêmero. Para publicar no GHCR ele precisa da
permissão `packages: write`, declarada no workflow:

```yaml
permissions:
  contents: read
  packages: write
```

Login e push:

```yaml
- uses: docker/login-action@v3
  with:
    registry: ghcr.io
    username: ${{ github.actor }}
    password: ${{ secrets.GITHUB_TOKEN }}
```

Nenhum token de longa duração fica guardado na VM. Isso é uma melhoria real de
segurança em relação ao `runner.token` no Compose.

## Workflow mínimo (esboço, não versionado)

```yaml
name: CI

on:
  workflow_dispatch:
  push:
    branches: [main]
    paths:
      - 'apps/**'
      - '.github/workflows/**'

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write
    steps:
      - uses: actions/checkout@v4

      - uses: docker/setup-buildx-action@v3

      - uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - uses: docker/build-push-action@v6
        with:
          context: ./apps/api
          target: runtime
          push: true
          tags: ghcr.io/OWNER/mklearn-api:${{ github.sha }}
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

Observações:

- `OWNER` precisa ser **minúsculo**; `github.repository_owner` pode vir com
  maiúsculas.
- Nome achatado (`mklearn-api`) é mais simples que caminho aninhado.
- `cache-from/to: type=gha` reaproveita camadas entre execuções.
- O caminho `.gitea/workflows/**` deixa de existir; o filtro passa a ser
  `.github/workflows/**`.

## Pull privado no Kubernetes

Pacote privado exige credencial no cluster. Três opções:

1. **`imagePullSecret`** (mais portátil): PAT *classic* com `read:packages`
   (o fine-grained ainda não cobre GitHub Packages — conferir na doc atual).

   ```bash
   kubectl create secret docker-registry ghcr-pull \
     --docker-server=ghcr.io \
     --docker-username=SEU_USUARIO \
     --docker-password=SEU_PAT
   ```

   Depois referenciar em `spec.template.spec.imagePullSecrets`, ou anexar ao
   ServiceAccount `default` para todos os Pods herdarem.

2. **`registries.yaml` do k3s** (nível de nó): encaixa na role
   `registry_mirror` que já existe, vale para todos os namespaces, mas exige
   reaplicar o Ansible para rotacionar.

3. **Pacote público**: nenhuma credencial; o pull é anônimo. Simplifica tudo,
   mas deixa de ser "registry privado".

## Comandos usados neste estudo

| Comando | Para que serve | Quando usar |
|---|---|---|
| `docker login ghcr.io -u USUARIO --password-stdin` | autenticar no GHCR com PAT | antes de push/pull manual |
| `kubectl create secret docker-registry` | criar credencial de pull | uma vez por namespace |
| `kubectl set image deploy/mklearn-api ...` | trocar a tag da imagem | validação manual, antes do ArgoCD |
| `kubectl rollout status deploy/mklearn-api` | acompanhar o rollout | após trocar imagem |

## Quando usar

Quando o laboratório aceitar depender de internet e de um repositório Git
hospedado, e quando o problema de credencial no cluster (um PAT só de leitura)
for aceitável.

## Pegadinhas

- Repositório e pacote têm **visibilidades independentes**; o padrão do pacote
  é privado.
- Pull do `ghcr.io` não precisa de `insecure-registries` nem mirror: é HTTPS
  com CA pública.
- O Ingress continua HTTP (ADR 0009); isso não muda TLS da aplicação.
- A tag presa no `Deployment` continua exigindo atualização manual até o
  ArgoCD (Fase 6).
- Se o código-fonte migrar para o GitHub, o ADR 0010 deixa de valer: o GitHub
  não pode continuar sendo um snapshot congelado.
