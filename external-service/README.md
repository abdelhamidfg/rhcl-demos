# Protect an external API with Red Hat Connectivity Link

Publishes an API that runs outside OpenShift through a Gateway on the cluster, then
requires an API key for it. The external API does not change.

The example backend is `echo-api.3scale.net`, a public test API that returns the
request it received.

| File | What it does |
| --- | --- |
| `00-external-api.yaml` | ServiceEntry, DestinationRule and HTTPRoute for the external API |
| `01-authpolicy.yaml` | AuthPolicy that requires an API key on the route |
| `test-calls.sh` | Calls the API with no key, a wrong key and a valid key |

The YAML was checked against the upstream schemas (Istio 1.27, Gateway API 1.3,
Kuadrant 1.6). It has not been run on a cluster in this exact form.

## Before you start

- Connectivity Link and OpenShift Service Mesh 3, with a Gateway named `ingress` in
  `gateway-system` that uses the class `istio`. Red Hat does not support Istio
  resources such as ServiceEntry on the built-in class `openshift-default`.
- `oc`, `curl`, `jq` and `openssl` on your computer.
- Replace `api.external.example.com` with your host name.

## Demo

Set the gateway address and the public host name:

```bash
GW=<gateway-address>
HOST=$(oc get httproute backend-api -n gateway-system -o jsonpath='{.spec.hostnames[0]}')
```

If you do not have the route yet, run `oc apply -f 00-external-api.yaml` first.

### 1. Call the API without protection

```bash
curl -s -H "Host: $HOST" "http://$GW/demo?x=1" | jq '{method, path, args, host: .headers.HTTP_HOST}'
```

Expect an answer whose `host` is `echo-api.3scale.net`, although you called your own
host name. Anyone who can reach the gateway can make this call.

### 2. Create an API key

```bash
export KEY=$(openssl rand -hex 16)
oc create secret generic backend-api-alice -n kuadrant-system --from-literal=api_key="$KEY"
oc annotate secret backend-api-alice -n kuadrant-system secret.kuadrant.io/user-id=alice
oc label secret backend-api-alice -n kuadrant-system app=backend-api authorino.kuadrant.io/managed-by=authorino
```

Add the labels last. The key is loaded when it gets them, and later changes to the
annotation are not picked up.

### 3. Require the key

```bash
oc apply -f 01-authpolicy.yaml
oc wait authpolicy/backend-api -n gateway-system --for=condition=Enforced --timeout=60s
```

### 4. Test it

```bash
./test-calls.sh "$GW" "$HOST"
```

Expect `401` with no key, `401` with a wrong key and `200` with the valid key.
`key_received` should be `false`. If it is `true`, the route also sends the key to the
external API: add the `RequestHeaderModifier` filter from `00-external-api.yaml`.

## Clean up

```bash
oc delete authpolicy backend-api -n gateway-system --ignore-not-found
oc delete secret backend-api-alice -n kuadrant-system --ignore-not-found
```

The API is then open again. To remove it from the gateway as well, run
`oc delete -f 00-external-api.yaml`.

## Limits to know

- **HTTP only.** The calls use plain HTTP to keep the demo short. Use an HTTPS listener
  and a certificate for anything real.
- **Public test API.** Do not send real keys or customer data to `echo-api.3scale.net`,
  and do not use it for load tests.
- **Never commit real keys.** Create them on the cluster, as in step 2.
