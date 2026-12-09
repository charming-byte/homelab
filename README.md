<div align="center">

<img src="https://github.com/charming-byte/charming-byte/blob/main/_assets/logo.png?raw=true" width="144px" height="144px"/>

## My Homelab repository

_... managed by Flux, Renovate and GitHub Actions_ :robot:

[![Renovate](https://img.shields.io/badge/powered_by-Renovate-blue?style=for-the-badge&logo=renovate)](https://www.mend.io/renovate/)

Kubernetes cluster stats:

[![Talos](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Ftalos_version&style=for-the-badge&logo=talos&logoColor=white&color=orange&label=talos)](https://talos.dev)&nbsp;
[![Kubernetes](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fkubernetes_version&style=for-the-badge&logo=kubernetes&logoColor=white&color=blue&label=k8s)](https://kubernetes.io)&nbsp;&nbsp;
[![Flux](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fflux_version&style=for-the-badge&logo=flux&logoColor=white&color=blue&label=flux)](https://fluxcd.io)

[![Age-Days](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fcluster_age_days&style=flat-square&label=Age)](https://github.com/kashalls/kromgo/)&nbsp;
[![Node-Count](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fcluster_node_count&style=flat-square&label=Nodes)](https://github.com/kashalls/kromgo/)&nbsp;
[![Alerts](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fcluster_alert_count&style=flat-square&label=Alerts)](https://github.com/kashalls/kromgo/)&nbsp;
[![Pod-Count](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fcluster_pod_count&style=flat-square&label=Pods)](https://github.com/kashalls/kromgo/)&nbsp;
[![CPU-Usage](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fcluster_cpu_usage&style=flat-square&label=CPU)](https://github.com/kashalls/kromgo/)&nbsp;
[![Memory-Usage](https://img.shields.io/endpoint?url=https%3A%2F%2Fkromgo.thiago.world%2Fcluster_memory_usage&style=flat-square&label=Memory)](https://github.com/kashalls/kromgo/)

</div>
<br>

This repository contains the configuration of my homelab Kubernetes cluster. The cluster runs [Talos Linux](https://talos.dev). [Flux](https://github.com/fluxcd/flux2) applies the state of this repository to the cluster. [Renovate](https://github.com/renovatebot/renovate) and [GitHub Actions](https://github.com/features/actions) keep the versions up to date and check the changes.

---

### 📁 Repository layout

| Path          | Content                                                                        |
| ------------- | ------------------------------------------------------------------------------ |
| `talos/`      | Talos Linux configuration of the nodes ([README](talos/README.md))             |
| `bootstrap/`  | Recipes that create the cluster from new nodes ([README](bootstrap/README.md)) |
| `kubernetes/` | Kubernetes manifests that Flux applies to the cluster                          |

To create the cluster, start with [`bootstrap/README.md`](bootstrap/README.md).

---

### 🤝 Thanks

Thanks to the [Home Operations](https://discord.gg/home-operations) Discord community. Much of the inspiration for my cluster comes from community members who share their setups under the [k8s-at-home](https://github.com/topics/k8s-at-home) GitHub topic. [Kubesearch](http://kubesearch.dev) shows deployment examples from these repositories.

---

### 🔏 License

See [LICENSE](LICENSE).
