echo "Install Gliff, the Hyprland remote desktop over SSH"

# Gliff has no aarch64 build (install/maitri-x86_64-only.packages).
if maitri-hw-x86; then
  maitri-pkg-add gliff
fi
