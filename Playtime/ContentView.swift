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
    @AppStorage("nOfSh") private var numberOfShortcuts: String = "0"
    @State private var showingBundlePrompt = false
    @State private var shortcutName = ""
    @State private var renamingShortcut: Shortcut?
    @State private var renameText = ""
    @State private var showingLibSheet = false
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
        VStack(spacing: 24) {
            Button {
                resetForm()
                showingBundlePrompt = true
            } label: {
                Image(systemName: "plus")
                    .padding(.horizontal, 3)
                    .padding(.vertical)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()

            if numberOfShortcuts == "0" {
                Text("No games added yet")
                    .font(.title)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 3)
                Text("Click on the plus button to add games")
                    .font(.subheadline)
                    .foregroundStyle(.gray)
            }

            Spacer()

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 16)], spacing: 16) {
                ForEach(Array(shortcuts.suffix(3).reversed())) { shortcut in
                    shortcutCard(for: shortcut)
                }
                libraryCard
            }
            .padding(.horizontal)
            .sheet(isPresented: $showingLibSheet) {
                LibraryView()
            }
        }
        .sheet(isPresented: $showingBundlePrompt, onDismiss: resetForm) {
            NavigationStack {
                Form {
                    Picker("Input Method", selection: $selectedInput) {
                        Text("Bundle ID").tag(InputMethod.bundleID)
                        Text("URL").tag(InputMethod.url)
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
                            numberOfShortcuts = numberOfShortcuts + "1"
                        }
                        .disabled(currentTarget.isEmpty)
                    }
                }
            }
        }
        .alert("Rename Shortcut", isPresented: Binding(
            get: { renamingShortcut != nil },
            set: { if !$0 { renamingShortcut = nil } }
        )) {
            TextField("Shortcut name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                guard let target = renamingShortcut else { return }
                let name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                var updated = shortcuts
                if let index = updated.firstIndex(where: { $0.id == target.id }) {
                    updated[index].name = name
                    shortcuts = updated
                }
            }
        }
    }

    @ViewBuilder
    private func shortcutCard(for shortcut: Shortcut) -> some View {
        Button {
            open(shortcut)
        } label: {
            RoundedRectangle(cornerRadius: 16)
                .fill(.tint)
                .frame(height: 100)
                .overlay {
                    VStack(spacing: 6) {
                        Image(systemName: shortcut.method == .url ? "link" : "app")
                        Text(shortcut.displayName)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .font(.system(.caption, design: .monospaced))
                    }
                    .foregroundStyle(.white)
                    .padding(8)
                }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Rename", systemImage: "pencil") {
                renameText = shortcut.name ?? ""
                renamingShortcut = shortcut
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                shortcuts.removeAll { $0.id == shortcut.id }
            }
        }
    }

    private var libraryCard: some View {
        Button {
            showingLibSheet = true
        } label: {
            RoundedRectangle(cornerRadius: 16)
                .fill(.tint)
                .frame(height: 100)
                .overlay {
                    VStack(spacing: 6) {
                        Image(systemName: "books.vertical")
                        Text("Library")
                            .font(.system(.caption, design: .monospaced))
                    }
                    .foregroundStyle(.white)
                    .padding(8)
                }
        }
        .buttonStyle(.plain)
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
