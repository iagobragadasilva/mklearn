# Service vs Ingress

## Para que serve

Entender as duas camadas de rede do Kubernetes e quando usar cada uma.

## Quando usar

- **Service:** sempre que algo precisa alcançar os Pods com um endereço
  estável — outro Pod, outro Service, ou exposição via NodePort.
- **Ingress:** quando você quer expor HTTP/HTTPS para **fora** do cluster com
  host, caminho e TLS.

## O diagrama

```text
cliente (fora do cluster)
        │
        ▼
Traefik  ← Ingress Controller (Deployment em kube-system)
        │  lê as regras do objeto Ingress
        ▼
Ingress  ← regras: host + path + backend
        │  aponta para "mklearn-api:80"
        ▼
Service mklearn-api  ← ClusterIP 10.43.99.69:80
        │  selector app=mklearn-api
        ▼
Pod 10.42.0.11:8080
```

## Comparação

| | Service | Ingress |
|---|---|---|
| Camada | L4 (TCP/UDP) | L7 (HTTP/HTTPS) |
| Escopo | comunicação dentro do cluster | entrada de fora para dentro |
| Identidade | IP virtual + DNS | host + caminho |
| Seleciona Pods | **sim**, por label | não — aponta para um Service |
| Expõe porta | sim (ClusterIP, NodePort, LoadBalancer) | não — depende do controller |
| TLS | não | sim |
| No nosso lab | `mklearn-api:80 → 10.42.0.11:8080` | `api.mklearn.local/api → mklearn-api:80` |

## Por que existem os dois

Pods são efêmeros: morrem e renascem com outro IP. O **Service** dá um IP
virtual estável e um DNS para o conjunto de Pods. O **Ingress** fica uma camada
acima: ele decide *qual* Service recebe uma requisição, com base em host/caminho.

Um Ingress **não substitui** o Service — ele depende dele. Se o Service não
existe, o Ingress aponta para o nada.

## Ingress precisa de controller

Objeto Ingress é só configuração. Quem a executa é o **Ingress Controller**.
No k3s, o Traefik já vem instalado:

```bash
kubectl get deploy -n kube-system traefik
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik
kubectl get ingressclasses
kubectl get svc -n kube-system traefik
```

Estado real deste laboratório:

```text
IngressClass: traefik (default)  → traefik.io/ingress-controller
Traefik:       1/1 Running
Service:       LoadBalancer, EXTERNAL-IP 192.168.122.201, portas 80/443
```

Como a classe é `default`, você **não precisa** declarar
`spec.ingressClassName`. Mas declarar `ingressClassName: traefik` deixa a
intenção explícita e evita depender do default se ele mudar.

Sem controller, você pode criar o Ingress que nada acontece.

## O que é o Traefik, afinal

Traefik é um **reverse proxy / load balancer** escrito em Go, com foco em
*service discovery*: ele observa a API do Kubernetes e monta as rotas
automaticamente quando você cria um Ingress. No k3s ele vem como addon, já
rodando em `kube-system`.

Separe as duas coisas:

- **Ingress** = objeto do Kubernetes, as regras declaradas.
- **Traefik** = o programa que lê essas regras e encaminha o tráfego.

É a mesma relação entre um arquivo de configuração e o processo que o lê.

## Ver o dashboard do Traefik

O k3s inicia o Traefik com `--api.dashboard=true` e com o entrypoint `traefik`
na porta `8080` do Pod, **mas não cria o router que expõe a API interna**.
Resultado: `/ping` responde `200`, enquanto `/dashboard/` responde `404`.

### Para que serve

Ver rotas, serviços e middlewares que o Traefik descobriu — ótimo para
confirmar que um Ingress foi lido pelo controller.

### Como expor no laboratório (você escreve)

Crie um `IngressRoute` (CRD do Traefik, já instalado no cluster):

```yaml
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: traefik-dashboard
  namespace: kube-system
spec:
  entryPoints:
    - traefik
  routes:
    - match: PathPrefix(`/api`) || PathPrefix(`/dashboard`)
      kind: Rule
      services:
        - name: api@internal
          kind: TraefikService
```

`api@internal` **não** é um Service do Kubernetes: é o backend interno do
próprio Traefik.

Depois:

```bash
kubectl apply -f ingressroute.yaml
kubectl port-forward -n kube-system deployment/traefik 8080:8080
```

Abra `http://127.0.0.1:8080/dashboard/` — a barra final é obrigatória.

### Quando usar

Somente em laboratório, atrás de `port-forward`. A documentação oficial
recomenda **não** expor a API do Traefik publicamente sem autenticação: ela
revela toda a configuração do proxy. Em produção, use `basicAuth`/OIDC ou
restrinja por IP.

### Port-forward sozinho não basta

`kubectl port-forward ... 8080:8080` só abre o **caminho até a porta** do Pod.
Ele não cria rota **dentro** do Traefik. Sem o `IngressRoute` (ou sem
`api.insecure`), o Traefik responde `404` para `/dashboard/` mesmo com o túnel
aberto. A prova: na mesma porta, `/ping` responde `200` e `/dashboard/`
responde `404`.

Pense em duas camadas: o `port-forward` é o cabo; o `IngressRoute` é a regra
que diz ao Traefik o que fazer com o caminho `/dashboard/`.

### Alternativa (não recomendada aqui)

Adicionar `--api.insecure=true` ao Deployment expõe API e dashboard no
entrypoint `traefik` sem router e sem autenticação. É mais simples, mas mexe
no addon do k3s e abre acesso sem auth.

## Outros Ingress Controllers

| Controller | Observação |
|---|---|
| **Traefik Proxy** | o deste laboratório; leve, dashboard, TLS automático, também suporta Gateway API |
| **HAProxy Ingress** | muito usado em produção, focado em performance e estabilidade |
| **Cilium Ingress** | usa eBPF; comum quando o CNI já é Cilium |
| **Kong Ingress Controller** | voltado a API gateway, com plugins |
| **Contour / Envoy Gateway** | baseados no Envoy; Contour é mais antigo, Envoy Gateway é o caminho da Gateway API |
| **Istio Gateway** | quando você já usa service mesh |
| **AWS Load Balancer Controller / GKE Ingress / Azure AGIC** | controllers dos provedores cloud |
| **F5 NGINX Ingress Controller** | versão comercial mantida pela F5 — **não** é o mesmo projeto abaixo |
| **kubernetes/ingress-nginx** | antigo controller da comunidade — **aposentado** |

### Fato importante em 2026

O projeto comunitário `kubernetes/ingress-nginx` entrou em *best-effort*
até março de 2026 e o repositório foi **arquivado em 24/03/2026**. Não há mais
releases, correções de bug nem patches de segurança. Instalações existentes
continuam funcionando, mas **não se deve iniciar um projeto novo com ele**.

A recomendação oficial é migrar para outra implementação ou, melhor ainda,
para a **Gateway API** (`Gateway` + `HTTPRoute`), que é o sucessor do Ingress.

### Quais são mais usados em produção

Historicamente o `ingress-nginx` dominava. Hoje não há um único líder absoluto:
a escolha depende do contexto. Traefik e HAProxy são opções comuns para
clusters auto-hospedados; Cilium aparece bastante quando o CNI já é Cilium;
em cloud gerenciado, os controllers do próprio provedor são a escolha natural.
A tendência de 2026 é migração para Traefik, HAProxy, Cilium e Gateway API.

Para este portfólio, o Traefik do k3s é uma boa escolha: já vem instalado, é
leve e pelo menos permite demonstrar Ingress sem dependência externa.

## Esqueleto para o laboratório (você escreve)

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: mklearn-api
  namespace: default
spec:
  ingressClassName: traefik
  rules:
    - host: api.mklearn.local
      http:
        paths:
          - path: /api
            pathType: Prefix
            backend:
              service:
                name: mklearn-api
                port:
                  number: 80
```

`pathType: Prefix` casa `/api` e tudo que começa com `/api` — o que já é o
prefixo da rota da API (`/api/v1/health`). O Traefik encaminha o caminho
completo; não precisa de rewrite.

## Como aplicar e validar

```bash
kubectl apply --dry-run=client -f platform/kubernetes/api/ingress.yaml
kubectl apply -f platform/kubernetes/api/ingress.yaml
kubectl get ingress mklearn-api
kubectl describe ingress mklearn-api
```

O `--dry-run=client` valida sintaxe e schema **sem enviar nada ao cluster** —
é a verificação de segurança antes do `apply` de verdade. No `describe`, confira:

- `Address: 192.168.122.201` (o EXTERNAL-IP do Service do Traefik)
- backend `mklearn-api:80` (a porta do **Service**, não a do Pod)
- evento `Sync` sem erro, indicando que o controller leu o objeto

Se o `Address` ficar vazio, o controller não assumiu o Ingress — verifique
`ingressClassName` e os logs:

```bash
kubectl logs -n kube-system deploy/traefik --tail=30
```

## Como testar sem DNS

O host `api.mklearn.local` não existe de verdade. Use `curl` com o header:

```bash
curl -s -H 'Host: api.mklearn.local' http://192.168.122.201/api/v1/health
```

Ou adicione no `/etc/hosts` do notebook (decisão sua — é fora do repositório).

### Resultado observado neste laboratório

```text
NAME          CLASS     HOSTS               ADDRESS           PORTS
mklearn-api   traefik   api.mklearn.local   192.168.122.201   80
```

`curl -s -H 'Host: api.mklearn.local' http://192.168.122.201/api/v1/health`
retornou `{"status":"ok"}`. O `describe` mostrou `Address: 192.168.122.201`
e o `EndpointSlice` confirmou o destino final: `10.42.0.11:8080`.

A cadeia completa verificada foi:

```text
Host: api.mklearn.local  →  Traefik (.201:80)  →  Ingress /api
                         →  Service mklearn-api:80  →  Pod 10.42.0.11:8080
```

## Cuidados

- `pathType` aceita `Exact`, `Prefix` e `ImplementationSpecific`.
- O Traefik do k3s escuta nas portas 80/443 do nó.
- Um único Ingress pode ter várias regras de host — é assim que você coloca
  vários serviços atrás do mesmo IP.
- Ingress é L7: não serve para TCP genérico (SSH, banco). Para isso use
  Service `NodePort`/`LoadBalancer` ou a configuração do controller.
