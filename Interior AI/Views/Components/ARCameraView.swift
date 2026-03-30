import SwiftUI
import ARKit
import SceneKit

/// Wraps ARSCNView with an injected external ARSession.
/// The ARSCNView automatically renders the camera feed when a session is running.
struct ARCameraView: UIViewRepresentable {
    let session: ARSession

    func makeUIView(context: Context) -> ARSCNView {
        let view = ARSCNView(frame: .zero)
        view.session = session
        view.automaticallyUpdatesLighting = true
        view.antialiasingMode = .multisampling4X
        view.backgroundColor = .black
        // No scene content — we just want the camera feed
        view.scene = SCNScene()
        return view
    }

    func updateUIView(_ uiView: ARSCNView, context: Context) {}
}
