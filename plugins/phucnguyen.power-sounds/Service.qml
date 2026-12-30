import QtQuick
import Quickshell
import Quickshell.Services.UPower

Item {
  id: root

  readonly property string soundDir: "/usr/share/sounds/freedesktop/stereo/"
  property bool ready: false

  // onBattery starts out false until UPower answers, so on battery the shell
  // would play the unplug sound at every start. Ignore the first few seconds.
  Timer {
    interval: 3000
    running: true
    onTriggered: root.ready = true
  }

  Connections {
    target: UPower
    function onOnBatteryChanged() {
      if (!root.ready) return
      Quickshell.execDetached(["pw-play", root.soundDir + (UPower.onBattery ? "power-unplug.oga" : "power-plug.oga")])
    }
  }
}
