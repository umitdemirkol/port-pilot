import SwiftUI

struct PortRowView: View {
    let port: PortProcess
    let onKill: () -> Void
    let onOpenBrowser: () -> Void
    @State private var isHovering = false
    @State private var showKillConfirm = false

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(port.serverType.color)
                .frame(width: 10, height: 10)

            Image(systemName: port.serverType.iconName)
                .font(.system(size: 14))
                .foregroundStyle(port.serverType.color)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(port.displayName)
                        .font(.system(size: 13, weight: .medium))
                    if port.projectName != nil && port.serverType != .unknown {
                        Text(port.serverType.rawValue)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(port.serverType.color)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(port.serverType.color.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }
                Text(port.fullCommand)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Text(verbatim: ":\(port.port)")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)

            Text(verbatim: "PID \(port.pid)")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.tertiary)
                .frame(width: 70, alignment: .trailing)

            Button {
                if let url = port.browserURL {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Image(systemName: "globe")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help("Open in browser")

            Button {
                showKillConfirm = true
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(isHovering ? .red : .secondary)
            }
            .buttonStyle(.borderless)
            .help("Kill process")
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .background(isHovering ? Color.primary.opacity(0.04) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .onHover { hovering in
            isHovering = hovering
        }
        .alert("Kill Process", isPresented: $showKillConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Kill", role: .destructive) { onKill() }
        } message: {
            Text("Terminate \(port.displayName) on port \(port.port)?\nPID: \(port.pid)")
        }
    }
}
