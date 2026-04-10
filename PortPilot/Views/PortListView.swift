import SwiftUI

struct PortListView: View {
    @ObservedObject var scanner: PortScanner
    @State private var searchText = ""
    @State private var filterType: FilterType = .all
    @State private var killResult: KillFeedback?

    private let processManager = ProcessManager()

    enum FilterType: String, CaseIterable {
        case all = "All"
        case devOnly = "Dev Servers"
        case databases = "Databases"
    }

    private var displayedPorts: [PortProcess] {
        var list = scanner.filteredPorts

        switch filterType {
        case .all:
            break
        case .devOnly:
            list = list.filter {
                switch $0.serverType {
                case .postgres, .mysql, .redis, .mongo, .docker, .unknown:
                    return false
                default:
                    return true
                }
            }
        case .databases:
            list = list.filter {
                switch $0.serverType {
                case .postgres, .mysql, .redis, .mongo:
                    return true
                default:
                    return false
                }
            }
        }

        if !searchText.isEmpty {
            list = list.filter {
                $0.displayName.localizedCaseInsensitiveContains(searchText) ||
                $0.fullCommand.localizedCaseInsensitiveContains(searchText) ||
                String($0.port).contains(searchText) ||
                String($0.pid).contains(searchText)
            }
        }

        return list
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            toolBar
            Divider()

            if displayedPorts.isEmpty {
                emptyState
            } else {
                portList
            }

            Divider()
            statusBar
        }
        .frame(minWidth: 600, idealWidth: 700, minHeight: 400, idealHeight: 500)
    }

    private var headerBar: some View {
        HStack {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.title2)
                .foregroundStyle(.tint)
            Text("PortPilot")
                .font(.title2.bold())
            Spacer()
            Text("\(scanner.filteredPorts.count) active port\(scanner.filteredPorts.count == 1 ? "" : "s")")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    private var toolBar: some View {
        HStack(spacing: 12) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search ports, processes...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                }
            }
            .padding(8)
            .background(.quaternary.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 8))

            Picker("Filter", selection: $filterType) {
                ForEach(FilterType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 260)

            Toggle("All Ports", isOn: $scanner.showSystemPorts)
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var portList: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(displayedPorts) { port in
                    PortRowView(
                        port: port,
                        onKill: { killProcess(port) },
                        onOpenBrowser: { openInBrowser(port) }
                    )
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: searchText.isEmpty ? "network.slash" : "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(searchText.isEmpty ? "No active ports found" : "No matching ports")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(searchText.isEmpty
                 ? "Start a development server to see it here"
                 : "Try a different search term")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var statusBar: some View {
        HStack {
            Circle()
                .fill(scanner.isScanning ? .green : .red)
                .frame(width: 8, height: 8)
            Text(scanner.isScanning ? "Scanning every \(Int(scanner.scanInterval))s" : "Paused")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            if let feedback = killResult {
                Label(feedback.message, systemImage: feedback.success ? "checkmark.circle" : "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(feedback.success ? .green : .red)
            }

            Spacer()

            Button {
                scanner.scan()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
            }
            .buttonStyle(.borderless)
            .help("Refresh now")
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func killProcess(_ port: PortProcess) {
        let result = processManager.terminateWithFallback(pid: port.pid)
        switch result {
        case .success:
            killResult = KillFeedback(message: "\(port.displayName):\(port.port) terminated", success: true)
        case .failed(let error):
            killResult = KillFeedback(message: "Failed: \(error)", success: false)
        case .notFound:
            killResult = KillFeedback(message: "Process not found", success: false)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            scanner.scan()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            killResult = nil
        }
    }

    private func openInBrowser(_ port: PortProcess) {
        if let url = port.browserURL {
            NSWorkspace.shared.open(url)
        }
    }
}

private struct KillFeedback {
    let message: String
    let success: Bool
}
