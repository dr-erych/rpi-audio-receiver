#!/bin/bash -e

set -o pipefail

case "$(dpkg --print-architecture)" in
  arm64) ;;
  armhf)
    if [[ "$(uname -m)" == armv6l ]]; then
      echo "Raspotify requires ARMv7 or newer. Use go-librespot on the original Pi Zero W." >&2
      exit 1
    fi
    ;;
  *) echo "This Raspberry Pi installer requires arm64 or armhf." >&2; exit 1 ;;
esac

echo "📦 Installing Raspotify"
echo
sudo apt-get -y install curl
curl -fsSL https://dtcooper.github.io/raspotify/install.sh | sh
RASPOTIFY_VERSION=$(dpkg-query -W -f='${Version}' raspotify)

echo "📦 Installed Raspotify ${RASPOTIFY_VERSION}"
echo

PRETTY_HOSTNAME=$(hostnamectl status --pretty | tr ' ' '-')
PRETTY_HOSTNAME=${PRETTY_HOSTNAME:-$(hostname)}

# Replace either commented defaults or previously configured values.
sudo python3 - "$PRETTY_HOSTNAME" <<'PYTHON'
import json
import re
import sys
from pathlib import Path

path = Path("/etc/raspotify/conf")
config = path.read_text()
for key, value in (("LIBRESPOT_NAME", json.dumps(sys.argv[1], ensure_ascii=False)),
                   ("LIBRESPOT_INITIAL_VOLUME", "20")):
    pattern = rf"^#?{key}=.*$"
    config, matches = re.subn(pattern, lambda _: f"{key}={value}", config, flags=re.MULTILINE)
    if not matches:
        config += f"\n{key}={value}\n"
path.write_text(config)
PYTHON

sudo systemctl restart raspotify

echo
echo "✅ Raspotify installation complete."
