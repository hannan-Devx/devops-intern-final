# Loki Log Aggregation

## Starting the stack

```sh
docker compose -f monitoring/docker-compose.yaml up -d
docker compose -f monitoring/docker-compose.yaml ps
```

Loki, Promtail and Grafana were all reported as `Up`. Grafana is at http://localhost:3000 (Explore, data source `Loki`).

## Labels applied

| Label | Source |
|---|---|
| `job` | Static value `nginx-app` |
| `container` | Docker container name |
| `service` | Container label `service` set in the Nomad job |
| `nomad_alloc_id` | Container label set by Nomad |
| `stream` | `stdout` or `stderr` |

## Queries

Traffic was generated with one valid path and one missing path (`/does-not-exist`).

All access logs:

```logql
{job="nginx-app", stream="stdout"} | json | __error__=""
```

Non-200 responses:

```logql
{job="nginx-app", stream="stdout"} | json | __error__="" | status != 200
```

## Results

The non-200 query returned the requests for the missing path:

```
{"time":"2026-12-22T04:16:49+00:00","remote_addr":"172.17.0.1","method":"GET","uri":"/does-not-exist","status":404,"bytes":146,"user_agent":"curl/8.18.0"}
{"time":"2026-12-22T04:20:51+00:00","remote_addr":"172.17.0.1","method":"GET","uri":"/does-not-exist","status":404,"bytes":146,"user_agent":"curl/8.18.0"}
```

![Grafana Explore](../docs/screenshots/grafana-explore.png)

## Problems encountered

**Promtail image not found.** `docker compose up` failed with `grafana/promtail:3.6.12: not found`, which also interrupted the Loki and Grafana pulls. The tag does not exist. Changing it to `grafana/promtail:3.6.11` fixed the problem.
