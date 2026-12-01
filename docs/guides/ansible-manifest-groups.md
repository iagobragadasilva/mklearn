# Estruturas para agrupar manifests no Ansible

## Opção mais simples: copiar a árvore inteira

Não precisa de lista nem de dicionário. O módulo `copy` com `/` no fim do
`src` copia o **conteúdo** da pasta, recriando as subpastas:

```yaml
# defaults/main.yml
manifests_src: "{{ playbook_dir }}/../../kubernetes"
manifests_dest: /tmp/mklearn-manifests
```

```yaml
- name: Copy manifests tree
  ansible.builtin.copy:
    src: "{{ manifests_src }}/"
    dest: "{{ manifests_dest }}"
    mode: '0644'
    directory_mode: '0755'

- name: Apply all manifests
  ansible.builtin.command:
    cmd: "kubectl apply -f {{ manifests_dest }} --recursive"
  register: apply_result
  changed_when: "'created' in apply_result.stdout or 'configured' in apply_result.stdout"
```

Duas tasks, zero listas. `kubectl apply -R` está disponível no kubectl v1.37.
A barra no fim de `src` é essencial: sem ela o Ansible copiaria a pasta
`kubernetes` para dentro de `manifests_dest`, criando um nível extra.

**Cuidado:** `apply -R` pega todo `.yaml` da árvore e a ordem entre arquivos não
é contrato. Se algum arquivo não for manifest aplicável, o comando falha. Para
controle explícito, use a opção abaixo.

## Alternativa: lista plana de caminhos

```yaml
manifests:
  - registry/pvc.yaml
  - registry/deployment.yaml
  - registry/service.yaml
  - application/pvc.yaml
  - application/deployment.yaml
  - application/service.yaml
```

`loop: "{{ manifests }}"` direto, sem filtros. Cada `item` já é o caminho
relativo completo, então não há colisão entre `pvc.yaml` de grupos diferentes.

Atenção: `ansible.builtin.copy` **não cria diretórios pais**. Se for copiar para
um dest aninhado, crie antes:

```yaml
- name: Create parent directories
  ansible.builtin.file:
    path: "{{ manifests_dest }}/{{ item | dirname }}"
    state: directory
    mode: '0755'
  loop: "{{ manifests }}"
```

## Alternativa verbosa: dicionário de listas

Quando o nome do grupo precisa ser uma chave navegável:

```yaml
manifests:
  registry: [pvc.yaml, deployment.yaml, service.yaml]
  application: [pvc.yaml, deployment.yaml, service.yaml]
```

```yaml
loop: "{{ manifests | dict2items | subelements('value') }}"
```

Cada item vira `item.0.key` (grupo) e `item.1` (arquivo). O `dest` precisa
incluir a chave para evitar sobrescrever `pvc.yaml` de outro grupo. É a opção
mais flexível e a mais trabalhosa.

## Resumo

| Necessidade | Formato |
|---|---|
| Simplicidade máxima | copiar árvore + `kubectl apply -R` |
| Ordem explícita dos arquivos | lista plana de caminhos |
| Grupos nomeados e navegáveis | dicionário de listas + `subelements` |
