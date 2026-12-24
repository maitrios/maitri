echo "Swap stock Mesa and vulkan-asahi to mesa-aurora and vulkan-aurora for linux-aurora 7.3+"

# The update that ships bin/maitri-update-apple-graphics still executes the
# previous bin/maitri-update in memory, which does not call it directly yet.
# Running it here covers that first update before reboot; bin/maitri-update
# also calls it directly so later 7.2 -> 7.3 upgrades are covered too.
maitri-update-apple-graphics
