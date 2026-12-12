#!/bin/bash -e

main() {
  local card target_home playback_devices device
  card=$(select_usb_playback_card /proc/asound)
  playback_devices=(/proc/asound/"$card"/pcm*p)
  device=${playback_devices[0]##*/pcm}
  device=${device%p}
  target_home=$(getent passwd "${SUDO_USER:-$(id -un)}" | cut -d: -f6)
  [[ -d "$target_home" ]] || { echo "Could not resolve the install user's home." >&2; return 1; }

  source "$(dirname "$0")/scripts/install-asound-config.sh"
  install_asound_config "$target_home" <<CONFIG
pcm.!default {
  type plug
  slave.pcm "hw:CARD=$card,DEV=$device"
}
ctl.!default {
  type hw
  card "$card"
}
CONFIG

  echo "✅ USB playback configured for ALSA card $card."
}

select_usb_playback_card() {
  local card_dir card cards=()
  for card_dir in "$1"/card[0-9]*; do
    [[ -f "$card_dir/usbid" ]] || continue
    compgen -G "$card_dir/pcm*p" >/dev/null || continue
    card=$(cat "$card_dir/id") || return 1
    cards+=("$card")
  done

  case ${#cards[@]} in
    0) echo "Connect a USB playback device and run the installer again." >&2; return 1 ;;
    1) echo "${cards[0]}" ;;
    *)
      echo "Choose the USB playback card:" >&2
      select card in "${cards[@]}"; do
        if [[ -n "$card" ]]; then echo "$card"; return; fi
        echo "Enter a number from the list." >&2
      done
      return 1
      ;;
  esac
}

main
