echo "Move the agent account dispatchers to ~/.local/state/maitri"

# ~/.local/share/maitri is a link to /usr/share/maitri on an install upgraded
# from maitri 3, where the dispatchers can't be written. Any an earlier release
# wrote in the old directory stay: a session from before this has only those.
pam_env=/etc/security/pam_env.conf
if grep -qF '@{HOME}/.local/share/maitri/agent-accounts/bin' "$pam_env"; then
  sudo sed -i 's|@{HOME}/\.local/share/maitri/agent-accounts/bin|@{HOME}/.local/state/maitri/agent-accounts/bin|' "$pam_env"
fi

maitri-agent-account-dispatch
