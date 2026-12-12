// this is shit from a butt
// dont code on a 2021 iMac with 8 gigabytes of ram
// made by fil with love (and claude) <3


import SwiftUI
import UIKit

struct ContentView: View {
    enum InputMethod: String, CaseIterable, Identifiable, Codable {
        case url, bundleID
        var id: String { rawValue }
    }


    struct Shortcut: Identifiable, Codable, Equatable {
        var id = UUID()
        var method: InputMethod
        var target: String
        var name: String?
        var displayName: String {
            guard let name, !name.isEmpty else { return target }
            return name
        }
    }
    // i gen have ZERO clue if half of these are necessary im too scared to delete them
    @AppStorage("bundleID") private var bundleID: String = ""
    @AppStorage("urlOpen") private var URLOpen: String = ""
    @AppStorage("inputMethod") private var selectedInput: InputMethod = .url
    @AppStorage("shortcuts") private var shortcutsData: Data = Data()
    @State private var showingBundlePrompt = false
    @State private var shortcutName = ""
    @State private var renamingShortcut: Shortcut?
    @State private var renameText = ""
    @Environment(\.openURL) private var openURL

    private var shortcuts: [Shortcut] {
        get { (try? JSONDecoder().decode([Shortcut].self, from: shortcutsData)) ?? [] }
        nonmutating set { shortcutsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    private var currentTarget: String {
        let value = selectedInput == .url ? URLOpen : bundleID
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var body: some View {
        VStack(spacing: 60) {
            addButton
            shortcutsGrid
        }
        // the shit for adding an app
        // fuck i meant sheet
        .sheet(isPresented: $showingBundlePrompt, onDismiss: resetForm) {
            NavigationStack {
                Form {
                    Picker("Input Method", selection: $selectedInput) {
                        Text("URL").tag(InputMethod.url)
                        Text("Bundle ID").tag(InputMethod.bundleID)
                    }
                    .pickerStyle(.segmented)
                    
                    if selectedInput == .url {
                        Section("URL") {
                            TextField("game://", text: $URLOpen)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()

                        }
                    } else if selectedInput == .bundleID {
                        Section("Bundle ID") {
                            TextField("com.example.app", text: $bundleID)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()

                        }
                    }
                    Section("Name") {
                        TextField("Shortcut name", text: $shortcutName)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            showingBundlePrompt = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let name = shortcutName.trimmingCharacters(in: .whitespacesAndNewlines)
                            shortcuts.append(Shortcut(method: selectedInput, target: currentTarget, name: name))
                            showingBundlePrompt = false
                        }
                        .disabled(currentTarget.isEmpty)
                    }
                }
            }
        }
        .alert("Rename Shortcut", isPresented: renameAlertPresented) {
            TextField("Shortcut name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                saveRename()
            }
        }
    }

    private var addButton: some View {
        Button {
            resetForm()
            showingBundlePrompt = true
        } label: {
            Image(systemName: "plus")
                .padding(.horizontal)
                .padding(.vertical)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var shortcutsGrid: some View {
        ScrollView {
            LazyHGrid(rows: [GridItem(.adaptive(minimum: 140), spacing: 16)], spacing: 16) {
                ForEach(shortcuts) { shortcut in
                    shortcutButton(for: shortcut)
                }
            }
            .padding(.horizontal)
        }
    }

    private func shortcutButton(for shortcut: Shortcut) -> some View {
        Button {
            open(shortcut)
        } label: {
            shortcutCard(for: shortcut)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Rename", systemImage: "pencil") {
                beginRename(shortcut)
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                delete(shortcut)
            }
        }
    }

    private func shortcutCard(for shortcut: Shortcut) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.tint)
            .frame(height: 100)
            .overlay {
                VStack(spacing: 6) {
                    Image(systemName: shortcut.method == .url ? "link" : "app.grid")
                    Text(shortcut.displayName)
                        .font(.system(.caption, design: .monospaced))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.white)
                .padding(8)
            }
    }

    private var renameAlertPresented: Binding<Bool> {
        Binding(
            get: { renamingShortcut != nil },
            set: { if !$0 { renamingShortcut = nil } }
        )
    }

    private func beginRename(_ shortcut: Shortcut) {
        renameText = shortcut.name ?? ""
        renamingShortcut = shortcut
    }

    private func delete(_ shortcut: Shortcut) {
        shortcuts.removeAll { $0.id == shortcut.id }
    }

    private func saveRename() {
        guard let target = renamingShortcut else { return }
        let name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        var updated = shortcuts
        if let index = updated.firstIndex(where: { $0.id == target.id }) {
            updated[index].name = name
            shortcuts = updated
        }
    }

    private func resetForm() {
        shortcutName = ""
        selectedInput = .url
        URLOpen = ""
        bundleID = ""
    }


    private func open(_ shortcut: Shortcut) {
        switch shortcut.method {
        case .bundleID:
            openApp(bundleID: shortcut.target)
        case .url:
            if let url = URL(string: shortcut.target) {
                openURL(url)
            }
        }
    }

    // bundle ID helper, ty roooot for letting me "borrow" this ily <3
    private func openApp(bundleID: String) {
        guard let workspaceClass = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type else {
            fatalError("couldn't resolve LSApplicationWorkspace, rootie tootie pls fix")
        }
        let defaultWorkspaceSelector = NSSelectorFromString("defaultWorkspace")
        let openApplicationSelector = NSSelectorFromString("openApplicationWithBundleID:")
        guard workspaceClass.responds(to: defaultWorkspaceSelector),
              let workspaceUnmanaged = workspaceClass.perform(defaultWorkspaceSelector),
              let workspace = workspaceUnmanaged.takeUnretainedValue() as? NSObject else {
            fatalError("LSApplicationWorkspace.defaultWorkspace unavailable")
        }
        
        if workspace.responds(to: openApplicationSelector) {
            _ = workspace.perform(openApplicationSelector, with: bundleID)
        } else {
            fatalError("LSApplicationWorkspace cannot open applications on this device")
            }
        }
    }
    // pain.
    #Preview {
        ContentView()
    }

