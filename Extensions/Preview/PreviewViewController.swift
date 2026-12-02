import AppKit
import OSLog
import QuickLookUI
import SwiftUI

final class PreviewViewController: NSViewController, QLPreviewingController {
    private var detailsView: NSView?

    override func loadView() {
        view = NSView()
        preferredContentSize = NSSize(width: 560, height: 420)
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let inspection = try await NativeROMInspector.inspect(url)
        try Task.checkCancellation()
        let details = NSHostingView(rootView: ROMDetailsView(inspection: inspection, fileName: url.lastPathComponent))
        details.translatesAutoresizingMaskIntoConstraints = false
        detailsView?.removeFromSuperview()
        view.addSubview(details)
        NSLayoutConstraint.activate([
            details.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            details.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            details.topAnchor.constraint(equalTo: view.topAnchor),
            details.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        detailsView = details
        #if DEBUG
        Logger(subsystem: "com.d8vjork.RomTools", category: "QuickLook").notice("Prepared ROM metadata preview")
        #endif
    }
}
