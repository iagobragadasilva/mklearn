# Validando manifests no cluster com `--dry-run=server`

## Comando

```bash
kubectl apply -f arquivo.yaml --dry-run=server
```

## Para que serve

Faz o merge com o estado atual do cluster e passa pela **validação do API server**
(schema, campos obrigatórios, valores válidos), mas **não persiste** o objeto.
É diferente de `--dry-run=client`, que só valida localmente e não detecta, por
exemplo, um `nodePort` já reservado ou um `storageClassName` inexistente.

## Quando usar

- Antes de aplicar um manifest novo, sobretudo depois de editar algo que o
  `--syntax-check` do Ansible não pegaria (o mesmo problema do `mirros:`).
- Quando o playbook usa `ansible.builtin.command` para chamar `kubectl` — nesse
  caso o `--check` do Ansible **não executa o comando**, então a validação do
  manifest precisa ser feita separadamente na VM.

## Como interpretar a saída

```
deployment.apps/registry created (server dry run)
service/registry unchanged (server dry run)
persistentvolumeclaim/registry-data created (server dry run)
```

- `created` — objeto ainda não existe;
- `configured` — existe e o patch seria aplicado;
- `unchanged` — já está igual ao manifest.

Em todos os casos o sufixo `(server dry run)` confirma que nada foi gravado.

## Ressalva

`--dry-run=server` não substitui o `kubectl rollout status`: ele valida o objeto,
não garante que o Pod vai ficar `Running` (falta de imagem, PVC pendente, etc.).
