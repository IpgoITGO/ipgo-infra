#!/usr/bin/env bash
# 승인한 Client·Server SHA를 한 폴더로 조립한다.
# 사용: vercel/assemble.sh <client-sha-40자리> <server-sha-40자리> <출력-폴더>
set -euo pipefail

client_sha=${1:?Client 커밋 SHA(40자리)가 필요합니다}
server_sha=${2:?Server 커밋 SHA(40자리)가 필요합니다}
out=${3:?출력 폴더가 필요합니다}
client_repo=${CLIENT_REPO:-https://github.com/IpgoITGO/ipgo-client.git}
server_repo=${SERVER_REPO:-https://github.com/IpgoITGO/ipgo-server.git}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

for sha in "$client_sha" "$server_sha"; do
  if [[ ! $sha =~ ^[0-9a-f]{40}$ ]]; then
    echo "SHA는 소문자 40자리여야 합니다: $sha" >&2
    exit 2
  fi
done
if [[ -e $out ]] && [[ -n $(ls -A "$out") ]]; then
  echo "출력 폴더가 비어 있지 않습니다: $out" >&2
  exit 2
fi

fetch() {
  local repo=$1 sha=$2 dir=$3 actual
  mkdir -p "$dir"
  git -C "$dir" init -q
  git -C "$dir" fetch -q --depth 1 "$repo" "$sha"
  git -C "$dir" checkout -q --detach FETCH_HEAD
  actual=$(git -C "$dir" rev-parse HEAD)
  if [[ $actual != "$sha" ]]; then
    echo "가져온 SHA가 다릅니다: $actual" >&2
    exit 1
  fi
  rm -rf "$dir/.git"
}

fetch "$client_repo" "$client_sha" "$out/client"
fetch "$server_repo" "$server_sha" "$out/server"
# Client 단독 배포용 설정은 쓰지 않는다. 라우팅·빌드는 최상위 vercel.json만 기준으로 한다.
rm -f "$out/client/vercel.json"
cp "$here/vercel.json" "$out/vercel.json"
printf 'client=%s\nserver=%s\n' "$client_sha" "$server_sha" >"$out/SOURCES"
echo "조립 완료: $out (client $client_sha, server $server_sha)"
