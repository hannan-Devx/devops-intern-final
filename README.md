# DevOps Intern Final Assessment

![CI](https://github.com/hannan-Devx/devops-intern-final/actions/workflows/ci.yml/badge.svg)

**Name:** Abdul Hannan Raheel
**Submission date:** 2026-12-22

The starter application was vendored from [aelmizeb/web-app-gitops](https://github.com/aelmizeb/web-app-gitops) and then adapted.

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
| Docker Engine with Compose plugin | Docker version 29.1.3, build 29.1.3-0ubuntu4.1 |
| Nomad | 1.11.2 |
| Consul | 1.21.0 |
| ShellCheck | version: 0.11.0 |

## Quick Start

```sh
git clone https://github.com/hannan-Devx/devops-intern-final.git
cd devops-intern-final
consul agent -dev > /tmp/consul.log 2>&1 &
sudo -v && { sudo nomad agent -dev > /tmp/nomad.log 2>&1 & }
sleep 15
nomad job run -var image_repo=ghcr.io/hannan-devx/devops-intern-final -var image_tag="$(git rev-parse HEAD)" nomad/nginx-app.nomad.hcl
docker compose -f monitoring/docker-compose.yaml up -d
nomad job status nginx-app
```

The image tag is the commit SHA, so CI must have completed for the checked-out commit.

## Task 1: Source Control

Work was done on `feature/*` branches, merged through pull requests, and tagged `v1.0.0`.

```sh
git log --oneline --graph
```

Pull requests: https://github.com/hannan-Devx/devops-intern-final/pulls?q=is%3Apr

```
*   007d6da Merge pull request #3 from hannan-Devx/feature/deploy
|\  
| * 73c4285 docs: record loki setup and query results
| * f700743 feat: add loki, promtail and grafana stack
| * 9f19b32 feat: add nomad job for nginx application
|/  
*   8ad794b Merge pull request #2 from hannan-Devx/feature/app
|\  
| * 518026f ci: add lint, build, test and publish pipeline
| * 303955a feat: add sysinfo and healthcheck scripts
| * 963ebcf feat: harden nginx image with non-root user and healthcheck
| * 71cbd4c feat: vendor starter nginx app from aelmizeb/web-app-gitops
|/  
* 906c8cc chore: add gitignore
```

## Task 2: Linux Scripting

The scripts use POSIX syntax with a bash shebang, because `dash` on Ubuntu 24.04 does not accept `set -o pipefail`.

```sh
shellcheck scripts/*.sh
./scripts/sysinfo.sh
./scripts/healthcheck.sh http://localhost:8080
```

`healthcheck.sh` exit codes: `0` success, `1` non-200 response, `2` connection failure.

```
== User ==
User: hannan
Effective UID: 1000

== Host ==
Hostname: VCONN62
Kernel: 6.18.58.1-microsoft-standard-WSL2

== Date (ISO-8601, UTC) ==
2026-12-22T03:51:51Z

== Memory usage ==
               total        used        free      shared  buff/cache   available
Mem:           7.6Gi       622Mi       6.1Gi       4.2Mi       1.1Gi       7.0Gi
Swap:          2.0Gi          0B       2.0Gi

== Docker daemon ==
running

OK: http://localhost:8080 returned HTTP 200
```

The disk usage section is omitted here for brevity.

## Task 3: Containerisation

```sh
docker build --build-arg BUILD_SHA="$(git rev-parse HEAD)" -t devops-intern-final:local app/
docker run -d --name web -p 8080:8080 devops-intern-final:local
docker images devops-intern-final:local
curl -i http://localhost:8080/
curl -i http://localhost:8080/healthz
docker rm -f web
```

```
IMAGE                       ID             DISK USAGE   CONTENT SIZE
devops-intern-final:local   61927e825590       19.4MB         5.45MB

$ curl -i localhost:8080/
HTTP/1.1 200 OK
Server: nginx
Content-Type: text/html
...
  <p>Build: <code>test123</code></p>

$ curl -i localhost:8080/healthz
HTTP/1.1 200 OK
Content-Type: text/plain

ok

$ docker exec web id
uid=101(nginx) gid=101(nginx) groups=101(nginx)
```

## Task 4: Continuous Integration

The workflow runs `lint`, `build`, `test` and `publish`. The tested image is passed between jobs as an artifact, so the published image is the one that was tested. Only `publish` has `packages: write`.

- Runs: https://github.com/hannan-Devx/devops-intern-final/actions
- Image: https://github.com/hannan-Devx/devops-intern-final/pkgs/container/devops-intern-final

![CI run](docs/screenshots/ci-green.png)

## Task 5: Orchestration with Nomad

```sh
export NOMAD_VAR_image_repo=ghcr.io/hannan-devx/devops-intern-final
export NOMAD_VAR_image_tag="$(git rev-parse HEAD)"
nomad job validate nomad/nginx-app.nomad.hcl
nomad job plan nomad/nginx-app.nomad.hcl
nomad job run nomad/nginx-app.nomad.hcl
nomad job status nginx-app
```

Resources are 100 MHz CPU and 64 MB memory, as specified.

```
Job validation successful

Scheduler dry-run:
- All tasks successfully allocated.

Latest Deployment
Status      = successful
Description = Deployment completed successfully

Task Group  Auto Revert  Desired  Placed  Healthy  Unhealthy
web         true         1        1       1        0

ID        Node ID   Task Group  Version  Desired  Status
1bcebb65  bc86e014  web         0        run      running
```

![Consul health check](docs/screenshots/consul-healthy.png)

## Task 6: Log Aggregation

See [monitoring/loki_setup.md](monitoring/loki_setup.md).

## Troubleshooting

**1. Nomad allocation failed to start**
- Symptom: `does not match registry specification`.
- Cause: the image reference used `hannan-Devx`; image names must be lowercase.
- Fix: set `image_repo` to `ghcr.io/hannan-devx/devops-intern-final`.

**2. Promtail image not found**
- Symptom: `grafana/promtail:3.6.12: not found`.
- Cause: the tag does not exist.
- Fix: use `grafana/promtail:3.6.11`.

**3. CI publish job failed**
- Symptom: `unknown blob` after all layers were pushed.
- Cause: not confirmed; it appeared to be a temporary registry error.
- Fix: re-ran the failed job.

## Known Limitations

- Nomad and Consul run in single-node dev mode: no persistence, ACLs or TLS.
- The application is served over plain HTTP.
- Promtail is end-of-life; Grafana Alloy is the replacement.
- The NGINX 1.27 branch is no longer the current release line; upgrade the base image.
- Images are pinned by tag, not by digest.
- Grafana allows anonymous admin access and is bound to localhost only.
- Promtail mounts the Docker socket, which grants root-equivalent access.
