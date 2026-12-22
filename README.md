# DevOps Intern Final Assessment

![CI](https://github.com/OWNER/devops-intern-final/actions/workflows/ci.yml/badge.svg)

**Name:** Abdul Hannan Raheel
**Submission date:** TODO

## Architecture

```
 git push      +----------------------+   image    +---------+
 ---------->   | GitHub Actions       | ---------> |  GHCR   |
               | lint > build > test  |  publish   +----+----+
               | > publish            |                 | pull
               +----------------------+                 v
                        +---------+  health check  +-----------+
                        | Consul  | <------------> |  Nomad    |
                        +---------+                |  (NGINX)  |
                                                   +-----+-----+
                                                         | container logs
                              Grafana <--- Loki <--- Promtail
```

## Prerequisites

| Tool | Version |
|---|---|
| Linux (or WSL2) | Ubuntu 24.04 |
| Docker Engine with Compose plugin | TODO: output of `docker --version` |
| Nomad | 1.11.2 |
| Consul | 1.21.0 |
| ShellCheck | TODO: output of `shellcheck --version` |

## Quick Start

```sh
git clone https://github.com/OWNER/devops-intern-final.git
cd devops-intern-final
consul agent -dev > /tmp/consul.log 2>&1 &
sudo -v && { sudo nomad agent -dev > /tmp/nomad.log 2>&1 & }
sleep 15
nomad job run -var image_repo=ghcr.io/OWNER/devops-intern-final -var image_tag="$(git rev-parse HEAD)" nomad/nginx-app.nomad.hcl
docker compose -f monitoring/docker-compose.yaml up -d
nomad job status nginx-app
```

The image tag is the commit SHA, so CI must have completed for the checked-out commit.

## Task 1: Source Control

Work was done on `feature/*` branches, merged through pull requests, and tagged `v1.0.0`.

```sh
git log --oneline --graph
```

> TODO: paste output and the pull request link.

## Task 2: Linux Scripting

The scripts use POSIX syntax with a bash shebang, because `dash` on Ubuntu 24.04 does not accept `set -o pipefail`.

```sh
shellcheck scripts/*.sh
./scripts/sysinfo.sh
./scripts/healthcheck.sh http://localhost:8080
```

`healthcheck.sh` exit codes: `0` success, `1` non-200 response, `2` connection failure.

> TODO: paste output.

## Task 3: Containerisation

```sh
docker build --build-arg BUILD_SHA="$(git rev-parse HEAD)" -t devops-intern-final:local app/
docker run -d --name web -p 8080:8080 devops-intern-final:local
docker images devops-intern-final:local
curl -i http://localhost:8080/
curl -i http://localhost:8080/healthz
docker rm -f web
```

> TODO: paste output, including the image size.

## Task 4: Continuous Integration

The workflow runs `lint`, `build`, `test` and `publish`. The tested image is passed between jobs as an artifact, so the published image is the one that was tested. Only `publish` has `packages: write`.

> TODO: link to the green run and the GHCR package.

## Task 5: Orchestration with Nomad

```sh
export NOMAD_VAR_image_repo=ghcr.io/OWNER/devops-intern-final
export NOMAD_VAR_image_tag="$(git rev-parse HEAD)"
nomad job validate nomad/nginx-app.nomad.hcl
nomad job plan nomad/nginx-app.nomad.hcl
nomad job run nomad/nginx-app.nomad.hcl
nomad job status nginx-app
```

Resources are 100 MHz CPU and 64 MB memory, as specified.

> TODO: paste output showing a healthy allocation.

## Task 6: Log Aggregation

See [monitoring/loki_setup.md](monitoring/loki_setup.md).

## Troubleshooting

> TODO: at least three failures encountered, each with symptom, cause and fix.

## Known Limitations

- Nomad and Consul run in single-node dev mode: no persistence, ACLs or TLS.
- The application is served over plain HTTP.
- Promtail is end-of-life; Grafana Alloy is the replacement.
- The NGINX 1.27 branch is no longer the current release line; upgrade the base image.
- Images are pinned by tag, not by digest.
- Grafana allows anonymous admin access and is bound to localhost only.
- Promtail mounts the Docker socket, which grants root-equivalent access.
