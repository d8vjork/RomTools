import AppKit
import RomToolsCore
import SwiftUI

struct ROMDetailsView: View {
    let inspection: ROMInspection
    let fileName: String

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    if let icon = inspection.iconPNG, let image = NSImage(data: icon) {
                        Image(nsImage: image)
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .accessibilityLabel("Embedded game icon")
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(fileName).font(.title2.bold())
                        Text(inspection.system).foregroundStyle(.secondary)
                        Text(inspection.fileType).foregroundStyle(.secondary)
                    }
                    .textSelection(.enabled)
                }
                .padding(.vertical, 8)
            }
            if !inspection.fields.isEmpty {
                Section("Metadata") {
                    ForEach(inspection.fields) { field in
                        LabeledContent(field.name) {
                            Text(field.value).textSelection(.enabled)
                        }
                    }
                }
            }
        }
    }
}
