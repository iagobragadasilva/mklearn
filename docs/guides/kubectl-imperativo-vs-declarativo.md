# Formas imperativas no kubectl

## Para que serve

Listar os comandos que **mudam o cluster diretamente**, sem você editar um
YAML. Cada um gera uma requisição `POST`/`PATCH`/`DELETE` na API do Kubernetes.

## Quando usar

Laboratório, debug e ajustes rápidos. No dia a dia com GitOps, prefira o
declarativo (`apply`), porque o estado fica versionado no Git.

## Imperativo vs declarativo

| | Imperativo | Declarativo |
|---|---|---|
| O que você diz | **como** fazer | **o que** quer no fim |
| Exemplo | "mude réplicas para 2" | "este Deployment tem 2 réplicas" |
| Comando | `scale`, `set`, `patch`, `edit` | `apply -f` |
| Versionável | não | sim |
| Risco | drift em relação ao Git | o Git é a fonte da verdade |

## Comandos imperativos que escrevem estado

| Comando | Para que serve | Exemplo no laboratório |
|---|---|---|
| `kubectl run` | cria um **Pod** | `kubectl run debug --image=busybox -- sleep 3600` |
| `kubectl create deployment` | cria um Deployment a partir de flags | `kubectl create deploy teste --image=192.168.122.200:30500/mklearn/api:b287605` |
| `kubectl expose` | cria um Service a partir de Deployment/Pod | `kubectl expose deploy mklearn-api --port=80 --target-port=8080` |
| `kubectl scale` | muda `spec.replicas` | `kubectl scale deploy/mklearn-api --replicas=2` |
| `kubectl set image` | troca imagem | `kubectl set image deploy/mklearn-api mklearn-api=...:TAG` |
| `kubectl set resources` | CPU/memória | `kubectl set resources deploy/mklearn-api --limits=cpu=200m` |
| `kubectl set env` | variáveis de ambiente | `kubectl set env deploy/mklearn-api PORT=8081` |
| `kubectl label` / `kubectl annotate` | metadados | `kubectl label pod <pod> ambiente=lab` |
| `kubectl patch` | mudança cirúrgica em qualquer campo | `kubectl patch deploy/mklearn-api -p '{"spec":{"replicas":2}}'` |
| `kubectl edit` | abre o objeto vivo no `$EDITOR` | `kubectl edit deploy mklearn-api` |
| `kubectl delete` | remove um objeto | `kubectl delete pod <pod>` |
| `kubectl rollout` | undo/restart/pause/resume | `kubectl rollout undo deploy/mklearn-api` |
| `kubectl cordon` / `drain` / `taint` | manobras no nó | `kubectl cordon kubernetes` |

## Comandos que não escrevem estado

`get`, `describe`, `logs`, `top`, `explain`, `api-resources`, `diff`,
`port-forward`. O `port-forward` só abre um túnel; não cria objeto no cluster.

## Armadilhas

1. **`kubectl run` cria Pod, não Deployment.** Pod solto não tem ReplicaSet: se
   morrer, não renasce. Para Deployment use `kubectl create deployment`.
2. **`create` falha se o objeto já existe; `apply` cria ou atualiza.**
3. **`edit` e `patch` não atualizam a anotação
   `kubectl.kubernetes.io/last-applied-configuration`.** Se você editou algo e
   depois roda `apply -f`, o arquivo pode sobrescrever a mudança manual.
4. **Imperativo não é versionado.** O Git não sabe o que você fez no cluster —
   daí o *drift* que o ArgoCD vai detectar depois.

## Exercício

1. Crie um Deployment com `kubectl create deployment`.
2. Expõe com `kubectl expose`.
3. Agora escreva o YAML equivalente e use `kubectl apply -f`.
4. Compare `kubectl get deploy <nome> -o yaml` antes e depois.
