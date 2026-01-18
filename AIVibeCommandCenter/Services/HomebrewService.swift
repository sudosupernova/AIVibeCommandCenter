import Foundation

enum HomebrewError: Error, LocalizedError {
    case notInstalled
    case commandFailed(String)
    case parseError(String)

    var errorDescription: String? {
        switch self {
        case .notInstalled:
            return "Homebrew is not installed. Visit https://brew.sh to install it."
        case .commandFailed(let message):
            return "Homebrew command failed: \(message)"
        case .parseError(let message):
            return "Failed to parse Homebrew output: \(message)"
        }
    }
}

@MainActor
class HomebrewService: ObservableObject {
    @Published var packages: [HomebrewPackage] = []
    @Published var isLoading: Bool = false
    @Published var error: HomebrewError?
    @Published var lastRefreshTime: Date?

    private var brewPath: String? {
        // Apple Silicon path
        let appleBrewPath = "/opt/homebrew/bin/brew"
        // Intel path
        let intelBrewPath = "/usr/local/bin/brew"

        if FileManager.default.fileExists(atPath: appleBrewPath) {
            return appleBrewPath
        } else if FileManager.default.fileExists(atPath: intelBrewPath) {
            return intelBrewPath
        }
        return nil
    }

    var isHomebrewInstalled: Bool {
        brewPath != nil
    }

    func fetchPackages() async {
        guard let brewPath = brewPath else {
            error = .notInstalled
            return
        }

        isLoading = true
        error = nil

        do {
            let output = try await runBrewCommand(brewPath: brewPath, arguments: ["list", "--versions"])
            packages = HomebrewPackage.parseBrewListOutput(output)
            lastRefreshTime = Date()
        } catch let brewError as HomebrewError {
            error = brewError
        } catch {
            self.error = .commandFailed(error.localizedDescription)
        }

        isLoading = false
    }

    private func runBrewCommand(brewPath: String, arguments: [String]) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let pipe = Pipe()

                process.executableURL = URL(fileURLWithPath: brewPath)
                process.arguments = arguments
                process.standardOutput = pipe
                process.standardError = pipe

                do {
                    try process.run()
                    process.waitUntilExit()

                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let output = String(data: data, encoding: .utf8) ?? ""

                    if process.terminationStatus == 0 {
                        continuation.resume(returning: output)
                    } else {
                        continuation.resume(throwing: HomebrewError.commandFailed(output))
                    }
                } catch {
                    continuation.resume(throwing: HomebrewError.commandFailed(error.localizedDescription))
                }
            }
        }
    }
}
