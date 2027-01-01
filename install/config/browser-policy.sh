# Helium reads Chromium's managed policies and does not create their directory.
if maitri-pkg-present helium-browser-bin; then
  source "$MAITRI_PATH/install/helpers/browser-policy.sh"
  browser_policy_setup_dir /etc/chromium/policies/managed
fi
