# `kubectl rollout`: o que é e quando usar

## Comandos

```bash
# Esperar o Deployment convergir para o estado desejado
kubectl rollout status deployment/registry --timeout=120s

# Ver revisões (histórico de mudanças do template de Pod)
kubectl rollout history deployment/registry

# Voltar para a revisão anterior
kubectl rollout undo deployment/registry
```

## Para que serve

`kubectl apply` **envia o objeto desejado ao API server**. Ele não espera a
imagem ser puxada, o container iniciar nem os probes passarem. O `rollout
status` faz exatamente essa espera: ele acompanha o Deployment até todos os
Pods novos estarem `Ready` e os antigos terem sido removidos.

- sai com código `0` e `successfully rolled out` quando convergiu;
- sai com erro se o `--timeout` expirar — o que é ótimo para automação,
  porquefalha o playbook em vez de seguir com o cluster quebrado.

## Quando usar

- Depois de `kubectl apply` num playbook, antes de considerar o deploy pronto.
- Depois de trocar a tag de uma imagem: é o que garante que os Pods novos
  subiram antes de você seguir para o próximo passo.
- Antes de um teste que depende do serviço estar respondendo.

## O que é um rollout

Um Deployment não troca Pods "de uma vez". Ele cria um **ReplicaSet novo**,
sobe Pods com o novo template, espera ficarem prontos e só então derruba os
Pods do ReplicaSet antigo. Por padrão, no máximo 25% dos Pods ficam
indisponíveis e no máximo 25% são criados acima do desejado durante a
transição (`maxUnavailable` / `maxSurge`). Para 1 réplica, isso significa
"cria o novo, espera, remove o antigo".

Cada mudança no `spec.template` gera uma nova **revisão** — é o que o
`rollout history` mostra. Daí o `rollout undo` funcionar sem você guardar o YAML
antigo.

## No Ansible

```yaml
- name: Wait for registry rollout
  ansible.builtin.command:
    cmd: kubectl rollout status deployment/registry --timeout=120s
  changed_when: false
```

O `changed_when: false` é correto aqui: a task só espera, não muda nada.

## Diferença de `kubectl get`

`get` é uma foto instantânea do estado atual. `rollout status` é uma espera
ativa até o estado desejado ser atingido — é a diferença entre "olha, está
pronto" e "espere até estar pronto, e me avise se não ficar".

## No mklearn

No papel atual do `k8s_manifests`, o `kubectl apply` termina sem esperar. Como o
registry sobe rápido, parece funcionar — mas num rebuild o `make create` pode
terminar antes do Pod ficar `Ready`. Adicionar o `rollout status` fecha essa
corrida.
