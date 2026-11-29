#!/usr/bin/env -S just --justfile
# topf also runs this file as its secrets provider (see `secretsProvider` in topf.yaml).

set quiet
set shell := ['bash', '-euo', 'pipefail', '-c']
set script-interpreter := ['bash', '-euo', 'pipefail']
set default-list
set default-script

op_vault := 'Homelab'
talos_secrets_item := 'talos'

[doc('Apply Talos config to all nodes (shows a diff and asks first)')]
[group('talos')]
apply:
    topf apply

[arg('mode', pattern='auto|reboot|no-reboot|staged|try')]
[doc('Apply Talos config to a node (shows a diff and asks first)')]
[group('talos')]
apply-node node mode='auto':
    topf apply --nodes-filter "^{{ node }}$" --mode "{{ mode }}"

[doc('Show pending config changes without applying them')]
[group('talos')]
diff:
    topf apply --dry-run

[confirm("This creates a new Talos secrets bundle in 1Password for a NEW cluster — continue? [y/N]")]
[doc('Generate a Talos secrets bundle and store it in 1Password (new clusters only)')]
[group('talos')]
gen-secrets:
    talosctl gen secrets --talos-version "$(yq -er '.talosVersion' topf.yaml)" --output-file - \
        | just talos secrets put "$(yq -er '.clusterName' topf.yaml)"

[doc('List all nodes and their current state')]
[group('talos')]
nodes:
    topf nodes

[doc('Reboot a single node by name')]
[group('talos')]
reboot-node node:
    export NODE_NAME={{ quote(node) }}
    node_ip=$(yq -er '.nodes[] | select(.host == strenv(NODE_NAME)) | .ip' topf.yaml) || { echo "Unknown node: $NODE_NAME" >&2; exit 1; }
    talosctl --nodes "$node_ip" reboot

[doc('Render Talos machine configs to ./rendered')]
[group('talos')]
render:
    topf render --output ./rendered

[confirm("This will destroy your cluster and reset all nodes to maintenance mode — continue? [y/N]")]
[doc('Reset all nodes back to maintenance mode (DESTRUCTIVE)')]
[group('talos')]
reset:
    topf reset --confirm=false

[confirm("This will reset node " + node + " to maintenance mode — continue? [y/N]")]
[doc('Reset a single node back to maintenance mode (DESTRUCTIVE)')]
[group('talos')]
reset-node node:
    topf reset --nodes-filter "^{{ node }}$" --confirm=false

# topf intentionally does not manage Kubernetes upgrades
[doc('Upgrade Kubernetes')]
[group('talos')]
upgrade-k8s:
    talosctl --nodes "$(yq '[.nodes[] | select(.role == "control-plane")][0].ip' topf.yaml)" \
        upgrade-k8s --to "$(yq '.kubernetesVersion' topf.yaml)"

[doc('Upgrade Talos on all nodes, one at a time (asks first)')]
[group('talos')]
upgrade:
    topf upgrade

[doc('Upgrade Talos on a single node (asks first)')]
[group('talos')]
upgrade-node node:
    topf upgrade --nodes-filter "^{{ node }}$"

# topf secrets provider (https://postfinance.github.io/topf/main/providers/#secrets-provider).
# topf runs `./mod.just secrets get <cluster>` and `./mod.just secrets put <cluster>`.
# "get" never prints empty output. Empty output tells topf to generate a new bundle,
# which would replace the identity of the running cluster. A missing document or an
# op error therefore stops topf.
[arg('action', pattern='get|put')]
[private]
secrets action cluster:
    if [[ "{{ action }}" == "get" ]]; then
        bundle="$(op document get "{{ talos_secrets_item }}" --vault "{{ op_vault }}")"
        if [[ -z "$bundle" ]]; then
            echo "1Password document '{{ talos_secrets_item }}' in vault '{{ op_vault }}' is empty" >&2
            exit 1
        fi
        printf '%s\n' "$bundle"
    else
        if op item get "{{ talos_secrets_item }}" --vault "{{ op_vault }}" >/dev/null 2>&1; then
            echo "1Password item '{{ talos_secrets_item }}' in vault '{{ op_vault }}' exists; refusing to overwrite the Talos secrets bundle" >&2
            exit 1
        fi
        op document create - --vault "{{ op_vault }}" --title "{{ talos_secrets_item }}" --file-name "talsecret.yaml" >/dev/null
    fi
