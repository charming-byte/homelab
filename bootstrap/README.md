# Bootstrap

This directory takes Talos nodes in maintenance mode to a cluster that Flux manages.

```sh
just bootstrap talos
just bootstrap apps
```

## Prerequisites

- Install the tools that mise installs.
- Install the 1Password CLI (`op`) and sign in to the account with the `Homelab` vault.

This repository holds no secrets. The bootstrap reads all secrets from the 1Password
vault `Homelab` at run time.

## Secrets

The `talos` stage reads the Talos secrets bundle through the topf secrets provider
(see [`talos/README.md`](../talos/README.md)).

The `apps` stage applies the Secrets that must exist before their controllers start:

| Secret                           | Source in 1Password                                                                          |
| -------------------------------- | -------------------------------------------------------------------------------------------- |
| `kube-system/onepassword-secret` | Item `onepassword`, fields `OP_CREDENTIALS_JSON`, `OP_CONNECT_TOKEN`                         |
| `network/cluster-secrets`        | Item `cluster-secrets`, fields `SECRET_DOMAIN`, `S3_BACKUP_ENDPOINT`, `CLOUDFLARE_TUNNEL_ID` |

[`kustomize/personal/`](kustomize/personal/) holds one directory for each namespace.
Each directory holds a `secret.yaml` with `op://` references and adds the namespace
through the [`namespace`](kustomize/components/namespace/) component. The recipe runs
`kustomize build`, `just template` resolves each reference with `op inject`, and
`kubectl apply --server-side --force-conflicts` applies the result. The namespaces
and `onepassword-secret` carry `kustomize.toolkit.fluxcd.io/prune: disabled`.

`cloudflare-tunnel` needs `CLOUDFLARE_TUNNEL_ID` from `cluster-secrets` in the
`network` namespace during the bootstrap. The seed holds every key of
`cluster-secrets`, because Flux substitutes a missing variable with an empty string.

After Flux starts, ExternalSecrets keep `onepassword-secret` and `cluster-secrets`
(in every namespace) up to date. 1Password Connect thereby manages its own
credentials. Connect cannot recreate the Secret it reads its own credentials from,
so Flux must never delete `onepassword-secret`.

Flux pulls this public repository anonymously over HTTPS, so the cluster needs no
deploy key.
