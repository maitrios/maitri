echo "Install Gliff on aarch64, now that maitri's repositories build it there"

if maitri-hw-aarch64; then
  maitri-pkg-add gliff
fi
