import SwiftUI
import UIKit

struct ConsolePane: View {
    @ObservedObject var runner: Runner
    let fontSize: CGFloat
    var goToError: (() -> Void)?
    @State private var followRequest = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "terminal").foregroundStyle(.primary)
                Text(runner.runName.isEmpty ? "Console" : runner.runName).font(.subheadline.bold()).lineLimit(1)
                Spacer()
                if let duration = runner.lastDuration {
                    Text(String(format: "%.2fs", duration)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                Menu {
                    Button {
                        UIPasteboard.general.string = ANSIConsoleRenderer.render(runner.output, fontSize: fontSize).string
                    } label: { Label("Copy output", systemImage: "doc.on.doc") }.disabled(runner.output.isEmpty)
                    Button { runner.clearOutput() } label: { Label("Clear console", systemImage: "trash") }
                } label: { Image(systemName: "ellipsis.circle").frame(width: 40, height: 44) }
                .accessibilityLabel("Console actions")
            }.padding(.leading, 14).padding(.trailing, 4)
            Divider()
            if runner.output.isEmpty && !runner.running {
                VStack(spacing: 12) {
                    Image(systemName: "terminal").font(.system(size: 36)).foregroundStyle(.primary)
                    Text("Ready for your next idea").font(.headline)
                    Text("Tap Run to see output here.").font(.subheadline).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                GeometryReader { viewport in
                    TerminalView(output: runner.output,
                                 fontSize: fontSize, followRequest: followRequest)
                        .frame(width: viewport.size.width, height: viewport.size.height)
                }
            }
            HStack {
                if let action = goToError, let line = runner.errorLine {
                    Button("Go to line \(line)", action: action).foregroundStyle(.orange)
                } else { Text(runner.executionStatus).foregroundStyle(.secondary).lineLimit(1) }
                Spacer()

            }.font(.caption).padding(.horizontal, 14).padding(.vertical, 10)
        }
        .background(Color(.systemBackground)).clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 10)
    }
}

struct ScriptsPane: View {
    @ObservedObject var store: ScriptStore
    let openEditor: () -> Void
    let importFile: () -> Void
    @State private var search = ""
    @State private var deleting: SavedScript?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Menu {
                            Button("C file (.c)") { if store.create(name: "untitled.c") { openEditor() } }
                            Button("C++ file (.cpp)") { if store.create(name: "untitled.cpp") { openEditor() } }
                        } label: { Label("New source file", systemImage: "plus") }
                        Spacer()
                        Button(action: importFile) { Label("Import", systemImage: "square.and.arrow.down") }
                    }.buttonStyle(.borderless).padding(.vertical, 4)
                    ForEach(store.scripts.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { script in
                        HStack(spacing: 8) {
                            Button { if store.open(script.name) { openEditor() } } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "doc.text").foregroundStyle(.primary).font(.title3)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(script.name).foregroundStyle(.primary).font(.subheadline.weight(.medium))
                                        Text(script.modified, style: .relative).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if script.name == store.name { Image(systemName: "checkmark.circle.fill").foregroundStyle(.primary) }
                                }.padding(.vertical, 3)
                            }.buttonStyle(.plain)
                            Button(role: .destructive) { deleting = script } label: {
                                Image(systemName: "trash").foregroundStyle(.secondary).frame(width: 44, height: 44)
                            }.buttonStyle(.borderless).accessibilityLabel("Delete \(script.name)")
                        }
                        .swipeActions { Button(role: .destructive) { deleting = script } label: { Label("Delete", systemImage: "trash") } }
                    }
                } header: { Text("Your scripts") }
                  footer: { Text("Saved automatically. Also available in Files → On My iPhone → cIphone → Files.") }
                Section("Examples") {
                    Button {
                        if let url = Bundle.main.url(forResource: "graphics-demo", withExtension: "c", subdirectory: "c-runtime"),
                           let source = try? String(contentsOf: url, encoding: .utf8) {
                            if store.create(name: "graphics-demo.c", text: source) { openEditor() }
                        } else {
                            store.error = "The graphics example is missing."
                        }
                    } label: { Label("Touch graphics demo", systemImage: "rectangle.inset.filled") }
                }
            }
            .listStyle(.insetGrouped).navigationTitle("Your workspace").navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: "Find a script").onAppear { store.refreshList() }
            .confirmationDialog("Delete \(deleting?.name ?? "script")?",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button("Delete script", role: .destructive) {
                    if let script = deleting { store.delete(script) }
                    deleting = nil
                }
                Button("Cancel", role: .cancel) { deleting = nil }
            } message: { Text("This removes the saved script from cIphone and Files.") }
        }
    }
}

struct SettingsPane: View {
    @ObservedObject var runner: Runner
    @Environment(\.dismiss) private var dismiss
    @AppStorage("v2.appearance") private var appearance = "dark"
    @AppStorage("v2.fontSize") private var fontSize = 15.0
    @AppStorage("v2.autoIndent") private var autoIndent = true
    var body: some View {
        NavigationStack {
            Form {
                Section("Make it yours") {
                    Picker("Appearance", selection: $appearance) {
                        Text("Dark").tag("dark"); Text("Light").tag("light"); Text("System").tag("system")
                    }
                    Stepper("Text size: \(Int(fontSize))", value: $fontSize, in: 11...24, step: 1)
                    Text("puts(\"Hello, cIphone!\");").font(.system(size: fontSize, design: .monospaced)).foregroundStyle(.primary)
                    Toggle("Automatic indentation", isOn: $autoIndent)
                }
                Section("C and C++ runtime") {
                    Label(runner.status, systemImage: runner.ready ? "checkmark.circle" : "clock")
                        .font(.subheadline).textSelection(.enabled)
                    TextField("Standard input", text: $runner.standardInput, axis: .vertical)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Text("Programs read this input when they run.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Section("cIphone") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0")
                    Text("C files autosave and run locally on your iPhone.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }.navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct ShellPane: View {
    @ObservedObject var runner: Runner
    let fontSize: CGFloat
    @State private var command = ""
    @State private var history: [String] = []
    @State private var historyIndex = 0
    @State private var followRequest = 0

    private var canSubmit: Bool {
        !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Label("Terminal", systemImage: "terminal").font(.subheadline.weight(.semibold))
                Spacer()
                Menu {
                    Button {
                        UIPasteboard.general.string = runner.terminalOutput
                    } label: { Label("Copy output", systemImage: "doc.on.doc") }
                    Button {
                        runner.runTerminal("clear")
                    } label: { Label("Clear terminal", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis.circle").font(.body)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Terminal actions")
                .disabled(runner.terminalOutput.isEmpty)
            }
            .padding(.leading, 14)
            .padding(.trailing, 4)
            Divider()
            GeometryReader { viewport in
                TerminalView(output: runner.terminalOutput, fontSize: fontSize,
                             followRequest: followRequest, accessibilityID: "terminalOutput")
                    .frame(width: viewport.size.width, height: viewport.size.height)
            }
            Divider()
            HStack(spacing: 8) {
                Text("$")
                    .font(.system(size: fontSize, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(uiColor: .systemTeal))
                    .accessibilityHidden(true)
                TextField("Type a command", text: $command)
                    .font(.system(size: fontSize, design: .monospaced))
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .onSubmit(submit).submitLabel(.send)
                    .accessibilityIdentifier("terminalCommand")
                Button { recall(-1) } label: {
                    Image(systemName: "chevron.up").frame(width: 36, height: 44)
                }
                .disabled(historyIndex == 0)
                .accessibilityLabel("Previous command")
                Button { recall(1) } label: {
                    Image(systemName: "chevron.down").frame(width: 36, height: 44)
                }
                .disabled(historyIndex >= history.count)
                .accessibilityLabel("Next command")
                Button(action: submit) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2).foregroundStyle(Color(uiColor: .systemTeal))
                        .frame(width: 44, height: 44)
                }
                .disabled(!canSubmit)
                .opacity(canSubmit ? 1 : 0.4)
                .accessibilityLabel("Send command")
            }
            .buttonStyle(.plain)
            .padding(.leading, 14)
            .padding(.trailing, 4)
            .background(Color(uiColor: .secondarySystemBackground))
        }
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.2)))
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private func recall(_ delta: Int) {
        historyIndex = min(history.count, max(0, historyIndex + delta))
        command = historyIndex < history.count ? history[historyIndex] : ""
    }

    private func submit() {
        let text = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        history.append(text)
        if history.count > 100 { history.removeFirst() }
        historyIndex = history.count
        runner.runTerminal(text)
        command = ""
        followRequest += 1
    }
}
