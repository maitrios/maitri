echo "Relink agent skills for the maitri-diagnose-crash rename"

# diagnose-crash became maitri-diagnose-crash. Relinking drops the links to
# the old name and adds the new one.
"$MAITRI_PATH/bin/maitri-agent-skills-link"
