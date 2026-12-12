// Burbuja de voz: muestra qué está pasando cuando le hablas a Claude (Super+A).
// La controla el script ~/.local/bin/voz-claude por IPC:
//   qs ipc call voz estado <fase> <lo que ha oído> <texto>
//   qs ipc call voz ocultar
// Fases: escuchando · transcribiendo · pensando · respuesta · confirmar · cancelado · error
// Grande y con mucho contraste a propósito: tiene que leerse con una cámara apuntando a la pantalla.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: vz

    required property var theme

    property string fase: ""        // "" = oculta
    property string oido: ""        // lo que ha entendido Whisper
    property string texto: ""       // respuesta de Claude o acción a confirmar

    readonly property var info: ({
        "escuchando":     { titulo: "Te escucho…  (Esc para cancelar)", icono: "mic", color: vz.theme.bad },
        "transcribiendo": { titulo: "Transcribiendo…",      icono: "graphic_eq",   color: vz.theme.accent },
        "pensando":       { titulo: "Claude está en ello…", icono: "auto_awesome", color: vz.theme.accent },
        "respuesta":      { titulo: "Claude",               icono: "volume_up",    color: vz.theme.good },
        "confirmar":      { titulo: "¿Lo hago? Di «sí» o «no»", icono: "help",     color: vz.theme.warn },
        "cancelado":      { titulo: "Cancelado",            icono: "block",        color: vz.theme.dim },
        "error":          { titulo: "Algo ha fallado",      icono: "error",        color: vz.theme.bad }
    })
    readonly property var actual: info[fase] || info["pensando"]

    function poner(f, o, t) {
        fase = f;
        if (o !== "-") oido = o;     // "-" = deja lo que había
        texto = t;
        if (f === "escuchando") oido = "";
        // Las fases finales se esconden solas; confirmar espera a tu respuesta
        if (f === "respuesta" || f === "cancelado" || f === "error") ocultarT.restart();
        else ocultarT.stop();
    }

    IpcHandler {
        target: "voz"
        function estado(fase: string, oido: string, texto: string): void { vz.poner(fase, oido, texto); }
        function ocultar(): void { vz.fase = ""; }
    }

    Timer { id: ocultarT; interval: 10000; onTriggered: vz.fase = "" }

    PanelWindow {
        visible: vz.fase !== ""
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-voz"
        // Solo mientras escucha se queda con el teclado, para cancelar con Esc; el resto del tiempo no molesta
        WlrLayershell.keyboardFocus: vz.fase === "escuchando" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { bottom: true }                 // centrada abajo
        margins { bottom: 56 }
        implicitWidth: 1040
        implicitHeight: fila.implicitHeight + 56
        color: "transparent"

        Item {
            id: teclas
            focus: true
            Keys.onEscapePressed: {
                if (vz.fase === "escuchando")
                    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/voz-claude", "cancelar"]);
            }
        }
        onVisibleChanged: if (visible) teclas.forceActiveFocus()

        Rectangle {
            anchors.fill: parent
            radius: 30
            color: "#f50b1e3c"                   // azul noche casi opaco
            border.color: vz.actual.color
            border.width: 3

            RowLayout {
                id: fila
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 28 }
                spacing: 26

                // Icono redondo que late mientras escucha o piensa
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    width: 92; height: 92; radius: 46
                    color: vz.actual.color
                    Text {
                        anchors.centerIn: parent
                        text: vz.actual.icono
                        font.family: vz.theme.iconFont
                        font.pixelSize: 56
                        color: vz.theme.accentText
                    }
                    SequentialAnimation on scale {
                        running: vz.fase === "escuchando" || vz.fase === "pensando" || vz.fase === "transcribiendo"
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                        NumberAnimation { from: 1.0; to: 1.12; duration: 520; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.12; to: 1.0; duration: 520; easing.type: Easing.InOutSine }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: vz.actual.titulo
                        color: vz.actual.color
                        font.pixelSize: 26
                        font.bold: true
                    }
                    // Lo que ha entendido (para pillar una mala transcripción antes de que actúe)
                    Text {
                        Layout.fillWidth: true
                        visible: vz.oido !== ""
                        text: "«" + vz.oido + "»"
                        color: vz.theme.fg
                        font.pixelSize: 36
                        font.italic: true
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                    // Respuesta de Claude o lo que pide confirmar
                    Text {
                        Layout.fillWidth: true
                        visible: vz.texto !== ""
                        text: vz.texto
                        color: vz.fase === "confirmar" ? vz.theme.warn : vz.theme.fg
                        font.pixelSize: 32
                        font.bold: vz.fase === "confirmar"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
