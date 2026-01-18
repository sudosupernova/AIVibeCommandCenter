import SwiftUI

struct OrgChartView: View {
    @StateObject private var teamStore = TeamStore.shared
    @State private var selectedMember: TeamMember?
    @State private var filterType: MemberTypeFilter = .all
    @State private var searchText = ""

    enum MemberTypeFilter: String, CaseIterable {
        case all = "All"
        case humans = "Humans"
        case aiAgents = "AI Agents"
    }

    var filteredMembers: [TeamMember] {
        var members = teamStore.members

        switch filterType {
        case .humans:
            members = members.filter { $0.memberType == .human }
        case .aiAgents:
            members = members.filter { $0.memberType == .aiAgent }
        case .all:
            break
        }

        if !searchText.isEmpty {
            members = members.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.department.displayName.localizedCaseInsensitiveContains(searchText)
            }
        }

        return members
    }

    var body: some View {
        HSplitView {
            // Left: Team List
            teamListView
                .frame(minWidth: 350, maxWidth: 450)

            // Right: Member Detail or Org Overview
            if let member = selectedMember {
                MemberDetailView(member: member, teamStore: teamStore)
            } else {
                orgOverviewView
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Team List

    private var teamListView: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AI Venture Studio")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("Hold Co Corporate Structure")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    // Stats
                    HStack(spacing: 16) {
                        StatPill(
                            icon: "person.fill",
                            count: teamStore.humans().count,
                            label: "Humans",
                            color: .blue
                        )
                        StatPill(
                            icon: "cpu.fill",
                            count: teamStore.aiAgents().count,
                            label: "AI Agents",
                            color: .purple
                        )
                    }
                }

                // Filter and Search
                HStack(spacing: 12) {
                    // Search
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)

                        TextField("Search team...", text: $searchText)
                            .textFieldStyle(.plain)

                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(NSColor.controlBackgroundColor))
                    )

                    // Filter Picker
                    Picker("Filter", selection: $filterType) {
                        ForEach(MemberTypeFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                }
            }
            .padding()

            Divider()

            // Team List
            ScrollView {
                LazyVStack(spacing: 8) {
                    // Group by Department
                    ForEach(Department.allCases, id: \.self) { department in
                        let deptMembers = filteredMembers.filter { $0.department == department }
                        if !deptMembers.isEmpty {
                            DepartmentSection(
                                department: department,
                                members: deptMembers,
                                selectedMember: $selectedMember
                            )
                        }
                    }
                }
                .padding()
            }
        }
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
    }

    // MARK: - Org Overview

    private var orgOverviewView: some View {
        ScrollView {
            VStack(spacing: 32) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "building.2.fill")
                        .font(.system(size: 64))
                        .foregroundColor(.purple)

                    Text("AI Venture Studio")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Building the Future with Human + AI Teams")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)

                // Mission Statement
                VStack(spacing: 12) {
                    Text("Our Mission")
                        .font(.headline)
                        .foregroundColor(.secondary)

                    Text("We are a venture studio that combines human creativity and strategic thinking with AI agent capabilities to rapidly build, launch, and scale innovative companies.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 600)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(NSColor.controlBackgroundColor))
                )

                // Department Overview
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 200, maximum: 250), spacing: 16)
                ], spacing: 16) {
                    ForEach(Department.allCases, id: \.self) { dept in
                        DepartmentCard(
                            department: dept,
                            memberCount: teamStore.membersByDepartment(dept).count,
                            aiCount: teamStore.membersByDepartment(dept).filter { $0.memberType == .aiAgent }.count
                        )
                    }
                }
                .padding(.horizontal)

                // Key Principles
                VStack(alignment: .leading, spacing: 16) {
                    Text("How We Work")
                        .font(.headline)

                    VStack(alignment: .leading, spacing: 12) {
                        PrincipleRow(
                            icon: "person.2.fill",
                            title: "Human-AI Collaboration",
                            description: "Humans set strategy and make key decisions. AI agents handle execution at scale."
                        )
                        PrincipleRow(
                            icon: "bolt.fill",
                            title: "Rapid Iteration",
                            description: "AI agents work 24/7, enabling faster development cycles and continuous improvement."
                        )
                        PrincipleRow(
                            icon: "checkmark.shield.fill",
                            title: "Quality First",
                            description: "Automated security, testing, and documentation ensure high-quality outputs."
                        )
                        PrincipleRow(
                            icon: "arrow.triangle.branch",
                            title: "Scalable Teams",
                            description: "Spin up specialized AI agents as needed without traditional hiring constraints."
                        )
                    }
                }
                .padding()
                .frame(maxWidth: 600)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(NSColor.controlBackgroundColor))
                )

                Text("Select a team member to view their profile")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 40)
            }
            .padding()
        }
    }
}

// MARK: - Department Section

struct DepartmentSection: View {
    let department: Department
    let members: [TeamMember]
    @Binding var selectedMember: TeamMember?

    @State private var isExpanded = true

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Image(systemName: department.icon)
                        .foregroundColor(departmentColor)
                        .frame(width: 24)

                    Text(department.displayName)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text("\(members.count)")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(departmentColor.opacity(0.2)))
                        .foregroundColor(departmentColor)

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(NSColor.controlBackgroundColor))
                )
            }
            .buttonStyle(.plain)

            // Members
            if isExpanded {
                ForEach(members) { member in
                    MemberRow(
                        member: member,
                        isSelected: selectedMember?.id == member.id
                    ) {
                        selectedMember = member
                    }
                }
            }
        }
    }

    private var departmentColor: Color {
        switch department.color {
        case "purple": return .purple
        case "blue": return .blue
        case "orange": return .orange
        case "green": return .green
        case "teal": return .teal
        case "gray": return .gray
        case "pink": return .pink
        case "indigo": return .indigo
        default: return .gray
        }
    }
}

// MARK: - Member Row

struct MemberRow: View {
    let member: TeamMember
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Avatar
                ZStack {
                    Circle()
                        .fill(member.memberType == .aiAgent ?
                              LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing) :
                              LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 40, height: 40)

                    Image(systemName: member.avatarSystemImage)
                        .font(.system(size: 18))
                        .foregroundColor(.white)
                }

                // Info
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(member.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.primary)

                        if member.memberType == .aiAgent {
                            Image(systemName: "cpu")
                                .font(.system(size: 10))
                                .foregroundColor(.purple)
                        }
                    }

                    Text(member.title)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                // Status indicator
                Circle()
                    .fill(member.isActive ? Color.green : Color.gray)
                    .frame(width: 8, height: 8)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) :
                          (isHovered ? Color(NSColor.controlBackgroundColor) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Member Detail View

struct MemberDetailView: View {
    let member: TeamMember
    let teamStore: TeamStore

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header Card
                headerCard

                // Bio
                infoSection(title: "About", icon: "person.text.rectangle") {
                    Text(member.bio)
                        .font(.body)
                        .foregroundColor(.secondary)
                }

                // Responsibilities
                infoSection(title: "Responsibilities", icon: "checklist") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(member.responsibilities, id: \.self) { responsibility in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 14))

                                Text(responsibility)
                                    .font(.subheadline)
                            }
                        }
                    }
                }

                // Skills
                infoSection(title: "Skills & Expertise", icon: "star.fill") {
                    FlowLayout(spacing: 8) {
                        ForEach(member.skills, id: \.self) { skill in
                            Text(skill)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(Color.accentColor.opacity(0.15))
                                )
                                .foregroundColor(.accentColor)
                        }
                    }
                }

                // Reports
                if !teamStore.directReports(for: member.id).isEmpty {
                    infoSection(title: "Direct Reports", icon: "person.3.fill") {
                        VStack(spacing: 8) {
                            ForEach(teamStore.directReports(for: member.id)) { report in
                                HStack(spacing: 12) {
                                    Image(systemName: report.avatarSystemImage)
                                        .foregroundColor(report.memberType == .aiAgent ? .purple : .blue)

                                    VStack(alignment: .leading) {
                                        Text(report.name)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Text(report.title)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    if report.memberType == .aiAgent {
                                        Text("AI")
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(Color.purple.opacity(0.2)))
                                            .foregroundColor(.purple)
                                    }
                                }
                                .padding(8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                )
                            }
                        }
                    }
                }

                // Reports To
                if let reportsToId = member.reportsToId,
                   let reportsTo = teamStore.member(withId: reportsToId) {
                    infoSection(title: "Reports To", icon: "arrow.up.circle.fill") {
                        HStack(spacing: 12) {
                            Image(systemName: reportsTo.avatarSystemImage)
                                .font(.title2)
                                .foregroundColor(reportsTo.memberType == .aiAgent ? .purple : .blue)

                            VStack(alignment: .leading) {
                                Text(reportsTo.name)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(reportsTo.title)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(NSColor.controlBackgroundColor))
                        )
                    }
                }
            }
            .padding(24)
        }
    }

    private var headerCard: some View {
        VStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(member.memberType == .aiAgent ?
                          LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing) :
                          LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 100, height: 100)

                Image(systemName: member.avatarSystemImage)
                    .font(.system(size: 44))
                    .foregroundColor(.white)
            }

            // Name and Title
            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    Text(member.name)
                        .font(.title)
                        .fontWeight(.bold)

                    if member.memberType == .aiAgent {
                        Text("AI")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.purple))
                            .foregroundColor(.white)
                    }
                }

                Text(member.title)
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            // Department Badge
            HStack {
                Image(systemName: member.department.icon)
                Text(member.department.displayName)
            }
            .font(.subheadline)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(Color(NSColor.controlBackgroundColor))
            )

            // Status
            HStack(spacing: 6) {
                Circle()
                    .fill(member.isActive ? Color.green : Color.gray)
                    .frame(width: 8, height: 8)

                Text(member.isActive ? "Active" : "Inactive")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("•")
                    .foregroundColor(.secondary)

                Text("Joined \(member.joinedAt.formatted(.relative(presentation: .named)))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    private func infoSection<Content: View>(
        title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.accentColor)
                Text(title)
                    .font(.headline)
            }

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }
}

// MARK: - Supporting Views

struct StatPill: View {
    let icon: String
    let count: Int
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
            Text("\(count)")
                .font(.system(size: 13, weight: .semibold))
        }
        .foregroundColor(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(color.opacity(0.15))
        )
    }
}

struct DepartmentCard: View {
    let department: Department
    let memberCount: Int
    let aiCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: department.icon)
                    .font(.title2)
                    .foregroundColor(departmentColor)

                Spacer()

                Text("\(memberCount)")
                    .font(.title)
                    .fontWeight(.bold)
            }

            Text(department.displayName)
                .font(.headline)

            HStack {
                Text("\(memberCount - aiCount) humans")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("•")
                    .foregroundColor(.secondary)

                Text("\(aiCount) AI")
                    .font(.caption)
                    .foregroundColor(.purple)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    private var departmentColor: Color {
        switch department.color {
        case "purple": return .purple
        case "blue": return .blue
        case "orange": return .orange
        case "green": return .green
        case "teal": return .teal
        case "gray": return .gray
        case "pink": return .pink
        case "indigo": return .indigo
        default: return .gray
        }
    }
}

struct PrincipleRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.accentColor)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)

        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                      y: bounds.minY + result.positions[index].y),
                         proposal: .unspecified)
        }
    }

    private func arrangeSubviews(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            positions.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: currentY + lineHeight), positions)
    }
}
