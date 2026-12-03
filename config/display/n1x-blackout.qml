// Lenovo Yoga 83N7: the OLED panel never goes below its own minimum glow.
// When the brightness is at its lowest step, cover the internal screen with a
// black overlay (black OLED pixels are unlit); remove it when brightness rises.
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

Window {
    id: win
    property string path: "file:///sys/class/backlight/nvidia_0/brightness"
    property bool force: Qt.application.arguments.indexOf("--test") >= 0
    property bool dark: force
    visible: dark
    color: "black"
    flags: Qt.FramelessWindowHint
    screen: {
        for (var i = 0; i < Qt.application.screens.length; i++)
            if (Qt.application.screens[i].name.indexOf("eDP") === 0) return Qt.application.screens[i]
        return Qt.application.screens[0]
    }
    width: screen.width; height: screen.height
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.scope: "n1x-blackout"

    MouseArea { anchors.fill: parent; cursorShape: Qt.BlankCursor; hoverEnabled: true }

    Timer {
        interval: 250; running: !win.force; repeat: true; triggeredOnStart: true
        onTriggered: {
            var x = new XMLHttpRequest()
            x.open("GET", win.path, false)
            try { x.send(); win.dark = parseInt(x.responseText) <= 1 } catch (e) {}
        }
    }
    Timer { interval: 4000; running: win.force; onTriggered: Qt.quit() }
}
