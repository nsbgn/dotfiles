#!/bin/sh

if [ -z "$LIBRELINKUP_TOKEN" ]; then exit 1; fi

get_account_id(){
  read -r domain identity <<< $(
    jq -rR -n '
  env.LIBRELINKUP_TOKEN
  | split(".")[1] | @base64d | fromjson as {$id, $region}
  | "\(
    $region |
    if . == "ru" then
      "https://api.libreview.ru"
    elif . == "us" then
      "https://api.libreview.io"
    else
      "https://api-\($region).libreview.io"
    end) \($id)"
  ')
  local account_id="$(echo -n "$identity" | cksum --algorithm=sha256 --untagged | cut -d\  -f1)"
  echo $domain $account_id
}

get_token(){
  local email="$(basename "$PASSWORD_STORE_DIR/librelinkup.com/"* .gpg)"
  local password="$(pass show librelinkup.com/$email.gpg)"
  read -r domain account_id <<< "$(get_account_id)"
  curl -L -X POST --silent --compressed \
    -H "Cache-control: no-cache" \
    -H "Content-type: application/json" \
    -H "Product: llu.android" \
    -H "Version: 4.16.0" \
    -H "account-id: $account_id" \
    --data "{\"email\":\"$email\",\"password\": \"$password\"}" \
    "$domain/llu/auth/login"
}

read -r domain account_id <<< "$(get_account_id)"
while true; do
curl -L -X GET --silent --compressed \
  -H "Cache-control: no-cache" \
  -H "Content-type: application/json" \
  -H "Product: llu.android" \
  -H "Version: 4.16.0" \
  -H "Authorization: Bearer $LIBRELINKUP_TOKEN" \
  -H "account-id: $account_id" \
  "$domain/llu/connections" \
  | jq '.data[0].glucoseItem.Value'
  sleep 60
done
