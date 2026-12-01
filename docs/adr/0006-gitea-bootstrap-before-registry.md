# ADR 0006 — Ajustar o Gitea antes do registry e do runner

**Data:** 2026-11-25

## Contexto

Gitea e registry já rodam na VM `cloud` via Compose, com admin criado. O
próximo elo é CI/CD com Gitea Actions. O autor deixou claro que o notebook
hospedeiro não deve ser alterado: o build e o push das imagens serão feitos pelo
runner dentro da VM `cloud`, contra o registry dessa mesma VM.

Antes de tocar no registry ou no runner, o Gitea precisa estar configurado como
Git interno: Actions habilitado e um repositório para o workflow.

## Decisão

1. Habilitar Actions com `GITEA__actions__ENABLED=true` no Compose e deixar o
   `docker compose up -d` recriar o contêiner.
2. Criar o repositório `mklearn` **público** pela API do Gitea, autenticando com
   HTTP Basic do admin (credencial definida na role do Ansible, nunca
   versionada) — nenhum token é necessário nesta fase.
3. Adiar a geração de token de acesso e token de runner, bem como a mudança do
   repositório para privado, até que o CI esteja funcionando. Nesse momento os
   tokens serão gerados e guardados somente na VM `cloud`, nunca no repositório.
4. Não mexer no daemon Docker do notebook. O push de validação será feito de
   dentro da VM `cloud`.

## Alternativas

- **Gerar tokens agora e versioná-los**: mais rápido para o runner, mas cria
  segredos no Git antes de necessários. Rejeitado.
- **Criar o repositório pela interface web**: funciona, mas quebra a
  automação do `make create`. Rejeitado.
- **Configurar `insecure-registries` no notebook**: permitiria um push manual
  a partir dele, mas contraria a decisão de não mexer no host. Rejeitado.
- **Tornar o repo privado já**: exigiria token para clonar neste momento.
  Adiado até o CI funcionar.

## Consequências

- O bootstrap do Gitea usa apenas credenciais já presentes na role e a API
  local (`127.0.0.1:3000`).
- O repositório público pode ser clonado sem autenticação enquanto o CI não
  estiver pronto; aceitável porque a VM só é visível no host local.
- Quando o repo virar privado, será preciso gerar token de acesso (API/ArgoCD)
  e token de runner (`gitea actions generate-runner-token`) e inseri-los na
  automação com `no_log: true`.
