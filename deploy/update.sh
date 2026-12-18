#!/usr/bin/env bash
# Installed outside the checkout as the forced command for the Actions SSH key.
set -euo pipefail
[[ ${SSH_ORIGINAL_COMMAND:-} =~ ^[0-9a-f]{40}$ ]] || exit 64
exec 9>"$HOME/.ssh/searxng.lock"
flock -w 120 9
cd "$HOME/xiaolinlin-searxng"
for attempt in 1 2 3; do
  if timeout 60 git fetch --no-tags --depth=1 origin refs/heads/main; then
    break
  fi
  if [[ $attempt == 3 ]]; then exit 1; fi
  sleep 5
done
if [[ $(git rev-parse FETCH_HEAD) != "$SSH_ORIGINAL_COMMAND" ]]; then
  echo "The requested commit is no longer the head of main."
  exit 1
fi
git checkout --detach FETCH_HEAD
bash deploy/deploy.sh
