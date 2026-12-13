#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION=${1:?укажите версию: bash deploy.sh 5.0}
PREFIX=kachan-01
PORT=8003
REGISTRY=localhost:6001
IMAGE=$REGISTRY/$PREFIX/probe:$VERSION

if [ "$(docker info --format '{{.Swarm.LocalNodeState}}')" != "active" ]; then
  docker swarm init --advertise-addr eth0
fi

if ! docker ps -a --format '{{.Names}}' | grep -qx "$PREFIX-registry"; then
  docker run -d \
    --name "$PREFIX-registry" \
    --restart unless-stopped \
    -p 6001:5000 \
    -v "$PREFIX-registry-data:/var/lib/registry" \
    registry:2
fi

until curl -sf "$REGISTRY/v2/" > /dev/null; do sleep 1; done

docker build --build-arg VERSION="$VERSION" -t "$IMAGE" .
docker push "$IMAGE"

VERSION="$VERSION" docker stack deploy --detach=false -c stack.yaml "$PREFIX"

SECONDS=0
until curl -sf -m 2 "127.0.0.1:$PORT/notes" > /dev/null; do
  if [ $SECONDS -ge 90 ]; then echo "приложение не ответило за 90 секунд" >&2; exit 1; fi
  sleep 2
done

curl -s "127.0.0.1:$PORT/notes"; echo
