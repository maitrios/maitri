import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons

// Fade from the desktop to the themed shutdown image before the session exits.
Item {
  id: root

  readonly property size referenceCanvasSize: Qt.size(3840, 2160)
  readonly property string themedImageUrl: Util.fileUrl("/var/lib/maitri/login/shutdown.png")
  readonly property string fallbackImageUrl: {
    var path = Quickshell.env("MAITRI_PATH")
    return path ? Util.fileUrl(path + "/assets/brand/heart.svg") : ""
  }

  property bool active: false
  property bool fadeStarted: false
  property bool useFallback: false
  property real coverOpacity: 0

  // Choose the physical-pixel scale for the shutdown icon.
  function imageDeviceScale(width, height, mmWidth, mmHeight) {
    if (!(width > 0) || !(height > 0) || !(mmWidth > 0) || !(mmHeight > 0)) return 1
    if ((mmWidth === 160 && (mmHeight === 90 || mmHeight === 100)) ||
        (mmWidth === 16 && (mmHeight === 9 || mmHeight === 10))) {
      return 1
    }

    var dpiX = Math.floor((254 * width) / (10 * mmWidth + 10))
    var dpiY = Math.floor((254 * height) / (10 * mmHeight + 10))
    if (dpiX <= 96 || dpiY <= 96) {
      var big = Math.max(width, height)
      var small = Math.min(width, height)
      if (big / small === 1.5) return (big > 1799 && small > 1199) ? 2 : 1
      return (big > 2879 && small > 1619) ? 2 : 1
    }

    var diagInches = Math.sqrt(mmWidth * mmWidth + mmHeight * mmHeight) / 25.4
    var dpi = Math.sqrt(width * width + height * height) / diagInches
    return (dpi / (diagInches < 20.0 ? 135.0 : 110.0)) > 1.625 ? 2 : 1
  }

  // Above the 4K reference canvas, scale the image by the smallest whole factor.
  function imageUnitFor(monitor, screen) {
    var info = monitor ? monitor.lastIpcObject : null
    var dpr = screen && screen.devicePixelRatio > 0 ? screen.devicePixelRatio : 1
    var physW = info && info.width > 0 ? info.width : Math.round((screen ? screen.width : 0) * dpr)
    var physH = info && info.height > 0 ? info.height : Math.round((screen ? screen.height : 0) * dpr)
    var hyprScale = monitor && monitor.scale > 0 ? monitor.scale : dpr
    var deviceScale = imageDeviceScale(physW, physH, info ? (info.physicalWidth || 0) : 0, info ? (info.physicalHeight || 0) : 0)
    var scale = Math.max((physW / deviceScale) / referenceCanvasSize.width, (physH / deviceScale) / referenceCanvasSize.height)
    var imgScale = scale <= 1 ? 1 : Math.ceil(scale)
    return (imgScale * deviceScale) / hyprScale
  }

  function show() {
    Hyprland.refreshMonitors()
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
      readonly property real imageUnit: root.imageUnitFor(Hyprland.monitorFor(modelData), modelData)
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
        color: root.useFallback ? "#0f0a18" : "#000000"
        opacity: root.coverOpacity
        clip: true

        Image {
          id: shutdownImage
          anchors.centerIn: parent
          width: implicitWidth * panel.imageUnit
          height: implicitHeight * panel.imageUnit
          source: root.useFallback ? root.fallbackImageUrl : root.themedImageUrl
          cache: false
          smooth: false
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
