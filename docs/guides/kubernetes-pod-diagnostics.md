# Diagnóstico de Pods no Kubernetes

## Quando usar

Quando um Pod não fica `Running`/`Ready`, reinicia muito ou aparece como
`CrashLoopBackOff`.

## Roteiro

### 1. Ver o sintoma

```bash
kubectl get pods -o wide
```

Exemplo:

```
NAME       READY   STATUS             RESTARTS   AGE
registry   0/1     CrashLoopBackOff   4          2m
```

`RESTARTS` conta as tentativas. **Atenção:** `BackOff` é o tempo de espera
entre reinícios, não é a causa do problema.

### 2. Descobrir a causa

```bash
kubectl describe pod <nome-do-pod>
```

Olhar duas seções:

- `Last State` — mostra `Terminated`, `Exit Code` e `Reason`.
- `Events` — no fim da saída. É aqui que aparece, por exemplo:

```
Warning  Unhealthy  Liveness probe failed: HTTP probe failed with statuscode: 404
Warning  BackOff     Back-off restarting failed container
```

No nosso caso, um `path: /v2v` errado na liveness probe gera exatamente esse
`404` e derruba o Pod para sempre.

### 3. Ler os logs da instância que morreu

```bash
kubectl logs <nome-do-pod>
kubectl logs <nome-do-pod> --previous
```

O `--previous` traz os logs da **tentativa anterior**. Sem ele, você pode estar
olhando só o container atual, que talvez ainda não tenha produzido nada.

### 4. Eventos do cluster

```bash
kubectl get events --sort-by=.lastTimestamp
kubectl get events --field-selector involvedObject.name=<nome-do-pod>
```

Útil para ver a ordem temporal do que aconteceu. O `kubectl describe` já mostra
os eventos daquele objeto, mas o `get events` é cluster-wide.

## Resumo mental

```
get pods        → viu CrashLoopBackOff?
describe pod    → Last State + Events (aqui está o "por quê")
logs --previous → o que o app disse antes de morrer
```
