# ADR 0009 — Sem TLS no laboratório

**Data:** 2026-11-26

## Contexto

Com o Ingress HTTP da API funcionando, o autor perguntou sobre adicionar TLS.
Foi verificado que:

- o Traefik já roda com `--entryPoints.websecure.http.tls=true`;
- não há cert-manager instalado;
- o host `api.mklearn.local` não existe publicamente e `192.168.122.201` é IP
  privado atrás de NAT — nenhuma CA pública emitiria certificado para eles;
- ACME por HTTP-01 exigiria tráfego de fora da internet até a VM, o que o lab
  não oferece.

O autor considerou um certificado autoassinado, mas **rejeitou esse formato**:
ele cifra o tráfego sem provar identidade. Também foi considerada uma CA
interna, que resolveria a confiança explícita sem depender de CA pública, mas
continuaria sendo confiança privada.

O autor mencionou ainda a intenção de criar, no futuro, um projeto separado com
infraestrutura em nuvem provisionada por Terraform, cluster Kubernetes
gerenciado, GitHub Actions, registry e ArgoCD. Isso **ainda não é uma decisão
formal** deste repositório e será tratado em ADR próprio se acontecer.

## Decisão

1. **Manter a API em HTTP neste laboratório.** Não criar certificado, Secret
   do tipo `kubernetes.io/tls` nem campo `spec.tls` no Ingress.
2. **Rejeitar certificado autoassinado.** A decisão não é "nunca usar TLS", é
   "não usar TLS neste lab".
3. **Não instalar cert-manager nem tentar ACME.** A pré-condição — domínio
   público controlado — não existe aqui.
4. `docs/guides/ingress-tls-self-signed.md` fica como **registro de estudo, não
   como fluxo adotado**.
5. TLS volta a ser avaliado quando houver projeto com nuvem real e domínio
   público. Se isso virar decisão, novo ADR.

## Alternativas

- **Certificado autoassinado no Ingress**: três comandos e três linhas no YAML,
  mas rejeitado pelo autor por não estabelecer confiança real.
- **CA interna com leaf assinada**: mais correta que self-signed e compatível
  com `curl --cacert`, porém ainda privada; não escolhida para este lab.
- **cert-manager + ACME HTTP-01**: inviável pelo NAT e pelo host fictício.
- **cert-manager + ACME DNS-01**: tecnicamente possível com domínio real e
  token do provedor de DNS, mas exige credenciais externas e sai do escopo.
- **Continuar em HTTP**: escolhida — resolve o objetivo atual do laboratório
  sem adicionar infraestrutura que não será usada.

## Consequências

- O Ingress da API continua somente com `host`, `path` e `backend`; o teste
  segue usando `curl -H 'Host: api.mklearn.local'`.
- Nenhuma Secret TLS foi criada e nenhum componente novo foi instalado no
  cluster.
- O ADR 0008 permanece válido: Gitea e registry internos continuam em HTTP.
- Esta decisão não alterou manifests, código, Makefile nem configuração.
- O projeto cloud futuro, se realizado, exigirá revisão dos ADRs 0003, 0007 e
  0008 — e é nele que TLS com domínio real faz sentido.
