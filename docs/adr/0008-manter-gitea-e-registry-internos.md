# ADR 0008 — Manter Gitea e registry internos

**Data:** 2026-11-26

## Contexto

Durante a discussão sobre o runner, o autor avaliou trocar o Gitea pelo GitHub
com self-hosted runner e, depois, trocar o registry interno pelo registry
privado do Docker. Foram levantadas as restrições:

- o repositório no GitHub seria privado, exigindo PAT e rotação de credencial;
- o autor não aceita DinD privilegiado;
- o laboratório pode depender de internet, então a restrição de funcionar 100%
  offline foi relaxada.

Ainda assim, o autor concluiu que **não compensa mexer nisso agora**. O Gitea já
está funcionando na VM `cloud`, com admin, repo e Actions habilitados, e o
registry local já foi validado com push e pull pelo mirror do k3s.

## Decisão

1. **Manter o Gitea exatamente como está**: Compose na VM `cloud`, admin
   `admin`, repo `mklearn`, Actions habilitado. O seed do código é feito pelo
   Ansible, num play `localhost` ao final de `setup.yml` (substituiu o antigo
   alvo `make gitea-seed`).
2. **Manter o registry interno** em `192.168.122.200:30500`, com `daemon.json`
   na `cloud` e mirror no containerd do k3s.
3. **Manter as duas VMs** e a separação do ADR 0003: ferramentas na `cloud`,
   aplicações no k3s.
4. **Seguir com o runner do Gitea** na VM `cloud`, usando a imagem básica e o
   socket do Docker local — sem DinD.
5. A migração para GitHub + registry privado do Docker fica **adiada**, sem
   prazo definido. Se acontecer, será registrada em novo ADR.

## Alternativas

- **GitHub privado + self-hosted runner na `cloud`**: syntacticamente familiar
  e viável, mas exigiria PAT, troca de `origin`, remoção do seed local e
  reescrita de parte da automação. Adiada.
- **Uma VM única com k3s, registry e runner dentro**: rejeitada pelo autor por
  causa de DinD e dependência circular (ADR 0003 e ADR 0007).
- **Registry privado do Docker (Docker Hub)**: sai do escopo por agora; o
  registry local atende ao laboratório e ao portfólio.

## Consequências

- O ADR 0007 continua válido: Ansible apenas no setup, ArgoCD responsável pelos
  manifests da aplicação depois.
- O próximo passo imediato continua sendo a instalação do runner do Gitea,
  conforme `docs/guides/gitea-runner-setup.md`.
- Nenhuma mudança de código, Compose, Makefile ou remote Git foi feita nesta
  decisão.
- Quando a migração futura acontecer, será preciso revisar ADR 0003, 0006 e
  0007, além deste.
