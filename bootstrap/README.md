# Bootstrap

The recipes in this directory create a cluster that Flux manages from Talos nodes
in maintenance mode.

This repository holds no secrets. The bootstrap reads all secrets from the 1Password
vault `Homelab` at run time.

## Prerequisites

- The tools in `.mise/config.toml`. To install them, run `mise install`.
- The 1Password CLI (`op`).
- An `op` session for the account with the `Homelab` vault. To start the session,
  run `op signin`.

## Procedure

Run the commands from the repository root.

1. Run `just bootstrap talos` to create the Talos cluster.
2. Run `just bootstrap apps` to install the base apps and start Flux.

## Stages

### `talos`

The `talos` stage runs these steps:

1. Read the Talos secrets bundle through the topf secrets provider (see
   [`talos/README.md`](../talos/README.md)). If the bundle is missing, the stage stops.
2. Apply the machine configuration to the nodes and bootstrap etcd.
3. Write `talos/clusterconfig/talosconfig`.
4. Write `kubeconfig` in the repository root. The admin certificate in this file is
   valid for one year.

### `apps`

The `apps` stage runs these steps:

1. Wait until all nodes are registered.
2. Create a namespace for each directory in `kubernetes/apps/`.
3. Apply the Secrets that must exist before Flux starts (see [Secrets](#secrets)).
4. Apply the CRDs from [`helmfile.d/00-crds.yaml`](helmfile.d/00-crds.yaml).
5. Install the apps from [`helmfile.d/01-apps.yaml`](helmfile.d/01-apps.yaml):
   Cilium, CoreDNS, Spegel, cert-manager, External Secrets, 1Password Connect and
   Flux.

After the last step, Flux syncs the Git repository. Flux pulls this public
repository anonymously over HTTPS, so the cluster needs no deploy key.

## Secrets

The `apps` stage applies these Secrets:

| Secret                                | Source in 1Password                                                                          | Used by                    |
| ------------------------------------- | -------------------------------------------------------------------------------------------- | -------------------------- |
| `external-secrets/onepassword-secret` | Item `onepassword`, fields `OP_CREDENTIALS_JSON`, `OP_CONNECT_TOKEN`                         | 1Password Connect          |
| `network/cluster-secrets`             | Item `cluster-secrets`, fields `SECRET_DOMAIN`, `S3_BACKUP_ENDPOINT`, `CLOUDFLARE_TUNNEL_ID` | Flux variable substitution |

[`kustomize/personal/`](kustomize/personal/) holds one directory for each namespace.
Each directory holds a `secret.yaml` with `op://` references. The `kustomization.yaml`
in each directory adds the Namespace through the
[`namespace`](kustomize/components/namespace/) component.

The `apps` stage applies the Secrets in three steps:

1. `kustomize build` renders the Secrets.
2. `just template` resolves each `op://` reference with `op inject`.
3. `kubectl apply --server-side --force-conflicts` applies the result.

`cloudflare-tunnel` needs `CLOUDFLARE_TUNNEL_ID` from `cluster-secrets` in the
`network` namespace during the bootstrap. For this reason,
[`kustomize/personal/network/secret.yaml`](kustomize/personal/network/secret.yaml)
holds every key of `cluster-secrets`. If a key is missing, Flux substitutes an empty
string, and the app gets a wrong value.

After Flux starts, ExternalSecrets keep `onepassword-secret` and `cluster-secrets`
(in every namespace) up to date. 1Password Connect thereby manages its own
credentials. 1Password Connect cannot recreate `onepassword-secret`, because
1Password Connect reads its credentials from this Secret. For this reason,
`onepassword-secret` and the namespaces carry
`kustomize.toolkit.fluxcd.io/prune: disabled`, so that Flux never deletes them.
The ExternalSecret creates `onepassword-secret` with `creationPolicy: Orphan`, so that
Kubernetes does not delete the Secret together with the ExternalSecret.
