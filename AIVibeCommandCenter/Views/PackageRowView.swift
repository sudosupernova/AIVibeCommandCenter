import SwiftUI

struct PackageRowView: View {
    let package: HomebrewPackage

    @State private var isHovering = false
    @State private var showCopied = false

    var body: some View {
        HStack(spacing: 12) {
            // Package icon
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 16))
                .foregroundColor(.accentColor)
                .frame(width: 24)

            // Package info
            VStack(alignment: .leading, spacing: 2) {
                Text(package.name)
                    .font(.system(.body, design: .monospaced))
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                Text(package.version)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Copy button
            Button(action: copyPackageName) {
                Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 12))
                    .foregroundColor(showCopied ? .green : .secondary)
            }
            .buttonStyle(.plain)
            .opacity(isHovering || showCopied ? 1 : 0)
            .help("Copy package name")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isHovering ? Color(nsColor: .controlBackgroundColor) : Color.clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
    }

    private func copyPackageName() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(package.name, forType: .string)

        withAnimation {
            showCopied = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                showCopied = false
            }
        }
    }
}
