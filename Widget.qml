import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.sjprateek.caffeine-timer"

  readonly property string home: Quickshell.env("HOME")
  readonly property string deadlinePath: home + "/.local/state/omarchy/caffeine-until"
  readonly property string stayAwakeFallbackPath: home + "/.local/state/omarchy/indicators/stay-awake"
  readonly property var idleService: bar?.shell?.firstPartyServiceFor("omarchy.idle")
  readonly property bool stateKnown: idleService ? idleService.stayAwakeStateLoaded : true
  // The stay-awake file is only a fallback for a shell without the idle service.
  readonly property bool awake: idleService ? idleService.stayAwake : fallbackFile.loaded
  property real deadline: 0
  property real now: Date.now() / 1000
  readonly property real remaining: awake && deadline > 0 ? Math.max(0, deadline - now) : -1
  readonly property bool popupOpen: menu.open

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Scripts ship inside the plugin; resolve its own directory, not ~/.local/bin.
  readonly property string pluginDir: Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "").replace(/\/$/, "")

  function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
  function bin(name) { return shellQuote(pluginDir + "/bin/" + name) }

  function caffeinate(minutes) {
    var cmd = bin("caffeinate") + (minutes > 0 ? " " + minutes : "")
    bar.run(cmd)
    menu.open = false
  }

  function decaffeinate() {
    bar.run(bin("decaffeinate"))
    menu.open = false
  }

  function close() { menu.open = false }

  function formatRemaining(seconds) {
    var mins = Math.ceil(seconds / 60)
    var h = Math.floor(mins / 60)
    var m = mins % 60
    return h > 0 ? h + "h " + m + "m" : m + "m"
  }

  function readDeadline(content) {
    var v = parseInt(String(content || "").trim(), 10)
    root.deadline = isFinite(v) && v > 0 ? v : 0
    root.now = Date.now() / 1000
    root.checkExpiry()
  }

  function checkExpiry() {
    if (root.awake && root.deadline > 0 && root.now >= root.deadline) {
      root.deadline = 0
      root.decaffeinate()
    }
  }

  // Turned off from elsewhere: a leftover deadline would switch the next
  // manual stay-awake off early.
  onAwakeChanged: {
    if (!awake && deadline > 0) removeStaleDeadline()
    deadlineFile.reload()
  }

  // A deadline left behind while the shell was down and stay-awake was off.
  onStateKnownChanged: if (stateKnown && !awake && deadline > 0) removeStaleDeadline()

  // Removes the file only if it still holds the value this widget saw, so a
  // deadline the CLI wrote in the meantime survives.
  function removeStaleDeadline() {
    removeDeadline.command = ["sh", "-c", '[ "$(cat "$1" 2>/dev/null)" = "$2" ] && rm -f "$1"', "sh", root.deadlinePath, String(root.deadline)]
    root.deadline = 0
    removeDeadline.running = true
  }

  Process { id: removeDeadline }

  FileView {
    id: deadlineFile
    path: root.deadlinePath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readDeadline(text())
    onLoadFailed: root.readDeadline("")
  }

  FileView {
    id: fallbackFile
    path: root.idleService ? "" : root.stayAwakeFallbackPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }

  // Runs whenever awake, not only while a deadline is known: file watching may
  // miss a deadline created after stay-awake was already on. Expiry is checked
  // in readDeadline, i.e. only on freshly reloaded contents.
  Timer {
    interval: 30000
    repeat: true
    running: root.awake
    onTriggered: deadlineFile.reload()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.awake ? "" : "󰛊"
    dimmed: !root.awake
    active: root.awake
    useActiveColor: false
    slotSize: Style.bar.statusSlot
    tooltipText: !root.awake ? strings.t("tooltip.off")
      : root.remaining >= 0 ? strings.t("tooltip.remaining").arg(root.formatRemaining(root.remaining))
      : strings.t("tooltip.on")

    onPressed: function(b) {
      if (!root.bar) return
      if (b === Qt.RightButton) {
        deadlineFile.reload()
        menu.open = !menu.open
      } else if (b === Qt.LeftButton) {
        if (root.awake) root.decaffeinate()
        else root.caffeinate(0)
      }
    }
  }

  PopupCard {
    id: menu
    anchorItem: root
    owner: root
    bar: root.bar
    contentWidth: menu.fittedContentWidth(Style.space(200))
    contentHeight: menu.fittedContentHeight(menuColumn.implicitHeight)

    Column {
      id: menuColumn
      anchors.fill: parent
      spacing: Style.space(2)

      Text {
        text: strings.t("menu.title")
        textFormat: Text.PlainText
        color: root.bar ? root.bar.barForeground : Commons.Color.foreground
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        bottomPadding: Style.space(4)
      }

      Repeater {
        model: [
          { key: "menu.m15", minutes: 15 },
          { key: "menu.m30", minutes: 30 },
          { key: "menu.h1", minutes: 60 },
          { key: "menu.h2", minutes: 120 },
          { key: "menu.indefinite", minutes: 0 },
          { key: "menu.off", minutes: -1 }
        ]
        delegate: Button {
          required property var modelData
          width: menuColumn.width
          leftAlign: true
          text: strings.t(modelData.key)
          onClicked: modelData.minutes < 0 ? root.decaffeinate() : root.caffeinate(modelData.minutes)
        }
      }
    }
  }
}
