import AppKit
import Carbon.HIToolbox

/// The window for searching and opening things.
final class SearchPanel: FloatingPanel {
    private let model: SearchModel
    private let answers = AnswerModel()
    private let widgets: PluginWidgetsModel
    /// Already true while the panel gets ready to be seen.
    private var isShown = false

    init(model: SearchModel, widgets: PluginWidgetsModel) {
        self.model = model
        self.widgets = widgets
        super.init()
        setContent(SearchView(model: model, answers: answers, widgets: widgets) { [weak self] in self?.perform($0) })
        model.onLayoutChanged = { [weak self] in self?.fitToContent() }
        answers.onLayoutChanged = { [weak self] in self?.fitToContent() }
        widgets.onLayoutChanged = { [weak self] in self?.fitToContent() }
        widgets.onFinish = { [weak self] in self?.hide() }
    }

    override func show() {
        let started = ContinuousClock.now
        isShown = true
        // A conversation the user only clicked away from is still there.
        if answers.isOpen { answers.keep() } else { model.reset() }
        super.show()
        logger.debug("Panel shown in \(String(describing: ContinuousClock.now - started))")
    }

    override func hide() {
        super.hide()
        isShown = false
        model.closePreview()  // A video would play on.
        // Typed text only goes when the search opens again.
        if widgets.state == .visible { widgets.change(to: .paused) }
        answers.expireLater()
    }

    override func handleKey(_ event: NSEvent) -> Bool {
        if answers.isOpen { return handleAnswerKey(event) }
        if let selectedAction = model.selectedAction {
            handleMenuKey(event, selectedAction: selectedAction)
            return true
        }
        if widgets.overlay != nil {
            handleWidgetOverlayKey(event)
            return true
        }
        // Nothing here may reach the result that was selected before.
        if widgets.selected != nil { return handleWidgetKey(event) || super.handleKey(event) }
        switch Int(event.keyCode) {
        case kVK_DownArrow: moveSelection(by: 1)
        case kVK_UpArrow: moveSelection(by: -1)
        case kVK_Return, kVK_ANSI_KeypadEnter: perform(shortcutAction(for: event) ?? .open)
        case kVK_Tab: return completePath() || ask()
        case kVK_Escape where model.isPreviewing: model.closePreview()
        case _ where event.isShortcut("k", .command): model.toggleActions()
        default:
            guard let action = shortcutAction(for: event) else { return super.handleKey(event) }
            perform(action)
        }
        return true
    }

    /// The widgets come between the last and the first result.
    private func moveSelection(by offset: Int) {
        let isLeaving = !model.results.indices.contains(model.selection + offset)
        if isLeaving, let first = widgets.shown.first { widgets.select(first) } else { model.moveSelection(by: offset) }
    }

    private func handleWidgetKey(_ event: NSEvent) -> Bool {
        switch Int(event.keyCode) {
        case kVK_DownArrow: leaveWidgets(to: 0)
        case kVK_UpArrow: leaveWidgets(to: model.results.count - 1)
        case kVK_RightArrow: widgets.moveSelection(by: 1)
        case kVK_LeftArrow: widgets.moveSelection(by: -1)
        case _ where performWidgetShortcut(event): break
        case kVK_Return, kVK_ANSI_KeypadEnter: widgets.perform(at: 0)
        case _ where event.isShortcut("k", .command): widgets.toggleActions()
        default: return false
        }
        return true
    }

    private func leaveWidgets(to index: Int) {
        guard model.results.indices.contains(index) else { return }
        widgets.select(nil)
        model.selection = index
    }

    private func handleWidgetOverlayKey(_ event: NSEvent) {
        let isMenu = if case .actions = widgets.overlay { true } else { false }
        switch Int(event.keyCode) {
        case kVK_DownArrow: widgets.moveActionSelection(by: 1)
        case kVK_UpArrow: widgets.moveActionSelection(by: -1)
        case _ where isMenu && performWidgetShortcut(event): break
        case kVK_Return, kVK_ANSI_KeypadEnter: widgets.acceptOverlay()
        case kVK_Escape: widgets.dismissOverlay()
        case _ where event.isShortcut("k", .command): widgets.dismissOverlay()
        default: break
        }
    }

    /// What the keys do whether or not the menu is open.
    private func performWidgetShortcut(_ event: NSEvent) -> Bool {
        guard let index = widgets.currentActions.index(for: event) else { return false }
        widgets.perform(at: index)
        return true
    }

    /// What the keys do whether or not the menu is open. Nil for Return alone,
    /// which depends on that.
    private func shortcutAction(for event: NSEvent) -> SearchAction? {
        switch Int(event.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter: event.modifierFlags.contains(.command) ? .showInFinder : nil
        case _ where event.isShortcut("y", .command): .preview
        case _ where event.isShortcut("c", [.command, .option]): .copyPath
        case _ where event.isShortcut("f", [.command, .shift]): .addFavorite
        default: nil
        }
    }

    private func completePath() -> Bool {
        guard model.completeSelection() else { return false }
        moveCursorToEnd()
        return true
    }

    private func ask() -> Bool {
        guard AnswerModel.canAsk(model.query) else { return false }
        model.closePreview()
        answers.ask(model.query)
        return true
    }

    private func handleAnswerKey(_ event: NSEvent) -> Bool {
        switch Int(event.keyCode) {
        case kVK_Escape:
            answers.close()
            moveCursorToEnd()
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Tab:
            if !answers.draft.isEmpty {
                answers.ask(answers.draft)
            } else if Int(event.keyCode) != kVK_Tab, !answers.isAnswering, answers.copyAnswer() {
                hide()
                answers.close()
            }
        case kVK_DownArrow: scrollAnswers(by: 60)
        case kVK_UpArrow: scrollAnswers(by: -60)
        default: return super.handleKey(event)
        }
        return true
    }

    private func scrollAnswers(by distance: CGFloat) {
        guard let scrollView = contentView?.firstScrollView, let content = scrollView.documentView else { return }
        let clip = scrollView.contentView
        let y = min(max(clip.bounds.minY + distance, 0), max(content.frame.height - clip.bounds.height, 0))
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: y))
        scrollView.reflectScrolledClipView(clip)
    }

    /// Once the field shows its new text.
    private func moveCursorToEnd() {
        DispatchQueue.main.async { [weak self] in
            (self?.firstResponder as? NSTextView)?.moveToEndOfDocument(nil)
        }
    }

    private func handleMenuKey(_ event: NSEvent, selectedAction: Int) {
        switch Int(event.keyCode) {
        case kVK_DownArrow: model.moveActionSelection(by: 1)
        case kVK_UpArrow: model.moveActionSelection(by: -1)
        case kVK_Return, kVK_ANSI_KeypadEnter: perform(shortcutAction(for: event) ?? model.actions[selectedAction])
        case kVK_Escape: model.toggleActions()
        case _ where event.isShortcut("k", .command): model.toggleActions()
        default: if let action = shortcutAction(for: event) { perform(action) }
        }
    }

    private func perform(_ action: SearchAction) {
        if model.selectedAction != nil { model.toggleActions() }
        switch action {
        case .open: if model.activateSelection() { hide() }
        case .preview: if !model.togglePreview() { NSSound.beep() }
        case .showInFinder: if model.revealSelection() { hide() }
        case .copyPath: if model.copySelectionPath() { hide() }
        case .addFavorite, .removeFavorite: if !model.toggleFavorite() { NSSound.beep() }
        }
    }

    private func fitToContent() {
        if isShown { widgets.change(to: model.isStart && !answers.isOpen && !model.isPreviewing ? .visible : .hidden) }
        resize(toHeight: answers.isOpen
            ? Self.size.height
            : SearchView.height(for: model, widgets: widgets, atMost: Self.size.height))
    }
}

private extension NSView {
    var firstScrollView: NSScrollView? {
        self as? NSScrollView ?? subviews.lazy.compactMap(\.firstScrollView).first
    }
}
