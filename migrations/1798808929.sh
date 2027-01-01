echo "Read the [maitri] repository from the mirrorlist maitri-auth keeps"

# pacman.conf named the channel's GitHub Release; from here it includes
# /etc/pacman.d/maitri-mirrorlist, which points at maitri's package server once
# this machine is signed in. Without a sign-in it keeps the GitHub Release,
# which serves until maitri's repositories go private; after that, maitri
# update asks for a sign-in before it touches pacman.
legacy='^[[:space:]]*Server[[:space:]]*=[[:space:]]*https://github\.com/maitrios/maitri-pkgs/releases/download/(stable|edge)[[:space:]]*$'

if grep -Eq '^[[:space:]]*Include[[:space:]]*=[[:space:]]*/etc/pacman\.d/maitri-mirrorlist[[:space:]]*$' /etc/pacman.conf; then
  exit 0
fi

channel=$(sed -nE "s#$legacy#\\1#p" /etc/pacman.conf | head -n 1)
if [[ -z $channel ]]; then
  echo "[maitri] isn't maitri's stock repository in /etc/pacman.conf, so it's left as it is."
  exit 0
fi

# The mirrorlist first: pacman stops on an Include it can't read.
sudo maitri-auth-helper channel "$channel"
sudo sed -i -E "s#$legacy#Include = /etc/pacman.d/maitri-mirrorlist#" /etc/pacman.conf
