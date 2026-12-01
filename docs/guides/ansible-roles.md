# Estrutura de roles do Ansible

## Por que roles

Roles transformam um playbook único em unidades reutilizáveis, com
responsabilidade clara. É o padrão usado em projetos profissionais e em
coleções publicadas no Ansible Galaxy.

## Estrutura padrão

```
roles/<nome>/
├── defaults/main.yml   # variáveis com menor precedência (sobrescrevíveis)
├── vars/main.yml       # variáveis internas do role (maior precedência)
├── tasks/main.yml      # o que o role faz
├── handlers/main.yml   # ações disparadas por `notify`
├── templates/          # arquivos .j2 renderizados pelo módulo template
├── files/              # arquivos copiados sem renderização
├── meta/main.yml       # dependências e metadados
└── README.md           # documentação do role
```

Nem todo role precisa de todos os diretórios. Crie só os que usa.

## Roles planejados para o mklearn

| Role | Responsabilidade |
|---|---|
| `k8s_install` | Baixar o script, instalar e habilitar o k3s |
| `registry_mirror` | Escrever `registries.yaml` e reiniciar o k3s quando mudar |
| `k8s_manifests` | Copiar e aplicar os manifests no cluster |

O playbook `setup.yml` virou apenas `pre_tasks` + lista de roles. As três
roles são executadas nessa ordem, então o registry é instalado depois do mirror
e dos manifests.

## Ordem de execução dentro do play

Num play com `roles` e `tasks`, os **roles executam primeiro**, mesmo que você
escreva `tasks` antes no YAML. Para rodar algo antes dos roles, use
`pre_tasks`:

```yaml
- name: Install and configure k3s
  hosts: all
  become: true
  gather_facts: false

  pre_tasks:
    - name: Wait for connection
      ansible.builtin.wait_for_connection:
        delay: 5
        timeout: 300

    - name: Collect facts
      ansible.builtin.setup:

  roles:
    - k8s_install
    - registry_mirror
    - k8s_manifests
```

Isso garante que a VM esteja alcançável antes de qualquer role tentar agir.

## Handlers

Handlers disparados por `notify` executam **no fim do play**, depois de todos
os roles — e apenas uma vez, mesmo que várias tasks notifiquem o mesmo handler.
É o lugar correto para reiniciar um serviço: você evita reinícios repetidos e
também evita reiniciar no meio de uma configuração incompleta.

## Variáveis de role

Valores que o usuário pode sobrescrever ficam em `defaults/main.yml`:
(menor precedência). Valores internos, que não devem mudar, ficam em
`vars/main.yml` (maior precedência).

Exemplo para o mirror do registry:

```yaml
# roles/registry_mirror/defaults/main.yml
registry_host: 192.168.122.200
registry_port: 30500
```

E o template usa essas variáveis em vez de IP fixo:

```yaml
mirrors:
  '{{ registry_host }}:{{ registry_port }}':
    endpoint:
      - 'http://{{ registry_host }}:{{ registry_port }}'
```

## Arquivos de origem fora da role

Por padrão, `copy: src: arquivo.yaml` dentro de uma role procura em
`roles/<nome>/files/`. Os manifests do mklearn ficam em
`platform/kubernetes/registry/`, fora da role. Três alternativas:

1. **Variável centralizada (recomendada)** — esconde o `../..` num único lugar:

   ```yaml
   # roles/k8s_manifests/defaults/main.yml
   manifests_src: "{{ playbook_dir }}/../../kubernetes/registry"
   manifests_dest: "/tmp/mklearn-manifests"
   ```

   ```yaml
   # roles/k8s_manifests/tasks/main.yml
   ansible.builtin.copy:
     src: "{{ manifests_src }}/{{ item }}"
     dest: "{{ manifests_dest }}/{{ item }}"
   loop: [pvc.yaml, deployment.yaml, service.yaml]
   ```

   A role continua reutilizável: quem a chama pode sobrescrever `manifests_dir`.

2. **Symlink** `roles/k8s_manifests/files` → `platform/kubernetes/registry`.
   As tasks ficam com `src: "{{ item }}"` e não contêm `..`. Cuidado: o Git
   versiona o link, não o destino, e isso é menos portátil em Windows.

3. **Duplicar em `files/`** — simples, mas cria duas fontes de verdade e exige
   sincronização manual. Evitar.

## Convenções

- Nomes em `snake_case`, curtos e com substantivo: `registry_mirror`.
- Um role = uma responsabilidade. Se você escrever "e também...", é hora de
  criar outro role.
- `defaults/main.yml` é onde ficam valores que o usuário pode sobrescrever;
  `vars/main.yml` é para valores internos que não devem mudar.
- Handlers só rodam quando uma task com `notify` **realmente muda** algo.

## Testando idempotência

Rodar o playbook duas vezes é o teste mais simples de idempotência:

```bash
uv run ansible-playbook -i 'root@192.168.122.200,' playbooks/setup.yml
uv run ansible-playbook -i 'root@192.168.122.200,' playbooks/setup.yml
```

Na segunda execução, o resumo deve mostrar `changed=0`. Se algo continua
`changed`, aquela task não é idempotente — é um bug de automação.

Antes de rodar de verdade, validar sem mexer na VM:

```bash
uv run ansible-playbook -i 'root@192.168.122.200,' --syntax-check playbooks/setup.yml
```

## Configuração existente

O `ansible.cfg` já define:

```ini
roles_path = roles
inventory = inventory
```

O `roles_path` já está correto. O `inventory` ainda não existe — hoje o
Makefile passa o host inline com `-i 'root@192.168.122.200,'`. Isso pode ser
migrado para um arquivo de inventário depois.
