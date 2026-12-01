# `kubectl apply` em diretórios

## Comando

```bash
kubectl apply -f platform/kubernetes/registry/
```

Aplica todos os manifestos que estão **diretamente** dentro da pasta.

## Ressalvas

- **Não é recursivo.** Para incluir subpastas:

  ```bash
  kubectl apply -R -f platform/kubernetes/
  ```

- **Não conte com a ordem.** Kubernetes é declarativo: os controladores
  convergem. Criar o `Service` antes do `Deployment` é tranquilo; criar o
  `Deployment` antes do `PVC` funciona, e o Pod fica `Pending` até o volume
  aparecer.

  Mesmo assim, use prefixos numéricos para deixar a sequência legível:

  ```
  00-pvc.yaml
  10-deployment.yaml
  20-service.yaml
  ```

  O salto de 10 em 10 deixa espaço para inserir arquivos depois.

- **Pasta limpa.** Um arquivo que não seja manifesto (`.env`, README, backup)
  vai tentar ser parseado e pode quebrar o comando.

- **Não é atômico.** Se um arquivo falhar, os anteriores já foram aplicados.
  Por isso, validar depois com `kubectl rollout status` é importante.

## Antes de aplicar

```bash
kubectl apply --dry-run=client -f platform/kubernetes/registry/
```

Faz validação de schema sem mexer no cluster. Pega typos como
`readniessProbe` (campo inexistente) antes do `apply` real.

## Futuro

Quando o projeto crescer, usar Kustomize:

```bash
kubectl apply -k platform/kubernetes/
```

Ele já traz uma ordem clássica de recursos (namespace → CRD → service →
deployment etc.).
