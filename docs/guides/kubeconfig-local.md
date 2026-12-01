# Usando o kubeconfig do k3s na máquina local

## Objetivo

Rodar `kubectl` do host sem precisar de `ssh root@... kubectl ...` para tudo.

## Cuidados

1. **Trocar o endereço do servidor.** O arquivo gerado pelo k3s vem com:

   ```yaml
   server: https://127.0.0.1:6443
   ```

   Na sua máquina, mude para:

   ```yaml
   server: https://192.168.122.201:6443
   ```

   O `192.168.122.200` é a VM `cloud` (Gitea/registry); o API server do k3s
   está na VM `kubernetes`, `.201`.

2. **Não sobrescrever o kubeconfig default.** Use a variável `KUBECONFIG`:

   ```bash
   KUBECONFIG=~/.kube/k3s-mklearn.yaml kubectl get nodes
   ```

   Ou exporte no shell. Isso evita misturar contextos de clusters.

3. **Tratar como segredo.** O arquivo contém certificado e chave de cliente.
   Guardar fora do repositório. O `.gitignore` cobre `kubeconfig` e
   `*.kubeconfig`, mas não um `k3s.yaml` solto dentro do repo.

## Comando prático (copiar do k3s)

```bash
ssh root@192.168.122.201 'cat /etc/rancher/k3s/k3s.yaml' \
  | sed 's|server: https://127.0.0.1:6443|server: https://192.168.122.201:6443|' \
  > ~/.kube/k3s-mklearn.yaml
chmod 600 ~/.kube/k3s-mklearn.yaml
export KUBECONFIG=~/.kube/k3s-mklearn.yaml
kubectl get nodes
```

O arquivo contém certificado e chave do cluster: nunca entre no repositório.

## Automação

O Ansible é usado apenas no setup (instalar k3s e configurar o mirror). Os
manifests da aplicação estão sendo escritos e aplicados manualmente nesta fase
de laboratório; quando essa etapa estiver estável, o ArgoCD passa a ser o dono
deles (ADR 0007).
