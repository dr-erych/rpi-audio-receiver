#!/bin/bash -e

main() {
  local card
  card=$(select_overlay /proc/device-tree)

  rm -f ~/.asoundrc ~/.asound.conf ~/asound.conf

  sudo tee /etc/asound.conf >/dev/null <<EOF
pcm.!default {
  type hw card 0
}
ctl.!default {
  type hw card 0
}
EOF

  grep -vi "dtparam=audio" /boot/firmware/config.txt | grep -vi "hifiberry" >/tmp/config.txt
  sed -i -e s/dtoverlay=vc4-kms-v3d/dtoverlay=vc4-kms-v3d,noaudio/g /tmp/config.txt
  echo dtoverlay=hifiberry-${card} >>/tmp/config.txt

  sudo chown $(sudo id -u):$(sudo id -g) /tmp/config.txt
  sudo mv /tmp/config.txt /boot/firmware/config.txt

  echo
  echo "✅ HiFiBerry setup complete."
  echo "🔁 Reboot required: sudo reboot"
}

select_overlay() {
  local device_tree=$1 hat_dir="$1/hat" vendor product overlay pi_model
  if [[ -r "$device_tree/model" ]]; then
    pi_model=$(tr -d '\0' < "$device_tree/model")
  fi
  if [[ -r "$hat_dir/vendor" && -r "$hat_dir/product" ]]; then
    vendor=$(tr -d '\0' < "$hat_dir/vendor")
    product=$(tr -d '\0' < "$hat_dir/product")
    case "$vendor" in
      HiFiBerry|"HiFiBerry (Modul 9 LLC)")
        if overlay=$(overlay_for_model "${product#HiFiBerry }" "$pi_model"); then
          echo "Detected $product. Using hifiberry-$overlay." >&2
          echo "$overlay"
          return
        fi
        ;;
    esac
  fi

  select_manual_overlay "$pi_model"
}

select_manual_overlay() {
  local pi_model=$1 group
  local shared_dacplus='DAC+ Standard / DAC+ Pro'
  local groups=('DAC / DAC Zero / DAC+ Light / DAC+ DSP / MiniAmp')

  if supports_shared_dacplus "$pi_model"; then
    groups+=("$shared_dacplus" 'Amp2 / Amp4' 'DAC2 Pro')
  else
    groups+=('DAC+ Standard / Amp2 / Amp4' 'DAC+ Pro / DAC2 Pro')
  fi
  groups+=('DAC+ ADC' 'DAC+ ADC Pro / DAC2 ADC Pro' 'Digi+ / Digi2 Standard' 'Digi+ Pro / Digi2 Pro' 'Amp+')

  echo "Could not identify a supported HiFiBerry board. Choose your model group:" >&2
  select group in "${groups[@]}"; do
    if [[ "$group" == "$shared_dacplus" ]]; then
      echo dacplus
      return
    fi
    if [[ -n "$group" ]]; then
      # Every model in this group uses the first model's overlay.
      overlay_for_model "${group%% / *}"
      return
    fi
    echo "Enter a number from the list." >&2
  done
  echo "No board selected." >&2
  return 1
}

supports_shared_dacplus() {
  [[ "$1" == 'Raspberry Pi Zero W Rev '* || "$1" == 'Raspberry Pi Zero 2 W Rev '* ]]
}

overlay_for_model() {
  case "$1" in
    'DAC+') supports_shared_dacplus "${2:-}" && echo dacplus ;;
    'DAC'|'DAC+ Light'|'DAC Zero'|'DAC+ Zero'|'DAC+ DSP'|MiniAmp) echo dac ;;
    'DAC+ Standard'|Amp2|Amp4) echo dacplus-std ;;
    'DAC+ Pro'|'DAC2 Pro') echo dacplus-pro ;;
    'DAC+ ADC') echo dacplusadc ;;
    'DAC+ ADC Pro'|'DAC2 ADC Pro') echo dacplusadcpro ;;
    'Digi+'|'Digi2 Standard') echo digi ;;
    'Digi+ Pro'|'Digi2 Pro') echo digi-pro ;;
    'Amp+') echo amp ;;
    *) return 1 ;;
  esac
}

main
