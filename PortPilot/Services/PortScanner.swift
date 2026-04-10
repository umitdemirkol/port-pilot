import Foundation
import Combine

final class PortScanner: ObservableObject {
    @Published var ports: [PortProcess] = []
    @Published var isScanning = false
    @Published var showSystemPorts = false
    @Published var scanInterval: TimeInterval = 3.0

    private var timer: Timer?
    private let identifier = ProcessIdentifier()
    private let commandCache = NSCache<NSNumber, NSString>()
    private let projectNameCache = NSCache<NSNumber, NSString>()

    var filteredPorts: [PortProcess] {
        if showSystemPorts {
            return ports
        }
        return ports.filter { $0.serverType != .unknown }
    }

    func startScanning() {
        guard !isScanning else { return }
        isScanning = true
        scanInBackground()
        let t = Timer(timeInterval: scanInterval, repeats: true) { [weak self] _ in
            self?.scanInBackground()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func scanInBackground() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.scan()
        }
    }

    func stopScanning() {
        isScanning = false
        timer?.invalidate()
        timer = nil
    }

    func updateInterval(_ interval: TimeInterval) {
        scanInterval = interval
        if isScanning {
            stopScanning()
            startScanning()
        }
    }

    func scan() {
        let result = ShellCommand.run("/usr/sbin/lsof -iTCP -sTCP:LISTEN -n -P 2>/dev/null")
        guard result.exitCode == 0 else { return }

        let lines = result.output.components(separatedBy: "\n").dropFirst()
        var seen = Set<String>()
        var scanned: [PortProcess] = []

        for line in lines {
            guard let entry = parseLsofLine(line) else { continue }
            let key = "\(entry.pid):\(entry.port)"
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            scanned.append(entry)
        }

        scanned.sort { $0.port < $1.port }

        RunLoop.main.perform(inModes: [.common]) { [weak self] in
            self?.ports = scanned
        }
    }

    private func parseLsofLine(_ line: String) -> PortProcess? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }

        let columns = trimmed.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        guard columns.count >= 9 else { return nil }

        let command = columns[0]
        guard let pid = Int32(columns[1]) else { return nil }
        let user = columns[2]
        let name = columns[columns.count - 1]

        guard name.contains("(LISTEN)") || line.contains("LISTEN") else { return nil }

        let addressPort = columns[columns.count - 2]
        guard let lastColon = addressPort.lastIndex(of: ":") else { return nil }

        let address = String(addressPort[addressPort.startIndex..<lastColon])
        let portStr = String(addressPort[addressPort.index(after: lastColon)...])
        guard let port = UInt16(portStr) else { return nil }

        let fullCommand = getFullCommand(for: pid)
        let serverType = identifier.identify(command: command, fullCommand: fullCommand)
        let projectName = getProjectName(for: pid, fullCommand: fullCommand, serverType: serverType)

        return PortProcess(
            pid: pid,
            port: port,
            command: command,
            fullCommand: fullCommand,
            serverType: serverType,
            address: address,
            user: user,
            projectName: projectName
        )
    }

    private func getProjectName(for pid: Int32, fullCommand: String, serverType: DevServerType) -> String? {
        let key = NSNumber(value: pid)
        if let cached = projectNameCache.object(forKey: key) {
            let val = cached as String
            return val.isEmpty ? nil : val
        }
        let name = identifier.extractProjectName(pid: pid, fullCommand: fullCommand, serverType: serverType)
        projectNameCache.setObject((name ?? "") as NSString, forKey: key)
        return name
    }

    private func getFullCommand(for pid: Int32) -> String {
        let key = NSNumber(value: pid)
        if let cached = commandCache.object(forKey: key) {
            return cached as String
        }

        let result = ShellCommand.run("/bin/ps -p \(pid) -o args= 2>/dev/null")
        let cmd = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        commandCache.setObject(cmd as NSString, forKey: key)
        return cmd
    }
}
