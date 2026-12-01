# ADR 0003 — Separar ferramentas de CI/CD do cluster Kubernetes em duas VMs

**Data:** 2026-11-25

## Contexto

O `mklearn` já entrega, com `make create`, um k3s funcional com registry,
mirror configurado no containerd e manifests aplicados pelo Ansible. O
próximo elo é CI/CD: automatizar build, publicação da imagem e deploy.

Restrições levantadas:

- A máquina host tem 7,5 GiB de RAM e cerca de 979 MiB disponíveis.
- O autor não quer depender de runners de serviços externos: o GitHub Actions
  não enxerga a VM interna `192.168.122.200`.
- Ferramentas de apoio (Gitea, Runner, registry) rodando dentro do k3s
  competem por recursos com as aplicações; uma falha do Gitea afetaria o
  cluster de aplicação.
- O portfólio deve demonstrar domínio separado de Docker (VM de ferramentas)
  e Kubernetes (VM de aplicações).
- Kaniko foi arquivado em 2025; não é opção para build dentro de container.

## Decisão

Provisionar **duas VMs** com OpenTofu:

| VM | `instance_name` | IP | Recursos iniciais | Conteúdo |
|---|---|---|---|---|
| `vm1` | `cloud` | `192.168.122.200/24` | 2048 MiB / 2 vCPU | Docker Compose: Gitea, Gitea Runner (CI) e registry OCI |
| `vm2` | `kubernetes` | `192.168.122.201/24` | 2048 MiB / 3 vCPU | k3s com as aplicações e, depois, ArgoCD (CD) |

Os nomes `cloud` e `kubernetes` foram escolhidos pelo autor por serem
semanticamente mais claros. A VM `cloud` mantém o IP `192.168.122.200`, então
o endereço do registry não muda — apenas o serviço sai do k3s.

Os recursos iniciais são deliberadamente baixos por causa da memória
disponível no host. Se alguma VM enfrentar problemas reais de capacidade, o
autor aumenta apenas aquela VM, caso a caso.

O registry **sai do k3s** e passa a rodar na VM `cloud`. O containerd do k3s
continua usando `registries.yaml`, apontando para o mesmo IP de antes; a porta
publicada pelo Compose pode ser diferente do NodePort `30500`.

O CI será **Gitea Actions** (workflows em `.gitea/workflows/`, sintaxe do
GitHub Actions, runner auto-hospedado). O CD será **ArgoCD**, lendo os
manifests do Gitea — introduzido numa fase posterior.

O inventário Ansible é gerado pelo próprio OpenTofu (`templatefile` +
`local_file`) com um único grupo `[servers]` contendo as duas VMs. Não há campo
`role` nem grupos por papel: tarefas específicas por máquina usam o nome do
host (`cloud` ou `kubernetes`), via `when: inventory_hostname == ...` ou
`--limit`. O Makefile deixa de usar o `-i` inline e o playbook passa a mirar
`hosts: servers`, sem divisão em plays por papel.

Implementação em etapas:

1. Ajustar `terraform.tfvars` e subir as duas VMs.
2. Gerar o inventário Ansible no `tofu apply`.
3. Subir Gitea + registry na VM `cloud` com Docker Compose.
4. Adicionar Gitea Runner e o workflow de CI.
5. Adicionar ArgoCD na VM `kubernetes` e o deploy da API.

## Alternativas

- **Tudo no k3s** (Jenkins, Gitea e registry como Pods): mais simples de
  provisionar, mas o build precisaria de DinD privilegiado dentro do cluster e
  uma falha do Gitea afetaria as aplicações. Rejeitada.
- **GitHub Actions**: sintaxe conhecida, mas os runners não alcançam a rede
  interna da VM. Rejeitada.
- **Jenkins no k3s**: self-hosted e consolidate, porém pesado (Java), com
  muitos plugins e o mesmo problema de DinD privilegiado. Rejeitada neste
  momento.
- **GitLab CE self-hosted**: completa, mas muito pesada para o host atual.
  Rejeitada.
- **Uma VM única com registry no cluster**: estado anterior, funcional, mas
  não separa responsabilidades. Substituída por esta decisão.
- **Grupos por papel (`tools`/`k3s`) no inventário**: permitiria plays
  segmentados, mas exigiria manter um campo `role` no `tfvars` e repetir
  informação já presente no `instance_name`. Rejeitada neste momento.

## Consequências

Positivas:

- Isolamento: problema no Gitea não derruba workloads do cluster.
- O build privilegiado (DinD) fica fora do cluster.
- Portfólio mostra dois domínios distintos com ferramentas de mercado.
- O OpenTofu já usa `for_each = var.vms`, então a segunda VM não exigiu
  mudança nos `.tf` de domínio/disco/cloud-init, apenas no `tfvars`.
- O endereço do registry permanece `192.168.122.200`, o que evita reescrever
  o mirror e o `insecure-registries` do host.

Negativas / custos a aceitar:

- Mais RAM no host: as duas VMs começam com 2048 MiB cada. Aumentos só serão
  feitos se houver evidência de necessidade, não por precaução.
- O registry troca de host e de implementação (NodePort no k3s → Compose na VM
  `cloud`). O IP `192.168.122.200` é o mesmo, mas a porta e o manifesto do
  registry precisam ser revisados.
- Três configurações de registry HTTP precisam ficar sincronizadas: Docker do
  host, runtime do runner e containerd do k3s.
- O playbook `setup.yml` precisa mirar `hosts: servers` e o Makefile trocar o
  inventário inline pelo arquivo gerado; tarefas específicas por VM passam a
  depender do nome do host.
- Sem TLS no registry (lab): aceitável agora, mas credenciais nunca devem
  trafegar nele.
