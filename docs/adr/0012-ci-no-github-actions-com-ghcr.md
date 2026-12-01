# ADR 0012 — CI no GitHub Actions publicando no GHCR

**Data:** 2026-12-01

## Contexto

Com uma única VM (ADR 0011), o CI não tem mais onde rodar dentro do laboratório
sem recriar dinâmica de DinD, runner e credenciais locais. O GitHub Actions
oferece runner hospedado e o GHCR oferece registry OCI privado, ambos fora da
rede `192.168.122.0/24` — o cluster só precisa de conexões de saída.

O fluxo manual foi validado antes de qualquer automação: `docker build` →
`docker login` com PAT clássico → `docker push` para um pacote privado, e o
pacote foi apagado em seguida pelo painel do GitHub. Nesse teste ficaram
visíveis três fatos que orientam a decisão:

- um push com BuildKit cria três versões no pacote (índice + manifest da imagem
  + manifest de atestação de provenance);
- o pacote nasce **desvinculado** do repositório quando o nome não segue o
  prefixo do repo;
- `write:packages` não inclui `delete:packages`; são escopos separados.

## Decisão

1. **GitHub Actions** como CI, no repositório privado `iagobragadasilva/mklearn`.
2. **Imagem em `ghcr.io/iagobragadasilva/mklearn/api`**: o prefixo é igual ao
   nome do repositório, então o pacote é vinculado automaticamente e o
   `GITHUB_TOKEN` publica sem liberação manual de *Manage Actions access*.
3. **O workflow faz build e push, e nada além disso.** Sem `go vet`, sem testes
   (não existem) e sem tocar no cluster.
4. **Tags**: SHA do commit em todas as execuções; `latest` apenas na `main`.
5. **`permissions: packages: write`** explícito no job — o `GITHUB_TOKEN` é
   read-only por padrão em repositórios criados depois de 2023.
6. **Um dono por artefato (ADR 0007 preservado)**: o CI publica a imagem; o
   Deployment/Service/Ingress continuam com o autor, e depois com o ArgoCD. O CI
   não executa `kubectl`.
7. **O k3s puxará com `imagePullSecret`**, criado a partir de um PAT clássico com
   `read:packages`, porque o pacote é privado.

## Alternativas

- **Nome flat (`ghcr.io/iagobragadasilva/mklearn-api`)**: rejeitada. Funciona,
  mas exige liberar o repositório em *Manage Actions access* e repetir o passo
  se o pacote for apagado; o prefixo do repo elimina essa manutenção.
- **Docker Hub**: rejeitada. Conta e cota separadas, sem integração com o
  `GITHUB_TOKEN` nem com a visibilidade do repositório.
- **Runner self-hosted na VM**: rejeitada. Volta a exigir credencial dentro do
  laboratório e não traz nada que o runner hospedado não dê.
- **CI atualizando o Deployment**: rejeitada nesta fase. Dois donos do mesmo
  estado e kubeconfig como segredo no GitHub.

## Consequências

- O ADR 0008 fica superado na parte do registry; o ADR 0010 é revisitado: o
  GitHub deixa de ser apenas snapshot congelado e passa a ser a origem do CI.
- Repositório privado consome minutos de Actions (Free: 2.000/mês em Linux).
- O pacote é privado, então o cluster **não** puxa sem credencial. Até o
  `imagePullSecret` existir, um rebuild do Pod resulta em `ImagePullBackOff`.
- Provenance deixa três versões por push. Manter ligado é melhor para supply
  chain e pior para cota; a limpeza de versões antigas passa a ser rotina.
- Nada foi validado no cluster ainda: a fase só pode ser marcada como concluída
  quando o k3s puxar uma imagem do GHCR e o Pod ficar `Running`.
