hl.on("hyprland.start", function()
  -- Slow app launch fix -- set systemd and D-Bus activation vars before
  -- starting session services.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all")

  hl.exec_cmd("maitri-launch-shell")
  hl.exec_cmd("maitri-provision-first-run")
  -- The hidden browser keeps the environment it starts with all session, and a
  -- queued command may need the browser closed, so it starts after both and
  -- out of the way of the first frame.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all; maitri-provision-next-boot; sleep 2; systemctl --user start maitri-browser-prewarm.service")
  hl.exec_cmd("maitri-powerprofiles-init")
<<<<<<< HEAD
  hl.exec_cmd(o.launch("udiskie --automount --no-notify --no-tray"))
=======
  hl.exec_cmd("maitri-hyprland-software-rendering")
  hl.exec_cmd(o.launch("maitri-hyprland-monitor-watch"))
>>>>>>> upstream

  -- Defer background daemons that aren't needed for the first frame so
  -- maitri-shell brings up the desktop without competing for CPU and I/O.
  -- Encrypted drives unlock with their keyfile or ask for their password in the shell (maitri-drive-unlock).
  hl.exec_cmd("sleep 2 && " .. o.launch("maitri-drive-automount"))

  -- Run post-boot hooks after startup config has loaded.
  hl.exec_cmd("sleep 2 && maitri-hook post-boot")
end)
