echo "Give the Acer Aspire 16 AI (A16-11M) working speakers and microphones"

# See install/hardware/acer/fix-acer-aspire-16-ai-speakers.sh. The sound card
# comes with linux-maitri-dtbs' Aspire 16 AI tree, so it comes up from the
# next boot. Migrations run once per user, so a later user finds the package
# installed and leaves the machine as it is.
if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match "Aspire A16-11M" || maitri-pkg-present acer-aspire-16-ai-audio; then
  exit 0
fi

maitri-pkg-add acer-aspire-16-ai-audio
maitri-state set reboot-required
