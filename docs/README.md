# Documentação

## Roadmap

O plano de evolução, com o estado atual e as fases seguintes, está em
[`roadmap.md`](roadmap.md). Comece por ele ao retomar o projeto.

## Decisões

Registros em [`adr/`](adr/). ADRs não são reescritos: uma decisão nova entra
como ADR novo e supera o anterior.

- [0001 — Estado em memória durante o desenvolvimento](adr/0001-in-memory-state.md)
- [0002 — Priorizar a plataforma antes do domínio](adr/0002-platform-before-domain.md)
- [0003 — Separar ferramentas de CI/CD do cluster em duas VMs](adr/0003-two-vms-tools-and-cluster.md)
- [0004 — Instalar Docker a partir dos repositórios do Ubuntu](adr/0004-docker-from-ubuntu-repo.md)
- [0005 — Compose de ferramentas na VM cloud](adr/0005-tools-compose.md)
- [0006 — Ajustar o Gitea antes do registry e do runner](adr/0006-gitea-bootstrap-before-registry.md)
- [0007 — Ansible só no setup; ArgoCD dono dos manifests da aplicação](adr/0007-ansible-setup-argocd-app-manifests.md)
- [0008 — Manter Gitea e registry internos](adr/0008-manter-gitea-e-registry-internos.md)
- [0009 — Sem TLS no laboratório](adr/0009-sem-tls-no-laboratorio.md)
- [0010 — Publicar no GitHub com histórico limpo](adr/0010-publicar-github-historico-limpo.md)
- [0011 — Laboratório em uma VM: fim do Gitea e das ferramentas](adr/0011-laboratorio-em-uma-vm.md)
- [0012 — CI no GitHub Actions publicando no GHCR](adr/0012-ci-no-github-actions-com-ghcr.md)

## Guias de estudo

Comandos e dicas aprendidos durante o projeto, em [`guides/`](guides/):

Kubernetes:

- [Diagnóstico de Pods no Kubernetes](guides/kubernetes-pod-diagnostics.md)
- [`kubectl apply` em diretórios](guides/kubectl-apply.md)
- [Validando manifests no cluster com `--dry-run=server`](guides/kubectl-dry-run-server.md)
- [Imperativo vs. declarativo](guides/kubectl-imperativo-vs-declarativo.md)
- [Do `docker run` ao `kubectl`](guides/docker-to-kubectl.md)
- [Manifestos: push vs. pull](guides/manifestos-push-vs-pull.md)
- [`kubectl rollout`: o que é e quando usar](guides/kubectl-rollout.md)
- [Service vs. Ingress](guides/service-vs-ingress.md)
- [Testando a API do laboratório](guides/kubectl-lab-api.md)
- [Usando o kubeconfig do k3s na máquina local](guides/kubeconfig-local.md)
- [Ingress com TLS autoassinado (estudo)](guides/ingress-tls-self-signed.md)

Ansible:

- [Estrutura de roles do Ansible](guides/ansible-roles.md)
- [Validando playbooks antes de aplicar](guides/ansible-validation.md)
- [Aplicar manifests com módulos Ansible](guides/ansible-kubernetes-modules.md)
- [Agrupar manifests no Ansible: da árvore ao dict](guides/ansible-manifest-groups.md)
- [Docker a partir do repositório do Ubuntu](guides/ansible-docker-ubuntu-repo.md)

OpenTofu:

- [Gerar o inventário Ansible com OpenTofu](guides/opentofu-ansible-inventory.md)
- [Sintaxe de templates no OpenTofu/Terraform](guides/opentofu-template-syntax.md)
- [`tofu console`: testar expressões sem aplicar](guides/opentofu-console.md)

Git e GitHub:

- [Desvincular o repositório local do GitHub](guides/git-remover-remote-github.md)
- [README de perfil no GitHub](guides/github-profile-readme.md)
- [GitHub Actions + GHCR (estudo)](guides/github-actions-ghcr.md)

Segredos e ferramentas locais:

- [Bitwarden CLI: sessão e segredos locais](guides/bitwarden-cli.md)
