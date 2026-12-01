# Roadmap do mklearn

**Última atualização:** 2026-11-29

Este arquivo é a fonte da verdade sobre **o que já funciona** e **o que vem a
seguir**. Um novo agente deve lê-lo antes de propor trabalho. A ordem é
deliberada: cada fase só começa quando a anterior estiver validada no cluster.

Regras de execução:

- O autor escreve o código e os manifests; o agente orienta, revisa e pergunta.
- Toda decisão de arquitetura nova vira ADR em `docs/adr/` antes da implantação.
- Todo comando novo testado vira nota em `docs/guides/`.
- O GitHub está **congelado** no snapshot publicado. Não publicar atualizações
  sem decisão explícita do autor. O destino de push do dia a dia é o Gitea
  (`origin`) no laboratório.

## Estado atual (validado)

- Duas VMs criadas por OpenTofu: `cloud` (Gitea, registry, runner) e
  `kubernetes` (k3s + Traefik).
- Ansible configura Docker/Compose, Gitea, registry, runner, k3s e o mirror do
  containerd.
- API Go expõe `GET /api/v1/health` com `chi`; estado em memória (ADR 0001).
- Gitea Actions faz build/push da imagem tagada pelo SHA curto para o registry
  interno; o gatilho só reage a `apps/**` e `.gitea/workflows/**`.
- Deployment `mklearn-api`, Service `ClusterIP` e Ingress HTTP em
  `api.mklearn.local` aplicados manualmente.
- Health check validado via `curl -H 'Host: api.mklearn.local'`.
- Sem Postgres, MinIO, frontend, autenticação, ArgoCD, DinD ou TLS neste lab
  (ADR 0009).

## Fase 1 — Consolidar a API no Kubernetes

Objetivo: transformar o deployment "que sobe" em deployment "que se recupera".

- [ ] `readinessProbe` e `livenessProbe` em `/api/v1/health`.
- [ ] `resources.requests` e `resources.limits` de CPU/memória.
- [ ] Configuração fora do código (ConfigMap/Secret) — hoje não há nada além do
      endereço do registry na imagem.
- [ ] Validar `kubectl rollout status` e uma reinicialização de Pod.

**Pronto quando:** o Pod fica `Ready` somente após a probe, e um rollout
termina sem interromper o health check.

**Decisão que pode exigir ADR:** configuração por variável de ambiente vs.
ConfigMap montado como arquivo.

## Fase 2 — Postgres

Objetivo: persistência real para a aplicação.

- [ ] Decidir onde o Postgres roda: k3s (StatefulSet + PVC) ou VM `cloud`
      (Compose). Registrar a escolha em ADR.
- [ ] Secret com credenciais — nunca literal no manifesto versionado.
- [ ] `Service` estável para a API e variáveis de conexão.
- [ ] Estratégia de migração/schema (ainda indefinida — precisa de decisão).
- [ ] API passa a usar o banco em vez de estado em memória (revisita ADR 0001).

**Pronto quando:** a API grava e lê dados depois de um restart do Pod do banco.

**Decisões que exigem ADR:** local do banco, StorageClass/PVC, ferramenta de
migração, tratamento do ADR 0001.

## Fase 3 — MinIO (bucket S3)

Objetivo: armazenar imagens e vídeos fora do filesystem do Pod.

- [ ] Decidir MinIO no k3s ou na VM `cloud` (mesma discussão do Postgres).
- [ ] Credenciais em Secret; bucket criado no bootstrap.
- [ ] Service interno e, se necessário, Ingress separado.
- [ ] API usa o SDK S3: presigned URL para upload direto do cliente.
- [ ] Definir política do bucket (acesso privado por padrão).

**Pronto quando:** um arquivo enviado pela API aparece no bucket e sobrevive a
um restart do Pod.

**Decisões que exigem ADR:** local do MinIO, padrão de presigned URL, regras de
retenção.

## Fase 4 — Frontend SvelteKit

Objetivo: interface consumindo a API pelo Ingress.

- [ ] Criar `apps/mklearn-web/` com SvelteKit.
- [ ] Dockerfile com estágio de build e estágio runtime.
- [ ] Ajustar o CI para reagir também a `apps/mklearn-web/**`.
- [ ] Deployment, Service e Ingress (`web.mklearn.local`).
- [ ] Definir como a base URL da API chega ao browser (build time ou runtime).

**Pronto quando:** a página carrega pelo Ingress e o health check da API é
consumido sem `localhost` hardcoded.

**Decisões que exigem ADR:** modo de configurar a URL da API, SSR vs. SPA.

## Fase 5 — Autenticação e autorização

Objetivo: donos de curso e alunos com permissões distintas.

- [ ] Escolher sessão ou JWT; definir onde o segredo de assinatura mora.
- [ ] Modelo mínimo de usuário e papéis.
- [ ] Proteger rotas de criação de curso/videoaula.
- [ ] Revisar ADR 0002 (plataforma antes de domínio) para não antecipar escopo.

**Pronto quando:** um usuário sem permissão recebe `401/403` e o fluxo de login
está documentado.

**Decisões que exigem ADR:** mecanismo de sessão, emissão/renovação de token,
hash de senha.

## Fase 6 — GitOps com ArgoCD

Objetivo: substituir `kubectl apply` manual por sincronização declarativa.

- [ ] Instalar ArgoCD no cluster `kubernetes` (ADR 0007 já prevê isso).
- [ ] Repo de manifests no Gitea; Application/App-of-Apps apontando para ele.
- [ ] Ajustar CI para atualizar a tag da imagem no manifesto após o push.
- [ ] Desativar aplicação manual e validar sync automático.

**Pronto quando:** um push no Gitea gera nova imagem e o ArgoCD aplica a tag sem
`kubectl apply` humano.

**Decisões que exigem ADR:** estrutura do repo de manifests, estratégia de
atualização de tag, política de sync.

## Fase 7 — TLS e domínio real

Objetivo: sair do HTTP do laboratório (ADR 0009).

- [ ] Domínio público controlado pelo autor.
- [ ] cert-manager + ACME (HTTP-01 ou DNS-01).
- [ ] Ingress com `spec.tls` e redirecionamento HTTP → HTTPS.
- [ ] Atualizar ADR 0009 com a nova decisão — não apagar o registro antigo.

**Pronto quando:** `curl https://...` valida certificado público, sem
`--insecure`.

## Fase 8 — Evolução em nuvem (somente após o laboratório estável)

Ideia em discussão, ainda sem ADR:

- Terraform para cluster gerenciado.
- GitHub Actions substituindo o Gitea Actions.
- Registry gerenciado em vez do interno.
- Revisitar ADR 0003, 0005 e 0008 antes de qualquer migração.

Não iniciar esta fase sem decisão explícita — ela muda premissas já
registradas.

## Como retomar o trabalho em um novo chat

1. Abrir o chat na raiz do repositório (o `AGENTS.md` é carregado
   automaticamente).
2. Pedir ao agente para ler `AGENTS.md`, `README.md`, `docs/roadmap.md`,
   `docs/README.md` e `docs/adr/` antes de responder.
3. Escolher **uma** fase pendente e dizer o que você quer entender primeiro.
4. Ao terminar a fase, marcar o item como concluído, escrever a nota de estudo
   e, se houve decisão, criar o ADR.
