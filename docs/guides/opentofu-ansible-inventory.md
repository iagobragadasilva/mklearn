# Gerar o inventário Ansible com OpenTofu

## Para que serve

Depois que o OpenTofu cria as VMs, ele já sabe IP e nome de cada uma. Em vez de
manter o inventário na mão (ou passar IP fixo no Makefile), o próprio
`tofu apply` escreve o arquivo. O dado nasce uma vez e alimenta as duas
ferramentas.

## Como funciona

O recurso `local_file` (provider `hashicorp/local`) escreve um arquivo local
gerenciado pelo OpenTofu: `apply` cria/atualiza, `destroy` remove. O conteúdo
vem de um `templatefile`.

### 1. Provider

```hcl
# provider.tf
terraform {
  required_providers {
    libvirt = { source = "dmacvicar/libvirt", version = "0.9.9" }
    local   = { source = "hashicorp/local",   version = "~> 2.5" }
  }
}
```

Depois de mexer aqui, rode `tofu init` para atualizar o lock file.

### 2. Template com um único grupo

```hcl
# templates/inventory.ini
[servers]
%{ for vm in values(vms) ~}
${vm.instance_name} ansible_host=${split("/", vm.ip_address)[0]} ansible_user=root
%{ endfor ~}
```

Saída:

```ini
[servers]
cloud ansible_host=192.168.122.200 ansible_user=root
kubernetes ansible_host=192.168.122.201 ansible_user=root
```

Sintaxe usada:

- `values(vms)` transforma o mapa de VMs em lista; o `for` não precisa da chave.
- `split("/", vm.ip_address)[0]` remove o `/24` do IP.
- O `~` absorve a quebra de linha da diretiva, evitando linhas vazias.

Não há campo `role`: grupos por papel (`tools`/`k3s`) foram descartados para
evitar duplicar informação que já existe no `instance_name`.

### 3. Recurso

```hcl
# inventory.tf
resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0600"
  content = templatefile("${path.module}/templates/inventory.ini", {
    vms = var.vms
  })
}
```

## Tarefas específicas por VM

Como as duas máquinas estão no mesmo grupo, a diferenciação pelo nome:

```yaml
- name: Instalar k3s apenas na VM de aplicações
  ansible.builtin.include_role:
    name: k8s_install
  when: inventory_hostname == "kubernetes"
```

 Ou, sem tocar no playbook:

```bash
ansible-playbook --limit cloud setup.yml
```

## Ajustes no Ansible

1. `platform/ansible/inventory.ini` está no `.gitignore` — é artefato gerado.
2. O `ansible.cfg` já aponta para `inventory.ini`, o mesmo nome gerado pelo
   OpenTofu ✅.
3. O `Makefile` ainda passa `-i 'root@192.168.122.200,'`, o que ignora o
   inventário gerado. Remover esse `-i` quando o arquivo estiver no lugar.
4. `setup.yml` mira `hosts: kubernetes` (nome do host), deixando o grupo
   `servers` disponível para tarefas que devem rodar nas duas VMs.

## Quando usar

Sempre que a infra for criada por código e o Ansible precisar dos mesmos
dados. A ordem natural em `make create` já resolve:

```
infra-apply (escreve o inventário) → auto-run (lê o inventário)
```

## Ressalva

`local_file` é um recurso como outro: se alguém apagar o arquivo na mão, o
próximo `tofu plan` vai propor recriá-lo. Não edite o inventário gerado —
mude o `tfvars` e rode `apply`.
