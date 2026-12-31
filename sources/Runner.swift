import Combine
import Foundation
import WebKit

private final class RuntimeMessages: NSObject, WKScriptMessageHandler {
    weak var runner: Runner?

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any],
              let kind = body["type"] as? String else { return }
        runner?.receive(kind, text: body["text"] as? String ?? "", run: body["run"] as? Int)
    }
}

final class Runner: NSObject, ObservableObject, WKNavigationDelegate {
    @Published private(set) var ready = false
    @Published private(set) var status = "Loading C compiler…"
    @Published private(set) var running = false
    @Published var showGraphics = false
    @Published private var stage = ""
    @Published private(set) var output = ""
    @Published private(set) var errorLine: Int?
    @Published private(set) var lastDuration: TimeInterval?
    @Published private(set) var runName = ""
    @Published var terminalOutput = "cIphone terminal. Type help for commands.\n"
    @Published var standardInput = ""
    private(set) var runSource = ""

    var executionStatus: String {
        if !ready { return status }
        if running { return stage + "…" }
        if failed { return "Check the console" }
        return lastDuration == nil ? "Ready to code" : "Finished"
    }

    let webView: WKWebView
    private var startedAt: Date?
    private var failed = false
    private var timeout: DispatchWorkItem?
    private var generation = 0

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let messages = RuntimeMessages()
        configuration.userContentController.add(messages, name: "cRuntime")
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        messages.runner = self
        webView.navigationDelegate = self
        loadRuntime()
    }

    private func loadRuntime() {
        guard let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "c-runtime") else {
            status = "Bundled C toolchain missing."
            return
        }
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    func run(_ source: String, name: String) {
        guard ready, !running else { return }
        runName = name
        runSource = source
        output = ""
        errorLine = nil
        lastDuration = nil
        failed = false
        stage = "Preparing toolchain"
        running = true
        startedAt = Date()
        generation += 1
        let current = generation
        let limit = DispatchWorkItem { [weak self] in
            guard let self, self.running, self.generation == current else { return }
            self.endWorker(message: "Timed out after 60 seconds. Last stage: \(self.stage).", failed: true)
        }
        timeout = limit
        DispatchQueue.main.asyncAfter(deadline: .now() + 60, execute: limit)
        webView.callAsyncJavaScript("runC(source, stdin, run, language)", arguments: ["source": source, "stdin": standardInput, "run": current,
                                     "language": (SourceLanguage(filename: name) ?? .c).rawValue],
                                    in: nil, in: .page) { [weak self] result in
            guard let self, self.running, self.generation == current else { return }
            if case .failure(let error) = result {
                self.endWorker(message: error.localizedDescription, failed: true)
            }
        }
    }

    func closeGraphics() {
        showGraphics = false
        stop()
    }

    func stop() {
        if running { endWorker(message: "Stopped. Last stage: \(stage).", failed: false) }
    }

    private func endWorker(message: String, failed: Bool) {
        webView.evaluateJavaScript("stopC()")
        output += "\n" + message + "\n"
        finish(failed: failed)
    }

    private func finish(failed: Bool) {
        timeout?.cancel()
        timeout = nil
        self.failed = failed
        lastDuration = startedAt.map { Date().timeIntervalSince($0) }
        running = false
    }

    fileprivate func receive(_ kind: String, text: String, run: Int?) {
        if kind == "ready" {
            ready = true
            status = "C17 / C++17 compiler ready"
            return
        }
        guard running, run == generation else { return }
        switch kind {
        case "graphics": showGraphics = true
        case "stage":
            stage = text
            if text == "Drawing frames" {
                timeout?.cancel()
                timeout = nil
            }
        case "output": output += text
        case "done": finish(failed: false)
        case "failed":
            let plain = output.replacingOccurrences(of: "\u{001B}\\[[0-9;]*m", with: "", options: .regularExpression)
            if let match = plain.range(of: #"main\.(?:cpp|c):\d+:\d+: (?:fatal )?error:"#, options: .regularExpression) {
                errorLine = plain[match].split(separator: ":").dropFirst().first.flatMap { Int($0) }
            }
            output += "\n" + text + "\n"
            finish(failed: true)
        default: break
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        ready = false
        status = error.localizedDescription
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        showGraphics = false
        ready = false
        status = "Reloading C compiler…"
        if running {
            output += "\nThe C runtime stopped unexpectedly.\n"
            finish(failed: true)
        }
        loadRuntime()
    }

    func clearOutput() { output = "" }

    func runTerminal(_ command: String) {
        let words = command.split(maxSplits: 1, whereSeparator: \.isWhitespace)
        guard let verb = words.first else { return }
        if verb == "clear" { terminalOutput = ""; return }
        terminalOutput += "$ " + command + "\n"
        switch verb {
        case "help": terminalOutput += "Commands: help, echo [text], clear. Use Run to compile the open C file.\n"
        case "echo": terminalOutput += (words.count == 2 ? String(words[1]) : "") + "\n"
        default: terminalOutput += "Unknown command: " + String(verb) + "\n"
        }
        if terminalOutput.count > 100_000 { terminalOutput = String(terminalOutput.suffix(100_000)) }
    }
}
