# Instalar Docker pelo apt do Ubuntu com Ansible

## Para que serve

Deixar a VM de ferramentas (`cloud`) com Docker Engine, Buildx e o plugin de
Compose prontos para o `make create` subir Gitea e registry via Docker Compose.

## Decisão

Usar os pacotes dos próprios repositórios do Ubuntu 24.04, sem adicionar repo
de terceiros, chave GPG ou `apt-key`. Na VM recém-criada, `apt-cache policy`
mostrava:

| Pacote | Versão candidata | Origem |
|---|---|---|
| `docker.io` | 29.1.3 | `noble-updates` / `noble-security` |
| `docker-compose-v2` | 2.40.3 | `noble-updates` |
| `docker-buildx` | 0.30.1 | `noble-updates` |

As versões podem mudar com o tempo; a role não deve fixá-las.

## Módulos usados

```yaml
- name: Instalar Docker e plugins
  ansible.builtin.apt:
    name:
      - docker.io
      - docker-compose-v2
      - docker-buildx
    state: present
    update_cache: true

- name: Habilitar e iniciar o Docker
  ansible.builtin.service:
    name: docker
    enabled: true
    state: started
```

| Módulo | Para que serve | Quando usar |
|---|---|---|
| `ansible.builtin.apt` | instala os três pacotes e atualiza o índice uma vez | primeiro |
| `ansible.builtin.service` | garante `enabled` e `started` na reinicialização | depois do apt |

Não há tarefa de chave GPG nem de `apt_repository`: isso só é necessário no
repo oficial da Docker.

## Idempotência

- `apt` com `state: present` não reinstala o que já está instalado.
- `update_cache: true` atualiza o índice apenas nesta tarefa — evite repetir em
  outras tarefas do mesmo play.
- `service` com `enabled: true` e `state: started` não reinicia um serviço já
  ativo.

## Conflito com `unattended-upgrades`

Imagens Ubuntu atualizam pacotes sozinhas no primeiro boot. Enquanto o
`apt-get dist-upgrade` delas está ativo, o módulo `apt` falha com:

```text
E: Could not get lock /var/lib/dpkg/lock-frontend. It is held by process ...
```

O módulo `ansible.builtin.apt` tem `lock_timeout` (padrão: **60 segundos**) que
espera pelo lock. Em VM recém-criada, aumente para cobrir o upgrade inicial:

```yaml
- name: Instalar Docker e plugins
  ansible.builtin.apt:
    name: [docker.io, docker-compose-v2, docker-buildx]
    state: present
    update_cache: true
    lock_timeout: 600
```

Para diagnosticar sem alterar nada:

```bash
ssh root@192.168.122.200 'fuser -v /var/lib/dpkg/lock-frontend; systemctl is-active unattended-upgrades apt-daily.timer apt-daily-upgrade.timer'
```

Não mate o `apt-get` dele: interromper um `dist-upgrade` pode deixar o dpkg em
estado inconsistente. Para saber quando terminou:

```bash
ssh root@192.168.122.200 'tail -20 /var/log/apt/history.log'
```

Procure o `End-Date` do `dist-upgrade`. Depois disso, rode `make auto-run` de
novo.

## Validação

```bash
cd platform/ansible
uv run ansible-playbook --syntax-check playbooks/setup.yml
uv run ansible-playbook --list-hosts playbooks/setup.yml --limit cloud
```

**Não use `--check` neste play.** O módulo `apt` simula a instalação, mas o
`service` tenta consultar um serviço que ainda não existe e falha com
`Could not find the requested service docker: host`. O resultado do `--check`
aqui é falso negativo.

Depois da execução real:

```bash
uv run ansible cloud -m ansible.builtin.command -a 'docker version'
uv run ansible cloud -m ansible.builtin.command -a 'docker compose version'
uv run ansible cloud -m ansible.builtin.command -a 'docker buildx version'
```

## Ressalva sobre nomes

No Ubuntu o plugin de Compose se chama `docker-compose-v2` (pacote) e o de
Buildx se chama `docker-buildx`. No repo oficial seriam
`docker-compose-plugin` e `docker-buildx-plugin`. Em ambos, os comandos são
`docker compose` e `docker buildx` (com espaço). O pacote antigo
`docker-compose` v1 não deve ser instalado.

## Alternativa não adotada

O repo oficial (`download.docker.com`) com `docker-ce`, `docker-ce-cli`,
`containerd.io`, `docker-buildx-plugin` e `docker-compose-plugin` exige
`ca-certificates`, `curl`, `/etc/apt/keyrings`, download de chave GPG e um
`apt_repository`. Foi preterido neste momento para manter menos etapas e menos
dependência externa. Ver ADR 0004.
