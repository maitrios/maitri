echo "Install maitri-boot-secure for opt-in UEFI Secure Boot"

# maitri-boot-secure has no aarch64 build (install/maitri-x86_64-only.packages).
if maitri-hw-x86; then
  maitri-pkg-add maitri-boot-secure
fi
