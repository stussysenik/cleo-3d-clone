import SwiftUI

/// Main application window with split-pane layout:
/// Left: 2D Pattern Editor
/// Center: 3D Viewport
/// Right: Inspector (material, piece properties, seam info)
struct MainWindow: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HSplitView {
            // Left panel: 2D Pattern Editor
            PatternEditorView()
                .frame(minWidth: 300, idealWidth: 400)

            // Center: 3D Viewport
            VStack(spacing: 0) {
                ToolbarView()
                Viewport3DView()
                SimulationControlsView()
            }
            .frame(minWidth: 500)

            // Right panel: Inspector
            InspectorView()
                .frame(minWidth: 250, idealWidth: 300, maxWidth: 400)
        }
    }
}
