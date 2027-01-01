echo "Move Dell XPS Panther Lake installs from linux-ptl to the stock kernel"

# maitri-pkgs retired linux-ptl, so it would stop getting updates. Its i915 Panel
# Replay and eDP adaptive-sync patches still aren't in mainline; the stock kernel
# runs these machines without them. linux-ptl stays installed as a fallback.
maitri-pkg-present linux-ptl || exit 0

maitri-pkg-add linux linux-headers

# The installer pinned the boot menu to linux-ptl alone.
sudo rm -f /etc/limine-entry-tool.d/zz-dell-xps-panther-lake.conf /etc/limine-entry-tool.d/dell-xps-panther-lake.conf

if maitri-boot-direct >/dev/null 2>&1; then
  echo "Direct Boot still loads linux-ptl's image, so keep linux-ptl installed for now. To move over: turn Direct Boot off in Setup > Direct Boot,"
  echo "run 'maitri kernel set linux' and reboot, remove linux-ptl with 'maitri-pkg-drop linux-ptl linux-ptl-headers', then turn Direct Boot back on."
  exit 0
fi

maitri-kernel set linux
echo "Once the stock kernel boots fine, remove linux-ptl with: maitri-pkg-drop linux-ptl linux-ptl-headers"
