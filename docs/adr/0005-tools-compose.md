# ADR 0005 — Compose de ferramentas na VM cloud

**Data:** 2026-11-25

## Contexto

A VM `cloud` já tem Docker Engine, Compose e Buildx instalados pelo apt do
Ubuntu (ADR 0004). O próximo elo do portfólio é CI/CD: Gitea como Git interno e
registry de imagens. O mirror do k3s na VM `kubernetes` já aponta para
`192.168.122.200:30500`, e o host tem `insecure-registries` com o mesmo
endereço.

## Decisão

Versionar `platform/cloud/compose.yaml` como fonte da verdade e copiá-lo para
`/srv/mklearn/compose.yaml` na VM `cloud` pela role Ansible `tools_compose`.

| Item | Decisão |
|---|---|
| Registry | publicar `30500:5000`, mantendo mirror e `insecure-registries` intactos |
| Gitea | HTTP apenas, em `192.168.122.200:3000`, sem SSH |
| Admin do Gitea | criado por `gitea admin user create` via Ansible, com guarda de idempotência |
| Credencial | usuario, email e senha hardcoded na role, sem variáveis (escopo de lab) |
| Imagens | tags fixas (`gitea/gitea:28.4.0`, `registry:2.8.3`), sem `latest` |
| Estrutura Ansible | uma única role `tools_compose` cuida de copiar, subir e criar o admin |

O registry antigo dentro do k3s só será removido depois que o novo estiver
validado com push/pull.

## Alternativas

- **Porta `5000:5000`**: mais próxima do padrão, mas exigiria alterar
  `registries.yaml`, o `daemon.json` do host e o workflow de CI ao mesmo tempo.
  Rejeitada para evitar uma janela de quebra.
- **Gitea com SSH na 2222**: útil para clonar com chaves, mas o runner e o
  ArgoCD usarão HTTP com token. Rejeitado por agora.
- **Admin criado na tela web**: quebra a automação do `make create`.
  Rejeitado.
- **Compose dentro de `roles/tools_compose/files/`**: mais simples no Ansible,
  mas mistura config de aplicação com automação. Rejeitado em favor de
  `platform/cloud/`, paralelo a `platform/kubernetes/`.
- **Roles separadas (`tools_compose` + `gitea_bootstrap`) e credencial via
  variável de ambiente**: melhor separação e nenhum segredo versionado, mas
  mais arquivos e mais uma variável a fornecer no `make create`. Preterido
  neste momento; o autor prefere uma role única e valores hardcoded no lab.
  Revisar se a credencial sair do escopo local.

## Consequências

- `make create` passa a entregar Gitea e registry prontos, sem passos manuais.
- O Compose precisa de internet no primeiro `up` para puxar as imagens; depois
  disso o laboratório opera sem internet.
- A porta `30500` na VM `cloud` é nova; a `30500` antiga era um NodePort da VM
  `kubernetes` (`.201`). São IPs diferentes, não há conflito.
- Dados do Gitea e do registry ficam em volumes nomeados do Docker, perdidos
  quando a VM é destruída — aceitável para o lab.
- A senha do admin passa a existir dentro da role versionada. É aceitável
  somente como credencial descartável de laboratório; use `no_log: true` na
  tarefa e nunca reutilize essa senha em outro ambiente.
- Uma role única concentra três responsabilidades; se o bootstrap do Gitea
  crescer, vale separar em `gitea_bootstrap`.
