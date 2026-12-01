# Manifestos no Kubernetes: push (Ansible) vs pull (ArgoCD)

## Para que serve

Explicar as duas formas de levar manifests versionados até o cluster e qual
papel cada ferramenta deve ter. O ponto essencial não é a ferramenta, é o
**manifesto viver no repositório e o cluster não ser alterado à mão**.

## Push — Ansible aplica

```bash
cd platform/ansible
uv run ansible-playbook playbooks/setup.yml
```

Ou, direto na VM:

```bash
kubectl apply -f /tmp/mklearn-manifests/deployment.yaml
```

Características:

- quem aplica é uma máquina externa (notebook/runner);
- o estado desejado é empurrado para o cluster no momento da execução;
- simples de entender e ótimo para o **bootstrap**;
- se ninguém executar, nada acontece: não há reconciliação automática;
- drift (alguém mudou o cluster com `kubectl edit`) não é detectado nem corrigido;
- exige credenciais de admin do cluster fora dele.

## Pull — ArgoCD observa o repositório

O cluster roda um controlador que lê o Git e aplica:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: mklearn-api
spec:
  source:
    repoURL: http://192.168.122.200:3000/admin/mklearn.git
    targetRevision: main
    path: apps/api/deploy
  destination:
    server: https://kubernetes.default.svc
    namespace: default
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

Características:

- quem aplica é o próprio cluster, puxando do repositório;
- commit no Git dispara a sincronização;
- `selfHeal` corrige drift; `prune` remove recurso que saiu do Git;
- histórico de quem mudou o quê fica no Git;
- exige uma ferramenta a mais rodando no cluster.

## Quando usar cada um

| Situação | Melhor opção |
|---|---|
| Instalar o próprio ArgoCD, configurar mirror, criar namespaces | Ansible (bootstrap) |
| Aplicar manifestos da aplicação no dia a dia | ArgoCD (pull) |
| Lab pequeno sem GitOps ainda | Ansible (push) é perfeitamente aceitável |
| Corrigir drift sem intervenção humana | ArgoCD |

O padrão recomendado é **híbrido**: Ansible faz o setup único e instala o
ArgoCD; depois o ArgoCD passa a ser o dono dos manifests de aplicação. Assim o
Ansible não precisa ser executado a cada mudança de código.

## Armadilha: ferramentas dentro do cluster

Colocar Gitea e registry como Pods parece mais limpo, mas cria dependência
circular:

- o Gitea guarda o código que o CI usa — se o cluster for recriado, o Gitea e
  seu SQLite voltam do zero antes de o CI conseguir rodar;
- o registry guarda as imagens que os Pods puxam — se ele cair, os deployments
  entram em `ImagePullBackOff`;
- o mirror do containerd aponta para o registry, então o cluster depende de um
  serviço que estaria dentro dele.

Por isso esta decisão já está registrada no ADR 0003: Gitea e registry ficam na
VM `cloud`, separados da VM `kubernetes`. Em ambientes profissionais isso é
comum na forma de SaaS externo ou cluster de gerenciamento separado; a VM
`cloud` é a versão compacta dessa ideia.

## Regra prática

> Manifesto versionado é obrigatório. A ferramenta que aplica é detalhe de
> implementação — e pode mudar de Ansible para ArgoCD sem reescrever os
> manifests.
