# Validando playbooks antes de aplicar

## O que `--syntax-check` faz (e o que não faz)

```bash
uv run ansible-playbook -i 'root@192.168.122.200,' --syntax-check playbooks/setup.yml
```

Ele valida apenas a **estrutura do YAML e do play**. Não conecta nos hosts,
não renderiza templates, não valida parâmetros de módulos. Por isso ele passa
mesmo com:

- `owener` no lugar de `owner`;
- variável de role indefinida por erro no nome do diretório (`default/` em vez
  de `defaults/`);
- YAML malformado dentro de um `.j2`.

## Dry run

```bash
uv run ansible-playbook -i 'root@192.168.122.200,' --check playbooks/setup.yml
```

O `--check` executa a lógica sem alterar os hosts remotos. Diferente do
`syntax-check`, ele chega na validação de argumentos dos módulos e pega erros
como parâmetro desconhecido (`owener`). Também renderiza templates, então
variáveis ausentes aparecem.

Atenção: `--check` não detecta mudanças que dependem de estado anterior (por
exemplo,	o resultado de um comando condicional). Não é uma prova completa.

## `changed_when` com `loop`

Quando uma task com `loop` usa `register`, a variável agregada tem `results`
(com um item por iteração). Mas o `changed_when` é avaliado **por item**, então
isto funciona:

```yaml
- name: Apply manifests on kubernetes
  ansible.builtin.command:
    cmd: "kubectl apply -f {{ manifests_dest }}/{{ item }}"
  loop:
    - pvc.yaml
    - deployment.yaml
    - service.yaml
  register: apply_result
  changed_when: "'created' in apply_result.stdout or 'configured' in apply_result.stdout"
```

Confirmado com teste isolado: se todos os itens respondem `unchanged`, a task
fica `changed=0`; se qualquer um responde `created`, fica `changed=1`. O
`apply_result` completo, mostrado por `debug`, é o agregado com `results` — não
confundir com o valor visto dentro do `changed_when`.

## Consultando a documentação do módulo

Quando bater dúvida sobre um parâmetro:

```bash
uv run ansible-doc ansible.builtin.file
uv run ansible-doc ansible.builtin.template
uv run ansible-doc ansible.builtin.systemd
```

## Roteiro recomendado

```bash
# 1. estrutura
uv run ansible-playbook -i 'root@192.168.122.200,' --syntax-check playbooks/setup.yml

# 2. lógica e argumentos, sem alterar nada
uv run ansible-playbook -i 'root@192.168.122.200,' --check playbooks/setup.yml

# 3. aplicar de verdade
uv run ansible-playbook -i 'root@192.168.122.200,' playbooks/setup.yml

# 4. confirmar idempotência (segunda rodada deve mostrar changed=0)
uv run ansible-playbook -i 'root@192.168.122.200,' playbooks/setup.yml
```

## Futuro

`ansible-lint` adiciona regras de estilo e boas práticas (nomes, FQCN,
`mode` explícito etc.). Vale adicionar quando o projeto estiver maior.
