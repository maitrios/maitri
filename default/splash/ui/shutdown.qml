import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
  id: root
  settings.watchFiles: false

  function notifyReady() {
    if (!ready.running && !ready.sent) ready.start()
  }

  // Let the compositor present the image before releasing the shutdown job.
  Timer {
    id: ready
    property bool sent: false
    interval: 150
    onTriggered: {
      sent = true
      notify.running = true
    }
  }

  Process {
    id: notify
    command: ["/usr/bin/systemd-notify", "--ready"]
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property ShellScreen modelData
      screen: modelData
      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }
      color: "black"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "maitri-shutdown-splash"
      // maitri's Quickshell doesn't carry upstream's layershell cursor patch, so the cursor
      // is hidden only where Quickshell has the property; otherwise the splash would not load.
      Component.onCompleted: if ("cursorShape" in WlrLayershell) WlrLayershell.cursorShape = Qt.BlankCursor

      Image {
        anchors.centerIn: parent
        source: "file:///var/lib/maitri/login/shutdown.png"
        onStatusChanged: {
          if (status === Image.Ready) root.notifyReady()
          if (status === Image.Error) source = "../shutdown.png"
        }
      }
    }
  }
}
