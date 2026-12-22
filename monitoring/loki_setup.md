# Loki Log Aggregation

## Starting the stack

```sh
docker compose -f monitoring/docker-compose.yaml up -d
docker compose -f monitoring/docker-compose.yaml ps
```

Grafana: http://localhost:3000 (Explore, data source "Loki").

## Labels applied

| Label | Source |
|---|---|
| `job` | Static value `nginx-app` |
| `container` | Docker container name |
| `service` | Container label `service` set in the Nomad job |
| `nomad_alloc_id` | Container label set by Nomad |
| `stream` | `stdout` or `stderr` |

## Queries

Generate traffic, including a missing path:

Read the address and port of the running service from Consul:

```sh
ADDR=$(curl -s http://127.0.0.1:8500/v1/health/service/nginx-app?passing |
  python3 -c 'import json,sys; s=json.load(sys.stdin)[0]["Service"]; print(s["Address"], s["Port"], sep=":")')
APP=http://$ADDR
```

```sh
curl -s "$APP/" >/dev/null
curl -s "$APP/does-not-exist" >/dev/null
```

All access logs:

```logql
{job="nginx-app", stream="stdout"} | json | __error__=""
```

Non-200 responses:

```logql
{job="nginx-app", stream="stdout"} | json | __error__="" | status != 200
```

## Results

> TODO: paste the query output.

![Grafana Explore](../docs/screenshots/grafana-explore.png)

## Problems encountered

> TODO: record each problem, its cause, and the fix.
