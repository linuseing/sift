import SwiftUI

struct PluginSettings: View {
    let model: SettingsModel
    @Bindable var installer: PluginInstaller
    @AppStorage(PluginSetting.key) private var allowsPlugins = false

    init(model: SettingsModel) {
        self.model = model
        installer = model.pluginInstaller
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $allowsPlugins) {
                    Text("Allow plugins")
                    Text("Plugins are programs that can do anything you can, and go online. Only add those you trust.")
                }
                if allowsPlugins { addressRow }
            }
            if allowsPlugins {
                Section("Installed") {
                    ForEach(model.plugins.plugins) { plugin in
                        PluginSettingsRow(plugin: plugin, installer: installer)
                    }
                    updatesRow
                    folderRow
                }
            }
            if !model.plugins.widgets.isEmpty { PluginWidgetSettings(library: model.plugins) }
        }
        .formStyle(.grouped)
        .onChange(of: allowsPlugins) { model.plugins.reload() }
        .sheet(item: $installer.proposal) { PluginProposalView(proposal: $0, installer: installer) }
    }

    private var addressRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            PluginSettingsLabel(
                title: "Add from Git", detail: "You see what it runs before it can.", problem: installer.addressError
            )
            HStack {
                TextField("Address", text: $installer.address, prompt: Text(verbatim: "https://github.com/…"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { installer.download() }
                Button(installer.activity == .downloading ? "Loading…" : "Add…") { installer.download() }
                    .disabled(installer.activity != nil || installer.address.isEmpty)
            }
        }
    }

    private var updatesRow: some View {
        LabeledContent {
            Button(installer.activity == .checking ? "Checking…" : "Check for Updates") { installer.checkForUpdates() }
                .disabled(installer.activity != nil || !model.plugins.plugins.contains(where: \.hasRepository))
        } label: {
            Text("Updates")
            if installer.hasChecked, installer.updates.isEmpty, installer.problems.isEmpty {
                Text("Everything is up to date.")
            } else {
                Text("For plugins from Git. You see what changed first.")
            }
        }
    }

    private var folderRow: some View {
        LabeledContent {
            Button("Open Folder") { model.openPluginFolder() }
        } label: {
            Text("Plugin folder")
            Text("Your own plugins go here.")
        }
    }
}
