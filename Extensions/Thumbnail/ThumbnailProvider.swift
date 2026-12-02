import CoreText
import ImageIO
import QuickLookThumbnailing

final class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(for request: QLFileThumbnailRequest,
                                   _ handler: @escaping (QLThumbnailReply?, (any Error)?) -> Void) {
        do {
            let icon = try NativeROMInspector.icon(request.fileURL)
            let size = request.maximumSize
            let label = request.fileURL.pathExtension.uppercased()
            let reply = QLThumbnailReply(contextSize: size, drawing: { context in
                // Quick Look scales the bitmap for Retina. Draw in its actual user-space bounds.
                let canvas = context.convertToUserSpace(CGRect(x: 0, y: 0,
                    width: CGFloat(context.width), height: CGFloat(context.height)))
                if let icon,
                   let source = CGImageSourceCreateWithData(icon as CFData, nil),
                   let image = CGImageSourceCreateImageAtIndex(source, 0, nil) {
                    let scale = min(canvas.width / CGFloat(image.width), canvas.height / CGFloat(image.height))
                    let width = CGFloat(image.width) * scale
                    let height = CGFloat(image.height) * scale
                    context.interpolationQuality = .none
                    context.draw(image, in: CGRect(x: canvas.midX - width / 2, y: canvas.midY - height / 2,
                        width: width, height: height))
                } else {
                    Self.drawFormatLabel(label, in: canvas, context: context)
                }
                return true
            })
            reply.extensionBadge = label
            handler(reply, nil)
        } catch {
            handler(nil, error)
        }
    }

    private static func drawFormatLabel(_ label: String, in canvas: CGRect, context: CGContext) {
        let dimension = min(canvas.width, canvas.height)
        let tile = CGRect(x: canvas.midX - dimension / 2, y: canvas.midY - dimension / 2,
                          width: dimension, height: dimension).insetBy(dx: dimension * 0.06, dy: dimension * 0.06)
        context.setFillColor(red: 0.15, green: 0.20, blue: 0.27, alpha: 1)
        context.addPath(CGPath(roundedRect: tile, cornerWidth: dimension * 0.14,
            cornerHeight: dimension * 0.14, transform: nil))
        context.fillPath()
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, dimension * 0.24, nil)
        let text = NSAttributedString(string: label, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 1),
        ])
        let line = CTLineCreateWithAttributedString(text)
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        context.textPosition = CGPoint(x: canvas.midX - bounds.midX, y: canvas.midY - bounds.midY)
        CTLineDraw(line, context)
    }
}
