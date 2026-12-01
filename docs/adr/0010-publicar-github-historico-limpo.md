# ADR 0010 — Publicar no GitHub com histórico limpo

**Data:** 2026-11-29

## Contexto

O autor decidiu disponibilizar o projeto publicamente no GitHub. Antes da
publicação foi feita auditoria de todo o histórico Git, não apenas do estado
atual.

A auditoria confirmou que `*.tfvars`, `*.tfstate`, `inventory.ini`, kubeconfig,
`.env`, chaves privadas e tokens **nunca** foram versionados. O `.gitignore`
já cobre todos esses casos. Em contrapartida, o histórico do repositório de
trabalho continha uma credencial fixa de laboratório usada pelo Gitea e por
comandos de bootstrap. Publicar esse histórico exporia a senha mesmo que ela
fosse removida do estado atual.

## Decisão

1. **Publicar somente um snapshot sanitizado**, com histórico novo e um único
   commit inicial — sem nenhuma credencial no conteúdo nem no histórico.
2. **Manter o repositório de trabalho e o Gitea do lab intactos.** Não haverá
   `force push` no `origin`; o laboratório continua com seu histórico e sua
   configuração atuais.
3. **A senha do Gitea na versão publicada vem de `GITEA_ADMIN_PASSWORD`**, sem
   valor padrão versionado. O setup falha com mensagem clara se a variável
   estiver ausente.
4. **Adicionar um remote `github` separado**; o `origin` permanece apontando
   para o Gitea do laboratório.
5. Nenhum arquivo de estado, variável local, kubeconfig ou token entra no
   snapshot. Os exemplos sem segredo continuam versionados.

## Alternativas

- **Publicar o histórico atual**: rejeitado — a credencial aparece em commits
  antigos mesmo após limpeza do working tree.
- **Reescrever também o histórico do Gitea**: rejeitado — exigiria force push
  no lab e mudaria o comportamento do `make create` local sem necessidade.
- **Gerar senha aleatória no setup**: registrada como evolução futura. Seria
  mais segura, mas exigiria transportar a senha da VM `cloud` para o controller
  e mudaria bastante o fluxo atual.
- **Token de acesso em vez de senha**: útil quando o repo virar privado; fora
  do escopo desta publicação.

## Consequências

- O GitHub conterá um único commit inicial, distinto do histórico do lab.
- Tentar `git push github main` a partir do repositório de trabalho será
  rejeitado por divergência de histórico. Republicar o snapshot ou unificar
  os históricos exige decisão futura.
- Quem usar a versão publicada precisa exportar `GITEA_ADMIN_PASSWORD` antes
  de `make create`.
- O laboratório local não foi alterado: Gitea, CI, runner e `.gitignore`
  continuam como antes desta decisão.
- Nenhuma credencial real, token de API ou chave privada foi publicada.
