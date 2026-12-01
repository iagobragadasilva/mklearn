# ADR 0011 — Laboratório em uma VM: fim do Gitea e das ferramentas

**Data:** 2026-12-01

## Contexto

O ADR 0003 separou o laboratório em duas VMs: `cloud` (ferramentas: Gitea,
registry, runner) e `kubernetes` (k3s). O ADR 0005 colocou essas ferramentas em
Compose, e o ADR 0008 decidiu mantê-las, adiando a migração.

Com o CI e o registry passando para o GitHub (ADR 0012), a VM `cloud` deixa de
ter função. Mantê-la custaria memória num host de 7,6 GiB e exigiria continuar
administrando Gitea, runner e registry com TLS autoassinado — tudo trabalho de
manutenção sem retorno de aprendizado novo.

## Decisão

1. **Uma única VM**, `kubernetes` (k3s), com os recursos que antes eram somados
   das duas: 6 vCPU e 4 GiB.
2. **Remover a VM `cloud`** e seus volumes. O `terraform.tfvars` fica com uma
   entrada em `vms` e uma em `credentials`, com a chave `"vm1"` — o laboratório
   foi recriado do zero, então não há chave histórica a preservar.
3. **Remover as roles** `docker_install`, `tools_compose` e `registry_mirror`, o
   `platform/cloud/compose.yaml` e o workflow `.gitea/`.
4. **Remover os guias** que documentavam o ferramental extinto (12 arquivos); o
   índice em `docs/README.md` passa a listar apenas o que ainda existe.
5. O `k8s_manifests` fica **comentado** no `setup.yml` até a imagem vir do GHCR.

## Alternativas

- **Manter as duas VMs**: rejeitada. Não há o que rodar na `cloud`, e a RAM faz
  falta no host.
- **Rodar Gitea como espelho no cluster**: rejeitada. Dobraria a manutenção para
  guardar um espelho de um repositório que já vive no GitHub.
- **Mover Gitea/registry para dentro do k3s**: rejeitada. Recria a dependência
  circular que o ADR 0007 evitou (o cluster dependeria de si mesmo para puxar
  imagens) e exige registry com volume próprio.

## Consequências

- Os ADRs 0003, 0005, 0006 e 0008 ficam superados por este.
- Some a necessidade de `registries.yaml` com mirror: a origem passa a ser
  HTTPS público (`ghcr.io`). Como o arquivo já foi escrito no nó pela role
  removida, ele precisa ser apagado à mão e o k3s reiniciado — remover a role
  não remove o que ela já gravou.
- `AGENTS.md` ainda diz que o CI reage a `apps/**` e `.gitea/workflows/**`;
  passa a valer `.github/workflows/**`.
- `README.md` e `docs/roadmap.md` ainda descrevem o estado com duas VMs. Só serão
  corrigidos quando a migração estiver validada.
- O ADR 0004 (Docker do repositório Ubuntu) perde o objeto, mas não é revogado:
  nada mais no laboratório instala Docker.
