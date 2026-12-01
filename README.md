# mklearn

Plataforma de cursos online **em miniatura**, feita como projeto de portfólio e laboratório de DevOps.

## Propósito

O escopo planejado inclui autenticação/autorização, criação de cursos e videoaulas, com vídeos e imagens enviados diretamente para armazenamento de objetos (MinIO). O objetivo é aprender e demonstrar a entrega ponta a ponta: da VM ao deploy da aplicação.

Meta final (ainda não implementada): `make create` provisionar as VMs com OpenTofu, configurá-las com Ansible, preparar o k3s e subir API, frontend, Postgres e MinIO.

## Estrutura

- `platform/terraform/` — infra local (libvirt + VM k3s)
- `platform/ansible/` — configuração da VM
- `platform/kubernetes/` — manifests da aplicação e serviços de plataforma
- `apps/api/` — API REST em Go com `chi` (em desenvolvimento). Expõe `GET /api/v1/health`, que responderá também como probe do Kubernetes.
- `apps/mklearn-web/` — frontend em SvelteKit (planejado)

## Estado

**Em evolução ativa — o projeto ainda não está acabado.** Nesta fase já
funcionam a API em Go, o build e push da imagem via Gitea Actions, o registry
interno, o k3s, o Deployment, o Service e o Ingress. Ainda serão implementados
o ArgoCD, as probes e os resources do Kubernetes, além de frontend, Postgres e
MinIO. As decisões de arquitetura são registradas em `docs/adr/` e o plano de
evolução em `docs/roadmap.md`.

## Metodologia

O projeto é conduzido como laboratório: cada mudança é validada no cluster antes
de virar documentação. As decisões de arquitetura ficam em `docs/adr/` e os
procedimentos testados em `docs/guides/`.
