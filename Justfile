set shell := ["bash", "-c"]

ansible_cmd := "ansible-playbook main.yaml -i hosts.yaml"

# Menu interativo (gum) para escolher o OS; usado quando o parâmetro OS é omitido
choose_os := 'gum choose --header "Selecione o OS:" ubuntu arch omarchy'

# Lista todos os comandos disponíveis (comando padrão)
default:
    @just --list

# Setup inicial: instala hooks e dependências Ansible
init: install-hooks
    ansible-galaxy collection install -r requirements.yaml

# Instala git hooks
install-hooks:
    @echo "Installing git pre-commit hook..."
    @cp -f scripts/pre-commit.sh .git/hooks/pre-commit
    @chmod +x .git/hooks/pre-commit
    @echo "Hook installed successfully."

############################################################################
# VM LIFECYCLE
############################################################################

# Baixa a ISO (se necessário) e cria o template da VM no Proxmox. OS: ubuntu|arch|omarchy
create OS="":
    #!/usr/bin/env bash
    set -euo pipefail
    OS="{{OS}}"
    [ -n "$OS" ] || OS=$({{choose_os}})
    {{ansible_cmd}} --extra-vars "os_type_list=['$OS']" --tags "create"

# Converte a VM instalada em template, clona e liga o clone. OS: ubuntu|arch|omarchy
post-install OS="":
    #!/usr/bin/env bash
    set -euo pipefail
    OS="{{OS}}"
    [ -n "$OS" ] || OS=$({{choose_os}})
    {{ansible_cmd}} --extra-vars "os_type_list=['$OS']" --tags "post-install"
    if [ "$OS" = "ubuntu" ]; then
        just _ubuntu-manual-steps
        if gum confirm "Você já rodou os comandos acima no console da VM?" --affirmative "Já rodei, continuar" --negative "Fazer depois"; then
            just bootstrap ubuntu
        else
            gum style --faint "Ok. Quando terminar, rode: just bootstrap ubuntu"
        fi
    fi

# Pós-instalação do guest via guest agent: sudo sem senha + chave SSH do agente 1Password (só Ubuntu)
bootstrap OS="":
    #!/usr/bin/env bash
    set -euo pipefail
    OS="{{OS}}"
    [ -n "$OS" ] || OS=$({{choose_os}})
    if [ "$OS" != "ubuntu" ]; then
        gum style --foreground 214 "bootstrap só está implementado para ubuntu (recebido: $OS)."
        exit 1
    fi
    # Chave pública "Homelab SSH" exposta pelo agente SSH do 1Password
    KEY=$(ssh-add -L 2>/dev/null | grep "Homelab SSH" | head -n1 || true)
    if [ -z "$KEY" ]; then
        gum style --foreground 196 "Chave 'Homelab SSH' não encontrada no agente SSH (ssh-add -L). Verifique o 1Password."
        exit 1
    fi
    export BOOTSTRAP_SSH_PUBKEY="$KEY"
    {{ansible_cmd}} --extra-vars "os_type_list=['$OS']" --tags "bootstrap"

# Liga a VM do OS informado. OS: ubuntu|arch|omarchy
start OS="":
    #!/usr/bin/env bash
    set -euo pipefail
    OS="{{OS}}"
    [ -n "$OS" ] || OS=$({{choose_os}})
    {{ansible_cmd}} --extra-vars "os_type_list=['$OS']" --tags "start"

# Desliga a VM de forma graciosa (stop forçado só como fallback). OS: ubuntu|arch|omarchy
shutdown OS="":
    #!/usr/bin/env bash
    set -euo pipefail
    OS="{{OS}}"
    [ -n "$OS" ] || OS=$({{choose_os}})
    {{ansible_cmd}} --extra-vars "os_type_list=['$OS']" --tags "shutdown"

# Destrói a VM e o template do OS informado (irreversível). OS: ubuntu|arch|omarchy
destroy OS="":
    #!/usr/bin/env bash
    set -euo pipefail
    OS="{{OS}}"
    [ -n "$OS" ] || OS=$({{choose_os}})
    gum confirm "Destruir a VM e o template de '$OS'? (irreversível)" || { echo "Cancelado."; exit 1; }
    {{ansible_cmd}} --extra-vars "os_type_list=['$OS']" --tags "destroy"

# Mostra (via gum) o único passo manual do Ubuntu: instalar SSH e agents no console da VM
[private]
_ubuntu-manual-steps:
    #!/usr/bin/env bash
    set -euo pipefail
    gum style --border rounded --border-foreground 212 --padding "0 2" --margin "1 0" --bold \
        "PASSO MANUAL: instalar SSH e agents na VM Ubuntu"
    gum format <<'EOF'
    ## No console da VM (interface do Proxmox)
    Abra um terminal na VM, logado com o usuário criado no wizard, e rode:
    ```bash
    sudo apt update && sudo apt install -y openssh-server qemu-guest-agent spice-vdagent
    sudo systemctl enable --now ssh qemu-guest-agent spice-vdagent
    ```
    ## O que vem depois (automático)
    Quando você confirmar, o Ansible vai, via *guest agent*:
    - remover a senha do `sudo` do seu usuário;
    - autorizar a chave *Homelab SSH* (1Password) no `authorized_keys`;
    - descobrir o IP da VM e testar `ssh` + `sudo`.
    EOF

############################################################################
# UTILS
############################################################################
# Liga/Desliga o plugin de saída estética (beautiful_output) para visualização ou debug
plugin state="":
    #!/usr/bin/env bash
    set -euo pipefail
    state="{{state}}"
    [ -n "$state" ] || state=$(gum choose --header "Plugin beautiful_output:" on off)
    if [ "$state" == "on" ]; then
        sed -i '/^# *stdout_callback = beautiful_output/s/^# *//' ansible.cfg
        echo "Plugin 'beautiful_output' ATIVADO."
    elif [ "$state" == "off" ]; then
        sed -i '/^stdout_callback = beautiful_output/s/^/# /' ansible.cfg
        echo "Plugin 'beautiful_output' DESATIVADO."
    else
        echo "Use: just plugin on ou just plugin off"
        exit 1
    fi
