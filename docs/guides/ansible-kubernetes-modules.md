# Aplicar manifests com módulos Ansible (sem copiar para a VM)

## O módulo

`kubernetes.core.k8s` — da collection `kubernetes.core` (v6.6.0), **não** inclusa
no `ansible-core`.

```yaml
- name: Apply deployment
  kubernetes.core.k8s:
    state: present
    definition: "{{ lookup('file', 'platform/kubernetes/registry/deployment.yaml') | from_yaml }}"
```

O `lookup('file', ...)` roda no **controller**: o manifest não precisa existir na
VM. O parâmetro `definition` recebe o YAML já parseado.

## Formas de passar o manifest

| Forma | Onde o arquivo é lido |
|---|---|
| `src: /caminho/deployment.yml` | filesystem do host que executa o módulo |
| `definition: "{{ lookup('file', ...) \| from_yaml }}"` | controller |
| `template: /caminho/deployment.j2` | controller (renderiza Jinja) |
| `resource_definition: <dict>` | inline, no próprio playbook |

Se o objetivo é **não copiar nada para a VM**, usar `lookup` + `from_yaml` (ou
`template`), não `src`.

## Recursos úteis para este projeto

- `state: present` — cria ou patcha; é idempotente.
- `wait: true` + `wait_timeout: 120` — espera Deployment/DaemonSet/Pod ficarem
  prontos; substitui o `kubectl rollout status`.
- `apply: true` + `server_side_apply: {field_manager: ansible}` — server-side
  apply, equivalente ao `kubectl apply --server-side`.
- Suporta **check mode** (`--check`), ao contrário de `ansible.builtin.command`.
- `kubernetes.core.k8s_info` — consultar objetos; `kubernetes.core.k8s_scale`,
  `k8s_rollback`, `k8s_log` — complementos.

## Pré-requisitos (aumentam o custo)

1. Instalar a collection no controller:

   ```bash
   ansible-galaxy collection install kubernetes.core
   ```

   Em projeto reproduzível, registrar em `requirements.yml` e instalar no
   `make install` — hoje `platform/ansible/pyproject.toml` só declara
   `ansible>=8.7.0`.

2. No host que executa o módulo: `python >= 3.9`, `kubernetes >= 24.2.0`,
   `PyYAML >= 3.11`, `jsonpatch`.

3. Autenticação: `kubeconfig` (padrão `~/.kube/config`) ou `host`/token. Num k3s,
   o arquivo é `/etc/rancher/k3s/k3s.yaml` na VM — para usar o módulo no
   controller é preciso trazer esse arquivo para fora da VM e trocar o `server`
   para o IP reachable.

## Quando usar cada abordagem

- **`kubernetes.core.k8s`** — quando o playbook já tem a collection, as deps
  Python e o kubeconfig no controller; ganha check mode e wait nativos.
- **`copy` + `kubectl apply` na VM** — quando o cluster é k3s local, o `kubectl`
  já está na VM e o projeto quer evitar collection, deps e segredo fora da VM.
  É a opção mais simples para o estado atual do `mklearn`.
