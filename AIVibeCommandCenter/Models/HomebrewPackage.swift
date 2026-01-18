import Foundation

struct HomebrewPackage: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let version: String

    func hash(into hasher: inout Hasher) {
        hasher.combine(name)
        hasher.combine(version)
    }

    static func == (lhs: HomebrewPackage, rhs: HomebrewPackage) -> Bool {
        lhs.name == rhs.name && lhs.version == rhs.version
    }
}

// MARK: - Parsing
extension HomebrewPackage {
    /// Parses output from `brew list --versions`
    /// Format: "package_name version1 version2 ..."
    static func parseBrewListOutput(_ output: String) -> [HomebrewPackage] {
        output
            .components(separatedBy: .newlines)
            .compactMap { line -> HomebrewPackage? in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return nil }

                let components = trimmed.components(separatedBy: .whitespaces)
                guard components.count >= 2 else { return nil }

                let name = components[0]
                // Take the first version (most recent)
                let version = components[1]

                return HomebrewPackage(name: name, version: version)
            }
            .sorted { $0.name.lowercased() < $1.name.lowercased() }
    }
}
