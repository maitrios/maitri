# The region's session environment, such as China's Node and npm mirrors
# (docs/regions.md).
environment="$MAITRI_PATH/default/regions/$(maitri-region)/environment.conf"
if [[ -f $environment ]]; then
  install -D -m 644 "$environment" /etc/environment.d/60-maitri-region.conf
else
  rm -f /etc/environment.d/60-maitri-region.conf
fi
