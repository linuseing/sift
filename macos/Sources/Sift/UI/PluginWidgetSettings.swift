import SwiftUI

/// Lets the user choose which widgets the search shows.
struct PluginWidgetSettings: View {
    let library: PluginLibrary

    var body: some View {
        Section {
            ForEach(library.widgets, id: \.id) { widget in
                Toggle(isOn: isShown(widget)) {
                    Text(verbatim: widget.name)
                    Text(verbatim: widget.pluginName)
                }
                .disabled(isFull && !library.shownWidgets.contains(widget.id))
            }
        } header: {
            Text("Widgets")
            Text("Shown above your favorites. They run whenever you open Sift, up to \(PluginWidgetSetting.maxCount) at once.")
        }
    }

    /// Doesn't count those of plugins that are gone.
    private var isFull: Bool {
        library.widgets.filter { library.shownWidgets.contains($0.id) }.count >= PluginWidgetSetting.maxCount
    }

    private func isShown(_ widget: PluginCommand) -> Binding<Bool> {
        Binding { library.shownWidgets.contains(widget.id) } set: { isOn in
            if isOn { library.shownWidgets.insert(widget.id) } else { library.shownWidgets.remove(widget.id) }
        }
    }
}
