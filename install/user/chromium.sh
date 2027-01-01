# Fresh installs seed Helium's flags from /etc/skel. Repair them here as well
# for existing home directories and register the extensions' native hosts.
maitri-install-browser-extensions helium

# Its first profile starts on the system title bar, for maitri's titlebar when
# it floats. A lock left in the profile directory by the image build reads as a
# running browser, so the next login gets the retry.
maitri-install-chromium-system-title-bar >/dev/null ||
  maitri-provision-next-boot add maitri-install-chromium-system-title-bar
