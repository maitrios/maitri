echo "Give the HP OmniBook 3 working speakers and microphones"

# See install/hardware/hp/fix-hp-omnibook-3-speakers.sh. The sound card comes
# with linux-maitri-dtbs' OmniBook 3 tree, so it comes up from the next boot.
# Migrations run once per user, so a later user finds the package installed
# and leaves the machine as it is.
if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match "OmniBook 3 Laptop" || maitri-pkg-present hp-omnibook-3-audio; then
  exit 0
fi

maitri-pkg-add hp-omnibook-3-audio
maitri-state set reboot-required
