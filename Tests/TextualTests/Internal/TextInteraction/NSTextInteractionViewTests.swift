#if TEXTUAL_ENABLE_TEXT_SELECTION && canImport(AppKit) && !targetEnvironment(macCatalyst)
  import AppKit
  import SwiftUI
  import Testing

  @testable import Textual

  @MainActor
  struct NSTextInteractionViewTests {
    private func makeTestWindow(
      autorecalculatesKeyViewLoop: Bool = false
    ) -> (
      window: NSWindow,
      firstField: NSTextField,
      interactionView: NSTextInteractionView,
      secondField: NSTextField,
      model: TextSelectionModel
    ) {
      let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
        styleMask: [.titled, .closable],
        backing: .buffered,
        defer: false
      )
      window.autorecalculatesKeyViewLoop = autorecalculatesKeyViewLoop

      let contentView = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
      window.contentView = contentView

      let firstField = NSTextField(frame: NSRect(x: 20, y: 240, width: 200, height: 24))
      let model = TextSelectionModel()
      let interactionView = NSTextInteractionView(
        model: model,
        exclusionRects: [],
        openURL: OpenURLAction { _ in .handled }
      )
      interactionView.frame = NSRect(x: 20, y: 120, width: 200, height: 80)
      let secondField = NSTextField(frame: NSRect(x: 20, y: 40, width: 200, height: 24))

      contentView.addSubview(firstField)
      contentView.addSubview(interactionView)
      contentView.addSubview(secondField)

      if autorecalculatesKeyViewLoop {
        window.recalculateKeyViewLoop()
      } else {
        firstField.nextKeyView = interactionView
        interactionView.nextKeyView = secondField
        secondField.nextKeyView = firstField
      }

      return (window, firstField, interactionView, secondField, model)
    }

    private func isFocused(_ field: NSTextField, in window: NSWindow) -> Bool {
      window.firstResponder === field || window.firstResponder === field.currentEditor()
    }

    @Test func cannotBecomeKeyViewButAcceptsFirstResponder() {
      let (window, firstField, interactionView, secondField, _) = makeTestWindow()

      #expect(interactionView.acceptsFirstResponder)
      #expect(!interactionView.canBecomeKeyView)
      #expect(firstField.nextValidKeyView === secondField)
      #expect(window.makeFirstResponder(interactionView))
      #expect(window.firstResponder === interactionView)
    }

    @Test func insertTabAndBacktabAdvanceKeyView() {
      let (window, firstField, interactionView, secondField, _) = makeTestWindow()

      #expect(window.makeFirstResponder(interactionView))
      interactionView.insertTab(nil)
      #expect(isFocused(secondField, in: window))

      #expect(window.makeFirstResponder(interactionView))
      interactionView.insertBacktab(nil)
      #expect(isFocused(firstField, in: window))
    }

    @Test func tabAndBacktabKeyEventsMoveFocusOutOfInteractionView() throws {
      let (window, firstField, interactionView, secondField, _) = makeTestWindow()

      let tabEvent = try #require(
        NSEvent.keyEvent(
          with: .keyDown,
          location: .zero,
          modifierFlags: [],
          timestamp: 0,
          windowNumber: window.windowNumber,
          context: nil,
          characters: "\t",
          charactersIgnoringModifiers: "\t",
          isARepeat: false,
          keyCode: 48
        )
      )
      let backtabEvent = try #require(
        NSEvent.keyEvent(
          with: .keyDown,
          location: .zero,
          modifierFlags: [.shift],
          timestamp: 0,
          windowNumber: window.windowNumber,
          context: nil,
          characters: "\u{19}",
          charactersIgnoringModifiers: "\u{19}",
          isARepeat: false,
          keyCode: 48
        )
      )

      #expect(window.makeFirstResponder(interactionView))
      interactionView.keyDown(with: tabEvent)
      #expect(isFocused(secondField, in: window))

      #expect(window.makeFirstResponder(interactionView))
      interactionView.keyDown(with: backtabEvent)
      #expect(isFocused(firstField, in: window))
    }

    @Test func insertTabAndBacktabWorkWithAutoRecalculatedKeyViewLoop() {
      let (window, firstField, interactionView, secondField, _) = makeTestWindow(
        autorecalculatesKeyViewLoop: true
      )

      #expect(firstField.nextValidKeyView === secondField)
      #expect(window.makeFirstResponder(interactionView))

      interactionView.insertTab(nil)
      #expect(isFocused(firstField, in: window) || isFocused(secondField, in: window))

      #expect(window.makeFirstResponder(interactionView))
      interactionView.insertBacktab(nil)
      #expect(isFocused(firstField, in: window) || isFocused(secondField, in: window))
    }

    @Test func focusStateTracksFirstResponderAndWindowLifecycle() {
      let (window, _, interactionView, secondField, model) = makeTestWindow()

      #expect(!model.isFocused)

      #expect(window.makeFirstResponder(interactionView))
      #expect(model.isFocused)

      #expect(window.makeFirstResponder(secondField))
      #expect(!model.isFocused)

      #expect(window.makeFirstResponder(interactionView))
      #expect(model.isFocused)

      let replacementModel = TextSelectionModel()
      interactionView.model = replacementModel
      #expect(!model.isFocused)
      #expect(replacementModel.isFocused)

      interactionView.removeFromSuperview()
      #expect(!replacementModel.isFocused)
    }

    @Test func selectionColorDimsWhenUnfocusedOrWindowInactive() {
      #expect(
        AppKitTextSelectionView.selectionColor(
          isFocused: true,
          controlActiveState: .key
        ) == .selectedTextBackgroundColor
      )
      #expect(
        AppKitTextSelectionView.selectionColor(
          isFocused: false,
          controlActiveState: .key
        ) == .unemphasizedSelectedTextBackgroundColor
      )
      #expect(
        AppKitTextSelectionView.selectionColor(
          isFocused: true,
          controlActiveState: .inactive
        ) == .unemphasizedSelectedTextBackgroundColor
      )
      #expect(
        AppKitTextSelectionView.selectionColor(
          isFocused: true,
          controlActiveState: .active
        ) == .unemphasizedSelectedTextBackgroundColor
      )
    }
  }
#endif
