# AMD's counterparts of nvidia-smi: rocminfo, amd-smi, and rocm-smi-lib, which btop's GPU panel reads AMD cards through.
# The HIP runtime comes with ollama-rocm, the one thing here that uses it.
if maitri-hw-x86 && maitri-hw-pci --class 03 '1002:*'; then
  MAITRI_PKG_DEFER=1 maitri-pkg-add rocminfo amdsmi rocm-smi-lib
fi
