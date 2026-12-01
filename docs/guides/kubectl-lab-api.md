# Laboratório de kubectl com a API mklearn

## Objetivo

Aprender Kubernetes na prática, provisionando a API Go no k3s com comandos
`kubectl`, antes de automatizar com ArgoCD. A imagem já está no registry:

```text
192.168.122.200:30500/mklearn/api:b287605
```

## Pré-requisito: acesso ao cluster

```bash
ssh root@192.168.122.201 'cat /etc/rancher/k3s/k3s.yaml' \
  | sed 's|server: https://127.0.0.1:6443|server: https://192.168.122.201:6443|' \
  > ~/.kube/k3s-mklearn.yaml
chmod 600 ~/.kube/k3s-mklearn.yaml
export KUBECONFIG=~/.kube/k3s-mklearn.yaml
```

Use `KUBECONFIG` em cada comando, ou exporte no shell. Nunca sobrescreva
`~/.kube/config`.

## Fase 0 — limpeza

Os manifests antigos de `platform/kubernetes/registry/` são órfãos: o registry
agora roda na VM `cloud`. Remover:

```bash
git rm platform/kubernetes/registry/*.yaml
```

Novos manifests da aplicação ficam em `platform/kubernetes/api/`.

## Fase 1 — reconhecimento

| Comando | Para que serve | Quando usar |
|---|---|---|
| `kubectl get nodes -o wide` | ver nós, IP, versão, runtime | ao checar se o cluster está saudável |
| `kubectl get pods -A` | listar pods de todos os namespaces | primeiro diagnóstico |
| `kubectl get ns` | listar namespaces | antes de criar o seu |
| `kubectl api-resources` | descobrir kinds e seus nomes curtos | quando não lembrar se é `deploy` ou `deployment` |
| `kubectl explain deployment.spec` | documentação do campo | antes de escrever um manifest |
| `kubectl describe node kubernetes` | detalhes e eventos do nó | quando um pod não agenda |

## Fase 2 — Namespace e Deployment

Crie `platform/kubernetes/api/namespace.yaml` e
`platform/kubernetes/api/deployment.yaml`. Estrutura mínima de todo manifest:

```yaml
apiVersion: apps/v1     # qual API do cluster interpreta o objeto
kind: Deployment        # tipo do objeto
metadata:               # nome, labels, namespace
  name: mklearn-api
spec:                   # estado desejado
  replicas: 1
  selector:             # como o Deployment encontra seus Pods
    matchLabels:
      app: mklearn-api
  template:             # "receita" do Pod
    metadata:
      labels:
        app: mklearn-api   # precisa casar com selector.matchLabels
    spec:
      containers:
        - name: api
          image: 192.168.122.200:30500/mklearn/api:b287605
          ports:
            - containerPort: 8080
```

Aplicar e conferir:

```bash
# valida sem enviar nada ao cluster
kubectl apply --dry-run=client -f platform/kubernetes/api/deployment.yaml

kubectl apply -f platform/kubernetes/api/deployment.yaml
kubectl get deployments
kubectl get rs -l app=mklearn-api
kubectl get pods -l app=mklearn-api
kubectl describe deployment mklearn-api
```

`--dry-run=client` usa o schema embutido no `kubectl`: pega erro de digitação
em campo antes de criar objeto. O `get rs` mostra o ReplicaSet intermediário
entre o Deployment e os Pods.

`apply` é declarativo: você descreve o estado desejado e o Kubernetes converte
o estado atual até ele.

## Fase 3 — confirmar o pull da imagem

```bash
kubectl describe pod <pod> | grep -A8 Events
```

 procure por `Pulling` / `Pulled` e pelo endereço do registry. Se falhar, as
 causas costumam ser: tag errada, mirror ausente em
 `/etc/rancher/k3s/registries.yaml`, ou registry fora do ar.

## Fase 4 — Service e acesso

Service `ClusterIP` expõe o Deployment dentro do cluster. Para testar do
notebook sem Ingress:

```bash
kubectl port-forward deployment/mklearn-api 8080:8080
# em outro terminal
curl localhost:8080/api/v1/health
```

`port-forward` é túnel de debug, não é forma de publicar em produção.

## Entendendo `port` vs `targetPort`

```yaml
spec:
  selector:
    app: mklearn-api
  ports:
    - name: http
      port: 80
      targetPort: http
```

| Campo | O que é | Analogia |
|---|---|---|
| `port` | porta aberta no **ClusterIP** do Service | " porta da fachada" |
| `targetPort` | porta dentro do **Pod** | "porta do apartamento" |
| `protocol` | TCP por padrão | — |

`targetPort` aceita número (`8080`) ou o nome dado em `containerPort.name`
(`http`). Usar o nome é mais resistente a mudanças de porta.

O Service ganha um IP virtual estável e um DNS:

```text
mklearn-api.default.svc.cluster.local
```

O `selector` precisa casar com as labels dos Pods — o mesmo `app: mklearn-api`
do Deployment.

Para conferir se o Service encontrou os Pods:

```bash
kubectl get svc mklearn-api
kubectl get endpoints mklearn-api
kubectl describe svc mklearn-api
```

O bloco `Endpoints` deve listar `IP:8080` dos Pods. Se estiver vazio, o
`selector` não casou.

O aviso `v1 Endpoints is deprecated in v1.33+; use EndpointSlice` é esperado
no k3s 1.37: é o `kubectl` avisando que o objeto antigo foi substituído. Para
ver o equivalente moderno:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=mklearn-api
```

Não é erro — o Service continua funcionando normalmente.

## Fase 5 — probes e recursos

- `readinessProbe`: só envia tráfego quando o Pod está pronto.
- `livenessProbe`: reinicia o Pod se ele travar.
- `resources.requests`: reserva mínima para agendamento.
- `resources.limits`: teto de CPU/memória.

As duas probes podem apontar para `/api/v1/health` na porta `http`.

## Fase 6 — observar, quebrar, consertar

| Comando | Para que serve | Quando usar |
|---|---|---|
| `kubectl logs <pod> -f` | acompanhar logs | após subir ou ao investigar erro |
| `kubectl exec -it <pod> -- sh` | Entrar no contêiner | inspecionar filesystem/variáveis |
| `kubectl get events --sort-by=.lastTimestamp` | eventos do cluster | quando algo não acontece |
| `kubectl delete pod <pod>` | matar um Pod | provar que o Deployment recria |
| `kubectl scale deployment mklearn-api --replicas=2` | mudar réplicas | testar escalabilidade |
| `kubectl rollout status deployment/mklearn-api` | esperar o rollout | após `apply` ou `set image` |
| `kubectl set image deployment/mklearn-api api=...:TAG` | trocar imagem | testar nova tag |
| `kubectl rollout undo deployment/mklearn-api` | voltar versão anterior | quando a nova imagem falha |
| `kubectl describe pod <pod>` | detalhes + eventos | diagnóstico principal |

Para não digitar o nome do Pod na mão:

```bash
POD=$(kubectl get pods -l app=mklearn-api -o jsonpath='{.items[0].metadata.name}')
kubectl logs "$POD" --tail=20
kubectl exec -it "$POD" -- sh
```

`kubectl logs -l app=mklearn-api` também funciona e pega todos os Pods que
casam com o label — útil quando há mais de uma réplica.

Para provar **quem** recria o Pod após um `delete`:

```bash
kubectl describe rs -l app=mklearn-api | tail -20
```

Os eventos do ReplicaSet mostram `Created pod: mklearn-api-...`. O Deployment
declara o desejo; o ReplicaSet executa a reconciliação.

## Como funciona `kubectl scale`

### Para que serve

Mudar o campo `spec.replicas` de um controlador sem editar o YAML.

### Quando usar

Ajuste rápido, teste de resiliência, ou "desligar" com `--replicas=0`. Para
mudança permanente, prefira editar o manifest e rodar `kubectl apply`.

```bash
kubectl scale deployment/mklearn-api --replicas=2
kubectl scale deployment/mklearn-api --replicas=0
```

### O que acontece por dentro

1. `kubectl` faz um **PATCH** no campo `/spec/replicas` via API server.
2. O API server grava o novo estado no `etcd`.
3. O **Deployment controller** vê `replicas: 2` e atualiza o ReplicaSet.
4. O **ReplicaSet controller** compara desejado (2) com atual (1) e cria 1 Pod.
5. O **scheduler** escolhe o nó; o **kubelet** inicia o contêiner.

`kubectl scale` **não cria Pod diretamente** — ele só muda o número desejado.
Quem cria é o controlador.

### Verificar

```bash
kubectl get deploy mklearn-api -o jsonpath='{.spec.replicas}'
kubectl get rs -l app=mklearn-api
```

### Cuidados

- É **imperativo**: muda o cluster, não o arquivo. O YAML continua com
  `replicas: 1` — isso é *drift*.
- Funciona em Deployment, ReplicaSet, StatefulSet e ReplicationController.
  **Não** funciona em Pod solto (Pod não tem `spec.replicas`).
- `--current-replicas=N` só escala se o valor atual for `N` (evita competir com
  outro `scale` simultâneo).
- Se existir um `HorizontalPodAutoscaler`, ele pode sobrescrever seu `scale`.
  Aqui não existe HPA.

### O que `scale` NÃO faz

Ele só muda a **quantidade** de Pods (escala horizontal). Não mexe em
CPU/memória, imagem, variáveis de ambiente nem probes.

| Objetivo | Comando |
|---|---|
| mais/menos Pods | `kubectl scale deployment/mklearn-api --replicas=N` |
| CPU/memória | `kubectl set resources deployment/mklearn-api --requests=cpu=100m --limits=cpu=500m` |
| trocar imagem | `kubectl set image deployment/mklearn-api mklearn-api=...:TAG` |
| réplicas automáticas por métrica | `kubectl autoscale deployment/mklearn-api --min=1 --max=5 --cpu-percent=70` (cria HPA) |

## Parar todos os Pods do Deployment

`kubectl delete pods -l app=mklearn-api` **não resolve**: o ReplicaSet recria
(foi o que você viu no Passo D). Para parar de verdade, aja no controlador.

```bash
# 1. "desligar": mantém Deployment e ReplicaSet, mata os Pods
kubectl scale deployment/mklearn-api --replicas=0

# 2. "remover": apaga Deployment → ReplicaSet → Pods por cascata
kubectl delete -f platform/kubernetes/api/deployment.yaml
# equivalente: kubectl delete deployment mklearn-api
```

| Forma | O que fica | Como voltar | Analogia Docker |
|---|---|---|---|
| `scale --replicas=0` | Deployment + ReplicaSet | `scale --replicas=1` | `docker stop` |
| `delete -f` | nada | `apply -f` | `docker rm` |

Atenção: se você usar `scale --replicas=0` e depois rodar `kubectl apply -f`,
o arquivo manda `replicas: 1` e os Pods voltam. O manifest é a fonte da
verdade — esse é o conceito de *drift* que o ArgoCD vai vigiar depois.

## Fase 7 — Ingress (opcional)

O k3s já vem com Traefik. Um `Ingress` mapeia host/caminho para o Service.
Só faça depois que `kubectl get deploy -n kube-system traefik` estiver `1/1`.

## Fase 8 — GitOps (depois)

Quando os manifests estiverem estáveis, o ArgoCD passa a lê-los do Gitea e
mantém o cluster sincronizado. Até lá, `kubectl apply` é a ferramenta de
deploy — e o `diff` entre o que está no Git e o que está no cluster é manual.

## Armadilhas encontradas na prática

Durante a escrita do primeiro Deployment apareceram dois erros típicos:

1. **Porta do registry trocada pela do Gitea.** `192.168.122.200:3000` é o
   Gitea; o registry está em `192.168.122.200:30500`. O endereço errado até
   responde, mas não é um registry — o resultado é `ErrImagePull`.
2. **`containerPort` diferente da porta real da aplicação.** A API escuta em
   `8080` (default de `PORT`). Colocar `80` não quebra o contêiner sozinho,
   porque `containerPort` é documental, mas um Service com `targetPort: http`
   vai encaminhar tráfego para a porta errada.
3. **Confundir `name:` de label com `name:` de campo estrutural.** Em um
   Deployment, `metadata.name`, `containers[].name` e `ports[].name` são nomes
   de objetos/campos — não se trocam. Já `metadata.labels.name`,
   `selector.matchLabels.name` e `template.metadata.labels.name` são chaves de
   label: troque os três juntos para `app` se adotar essa convenção. Mudando só
   o `selector`, o ReplicaSet não adota os Pods.

Use `curl` para confirmar a tag antes de escrever o manifest:
`docs/guides/registry-inspect.md`.

## Entendendo `POD=$(kubectl get pods ... -o jsonpath=...)`

```bash
POD=$(kubectl get pods -l app=mklearn-api -o jsonpath='{.items[0].metadata.name}')
```

| Parte | O que faz |
|---|---|
| `POD=...` | cria uma variável de shell |
| `$( ... )` | *command substitution*: executa o comando e usa a saída como valor |
| `kubectl get pods` | consulta a API e lista Pods |
| `-l app=mklearn-api` | filtra só os Pods com essa label |
| `-o jsonpath=...` | troca a saída de tabela por um campo extraído do JSON |
| `.items` | o retorno da API é um `PodList`; os Pods estão em `items` |
| `[0]` | primeiro item da lista |
| `.metadata.name` | campo `name` dentro de `metadata` |
| `'` (aspas simples) | impedem que o shell interprete `{`, `$` e `.` |

Para ver a estrutura bruta:

```bash
kubectl get pods -l app=mklearn-api -o json | head -40
```

Alternativas mais simples, quando não precisa do nome puro:

```bash
kubectl get pods -l app=mklearn-api -o name
kubectl get pods -l app=mklearn-api --no-headers -o custom-columns=NAME:.metadata.name
```

Use `jsonpath` quando o nome vai alimentar outro comando; use `-o name` ou
tabela quando é só para ler.

### Comparando com `jq`

A analogia com `jq` é boa, mas o `jsonpath` do `kubectl` é mais limitado:

| Objetivo | `jq` | `kubectl` |
|---|---|---|
| nome do primeiro Pod | `jq -r '.items[0].metadata.name'` | `-o jsonpath='{.items[0].metadata.name}'` |
| nomes de todos | `jq -r '.items[].metadata.name'` | `-o jsonpath='{.items[*].metadata.name}'` |
| filtrar por campo | `jq -r '.items[] | select(.status.phase=="Running")...'` | `-o jsonpath='{.items[?(@.status.phase=="Running")].metadata.name}'` |

Diferenças importantes:

- `jsonpath` usa `{...}` e vem depois de `-o jsonpath=`; `jq` recebe o JSON via pipe.
- `jsonpath` não tem pipes nem funções do `jq`.
- `jsonpath` **não quebra linha no fim**. Para isso, inclua `{"\n"}`:

  ```bash
  kubectl get pods -l app=mklearn-api \
    -o jsonpath='{.items[*].metadata.name}{"\n"}'
  ```

- Outra opção do `-o` é `custom-columns`:

  ```bash
  kubectl get pods -l app=mklearn-api \
    -o custom-columns=NAME:.metadata.name,IP:.status.podIP
  ```

## Diagnóstico: "Couldn't get current server API group list"

Se `kubectl logs`/`get` responder:

```text
memcache.go:381] "Couldn't get current server API group list"
err="the server could not find the requested resource"
error from server (NotFound): ... in namespace "default"
```

o `kubectl` **não está falando com o k3s**. Causa comum: `~/.kube/config`
existe, mas está vazio (`apiVersion: v1` / `kind: Config` só), e o
`KUBECONFIG` não foi exportado no shell atual.

Diagnóstico:

```bash
echo "$KUBECONFIG"
kubectl config current-context
kubectl config view --minify | grep server
```

Correção:

```bash
export KUBECONFIG=~/.kube/k3s-mklearn.yaml
kubectl config view --minify | grep server   # deve mostrar 192.168.122.201:6443
```

O erro não tem nada a ver com o Deployment — é o cliente apontando para o
servidor errado.

## Regras de ouro

1. `selector.matchLabels` tem que casar com `template.metadata.labels`.
2. Deployment gere ReplicaSet; ReplicaSet gere Pod. Você não cria Pods soltos.
3. Service seleciona Pods por label — não por nome.
4. `describe` antes de `delete`.
5. `kubectl explain` antes de chutar um campo.
