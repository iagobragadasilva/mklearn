# 0002. Priorizar a entrega da API no Kubernetes antes de autenticação

- Data: 2026-11-25
- Status: Aceito

## Contexto

O mklearn existe para demonstrar competências de DevOps: OpenTofu,
Ansible, Docker, Kubernetes e automação via Makefile. A aplicação é o
veículo para exercitar essas ferramentas, não o foco do projeto.

Autenticação e autorização são desejáveis, mas introduzem complexidade de
código (tokens, senhas, papéis, segredos) antes de existir um fluxo de
entrega funcionando. O autor quer primeiro algo simples rodando de ponta
a ponta.

## Decisão

Priorizar o caminho **código → imagem → Kubernetes → `make create`** usando
a API mínima atual (endpoint de health), adiando autenticação e o CRUD de
cursos para uma fase posterior.

## Alternativas

- **Implementar autenticação primeiro**: mais completo como produto, mas
  atrasa a demonstração do fluxo DevOps, que é o objetivo do portfólio.
- **Implementar cursos em memória antes de deploy**: dá contexto ao app,
  mas adiciona código sem validar o pipeline de entrega.

## Consequências

- O primeiro deployment é deliberadamente pequeno: só health, imagem
  runtime e probes.
- Segredos e usuários não entram nesta fase, reduzindo a superfície de
  risco.
- A aplicação ganha complexidade apenas depois que o fluxo de entrega
  estiver estável.
