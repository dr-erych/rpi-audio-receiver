# Install the ALSA configuration from stdin, replacing legacy symlinks.
install_asound_config() (
  set -e
  local target_home=$1 temporary_config
  temporary_config=$(sudo mktemp /etc/asound.conf.XXXXXXXX)
  trap 'sudo rm -f "$temporary_config"' EXIT
  sudo tee "$temporary_config" >/dev/null
  sudo chmod 644 "$temporary_config"
  if [[ -e "$target_home/.asoundrc" || -L "$target_home/.asoundrc" ]]; then
    sudo mv --backup=numbered -T "$target_home/.asoundrc" "$target_home/.asoundrc.backup"
  fi
  sudo mv -T "$temporary_config" /etc/asound.conf
)
