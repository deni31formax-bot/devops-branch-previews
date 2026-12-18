#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $# == 2 && $1 =~ ^(up|down|show)$ ]] || { echo "Usage: $0 up|down|show branch"; exit 2; }
b=$2
git check-ref-format "refs/heads/$b" || exit 2
key=$(printf %s "$b" | sha256sum | cut -c1-12)
name=v4-$key
exec 9>"$(git rev-parse --git-dir)/preview-$key.lock"
flock 9
docker_cmd() {
    if [[ -w /var/run/docker.sock ]]; then docker "$@"; else sudo docker "$@"; fi
}
inspect() { docker_cmd inspect --type container -f "$1" "$name"; }
probe() {
    local port body
    port=$(docker_cmd port "$name" 8000/tcp)
    for i in {1..25}; do
        if body=$(curl -fs --max-time 2 "http://$port/"); then
            echo "$b  $name  $(inspect '{{.Id}}' | cut -c1-12)  $port  HTTP 200  $body"
            return
        fi
        sleep 0.2
    done
    echo "HTTP check failed: $name" >&2
    return 1
}
if [[ $1 == up ]]; then
    sha=$(git rev-parse --verify -q "refs/heads/$b^{commit}" || git rev-parse --verify -q "refs/remotes/origin/$b^{commit}") || {
        echo "ERROR: branch $b not found" >&2; exit 3; }
    echo "Git $b @ ${sha:0:12}"
fi
id=$(docker_cmd ps -aq --filter "name=^/${name}$")
if [[ -n $id ]]; then
    [[ $(inspect '{{index .Config.Labels "lab4.branch"}}') == "$b" ]] || { echo "Name occupied"; exit 4; }
fi
case $1 in
    down)
        if [[ -n $id ]]; then docker_cmd rm -f "$name"; fi
        echo "Absent: $b"; exit 0 ;;
    show) [[ -n $id ]] && probe; exit $? ;;
esac
if [[ -n $id && $(inspect '{{index .Config.Labels "lab4.sha"}}') == "$sha" ]]; then
    if [[ $(inspect '{{.State.Running}}') != true ]]; then docker_cmd start "$name"; fi
    echo "Reuse $name"
    probe
    exit
fi
tag="lab4/$name:$sha"
git archive "$sha" Dockerfile index.html | docker_cmd build -q -t "$tag" -
if [[ -n $id ]]; then docker_cmd rm -f "$name"; fi
docker_cmd run -d --name "$name" --label "lab4.branch=$b" --label "lab4.sha=$sha" \
    --read-only --cap-drop ALL -p 127.0.0.1::8000 "$tag" >/dev/null
probe || { docker_cmd rm -f "$name"; exit 5; }
