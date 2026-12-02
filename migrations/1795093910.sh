echo "Relink agent skills for the maitri-make-* and maitri-contribute skills"

# web-game and maitri-app became maitri-make-game and maitri-make-app, and
# maitri-make-theme, maitri-make-plugin and maitri-contribute are new.
# Relinking drops the links to the old names and adds the new ones.
"$MAITRI_PATH/bin/maitri-agent-skills-link"
