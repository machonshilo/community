#!/usr/bin/env bash
# Routes community.machonshilo.org through the "workhorse" tunnel in the machonshilo.org Cloudflare account
# (remotely managed, shared by every Service on workhorse; the connector unit lives in machonshilo-listmonk).
#   community.machonshilo.org/admin* -> 127.0.0.1:9100 behind Access ("Staff" policy), on top of Flarum's own login
#   community.machonshilo.org        -> 127.0.0.1:9100, public
# Idempotent: rewrites just this hostname's rules and keeps every other rule (other Services) as is.
# Needs ~/.config/workhorse-tunnel/: api.token (Account·Cloudflare Tunnel·Edit, Account·Access: Apps and Policies·Edit,
# Zone·DNS·Edit on machonshilo.org) and tunnel.env (CF_ACCOUNT_ID, TUNNEL_ID, CF_TEAM, CF_ZONE_ID).
set -euo pipefail
CFG=~/.config/workhorse-tunnel
source "$CFG/tunnel.env"
TOKEN_FILE=$CFG/api.token
HOST=community.machonshilo.org
ORIGIN=http://127.0.0.1:9100
STAFF_POLICY=Staff   # reusable Access policy (allows the "Staff" rule group), made by the admin Hub's setup wizard

cf() { # METHOD PATH [JSON]
  local a=(-sS -X "$1" "https://api.cloudflare.com/client/v4$2" -H @- -H 'Content-Type: application/json')
  [[ $# -ge 3 ]] && a+=(--data "$3")
  printf 'Authorization: Bearer %s\n' "$(cat "$TOKEN_FILE")" | curl "${a[@]}"
}
ok() { jq -e '.success' >/dev/null <<<"$1" || { echo "Cloudflare API error: $(jq -c .errors <<<"$1")" >&2; exit 1; }; }

set_rules() { # HOST NEW_RULES_JSON_ARRAY: replaces HOST's rules, inserted before the catch-all
  local cur new
  cur=$(cf GET "/accounts/$CF_ACCOUNT_ID/cfd_tunnel/$TUNNEL_ID/configurations"); ok "$cur"
  new=$(jq -c --arg h "$1" --argjson add "$2" '
    (.result.config // {}) | .ingress = ((.ingress // []) as $i
      | [$i[] | select(.hostname != $h and .hostname != null)] + $add
      + ([$i[] | select(.hostname == null)] | if length == 0 then [{service:"http_status:404"}] else . end))
    | {config: .}' <<<"$cur")
  ok "$(cf PUT "/accounts/$CF_ACCOUNT_ID/cfd_tunnel/$TUNNEL_ID/configurations" "$new")"
}

dns() { # HOST: proxied CNAME to the tunnel
  local rec id body
  body=$(jq -nc --arg n "$1" --arg c "$TUNNEL_ID.cfargotunnel.com" '{type:"CNAME",name:$n,content:$c,proxied:true,comment:"Flarum via workhorse tunnel"}')
  rec=$(cf GET "/zones/$CF_ZONE_ID/dns_records?name=$1"); ok "$rec"
  id=$(jq -r '.result[0].id // empty' <<<"$rec")
  if [[ -n $id ]]; then ok "$(cf PUT "/zones/$CF_ZONE_ID/dns_records/$id" "$body")"; else ok "$(cf POST "/zones/$CF_ZONE_ID/dns_records" "$body")"; fi
}

access_app() { # DOMAIN NAME: Access app (DOMAIN may include a path), Staff policy; prints its AUD tag
  local apps pol id body r
  pol=$(cf GET "/accounts/$CF_ACCOUNT_ID/access/policies"); ok "$pol"
  pol=$(jq -r --arg n "$STAFF_POLICY" '[.result[] | select(.name == $n)][0].id // empty' <<<"$pol")
  [[ -n $pol ]] || { echo "no reusable Access policy named $STAFF_POLICY" >&2; exit 1; }
  apps=$(cf GET "/accounts/$CF_ACCOUNT_ID/access/apps"); ok "$apps"
  id=$(jq -r --arg h "$1" '[.result[] | select(.domain == $h)][0].id // empty' <<<"$apps")
  body=$(jq -nc --arg h "$1" --arg n "$2" --arg p "$pol" \
    '{name:$n, domain:$h, type:"self_hosted", session_duration:"24h", app_launcher_visible:true, policies:[{id:$p, precedence:1}]}')
  if [[ -n $id ]]; then r=$(cf PUT "/accounts/$CF_ACCOUNT_ID/access/apps/$id" "$body"); else r=$(cf POST "/accounts/$CF_ACCOUNT_ID/access/apps" "$body"); fi
  ok "$r"; jq -r .result.aud <<<"$r"
}

aud=$(access_app "$HOST/admin" "Community admin")
set_rules "$HOST" "$(jq -nc --arg h "$HOST" --arg s "$ORIGIN" --arg t "$CF_TEAM" --arg a "$aud" \
  '[{hostname:$h, path:"^/admin", service:$s, originRequest:{access:{required:true, teamName:$t, audTag:[$a]}}},
    {hostname:$h, service:$s}]')"
dns "$HOST"
echo "routed https://$HOST (/admin behind Access: $STAFF_POLICY)"
