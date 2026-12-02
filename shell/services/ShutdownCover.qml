import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

// Fade from the desktop to the themed shutdown image before the session exits.
Item {
  id: root

  readonly property string themedImageUrl: Util.fileUrl("/var/lib/maitri/login/shutdown.png")
  readonly property string fallbackImageUrl: {
    var path = Quickshell.env("MAITRI_PATH")
    return path ? Util.fileUrl(path + "/default/splash/shutdown.png") : ""
  }

  property bool active: false
  property bool fadeStarted: false
  property bool useFallback: false
  property real coverOpacity: 0

  function show() {
    if (!active) {
      fadeIn.stop()
      coverOpacity = 0
      fadeStarted = false
      useFallback = false
      active = true
      safetyTimer.restart()
      Qt.callLater(startFadeIfReady)
    }
    return String(fadeIn.duration)
  }

  // Snap straight back to the desktop when an exit is rejected so the failure
  // notification is immediately visible.
  function hide() {
    safetyTimer.stop()
    fadeIn.stop()
    active = false
    fadeStarted = false
    useFallback = false
    coverOpacity = 0
  }

  function startFadeIfReady() {
    if (!active || fadeStarted) return
    if (Quickshell.screens.length > 0 && covers.instances.length < Quickshell.screens.length) return
    for (var i = 0; i < covers.instances.length; i++) {
      if (!covers.instances[i].imageReady) return
    }
    fadeStarted = true
    if (fadeIn.duration > 0) fadeIn.restart()
    else coverOpacity = 1
  }

  // Full-screen transition rather than a repeated UI control; matches
  // startup-cover.qml's 420 ms fade-out (agents/skills/motion.md).
  NumberAnimation {
    id: fadeIn
    target: root
    property: "coverOpacity"
    from: 0
    to: 1
    duration: Style.duration(400)
    easing.type: Easing.OutCubic
  }

  // Never leave the desktop permanently covered if the exit request is aborted.
  Timer {
    id: safetyTimer
    interval: 15000
    onTriggered: root.hide()
  }

  Variants {
    id: covers
    model: root.active ? Quickshell.screens : []

    PanelWindow {
      id: panel
      required property var modelData
      readonly property bool imageReady: shutdownImage.status === Image.Ready ||
        (shutdownImage.status === Image.Error && (root.useFallback || !root.fallbackImageUrl))

      screen: modelData
      // Keep the window surface transparent and animate opacity on the inner
      // rectangle so mapping the window cannot flash black before the fade.
      color: "transparent"
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "maitri-shutdown"

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.BlankCursor
      }

      Component.onCompleted: {
        if ("cursorShape" in WlrLayershell) WlrLayershell.cursorShape = Qt.BlankCursor
        root.startFadeIfReady()
      }

      onImageReadyChanged: root.startFadeIfReady()

      Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.coverOpacity
        clip: true

        Image {
          id: shutdownImage
          anchors.centerIn: parent
          // Both PNGs are 180 logical pixels square, as in the native splash.
          source: root.useFallback ? root.fallbackImageUrl : root.themedImageUrl
          cache: false
          asynchronous: true
          onStatusChanged: {
            if (status === Image.Error && !root.useFallback && root.fallbackImageUrl) {
              root.useFallback = true
            }
          }
        }
      }
    }
  }
}
