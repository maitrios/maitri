echo "Open text files in the default editor from every app"

# Setup > Default > Editor only steered maitri's own editor launches; Files
# and every other app kept opening text files in what mimeapps.list named,
# Neovim on older installs. Point text files at the editor handler, which
# follows that choice, except where the user picked an app themselves.
maitri-cmd-editor-mimetypes --unless-chosen
