import Cocoa
let resources = Bundle.main.resourceURL!
let task = Process()
var sources: [DispatchSourceSignal] = []
let runtime = resources.appendingPathComponent("Runtime")
task.executableURL = runtime.appendingPathComponent("Start.command")
task.currentDirectoryURL = runtime
task.arguments = Array(CommandLine.arguments.dropFirst())
task.environment = ProcessInfo.processInfo.environment
func failure(_ message: String) {
    if CommandLine.arguments.contains("--headless") {
        FileHandle.standardError.write(Data((message + "\n").utf8))
    } else {
        let alert = NSAlert()
        alert.messageText = "TAPE Circuit Lab could not start"
        alert.informativeText = message
        alert.runModal()
    }
    exit(1)
}
do {
    try task.run()
    // Relay termination to the session owner so it can close all children.
    for signum in [SIGTERM, SIGINT, SIGHUP] {
        signal(signum, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: signum, queue: .global())
        source.setEventHandler { if task.isRunning { task.terminate() } }
        source.resume()
        sources.append(source)
    }
    task.waitUntilExit()
    if task.terminationStatus != 0 {
        failure("Verify that Python 3.13 and ngspice are available, or run the bundled Runtime/Start.command in Terminal for diagnostics.")
    }
} catch { failure(error.localizedDescription) }
