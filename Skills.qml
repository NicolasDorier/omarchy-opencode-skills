import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui as Ui

Item {
  id: root
  property var shell: null
  readonly property string helper: decodeURIComponent(String(Qt.resolvedUrl("skills.py")).replace(/^file:\/\//, ""))
  property var skills: []
  property var changes: new Map()
  property string errorKey: ""
  readonly property var shown: skills.filter(s => s.key.toLowerCase().includes(search.text.trim().toLowerCase()))
  readonly property int overrideCount: shown.filter(s => choice(s) !== null).length

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function open(payload) {
    if (!win.shown) {
      win.shown = true
      fetch.running = true
    }
    Qt.callLater(() => search.forceActiveFocus())
  }
  function close() {
    win.shown = false
  }
  function dismiss() {
    if (shell) shell.hide("nicolasdorier.opencode-skills")
    else close()
  }
  function choice(skill) {
    return changes.has(skill.key) ? changes.get(skill.key) : skill.override
  }
  function setChoice(items, value) {
    const next = new Map(changes)
    for (const skill of items) {
      if (!skill.description && value !== null) continue
      if (value === skill.override) next.delete(skill.key)
      else next.set(skill.key, value)
    }
    changes = next
    errorKey = ""
  }

  Process {
    id: fetch
    command: ["python3", root.helper, "list"]
    stdout: StdioCollector { id: output; waitForEnd: true }
    onExited: function(code) {
      try {
        if (code !== 0) throw new Error()
        root.skills = JSON.parse(output.text)
        root.errorKey = ""
      } catch (_) {
        root.errorKey = "loadError"
      }
    }
  }
  Process {
    id: save
    command: ["python3", root.helper, "save"]
    stdinEnabled: true
    onStarted: {
      const values = Object.create(null)
      root.changes.forEach((value, key) => { values[key] = value })
      write(JSON.stringify(values) + "\n")
    }
    onExited: function(code) {
      if (code === 0) root.dismiss()
      else root.errorKey = "saveError"
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    font.family: Commons.Style.font.family
    font.pixelSize: Commons.Style.font.body
    color: Commons.Color.menu.text
    elide: Text.ElideRight
  }
  component Action: Ui.Button {
    focusable: true
    bordered: true
    opacity: enabled ? 1 : 0.45
  }

  Ui.OverlayWindow {
    id: win
    WlrLayershell.namespace: "nicolasdorier-opencode-skills"

    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
      MouseArea {
        anchors.fill: parent
        onClicked: if (!save.running) root.dismiss()
      }
    }

    Ui.BorderSurface {
      id: card
      anchors.centerIn: parent
      width: Math.max(0, Math.min(Commons.Style.space(780), win.width - 2 * Commons.Style.gapsOut))
      height: Math.max(0, Math.min(Commons.Style.space(740), win.height - 2 * Commons.Style.gapsOut))
      radius: Commons.Style.cornerRadius
      color: Commons.Color.menu.background
      fillGradient: Commons.Color.menu.backgroundGradient
      shadowSection: "menu"
      texture: Commons.Border.texture("menu")
      borderSpec: Commons.Border.surfaceSpec("menu", "border", Commons.Color.menu.border, Math.max(1, Commons.Style.space(2)))
      padding: Commons.Style.spacing.panelPadding

      MouseArea { anchors.fill: parent }
    }

    ColumnLayout {
      anchors.fill: card
      anchors.topMargin: card.contentTopInset
      anchors.rightMargin: card.contentRightInset
      anchors.bottomMargin: card.contentBottomInset
      anchors.leftMargin: card.contentLeftInset
      spacing: Commons.Style.space(10)
      enabled: !save.running
      Keys.onEscapePressed: root.dismiss()

      RowLayout {
        Layout.fillWidth: true
        Label {
          Layout.fillWidth: true
          text: strings.t("title")
          font.pixelSize: Commons.Style.font.title
          font.bold: true
        }
        Label {
          color: Commons.Color.accent
          text: strings.t("count").arg(Commons.I18n.formatNumber(root.overrideCount))
                                  .arg(Commons.I18n.formatNumber(root.shown.length))
        }
      }
      Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: strings.t("help")
      }
      RowLayout {
        Layout.fillWidth: true
        Ui.TextField {
          id: search
          Layout.fillWidth: true
          placeholderText: strings.t("search")
          Keys.onDownPressed: if (list.count) list.forceActiveFocus()
        }
        Action {
          text: strings.t(search.text.trim() ? "showMatches" : "show")
          enabled: root.shown.some(s => s.description && root.choice(s) !== true)
          onClicked: root.setChoice(root.shown, true)
        }
        Action {
          text: strings.t(search.text.trim() ? "hideMatches" : "hide")
          enabled: root.shown.some(s => s.description && root.choice(s) !== false)
          onClicked: root.setChoice(root.shown, false)
        }
        Action {
          text: strings.t(search.text.trim() ? "resetMatches" : "reset")
          enabled: root.overrideCount > 0
          onClicked: root.setChoice(root.shown, null)
        }
      }
      ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: root.shown
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}
        activeFocusOnTab: true
        Keys.onSpacePressed: if (currentItem && currentItem.enabled) currentItem.click()
        Keys.onReturnPressed: if (currentItem && currentItem.enabled) currentItem.click()
        Label {
          anchors.centerIn: parent
          visible: !list.count && !root.errorKey
          text: strings.t(fetch.running ? "loading" : "empty")
        }
        delegate: Controls.CheckBox {
          id: box
          required property var modelData
          required property int index
          width: ListView.view.width - Commons.Style.space(14)
          height: Commons.Style.space(58)
          padding: Commons.Style.space(8)
          spacing: Commons.Style.space(12)
          hoverEnabled: true
          focusPolicy: Qt.NoFocus
          readonly property var choice: root.choice(modelData)
          enabled: !!modelData.description || choice !== null
          tristate: true
          checkState: choice === null ? Qt.PartiallyChecked : choice ? Qt.Checked : Qt.Unchecked
          nextCheckState: function() {
            if (!modelData.description || checkState === Qt.Checked) return Qt.PartiallyChecked
            return checkState === Qt.PartiallyChecked ? Qt.Unchecked : Qt.Checked
          }
          Accessible.name: modelData.key
          Accessible.description: statusText.text
          onClicked: {
            list.currentIndex = index
            root.setChoice([modelData], checkState === Qt.PartiallyChecked ? null : checkState === Qt.Checked)
          }
          background: Rectangle {
            radius: Commons.Style.cornerRadius
            color: Commons.Style.controlFill(list.activeFocus && box.ListView.isCurrentItem,
                                              box.hovered, Commons.Color.foreground, Commons.Color.accent)
          }
          indicator: Rectangle {
            x: box.mirrored ? box.width - width - box.padding : box.padding
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: Commons.Style.space(19)
            implicitHeight: implicitWidth
            radius: Commons.Style.space(3)
            border.color: box.checked ? Commons.Color.accent : Commons.Color.muted
            color: box.checked ? Commons.Color.accent : "transparent"
            Label {
              anchors.centerIn: parent
              color: box.checked ? Commons.Color.background : Commons.Color.foreground
              text: box.checkState === Qt.PartiallyChecked ? "−" : box.checked ? "✓" : ""
              font.bold: true
            }
          }
          contentItem: Column {
            leftPadding: box.mirrored ? 0 : box.indicator.width + box.spacing
            rightPadding: box.mirrored ? box.indicator.width + box.spacing : 0
            spacing: Commons.Style.space(3)
            RowLayout {
              width: parent.width - parent.leftPadding - parent.rightPadding
              Label {
                Layout.fillWidth: true
                text: box.modelData.key
                font.bold: true
              }
              Label {
                id: statusText
                text: box.choice === null
                  ? strings.t(box.modelData.defaultOn ? "defaultOn" : "defaultOff")
                  : strings.t(box.choice ? "on" : "off")
                  color: box.choice === null ? Commons.Color.menu.text : Commons.Color.accent
                opacity: box.choice === null ? 0.7 : 1
              }
            }
            Label {
              width: parent.width - parent.leftPadding - parent.rightPadding
              text: box.modelData.description || strings.t("missing")
              opacity: 0.72
              font.pixelSize: Commons.Style.font.caption
            }
          }
        }
      }
      RowLayout {
        Layout.fillWidth: true
        Label {
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: strings.t(root.errorKey || "apply")
          color: root.errorKey ? Commons.Color.urgent : Commons.Color.menu.text
        }
        Action {
          text: strings.t(root.changes.size ? "cancel" : "close")
          onClicked: root.dismiss()
        }
        Action {
          visible: root.errorKey === "loadError"
          text: strings.t("retry")
          onClicked: { root.errorKey = ""; fetch.running = true }
        }
        Action {
          visible: root.errorKey !== "loadError"
          text: strings.t("save")
          enabled: root.changes.size > 0
          selected: enabled
          onClicked: save.running = true
        }
      }
    }
  }
}
