#!/usr/bin/env bash
# Live smoke/compat test against a running worker (wrangler dev or deployed).
# Usage: BASE=http://localhost:8787 TOKEN_DIR=/tmp/mock ORIGIN=http://localhost:3000 [CORS_TEST=1] [LOCAL=1] ./smoke.sh
# TOKEN_DIR holds files: good expired badaud badiss forged (JWTs). Creates and removes test data.
BASE=${BASE:-http://localhost:8787}; T=${TOKEN_DIR:-/tmp/mock}; ORIGIN=${ORIGIN:-http://localhost:3000}
pass=0; fail=0
chk(){ # name expected actual
  if [[ "$3" == *"$2"* ]]; then pass=$((pass+1)); echo "ok   $1"; else fail=$((fail+1)); echo "FAIL $1 (want '$2', got '$3')"; fi; }
code(){ curl -s -o /dev/null -w '%{http_code}' "$@"; }
body(){ curl -s "$@"; }
G="Authorization: Bearer $(cat $T/good)"; J="Content-Type: application/json"
chk health 200 "$(code $BASE/health)"
chk health-body '"database":"up"' "$(body $BASE/health)"
chk feed 200 "$(code "$BASE/v1/feed?limit=5")"
chk feed-bad-limit 400 "$(code "$BASE/v1/feed?limit=abc")"
chk unknown-404 404 "$(code $BASE/v1/zzz)"
chk method-405 405 "$(code -X POST $BASE/health)"
chk no-token-401 401 "$(code $BASE/v1/profiles/me)"
chk no-token-body '"code":"unauthorized"' "$(body $BASE/v1/profiles/me)"
for n in expired badaud badiss forged; do chk jwt-$n 401 "$(code -H "Authorization: Bearer $(cat $T/$n)" $BASE/v1/profiles/me)"; done
chk jwt-garbage 401 "$(code -H 'Authorization: Bearer abc.def.ghi' $BASE/v1/profiles/me)"
chk me-before-404 404 "$(code -H "$G" $BASE/v1/profiles/me)"
chk upsert-invalid-422 422 "$(code -X PUT -H "$G" -H "$J" -d '{"handle":"A","display_name":""}' $BASE/v1/profiles/me)"
chk upsert-badjson-4xx 422 "$(code -X PUT -H "$G" -H "$J" -d '{"x":1}' $BASE/v1/profiles/me)"
chk upsert-ok 200 "$(code -X PUT -H "$G" -H "$J" -d '{"handle":"wtest_cf","display_name":"Worker Test","bio":"hi"}' $BASE/v1/profiles/me)"
chk me-after '"handle":"wtest_cf"' "$(body -H "$G" $BASE/v1/profiles/me)"
chk profile-public '"display_name":"Worker Test"' "$(body $BASE/v1/profiles/wtest_cf)"
chk profile-missing 404 "$(code $BASE/v1/profiles/no_such_user_x)"
chk post-ok 200 "$(code -X POST -H "$G" -H "$J" -d '{"caption":"merhaba worker","visibility":"public"}' $BASE/v1/posts)"
chk post-empty-422 422 "$(code -X POST -H "$G" -H "$J" -d '{"caption":"  "}' $BASE/v1/posts)"
chk feed-has-post "merhaba worker" "$(body "$BASE/v1/feed?limit=5&cb=$RANDOM")"
chk media-bad-mime-422 422 "$(code -X POST -H "$G" -H "$J" -d '{"mime_type":"application/zip","byte_size":10}' $BASE/v1/media/upload-url)"
chk media-bad-id-400 400 "$(code -H "$G" $BASE/v1/media/not-a-uuid/url)"
chk media-other-404 404 "$(code -H "$G" $BASE/v1/media/00000000-0000-4000-8000-000000000000/url)"
UP=$(body -X POST -H "$G" -H "$J" -d '{"mime_type":"image/png","byte_size":8}' $BASE/v1/media/upload-url)
chk upload-ticket '"method":"PUT"' "$UP"
MID=$(echo "$UP" | sed -E 's/.*"media_id":"([^"]+)".*/\1/'); URL=$(echo "$UP" | sed -E 's/.*"upload_url":"([^"]+)".*/\1/')
chk upload-put 200 "$(code -X PUT -H 'Content-Type: image/png' --data-binary 'ABCDEFGH' "$URL")"
if [[ -z "$LOCAL" ]]; then
  UP2=$(body -X POST -H "$G" -H "$J" -d '{"mime_type":"image/png","byte_size":8}' $BASE/v1/media/upload-url)
  URL2=$(echo "$UP2" | sed -E 's/.*"upload_url":"([^"]+)".*/\1/'); MID2=$(echo "$UP2" | sed -E 's/.*"media_id":"([^"]+)".*/\1/')
  chk upload-size-mismatch-403 403 "$(code -X PUT -H 'Content-Type: image/png' --data-binary 'ABCDEFGHIJKLMNOP' "$URL2")"
  code -X DELETE -H "$G" $BASE/v1/media/$MID2 >/dev/null
fi
chk complete 200 "$(code -X POST -H "$G" $BASE/v1/media/$MID/complete)"
DL=$(body -H "$G" $BASE/v1/media/$MID/url | sed -E 's/.*"url":"([^"]+)".*/\1/')
chk download-content ABCDEFGH "$(body "$DL")"
chk delete 200 "$(code -X DELETE -H "$G" $BASE/v1/media/$MID)"
[[ -n "$CORS_TEST" ]] && chk cors-allowed "access-control-allow-origin: $ORIGIN" "$(curl -si -H "Origin: $ORIGIN" $BASE/health | tr 'A-Z' 'a-z')"
chk cors-denied-none "NOACAO" "$(curl -si -H 'Origin: https://evil.example' $BASE/health | tr 'A-Z' 'a-z' | grep -q access-control-allow-origin && echo ACAO || echo NOACAO)"
[[ -n "$CORS_TEST" ]] && chk preflight-204 204 "$(code -X OPTIONS -H "Origin: $ORIGIN" -H 'Access-Control-Request-Method: POST' $BASE/v1/posts)"
chk preflight-evil-403 403 "$(code -X OPTIONS -H 'Origin: https://evil.example' $BASE/v1/posts)"
chk body-too-large 413 "$(head -c 3000000 /dev/zero | tr '\0' a | curl -s -o /dev/null -w '%{http_code}' -X POST -H "$G" -H "$J" --data-binary @- $BASE/v1/posts)"
chk sec-headers nosniff "$(curl -si $BASE/health | tr 'A-Z' 'a-z')"
CALL=$(body -X POST -H "$G" -H "$J" -d '{}' $BASE/v1/calls)
chk call-create '"channel"' "$CALL"
CH=$(echo "$CALL" | sed -E 's/.*"channel":"([^"]+)".*/\1/')
chk call-join '"channel"' "$(body -X POST -H "$G" $BASE/v1/calls/$CH/token)"
chk call-end '"ended":true' "$(body -X POST -H "$G" $BASE/v1/calls/$CH/end)"
chk call-unauth-401 401 "$(code -X POST $BASE/v1/calls)"
chk realtime-no-upgrade-426 426 "$(code -H "$G" $BASE/v1/realtime)"
chk realtime-unauth-401 401 "$(code --http1.1 -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' $BASE/v1/realtime)"
echo "passed=$pass failed=$fail"; [[ $fail -eq 0 ]]
