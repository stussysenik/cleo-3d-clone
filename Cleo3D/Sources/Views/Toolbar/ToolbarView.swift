import SwiftUI

/// Tool selection bar above the 3D viewport
struct ToolbarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 12) {
            ForEach(AppState.ToolMode.allCases, id: \.rawValue) { tool in
                Button {
                    appState.activeTool = tool
                } label: {
                    Text(tool.rawValue)
                        .font(.system(size: 11, weight: appState.activeTool == tool ? .bold : .regular))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            appState.activeTool == tool
                                ? Color.accentColor.opacity(0.2)
                                : Color.clear
                        )
                        .cornerRadius(4)
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Piece count
            Text("\(appState.scene.patternPieces.count) pieces")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            Text("\(appState.scene.seamGraph.seams.count) seams")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}
