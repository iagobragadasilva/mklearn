# 0001. Estado da aplicação em memória durante o desenvolvimento

- Data: 2026-11-25
- Status: Aceito

## Contexto

O mklearn é um projeto de portfólio cujo objetivo é demonstrar o uso de
ferramentas DevOps de ponta a ponta (OpenTofu, Ansible, Kubernetes, Docker,
Go e SvelteKit), mantendo a aplicação simples o suficiente para ser
compreendida numa entrevista.

O autor decidiu adiar o banco de dados para o fim do projeto: primeiro a
aplicação deve estar funcional e com o modelo de domínio claro, e só depois
o Postgres será desenhado.

## Decisão

Manter o estado da aplicação em estruturas em memória, protegidas por
sincronização (`sync.RWMutex`), durante o desenvolvimento. O Postgres será
introduzido apenas quando a aplicação estiver pronta.

## Alternativas

- **Postgres desde o início**: mais próximo de produção, mas introduz
  migrations, conexão, segredos e atraso no objetivo principal do portfólio.
- **SQLite local**: persistência barata, mas ainda adiciona uma dependência
  de storage que se quer adiar.

## Consequências

- Os dados são perdidos a cada reinício do processo/container. Isso é
  aceitável em desenvolvimento e deve ser documentado no fluxo de uso.
- Não há schema nem migrações nesta fase.
- Estruturas compartilhadas precisam de mutex para evitar *data races*.
- A lógica de domínio deve ficar separada do transporte HTTP para que a
  troca posterior por Postgres não exija reescrever os handlers.
