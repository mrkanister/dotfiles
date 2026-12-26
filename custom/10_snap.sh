#!/bin/bash
set -euo pipefail

install_snap() {
    local name="$1"
    local channel="$2"
    local tracking

    tracking=$(snap list "$name" 2> /dev/null | awk 'NR == 2 { print $4 }' || true)
    if [[ -z $tracking ]]; then
        sudo snap install "$name" --classic --channel="$channel"
    elif [[ $tracking != "$channel" ]]; then
        sudo snap refresh "$name" --channel="$channel"
    fi
}

install_snap go latest/stable
install_snap node 26/stable
