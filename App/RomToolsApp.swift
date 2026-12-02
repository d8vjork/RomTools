import SwiftUI

@main
struct RomToolsApp: App {
    var body: some Scene {
        WindowGroup {
            InspectorView()
                .frame(minWidth: 480, minHeight: 320)
        }
        .defaultSize(width: 720, height: 520)
    }
}
