# ADR 0004 — Instalar Docker a partir dos repositórios do Ubuntu

**Data:** 2026-11-25

## Contexto

A VM `cloud` (Ubuntu 24.04.5) precisa de Docker para executar, via Compose,
Gitea, Runner e registry. O projeto valoriza poucas etapas, idempotência e a
capacidade de operar sem dependência de internet após o pull das imagens.

Na VM recém-provisionada, os pacotes do próprio Ubuntu já atendem à
necessidade: `docker.io` 29.1.3, `docker-compose-v2` 2.40.3 e `docker-buildx`
0.30.1. O repo oficial da Docker também foi considerado e seus endpoints
estavam acessíveis (`HTTP 200`).

## Decisão

Instalar `docker.io`, `docker-compose-v2` e `docker-buildx` diretamente do apt
do Ubuntu, em uma role `docker_install` executada por um play `hosts: cloud` no
`setup.yml`. Não adicionar repo externo, chave GPG nem pinar versões.

## Alternativas

- **Repo oficial da Docker** (`docker-ce`, `docker-ce-cli`, `containerd.io`,
  `docker-buildx-plugin`, `docker-compose-plugin`): mais fiel à documentação
  da Docker, mas exige mais tarefas no Ansible e uma dependência adicional
  (`download.docker.com`) no provisioning. Rejeitada neste momento.
- **Somente `docker.io`**: insuficiente, porque o fluxo de CI/CD precisa de
  Compose e build. Rejeitada.
- **Snap do Docker**: não avaliada; não é o formato usado pelo restante do
  projeto.

## Consequências

- A role fica curta: um `apt` e um `service`, ambos idempotentes.
- Atualizações de versão passam a seguir o ciclo do Ubuntu, não o da Docker.
- Os nomes dos pacotes diferem da documentação oficial da Docker
  (`docker-compose-v2` em vez de `docker-compose-plugin`), embora os comandos
  sejam os mesmos.
- Se o projeto precisar de uma versão específica do Docker, esta decisão deve
  ser revisitada em novo ADR.
