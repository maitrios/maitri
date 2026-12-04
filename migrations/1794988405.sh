echo "Link every agent skill from the maitri tree in use"

# Skills were linked once, at first login, so skills shipped since (web-game)
# never reached existing installs, and a dev-linked checkout's agents kept
# reading the package's copies.
"$MAITRI_PATH/bin/maitri-agent-skills-link"
