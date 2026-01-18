import SwiftUI

struct HomebrewPackagesView: View {
    @StateObject private var homebrewService = HomebrewService()
    @State private var searchText = ""

    private var filteredPackages: [HomebrewPackage] {
        if searchText.isEmpty {
            return homebrewService.packages
        }
        return homebrewService.packages.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            toolbarView
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

            Divider()

            // Content
            contentView
        }
        .task {
            await homebrewService.fetchPackages()
        }
    }

    // MARK: - Toolbar
    private var toolbarView: some View {
        HStack(spacing: 12) {
            // Search field
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search packages...", text: $searchText)
                    .textFieldStyle(.plain)

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )

            // Package count
            Text("\(filteredPackages.count) packages")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(minWidth: 80)

            // Refresh button
            Button(action: {
                Task {
                    await homebrewService.fetchPackages()
                }
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.bordered)
            .disabled(homebrewService.isLoading)
            .help("Refresh package list")
        }
    }

    // MARK: - Content
    @ViewBuilder
    private var contentView: some View {
        if !homebrewService.isHomebrewInstalled {
            notInstalledView
        } else if homebrewService.isLoading && homebrewService.packages.isEmpty {
            loadingView
        } else if let error = homebrewService.error {
            errorView(error: error)
        } else if filteredPackages.isEmpty {
            emptyView
        } else {
            packageListView
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)

            Text("Loading Homebrew packages...")
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var notInstalledView: some View {
        VStack(spacing: 16) {
            Image(systemName: "mug")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("Homebrew Not Installed")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Homebrew is required to view installed packages.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Link(destination: URL(string: "https://brew.sh")!) {
                Text("Install Homebrew")
                    .font(.body)
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(error: HomebrewError) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundColor(.orange)

            Text("Error Loading Packages")
                .font(.title2)
                .fontWeight(.semibold)

            Text(error.localizedDescription)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button("Try Again") {
                Task {
                    await homebrewService.fetchPackages()
                }
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "shippingbox")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            if searchText.isEmpty {
                Text("No Packages Found")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("No Homebrew packages are installed.")
                    .font(.body)
                    .foregroundColor(.secondary)
            } else {
                Text("No Results")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("No packages match \"\(searchText)\"")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var packageListView: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(filteredPackages) { package in
                    PackageRowView(package: package)
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 8)
        }
    }
}
