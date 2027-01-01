# A language the install media preset (/etc/maitri/language) becomes this
# user's desktop language; the system step generated its locale.
code=
[[ -r /etc/maitri/language ]] && read -r code </etc/maitri/language
if [[ -n $code ]]; then
  "$MAITRI_PATH/bin/maitri-language" seed "$code" || echo "Could not set the preset language $code" >&2
fi
