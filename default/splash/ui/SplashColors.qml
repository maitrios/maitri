import QtQuick
import Quickshell
import Quickshell.Io

// The theme's colors for the splash and the login screen, as
// maitri-theme-set-splash-colors writes them, with Amethyst defaults for any
// it leaves out. The boot splash's copy comes off the unencrypted ESP,
// so anything but a known key with a #rrggbb value is ignored.
Scope {
  id: root

  required property string path

  readonly property var colors: {
    const result = {
      background: "#0f0a18",
      foreground: "#e6e9f0",
      accent: "#b08cff",
      error: "#fd8993"
    }
    for (const line of file.text().split("\n")) {
      const match = /^(background|foreground|accent|error)=(#[0-9a-fA-F]{6})$/.exec(line.trim())
      if (match) result[match[1]] = match[2]
    }
    return result
  }

  FileView {
    id: file
    path: root.path
    blockLoading: true
    printErrors: false
  }
}
