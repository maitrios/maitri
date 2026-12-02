echo "Give the HP OmniBook Ultra 14 working speakers and microphones"

# See install/hardware/hp/fix-hp-omnibook-ultra-14-speakers.sh. Migrations run
# once per user, so a later user finds the package installed and leaves the
# machine as it is.
if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match-device-tree hp,omnibook-ultra-kg0xxx || maitri-pkg-present hp-omnibook-ultra-14-audio; then
  exit 0
fi

maitri-pkg-add hp-omnibook-ultra-14-audio
maitri-state set reboot-required
