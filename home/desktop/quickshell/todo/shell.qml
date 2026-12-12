import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "./ScreenModel.js" as ScreenModel

ShellRoot {
    id: root

    property bool opened: false
    TodoStore { id: todoStore }
    readonly property var todos: todoStore.todos
    readonly property var pending: todos.filter(todo => !todo.done)
    readonly property var completed: todos.filter(todo => todo.done)

    signal panelOpened

    Theme { id: theme }

    IpcHandler {
        target: "todo"

        function reveal(): void { root.showPanel() }
        function hide(): void { root.hidePanel() }
        function toggle(): void { root.togglePanel() }
    }

    function showPanel() {
        if (opened) return
        opened = true
        panelOpened()
    }

    function hidePanel() {
        opened = false
    }

    function togglePanel() {
        if (opened) hidePanel()
        else showPanel()
    }

    Variants {
        model: ScreenModel.targetScreens(Quickshell.screens, Quickshell.env("QS_TARGET_OUTPUT"))

        PanelWindow {
            id: panel
            required property ShellScreen modelData
            screen: modelData
            visible: root.opened

            property bool showCompleted: false
            property var editingTodo: null
            readonly property bool editing: editingTodo !== null
            property string newDraft: ""

            function beginEdit(todo) {
                newDraft = inputField.text
                editingTodo = todo
                inputField.text = todo.text
                inputField.forceActiveFocus()
                inputField.selectAll()
            }

            function finishEdit() {
                editingTodo = null
                inputField.text = newDraft
                inputField.forceActiveFocus()
            }

            function submit() {
                if (editing) {
                    if (inputField.text.trim() === editingTodo.text
                            || todoStore.edit(editingTodo.id, inputField.text))
                        finishEdit()
                } else if (todoStore.add(inputField.text)) {
                    inputField.clear()
                    showCompleted = false
                    Qt.callLater(function() { todoList.positionViewAtEnd() })
                }
            }

            function handleEscape() {
                if (editing) finishEdit()
                else root.hidePanel()
            }

            color: theme.withAlpha(theme.shadow, theme.darkMode ? 0.42 : 0.24)
            WlrLayershell.namespace: "qs-todo"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: panel.handleEscape()

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.hidePanel()
                }
            }

            Rectangle {
                id: dialog
                anchors.centerIn: parent
                width: Math.min(440, parent.width - theme.spacingXL * 2)
                height: Math.min(520, parent.height - theme.spacingXL * 2)
                color: theme.surface
                radius: theme.radiusL
                border.color: theme.withAlpha(theme.outline, 0.78)
                border.width: 1

                MouseArea {
                    anchors.fill: parent
                    onClicked: function(mouse) { mouse.accepted = true }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: theme.spacingXL
                    spacing: theme.spacingM

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: theme.spacingM

                        Rectangle {
                            width: 36
                            height: 36
                            radius: theme.radiusS
                            color: theme.withAlpha(theme.primary, 0.14)

                            Text {
                                anchors.centerIn: parent
                                text: ""
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: theme.fontSizeXL
                                color: theme.primary
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: panel.editing ? "编辑事项" : "待办事项"
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeXL
                            font.weight: Font.DemiBold
                            color: theme.surfaceForeground
                        }

                        Rectangle {
                            width: 40
                            height: 40
                            radius: theme.radiusS
                            color: closeHover.hovered ? theme.withAlpha(theme.hover, 0.16) : "transparent"
                            scale: closeTap.pressed ? 0.96 : 1
                            Accessible.role: Accessible.Button
                            Accessible.name: "关闭待办事项"

                            Behavior on scale {
                                NumberAnimation { duration: theme.animationFaster; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: ""
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: theme.fontSizeL
                                color: closeHover.hovered ? theme.hover : theme.surfaceVariantForeground
                            }

                            HoverHandler { id: closeHover }
                            TapHandler { id: closeTap; onTapped: root.hidePanel() }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: theme.withAlpha(theme.outline, 0.55)
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 48
                        color: theme.surfaceVariant
                        radius: theme.radiusM
                        border.color: inputField.activeFocus ? theme.primary : theme.withAlpha(theme.outline, 0.72)
                        border.width: inputField.activeFocus ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: theme.spacingL
                            anchors.rightMargin: theme.spacingXS
                            spacing: theme.spacingS

                            Text {
                                text: panel.editing ? "" : ""
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: theme.fontSizeL
                                color: inputField.activeFocus ? theme.primary : theme.surfaceVariantForeground
                            }

                            TextInput {
                                id: inputField
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: Text.AlignVCenter
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeM
                                color: theme.surfaceForeground
                                selectionColor: theme.primary
                                selectedTextColor: theme.primaryForeground
                                clip: true
                                selectByMouse: true
                                Accessible.name: panel.editing ? "编辑事项内容" : "新待办内容"

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: panel.editing ? "请输入事项内容" : "快速添加一项任务"
                                    color: theme.withAlpha(theme.surfaceVariantForeground, 0.72)
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeM
                                    visible: inputField.text.length === 0
                                }

                                Connections {
                                    target: root
                                    function onPanelOpened() {
                                        panel.editingTodo = null
                                        panel.showCompleted = false
                                        inputField.clear()
                                        todoList.positionViewAtBeginning()
                                        Qt.callLater(function() { inputField.forceActiveFocus() })
                                    }
                                }

                                Keys.onEscapePressed: panel.handleEscape()
                                onAccepted: panel.submit()
                            }

                            Text {
                                visible: panel.editing
                                text: "取消"
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeM
                                color: theme.surfaceForeground
                                padding: theme.spacingM
                                Accessible.role: Accessible.Button
                                TapHandler { onTapped: panel.finishEdit() }
                            }

                            Rectangle {
                                width: 40
                                height: 40
                                radius: theme.radiusS
                                color: inputField.text.trim() === ""
                                    ? theme.withAlpha(theme.surfaceVariantForeground, 0.12)
                                    : (addHover.hovered ? theme.hover : theme.primary)
                                scale: addTap.pressed ? 0.96 : 1
                                Accessible.role: Accessible.Button
                                Accessible.name: panel.editing ? "保存修改" : "添加待办"

                                Behavior on scale {
                                    NumberAnimation { duration: theme.animationFaster; easing.type: Easing.OutCubic }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: panel.editing ? "" : ""
                                    font.family: "Symbols Nerd Font Mono"
                                    font.pixelSize: theme.fontSizeL
                                    color: inputField.text.trim() === ""
                                        ? theme.withAlpha(theme.surfaceVariantForeground, 0.5)
                                        : (addHover.hovered ? theme.hoverForeground : theme.primaryForeground)
                                }

                                HoverHandler { id: addHover }
                                TapHandler {
                                    id: addTap
                                    enabled: inputField.text.trim() !== ""
                                    onTapped: panel.submit()
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: theme.spacingXS
                        enabled: !panel.editing

                        Repeater {
                            model: 2

                            Rectangle {
                                required property int index
                                readonly property bool selected: panel.showCompleted === (index === 1)
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: theme.radiusS
                                color: selected ? theme.withAlpha(theme.primary, 0.15)
                                    : tabHover.hovered ? theme.surfaceVariant : "transparent"
                                Accessible.role: Accessible.PageTab
                                Accessible.name: tabLabel.text
                                Accessible.selected: selected

                                Text {
                                    id: tabLabel
                                    anchors.centerIn: parent
                                    text: index === 0 ? "待办  " + root.pending.length : "已完成  " + root.completed.length
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeL
                                    font.weight: Font.Medium
                                    color: selected ? theme.primary : theme.surfaceVariantForeground
                                }

                                HoverHandler { id: tabHover }
                                TapHandler { onTapped: panel.showCompleted = index === 1 }
                            }
                        }
                    }

                    ListView {
                        id: todoList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: theme.spacingXS
                        model: panel.showCompleted ? root.completed : root.pending
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            contentItem: Rectangle {
                                implicitWidth: 4
                                radius: 2
                                color: theme.withAlpha(theme.surfaceVariantForeground, 0.6)
                            }
                        }

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            readonly property bool editing: panel.editing && panel.editingTodo.id === modelData.id
                            readonly property bool isDone: modelData.done
                            width: todoList.width
                            height: 48
                            enabled: !panel.editing
                            color: editing ? theme.withAlpha(theme.primary, 0.12)
                                : itemHover.hovered ? theme.withAlpha(theme.hover, 0.12) : "transparent"
                            radius: theme.radiusS

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: theme.spacingXS
                                anchors.rightMargin: theme.spacingXS
                                spacing: theme.spacingS

                                Item {
                                    width: 40
                                    height: 40

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 22
                                        height: 22
                                        radius: theme.radiusXS
                                        color: isDone ? theme.primary : "transparent"
                                        border.color: isDone ? theme.primary : theme.outline
                                        border.width: isDone ? 0 : 2
                                        scale: checkboxTap.pressed ? 0.9 : 1

                                        Behavior on scale {
                                            NumberAnimation { duration: theme.animationFaster; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: ""
                                            font.family: "Symbols Nerd Font Mono"
                                            font.pixelSize: theme.fontSizeS
                                            color: theme.primaryForeground
                                            visible: isDone
                                        }
                                    }

                                    Accessible.role: Accessible.CheckBox
                                    Accessible.name: (isDone ? "标为未完成：" : "标为已完成：") + modelData.text
                                    HoverHandler { id: checkboxHover }
                                    TapHandler { id: checkboxTap; onTapped: todoStore.toggle(modelData.id) }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    text: modelData.text
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeM
                                    color: isDone ? theme.withAlpha(theme.surfaceVariantForeground, 0.62) : theme.surfaceForeground
                                    font.strikeout: isDone
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }

                                Repeater {
                                    model: ["", ""]

                                    Rectangle {
                                        id: action
                                        required property int index
                                        required property string modelData
                                        readonly property bool deleting: index === 1
                                        readonly property color accent: deleting ? theme.error : theme.primary
                                        width: 40
                                        height: 40
                                        radius: theme.radiusS
                                        color: actionHover.hovered ? theme.withAlpha(accent, 0.16) : "transparent"
                                        opacity: panel.editing ? 0 : itemHover.hovered ? 1 : 0.65
                                        Accessible.role: Accessible.Button
                                        Accessible.name: (deleting ? "删除事项：" : "编辑事项：") + row.modelData.text

                                        Text {
                                            anchors.centerIn: parent
                                            text: action.modelData
                                            font.family: "Symbols Nerd Font Mono"
                                            font.pixelSize: theme.fontSizeM
                                            color: actionHover.hovered ? accent : theme.surfaceVariantForeground
                                        }

                                        HoverHandler { id: actionHover }
                                        TapHandler {
                                            onTapped: {
                                                if (deleting) todoStore.remove(row.modelData.id)
                                                else panel.beginEdit(row.modelData)
                                            }
                                        }
                                    }
                                }
                            }

                            HoverHandler { id: itemHover }
                        }

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - theme.spacingXL * 2
                            text: panel.showCompleted ? "暂无已完成事项"
                                : root.completed.length ? "待办已全部完成" : "暂无待办事项\n在上方输入后按 Enter"
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeM
                            color: theme.withAlpha(theme.surfaceVariantForeground, 0.72)
                            horizontalAlignment: Text.AlignHCenter
                            lineHeight: 1.45
                            visible: todoList.count === 0
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: theme.withAlpha(theme.outline, 0.38)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: theme.spacingS

                        Rectangle {
                            visible: panel.showCompleted && root.completed.length > 0 && !panel.editing
                            height: 40
                            width: clearLabel.implicitWidth + theme.spacingL * 2
                            radius: theme.radiusS
                            color: clearHover.hovered ? theme.withAlpha(theme.hover, 0.14) : "transparent"
                            scale: clearTap.pressed ? 0.96 : 1
                            Accessible.role: Accessible.Button
                            Accessible.name: "清除全部已完成待办"

                            Behavior on scale {
                                NumberAnimation { duration: theme.animationFaster; easing.type: Easing.OutCubic }
                            }

                            Text {
                                id: clearLabel
                                anchors.centerIn: parent
                                text: "清除已完成"
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeS
                                font.weight: Font.Medium
                                color: clearHover.hovered ? theme.hover : theme.surfaceVariantForeground
                            }

                            HoverHandler { id: clearHover }
                            TapHandler { id: clearTap; onTapped: todoStore.clearCompleted() }
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            spacing: theme.spacingXS

                            Rectangle {
                                width: escLabel.implicitWidth + theme.spacingM * 2
                                height: 24
                                radius: theme.radiusXS
                                color: theme.surfaceVariant

                                Text {
                                    id: escLabel
                                    anchors.centerIn: parent
                                    text: "Esc"
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeXS
                                    font.weight: Font.Medium
                                    color: theme.surfaceVariantForeground
                                }
                            }

                            Text {
                                text: panel.editing ? "取消编辑" : "关闭"
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeS
                                color: theme.withAlpha(theme.surfaceVariantForeground, 0.7)
                            }
                        }
                    }
                }
            }
        }
    }
}
