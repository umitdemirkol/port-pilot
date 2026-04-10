import Foundation

struct ShellResult {
    let output: String
    let exitCode: Int32
}

enum ShellCommand {
    @discardableResult
    static func run(_ command: String) -> ShellResult {
        let process = Process()
        let pipe = Pipe()

        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-l", "-c", command]
        process.standardOutput = pipe
        process.standardError = pipe

        do {
            try process.run()
        } catch {
            return ShellResult(output: error.localizedDescription, exitCode: -1)
        }

        // Read BEFORE waitUntilExit to prevent pipe buffer deadlock
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let output = String(data: data, encoding: .utf8) ?? ""
        return ShellResult(output: output, exitCode: process.terminationStatus)
    }
}
