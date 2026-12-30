import QuickLookUI
import SwiftUI

/// What Quick Look shows for a file, folder, or app. Inside the panel, because
/// Quick Look's own window would take the keyboard, and the search would close.
struct FilePreview: NSViewRepresentable {
    let path: String

    func makeNSView(context: Context) -> NSView {
        guard let view = QLPreviewView(frame: .zero, style: .normal) else {
            logger.error("Quick Look isn't available")
            return NSView()
        }
        view.shouldCloseWithWindow = false  // The panel only hides, and is used again.
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        guard let view = view as? QLPreviewView else { return }
        let url = URL(fileURLWithPath: path)
        // Setting it again would start a video over.
        if view.previewItem?.previewItemURL != url { view.previewItem = url as NSURL }
    }

    /// Also ends videos and sound.
    static func dismantleNSView(_ view: NSView, coordinator: ()) {
        (view as? QLPreviewView)?.close()
    }
}
