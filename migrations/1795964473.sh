echo "Start Chromium browsers that have no profile yet on the system title bar"

if maitri-pkg-present helium-browser-bin; then
  maitri-install-browser-extensions helium || exit 1
  source "$MAITRI_PATH/install/helpers/browser-policy.sh"
  browser_policy_setup_dir /etc/chromium/policies/managed
fi

# The earlier switch reached the profiles that existed when it ran. A browser
# that was installed and never opened had no profile and made its first on a
# frame of its own. This gives such a browser a
# first profile on the system title bar, and switches the ones made since.
#
# A running browser writes its own Preferences back when it exits, so one that
# is open is queued for the next login, which runs before it is open again.
if ! running=$(maitri-install-chromium-system-title-bar); then
  # It names the running browsers when they are why it failed. Failing with
  # none named is a write that did not go through, which stays pending.
  [[ -n $running ]] || exit 1

  maitri-provision-next-boot add maitri-install-chromium-system-title-bar
  maitri-state set reboot-required
fi
