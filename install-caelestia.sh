#!/bin/sh
set -eu
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$repo_dir/payload/install-caelestia.sh" --install "$repo_dir/payload"
