import SwiftUI

struct MenuPortItemView: View {
    let port: PortProcess
    let onKill: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(port.serverType.color)
                .frame(width: 8, height: 8)

            Image(systemName: port.serverType.iconName)
                .font(.system(size: 11))
                .foregroundStyle(port.serverType.color)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 1) {
                Text(port.displayName)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                if port.projectName != nil && port.serverType != .unknown {
                    Text(port.serverType.rawValue)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Text(verbatim: ":\(port.port)")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)

            Button(action: onKill) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
        .frame(width: 300, height: port.projectName != nil ? 34 : 28)
    }
}
