import SwiftUI

/// Main entry point for Cleo 3D — a garment design application.
@main
struct Cleo3DApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            MainWindow()
                .environmentObject(appState)
                .frame(minWidth: 1200, minHeight: 800)
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Menu("New from Template") {
                    Button("T-Shirt") {
                        appState.newFromTemplate(.tShirt)
                    }
                    .keyboardShortcut("t", modifiers: [.command, .shift])

                    Button("Hoodie") {
                        appState.newFromTemplate(.hoodie)
                    }

                    Button("Tote Bag") {
                        appState.newFromTemplate(.toteBag)
                    }

                    Divider()

                    Button("Empty Project") {
                        appState.newEmptyProject()
                    }
                    .keyboardShortcut("n", modifiers: .command)
                }
            }

            CommandGroup(replacing: .saveItem) {
                Button("Save Project...") {
                    appState.saveProject()
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Open Project...") {
                    appState.openProject()
                }
                .keyboardShortcut("o", modifiers: .command)

                Divider()

                Button("Export OBJ...") {
                    appState.exportOBJ()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])

                Button("Export DXF...") {
                    appState.exportDXF()
                }
            }

            CommandGroup(replacing: .undoRedo) {
                Button("Undo") {
                    appState.undo()
                }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!appState.canUndo)

                Button("Redo") {
                    appState.redo()
                }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!appState.canRedo)
            }
        }
    }
}
