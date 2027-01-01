#!/bin/bash
#
# The Ubuntu package is soon too old for YouTube, so use the official release,
# which can update itself. The package remains installed for its dependencies.

set -euo pipefail

YT_DLP="$HOME/.local/bin/yt-dlp"

if [ -x "$YT_DLP" ]; then
    "$YT_DLP" --update
    exit
fi

mkdir --parents "${YT_DLP%/*}"
curl --fail --silent --show-error --location --output "$YT_DLP" \
    "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp"
chmod +x "$YT_DLP"
