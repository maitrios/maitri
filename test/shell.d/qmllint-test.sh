#!/bin/bash

set -euo pipefail

# shellcheck source=test/shell.d/base-test.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/base-test.sh"

qmllint_bin=""
if [[ -x /usr/lib/qt6/bin/qmllint ]]; then
  qmllint_bin="/usr/lib/qt6/bin/qmllint"
elif command -v qmllint >/dev/null 2>&1; then
  qmllint_bin=$(command -v qmllint)
elif command -v qmllint6 >/dev/null 2>&1; then
  qmllint_bin=$(command -v qmllint6)
fi

if [[ -z $qmllint_bin ]]; then
  if [[ -f /etc/os-release ]] && grep -q '^ID=arch$' /etc/os-release; then
    fail "qmllint is installed (expected /usr/lib/qt6/bin/qmllint from qt6-declarative)"
  fi
  skip "qmllint not installed on this host"
  exit 0
fi

qml_list=$(find "$ROOT/shell" -name '*.qml' -type f | sort)
[[ -n $qml_list ]] || fail "shell QML files exist under $ROOT/shell"
mapfile -t qml_files <<<"$qml_list"

# Expose the checkout's shell/ tree under the `qs` import URI so qmllint
# resolves `import qs.Commons` and `import qs.Ui` against this checkout.
import_root=$(mktemp -d)
trap 'rm -rf "$import_root"' EXIT
ln -s "$ROOT/shell" "$import_root/qs"

import_args=(-I "$import_root")
[[ -d /usr/lib/qt6/qml ]] && import_args+=(-I /usr/lib/qt6/qml)

json_out="$import_root/qmllint.json"
err_out="$import_root/qmllint.err"
"$qmllint_bin" --json "$json_out" "${import_args[@]}" "${qml_files[@]}" 2>"$err_out" || true

if [[ ! -s $json_out ]]; then
  fail "qmllint produced JSON report ($(cat "$err_out"))"
fi

# Match known Qt 6.12 / Quickshell .qmltypes diagnostics by file, category,
# and full message so other import and unresolved-type warnings still fail.
if violations=$(python3 - "$ROOT" "$json_out" "${qml_files[@]}" <<'PY'
import json, os, sys

root = os.path.realpath(sys.argv[1])
data = json.load(open(sys.argv[2]))
expected = {os.path.relpath(os.path.realpath(p), root) for p in sys.argv[3:]}

KNOWN_METADATA_BUGS = {
  ("shell/shell.qml", "import", "PostReloadHook was not found. Did you add all imports and dependencies?"),
  ("shell/plugins/bar/widgets/Tray.qml", "import", "SectionArea was not found. Did you add all imports and dependencies?"),
  ("shell/Ui/PopupCard.qml", "import", "HyprlandFocusGrab was not found. Did you add all imports and dependencies?"),
  ("shell/plugins/dock/DockWindow.qml", "import", "HyprlandFocusGrab was not found. Did you add all imports and dependencies?"),
  ("shell/shell.qml", "import", "GlobalShortcut was not found. Did you add all imports and dependencies?"),
}

# Quickshell 0.3.2 ships the Hyprland types in four submodules, but qmllint
# fails to resolve the public aggregate qmldir's imports from some files.
for path in (
  "shell/Commons/Style.qml",
  "shell/Ui/OverlayWindow.qml",
  "shell/plugins/bar/Bar.qml",
  "shell/plugins/bar/widgets/KeyboardLayout.qml",
  "shell/plugins/dock/Dock.qml",
  "shell/plugins/menu/Menu.qml",
  "shell/plugins/notifications/Service.qml",
  "shell/plugins/panels/display/PreviewGuard.qml",
  "shell/plugins/services/remote-session/Service.qml",
  "shell/services/BrightnessKeys.qml",
  "shell/shell.qml",
):
  KNOWN_METADATA_BUGS.add((path, "import", 'Warnings occurred while importing module "Quickshell.Hyprland":'))
  KNOWN_METADATA_BUGS.add((path, "import", "Failed to import Quickshell.Hyprland. Are your import paths set up properly?"))

# These properties refer to exported classes by bare C++ type name in the
# generated metadata, while their declarations use namespace-qualified names.
for path, value_type, prop in (
  ("shell/plugins/panels/bluetooth/Panel.qml", "BluetoothAdapter", "defaultAdapter"),
  ("shell/plugins/polkit/PolkitAgent.qml", "AuthFlow", "flow"),
):
  message = (f'Type "{value_type}" of property "{prop}" not found. '
             "This is likely due to a missing dependency entry or a type not being exposed declaratively.")
  KNOWN_METADATA_BUGS.add((path, "unresolved-type", message))

# The vendored display panel follows its own upstream. Match only these
# known imports so other unused imports in those files still fail lint.
VENDORED_UNUSED_IMPORTS = {
  "shell/plugins/panels/display/Panel.qml": "import QtQuick.Controls as Controls",
  "shell/plugins/panels/display/ProfileActionsMenu.qml": "import QtQuick.Controls",
  "shell/plugins/panels/display/ScaleField.qml": 'import "Model.js" as Model',
  "shell/plugins/panels/display/tests/qml/tst_ProfileActionsMenu.qml": "import QtQuick.Controls",
}

issues = []
reported = set()
for entry in data.get("files", []):
  rel = os.path.relpath(os.path.realpath(entry["filename"]), root)
  reported.add(rel)
  for w in entry.get("warnings", []):
    wid = w.get("id", "")
    msg = w.get("message", "")
    if (rel, wid, msg) in KNOWN_METADATA_BUGS:
      continue
    line = w.get("line", 0)
    if wid == "unused-imports" and msg == "Unused import" and rel in VENDORED_UNUSED_IMPORTS and line > 0:
      with open(os.path.join(root, rel), encoding="utf-8") as source:
        if source.read().splitlines()[line - 1].strip() == VENDORED_UNUSED_IMPORTS[rel]:
          continue
    issues.append(f"{rel}:{w.get('line', 0)}:{w.get('column', 0)}: [{wid}] {msg}")

missing = sorted(expected - reported)
for rel in missing:
  issues.append(f"{rel}:0:0: [missing-report] qmllint omitted file from JSON report")

if issues:
  print("\n".join(issues))
  sys.exit(1)
PY
); then
  pass "all ${#qml_files[@]} shell QML files pass qmllint"
else
  printf '%s\n' "$violations" >&2
  fail "shell QML files pass qmllint"
fi
