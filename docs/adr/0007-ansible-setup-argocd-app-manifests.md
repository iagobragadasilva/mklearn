# ADR 0007 — Ansible só no setup; ArgoCD dono dos manifests da aplicação

**Data:** 2026-11-25

## Contexto

O projeto cresceu e o autor questionou se deveria virar dois repositórios ou
ficar como monorepo. Também questionou se Gitea e registry deveriam rodar
dentro do k3s e se o Ansible deveria continuar aplicando manifests no dia a dia.

Já havia decisões anteriores relevantes: ADR 0003 separa as VMs `cloud`
(ferramentas) e `kubernetes` (aplicações) e prevê ArgoCD como CD; ADR 0006
estabelece que o Gitea vem primeiro e o registry depois.

O objetivo do portfólio continua sendo: entrevistador clona **um** repositório,
roda `make create` e encontra tudo funcionando.

## Decisão

1. **Manter um único repositório**, com fronteira clara entre `platform/` e
   `apps/api/`. Não criar dois repos Git neste momento.
2. **Manter Gitea e registry na VM `cloud`**, fora do k3s. O ADR 0003 é
   confirmado, não revertido.
3. **Ansible apenas para setup único**: instalar Docker, subir Gitea/registry,
   configurar mirror do containerd, criar admin/repo no Gitea e instalar o
   ArgoCD. Não é ferramenta de deploy contínuo.
4. **ArgoCD cuida somente dos manifests da aplicação**, lidos do repositório no
   Gitea. Manifestos de infraestrutura/cluster (mirror, ArgoCD em si) não são
   gerenciados pelo ArgoCD.
5. O seed do Gitea — envio do código local para o repositório `mklearn` —
   passa a fazer parte do fluxo do `make create`, sem exigir alteração no
   Docker do notebook. Em 2026-11-26 isso foi resolvido com um play
   `hosts: localhost` no `setup.yml`, que executa `git push` no controller.

## Alternativas

- **Dois repos (plataforma + aplicação)**: histórico mais limpo, mas o
  entrevistador precisaria clonar dois repos e o `make create` teria que semear
  o repo da API de fora. Rejeitado por agora.
- **Ansible aplicando manifests no dia a dia (push CD)**: válido e simples, mas
  não detecta drift e deixaria o ArgoCD previsto no ADR 0003 sem função.
  Reservado apenas para o bootstrap.
- **ArgoCD gerenciando todo o cluster, inclusive ferramentas**: mais "puro",
  porém cria dependência circular com Gitea/registry e aumenta o escopo do lab.
  Rejeitado.
- **Gitea e registry como Pods no k3s**: já rejeitado no ADR 0003 por
  competição de recursos e dependência circular. Confirmado.

## Consequências

- A role `k8s_manifests`, hoje usada para o registry antigo, perde sua função à
  medida que o registry sai do cluster e o ArgoCD entra.
- O mesmo manifesto da API pode começar sendo aplicado pelo Ansible e depois
  migrar para o ArgoCD sem mudar de conteúdo — muda apenas quem o lê.
- `make create` precisa continuar funcionando após `make destroy`; portanto o
  seed do Gitea e a configuração do `daemon.json` na VM `cloud` precisam entrar
  na automação, não ficar apenas como comando manual.
- Tokens e repo privado continuam adiados até o CI estar funcionando, conforme
  ADR 0006.
