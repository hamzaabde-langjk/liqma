#!/usr/bin/env bash
# usage: plugin-install.sh install <https repo url> | remove <plugin id>
# The repo address is checked here again before anything runs.
case "$1" in
  install)
    url="$2"
    if [[ ! "$url" =~ ^https://[A-Za-z0-9._~/-]+$ ]]; then
        echo "refusing a repository address that looks odd: $url" >&2
        exit 2
    fi
    omarchy plugin add "$url" --enable --yes ;;
  remove)
    if [[ ! "$2" =~ ^[A-Za-z0-9._-]+$ ]]; then
        echo "refusing odd plugin id: $2" >&2
        exit 2
    fi
    omarchy plugin remove "$2" --yes ;;
  *) echo "usage: plugin-install.sh install <url> | remove <id>" >&2; exit 64 ;;
esac
