# Start making this machine's pacman keyring, which post-install/pacman.sh
# moves into place (install/helpers/pacman-keyring.sh).
source "$MAITRI_INSTALL/helpers/pacman-keyring.sh"
maitri_pacman_keyring_start
