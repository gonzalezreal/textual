#if TEXTUAL_ENABLE_TEXT_SELECTION
  import SwiftUI

  // MARK: - Overview
  //
  // `TextLayoutCollectionUpdater` delivers the latest `TextLayoutCollection` to the selection model.
  //
  // A host can lay out its content several times per frame, for example while its width animates,
  // and every pass can produce different `Text.Layout` values. `onChange(of:)` limits how many times
  // its action runs per frame: it logs a fault and drops the remaining updates. A representable
  // update has no such limit, so the model always ends the frame with the latest layout.

  struct TextLayoutCollectionUpdater {
    let model: TextSelectionModel
    let coordinator: TextSelectionCoordinator?
    let layoutCollection: any TextLayoutCollection

    @MainActor private func updateModel() {
      model.setCoordinator(coordinator)
      model.setLayoutCollection(layoutCollection)
    }
  }

  #if canImport(AppKit) && !targetEnvironment(macCatalyst)
    extension TextLayoutCollectionUpdater: NSViewRepresentable {
      func makeNSView(context: Context) -> NSView {
        NSView()
      }

      func updateNSView(_ nsView: NSView, context: Context) {
        updateModel()
      }
    }
  #elseif canImport(UIKit)
    extension TextLayoutCollectionUpdater: UIViewRepresentable {
      func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
      }

      func updateUIView(_ uiView: UIView, context: Context) {
        updateModel()
      }
    }
  #endif
#endif
