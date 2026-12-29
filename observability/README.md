# API usage per user with Red Hat Connectivity Link

Shows how many calls each API gets per hour and per day, and which users make them.

An AuthPolicy identifies the caller, a RateLimitPolicy makes Limitador count every
call, and a TelemetryPolicy adds the user name to those counters. Grafana reads them
from OpenShift user workload monitoring.

![Dashboard with sample data](dashboard-sample-data.png)

## Before you start

- OpenShift with Connectivity Link installed, user workload monitoring turned on, and
  a Grafana instance that can query the cluster's metrics.
- Replace `api.toystore.example.com` with your host name.
- If you use your own Gateway, change the name and namespace in the TelemetryPolicy
  to match it. The TelemetryPolicy must be in the Gateway's namespace.
- `01-observability.yaml` contains the `user-workload-monitoring-config` ConfigMap.
  Merge it by hand if your cluster already has one, because applying it replaces it.

## Install

```bash
oc apply -f 00-demo-app.yaml          # skip if you have your own Gateway and route
oc apply -f 01-observability.yaml     # read the note above first
oc apply -f 02-identity-apikey.yaml   # or 02-identity-jwt.yaml, not both
oc apply -f 03-ratelimit-count-users.yaml
oc apply -f 04-telemetrypolicy.yaml   # or one of the two variants below
oc apply -f 05-recording-rules.yaml
```

Import `grafana-api-usage.json` into Grafana, then send some calls:

```bash
./demo-traffic.sh <gateway-address> [hostname] [rounds]
```

For a live demo, import `grafana-api-usage-demo.json` instead. It draws 5-minute bars,
so new calls show up without waiting for a full hour.

## TelemetryPolicy variants

Apply only one of these:

| File | Use it when |
| --- | --- |
| `04-telemetrypolicy.yaml` | Every rate-limited route on the Gateway requires a login |
| `04-telemetrypolicy-mixed-gateway.yaml` | Some rate-limited routes have no login or allow anonymous calls |
| `06-telemetrypolicy-with-logs.yaml` | You also want one log line per request (1.5 only) |

## Limits to know

- **Demo keys only.** `IAMALICE` and `IAMBOB` are public sample values. Never commit real keys.
- **`allNamespaces: true`** in `02-identity-apikey.yaml` accepts matching key Secrets from
  any namespace, so anyone who can create a Secret can make a working key. For anything
  beyond a demo, remove it and keep the key Secrets in the Kuadrant resource's namespace.
- **Support status.** The Connectivity Link 1.5 documentation covers TelemetryPolicy for
  egress only, as Developer Preview. Check with Red Hat before using it in production.
- The sample Gateway uses plain HTTP. Add a TLS listener for real use.
