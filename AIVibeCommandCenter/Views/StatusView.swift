import SwiftUI

struct StatusView: View {
    let lastCommand: String?
    let lastLaunchTime: Date?
    let isLaunching: Bool
    let error: String?
    let isGhosttyInstalled: Bool

    private var statusColor: Color {
        if let _ = error {
            return .red
        } else if isLaunching {
            return .orange
        } else if lastCommand != nil {
            return .green
        } else {
            return .secondary
        }
    }

    private var statusText: String {
        if let error = error {
            return "Error: \(error)"
        } else if isLaunching {
            return "Launching..."
        } else if let command = lastCommand, let time = lastLaunchTime {
            return "Last: \(command) at \(timeString(time))"
        } else {
            return "Ready"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.secondary)
                Text("Status")
                    .font(.headline)
                Spacer()
            }

            Divider()

            // Ghostty Status
            HStack(spacing: 8) {
                Circle()
                    .fill(isGhosttyInstalled ? Color.green : Color.red)
                    .frame(width: 8, height: 8)

                Text("Ghostty Terminal")
                    .font(.subheadline)

                Spacer()

                Text(isGhosttyInstalled ? "Installed" : "Not Found")
                    .font(.caption)
                    .foregroundColor(isGhosttyInstalled ? .green : .red)
            }

            // Current Status
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)

                Text(statusText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Spacer()
            }

            // Activity Log
            if let command = lastCommand, let time = lastLaunchTime {
                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Recent Activity")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack {
                        Image(systemName: "terminal")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text(command)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.primary)

                        Spacer()

                        Text(relativeTimeString(time))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                    .background(Color(nsColor: .textBackgroundColor).opacity(0.5))
                    .cornerRadius(6)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func relativeTimeString(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
