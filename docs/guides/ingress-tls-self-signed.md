# Ingress com TLS autoassinado (laboratório)

> **Não adotado.** O autor rejeitou certificado autoassinado e decidiu manter
> este laboratório em HTTP. Ver ADR 0009. Este arquivo é apenas registro de
> estudo — não representa o estado do cluster.

## Para que serve

Expor a API em HTTPS no laboratório sem depender de domínio público nem de
autoridade certificadora externa.

## A pergunta "é complicado?"

Depende do que você quer dizer com TLS:

- **HTTPS funcionando no lab:** não é complicado. Três comandos e três linhas
  no Ingress.
- **Certificado confiável, público e renovável:** aí sim dá trabalho. Exige
  domínio real, DNS público, cert-manager e um challenge ACME.

Estado confirmado neste laboratório:

```text
cert-manager: não instalado
Traefik: --entryPoints.websecure.address=:8443/tcp
         --entryPoints.websecure.http.tls=true
```

O Traefik já está pronto para TLS. O que falta é o **certificado** e o campo
`spec.tls` no Ingress.

## Passo 1 — gerar certificado e chave (fora do repositório)

```bash
mkdir -p /tmp/opencode/mklearn-tls
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /tmp/opencode/mklearn-tls/tls.key \
  -out /tmp/opencode/mklearn-tls/tls.crt \
  -subj "/CN=api.mklearn.local" \
  -addext "subjectAltName=DNS:api.mklearn.local"
```

- `-nodes`: chave sem passphrase — aceitável no lab, não em produção.
- `-addext subjectAltName`: **obrigatório**. Clientes modernos ignoram o `CN`
  e conferem apenas o SAN.
- A chave fica em `/tmp`, nunca no Git.

## Passo 2 — criar o Secret no namespace do Ingress

```bash
kubectl create secret tls mklearn-api-tls \
  --cert=/tmp/opencode/mklearn-tls/tls.crt \
  --key=/tmp/opencode/mklearn-tls/tls.key \
  -n default
```

`Secret` é **namespaced**. O Ingress está em `default`, então o Secret
precisa estar em `default` — mesmo namespace, sempre.

## Passo 3 — referenciar no Ingress (você edita)

```yaml
spec:
  ingressClassName: traefik
  tls:
    - hosts:
        - api.mklearn.local
      secretName: mklearn-api-tls
  rules:
    - host: api.mklearn.local
      # ... o resto como já estava
```

`tls` é irmão de `rules`, dentro de `spec`. O `hosts` precisa casar com o
`host` da rule, senão o Traefik não aplica o certificado àquela rota.

```bash
kubectl apply --dry-run=client -f platform/kubernetes/api/ingress.yaml
kubectl apply -f platform/kubernetes/api/ingress.yaml
kubectl describe ingress mklearn-api
```

Espere ver algo como:

```text
TLS:
  api.mklearn.local terminates mklearn-api-tls
```

## Testar sem desligar a verificação

```bash
curl --resolve api.mklearn.local:443:192.168.122.201 \
     --cacert /tmp/opencode/mklearn-tls/tls.crt \
     https://api.mklearn.local/api/v1/health
```

- `--resolve` resolve o nome para o IP do nó **sem mexer no DNS**.
- `--cacert` diz explicitamente em qual CA confiar.

Assim a verificação do certificado continua ligada — é melhor que `curl -k`,
que apenas desliga a checagem. Se usar `-k`, você prova que o servidor
responde, mas não prova que o certificado está correto.

No navegador vai aparecer aviso de "não confiável" até você importar o
certificado como autoridade no sistema. Isso é esperado: autoassinado não é
confiável por padrão.

## Por que não Let's Encrypt aqui

- `api.mklearn.local` não resolve na internet, então o challenge **HTTP-01**
  nunca chegaria até o cluster.
- Não há cert-manager instalado (CRDs, controller, webhook e cainjector).
- Seria preciso um domínio real apontando para `.201`, ou **DNS-01** com
  credenciais do provedor de DNS.

Em produção, `cert-manager` + ACME é o caminho normal e não é "mágica": é só
mais infraestrutura. Aqui seria exagero para o que você quer demonstrar.

## Pegadinhas

- Secret no namespace errado → o Traefik reclama nos logs.
- SAN sem o host usado → erro `x509: certificate is valid for...`.
- Trocar o certificado exige atualizar o Secret; o Traefik recarrega a rota.
- O mesmo tema do `registry-tls-self-signed.md`: **desativar verificação** e
  **estabelecer confiança** são coisas diferentes.

## Quando usar

Vale a pena agora como laboratório curto: alguns comandos e três linhas no
YAML, com o benefício de mostrar a diferença entre confiança explícita e
`insecure`. Guarde o cert-manager para quando houver domínio real.
