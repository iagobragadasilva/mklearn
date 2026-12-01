# Docker → kubectl: comandos SEMELHANTES, não idênticos

## Para que serve

Aproveitar o que você já sabe de Docker para aprender `kubectl`. A lógica de
imagem, contêiner, porta, volume e rede é transferível; o que muda é o modelo
mental.

## Quando usar

Ao começar com `kubectl`, ou quando um comando novo parecer estranho. Pergunte:
"qual seria o equivalente mais próximo no Docker?" — e depois verifique onde a
analogia quebra.

## Mapa de analogias

| Docker | kubectl | Por que é semelhante | Onde difere |
|---|---|---|---|
| `docker ps` | `kubectl get pods` | lista contêineres em execução | lista Pods (grupos de contêineres), não contêineres soltos |
| `docker logs <c>` | `kubectl logs <pod>` | lê stdout/stderr | o alvo é o Pod; `-l` seleciona por label |
| `docker exec -it <c> sh` | `kubectl exec -it <pod> -- sh` | entra no contêiner | o `--` separa o comando do `kubectl` |
| `docker inspect <c>` | `kubectl describe pod <pod>` | mostra detalhes e estado | `describe` inclui eventos do cluster |
| `docker stats` | `kubectl top pod` | mostra CPU/memória | depende do `metrics-server` instalado |
| `docker stop <c>` | `kubectl scale deploy/... --replicas=0` | desliga | não existe `kubectl stop`; você muda o estado desejado |
| `docker restart <c>` | `kubectl delete pod <pod>` | "reinicia" | você mata o Pod; o ReplicaSet recria outro |
| `docker-compose up -d` | `kubectl apply -f ...` | sobe a partir de um arquivo declarativo | Compose é local; Kubernetes é cluster com controladores |
| `docker network create` | (Service/Ingress) | resolve comunicação | Service é IP virtual estável + balanceamento, não uma rede |
| `docker volume create` | PVC + PV | guarda dados | o PV está ligado ao nó (aqui: `local-path`) |
| `docker build` + `docker push` | ( não existe no kubectl ) | gera imagem | isso é papel do CI e do registry |
| `docker images` | ( não existe `kubectl get images` ) | lista imagens | quem guarda imagens é o registry; o kubelet puxa |

## A diferença fundamental

Com Docker você **opera objetos** num daemon local:

```text
docker run → docker stop → docker rm
```

Com Kubernetes você **declara um estado desejado** e controladores convergem
até ele:

```text
apply → Deployment → ReplicaSet → Pod
        (Observe)   (Recria)     (Executa)
```

Por isso não existe `kubectl restart`: você não "manda reiniciar", você muda
o estado (ou deleta o Pod e deixa o controlador agir).

## Exercício de tradução

Para cada comando Docker, escreva o equivalente em `kubectl`:

1. `docker ps`
2. `docker logs -f <container>`
3. `docker exec -it <container> sh`
4. `docker inspect <container>`
5. `docker restart <container>`

Depois compare com a tabela acima e com
`kubectl api-resources` / `kubectl explain`.
