set no-exit-message
set quiet
set shell := ['bash', '-euo', 'pipefail', '-c']
set script-interpreter := ['bash', '-euo', 'pipefail']
set default-list
set default-script

kubernetes_dir := justfile_dir() + '/kubernetes'

[doc('Bootstrap the Talos cluster using the existing cluster secrets')]
[group('bootstrap')]
talos: talos-secret talos-apply talos-talosconfig talos-kubeconfig

[doc('Bootstrap apps into the Talos cluster')]
[group('bootstrap')]
apps: apps-ready apps-namespaces apps-secrets apps-crds apps-helm
    just log info "Cluster is bootstrapped — Flux will start syncing the Git repository"

# Preserve the existing cluster identity: never let topf generate a new secrets bundle.
[private]
talos-secret:
    just log info "Checking Talos secrets bundle in 1Password" stage "{{ recipe_name() }}"
    if ! just talos secrets get "$(yq -er '.clusterName' ../talos/topf.yaml)" >/dev/null; then
        just log fatal "Talos secrets bundle not found in 1Password; sign in with op or restore the document"
    fi

[private]
[working-directory('../talos')]
talos-apply:
    just log info "Applying talos config and bootstrapping" stage "{{ recipe_name() }}"
    topf apply --auto-bootstrap --confirm=false

[private]
[working-directory('../talos')]
talos-talosconfig:
    just log info "Generating talosconfig" stage "{{ recipe_name() }}"
    umask 077
    mkdir -p clusterconfig
    config_tmp=$(mktemp clusterconfig/.talosconfig.XXXXXX)
    trap 'rm -f -- "$config_tmp"' EXIT
    topf talosconfig > "$config_tmp"
    mv -- "$config_tmp" clusterconfig/talosconfig

# Keep the admin certificate usable for a year instead of topf's 12h default.
[private]
[working-directory('../talos')]
talos-kubeconfig:
    just log info "Generating kubeconfig" stage "{{ recipe_name() }}"
    umask 077
    config_tmp=$(mktemp "{{ justfile_dir() }}/.kubeconfig.XXXXXX")
    trap 'rm -f -- "$config_tmp"' EXIT
    topf kubeconfig --validity 8760h > "$config_tmp"
    mv -- "$config_tmp" "{{ justfile_dir() }}/kubeconfig"

[private]
apps-crds:
    just log info "Applying CRDs" stage "{{ recipe_name() }}"
    if ! helmfile --file "{{ source_directory() }}/helmfile.d/00-crds.yaml" template --quiet | yq eval-all --exit-status 'select(.kind == "CustomResourceDefinition")' | kubectl apply --server-side --force-conflicts --filename -; then
        just log fatal "Failed to apply CRDs"
    fi

[private]
apps-helm:
    just log info "Syncing helmfile" stage "{{ recipe_name() }}"
    if ! helmfile --file "{{ source_directory() }}/helmfile.d/01-apps.yaml" sync --hide-notes; then
        just log fatal "Failed to sync helmfile"
    fi

[private]
apps-namespaces:
    just log info "Applying namespaces for apps" stage "{{ recipe_name() }}"
    for app in "{{ kubernetes_dir }}/apps"/*/; do
        ns="$(basename "$app")"
        if kubectl create namespace "$ns" --dry-run=client -o yaml \
                | kubectl apply --server-side --filename - &>/dev/null; then
            just log info "Namespace applied" namespace "$ns"
        else
            just log fatal "Failed to apply namespace" namespace "$ns"
        fi
    done

[private]
apps-secrets:
    just log info "Applying secrets for apps" stage "{{ recipe_name() }}"
    if kustomize build "{{ source_directory() }}/kustomize/personal" \
            | just template - \
            | kubectl apply --server-side --force-conflicts --filename - &>/dev/null; then
        just log info "Secrets applied" resource "kustomize/personal"
    else
        just log fatal "Failed to apply secrets" resource "kustomize/personal"
    fi

# Nodes register as Ready=False until the CNI is healthy; accept ready clusters too.
[private]
apps-ready:
    just log info "Waiting for nodes to register" stage "{{ recipe_name() }}"
    if ! kubectl wait nodes --for=condition=Ready=True --all --timeout=10s &>/dev/null; then
        deadline=$((SECONDS + 600))
        until kubectl wait nodes --for=condition=Ready=False --all --timeout=10s &>/dev/null; do
            if (( SECONDS >= deadline )); then
                just log fatal "Timed out waiting for nodes to register"
            fi
            just log info "Nodes not available, retrying in 5 seconds"
            sleep 5
        done
    fi
