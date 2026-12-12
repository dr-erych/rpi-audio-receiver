#!/bin/bash -e

TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

if [ -z "$TARGET_HOME" ] || [ ! -d "$TARGET_HOME" ]; then
  echo "Could not resolve home directory for user $TARGET_USER"
  exit 1
fi

echo "📦 Installing M-Audio MobilePre firmware"
echo
sudo apt-get install -y --no-install-recommends build-essential wget unzip
(
  build_dir=$(mktemp -d)
  trap 'rm -rf "$build_dir"' EXIT
  cd "$build_dir"
  wget -O madfu-firmware.zip https://github.com/osxmidi/madfu-firmware-mirror/zipball/master
  unzip madfu-firmware.zip
  cd osxmidi-madfu-firmware-mirror-*/
  ./configure
  make
  sudo make install
)

# Use the stable ALSA card name instead of a numeric card index.
# Numeric ALSA indexes such as card 0/card 1 can change depending on boot timing,
# especially after power loss. MobilePre is the expected USB audio interface.
source "$(dirname "$0")/scripts/install-asound-config.sh"
install_asound_config "$TARGET_HOME" <<'EOF'
pcm.!default {
  type asym
  playback.pcm {
    type plug
    slave.pcm "output"
  }
  capture.pcm {
    type plug
    slave.pcm "input"
  }
}

pcm.output {
  type plug
  slave.pcm "hw:CARD=MobilePre,DEV=0"
}

pcm.input {
  type plug
  slave.pcm "hw:CARD=MobilePre,DEV=0"
}

ctl.!default {
  type hw
  card MobilePre
}
EOF

echo
echo "✅ M-Audio MobilePre setup complete."
echo "🔁 Reboot required: sudo reboot"
