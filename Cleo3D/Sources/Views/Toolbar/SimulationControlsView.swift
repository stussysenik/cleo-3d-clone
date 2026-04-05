import SwiftUI

/// Play/pause/reset controls for the cloth simulation
struct SimulationControlsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 16) {
            Button {
                switch appState.simulationState {
                case .idle, .paused:
                    appState.startSimulation()
                case .running:
                    appState.pauseSimulation()
                }
            } label: {
                Image(systemName: appState.simulationState == .running ? "pause.fill" : "play.fill")
                    .frame(width: 20)
            }
            .keyboardShortcut(.space, modifiers: [])

            Button {
                appState.resetSimulation()
            } label: {
                Image(systemName: "stop.fill")
                    .frame(width: 20)
            }
            .disabled(appState.simulationState == .idle)

            Divider()
                .frame(height: 16)

            Text(stateLabel)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)

            Spacer()

            // Material preset quick-switch
            if let selectedId = appState.selectedPieceId,
               let piece = appState.scene.piece(id: selectedId) {
                Picker("Material", selection: materialBinding(for: selectedId)) {
                    ForEach(appState.scene.materials) { material in
                        Text(material.name).tag(material.id)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 120)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var stateLabel: String {
        switch appState.simulationState {
        case .idle: return "Ready"
        case .running: return "Simulating..."
        case .paused: return "Paused"
        }
    }

    private func materialBinding(for pieceId: UUID) -> Binding<UUID> {
        Binding(
            get: {
                appState.scene.piece(id: pieceId)?.materialId ?? appState.scene.defaultMaterialId ?? UUID()
            },
            set: { newId in
                appState.updatePiece(id: pieceId) { $0.materialId = newId }
            }
        )
    }
}
