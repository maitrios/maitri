# Installed Chrome and Chromium builds read initial_preferences beside their
# binaries. Helium uses its own defaults.
for browser_dir in /opt/google/chrome /usr/lib/chromium; do
  [[ -d $browser_dir ]] || continue
  echo '{"distribution":{"require_eula":false},"browser":{"theme":{"color_scheme":0,"color_scheme2":0}}}' > \
    "$browser_dir/initial_preferences"
done
