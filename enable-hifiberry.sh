#!/bin/bash -e

main() {
  local card
  card=$(select_overlay /proc/device-tree/hat)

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
  local hat_dir=$1 vendor product overlay
  if [[ -r "$hat_dir/vendor" && -r "$hat_dir/product" ]]; then
    vendor=$(tr -d '\0' < "$hat_dir/vendor")
    product=$(tr -d '\0' < "$hat_dir/product")
    case "$vendor" in
      HiFiBerry|"HiFiBerry (Modul 9 LLC)")
        if overlay=$(overlay_for_model "${product#HiFiBerry }"); then
          echo "Detected $product. Using hifiberry-$overlay." >&2
          echo "$overlay"
          return
        fi
        ;;
    esac
  fi

  echo "Could not identify a supported HiFiBerry board. Choose your model:" >&2
  local model
  local models=(
    'DAC' 'DAC Zero' 'DAC+ Light' 'DAC+ Standard' 'DAC+ Pro' 'DAC2 Pro'
    'DAC+ ADC' 'DAC+ ADC Pro' 'DAC2 ADC Pro' 'DAC+ DSP'
    'Digi+' 'Digi+ Pro' 'Digi2 Standard' 'Digi2 Pro'
    'MiniAmp' 'Amp+' 'Amp2' 'Amp4'
  )
  select model in "${models[@]}"; do
    if [[ -n "$model" ]]; then
      overlay_for_model "$model"
      return
    fi
    echo "Enter a number from the list." >&2
  done
  echo "No board selected." >&2
  return 1
}

overlay_for_model() {
  case "$1" in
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
