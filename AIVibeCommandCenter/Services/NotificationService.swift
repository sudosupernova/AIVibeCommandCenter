import Foundation
import UserNotifications
import AppKit
import AVFoundation

// MARK: - Notification Types

enum NotificationType: String, Codable, CaseIterable, Hashable {
    case projectCompleted = "project_completed"
    case projectFailed = "project_failed"
    case agentStarted = "agent_started"
    case agentCompleted = "agent_completed"
    case agentFailed = "agent_failed"
    case securityAlert = "security_alert"
    case buildSuccess = "build_success"
    case buildFailed = "build_failed"
    case testsPassed = "tests_passed"
    case testsFailed = "tests_failed"
    case voiceCommandReceived = "voice_command"
    case systemAlert = "system_alert"

    var title: String {
        switch self {
        case .projectCompleted: return "Project Completed"
        case .projectFailed: return "Project Failed"
        case .agentStarted: return "Agent Started"
        case .agentCompleted: return "Agent Completed"
        case .agentFailed: return "Agent Failed"
        case .securityAlert: return "Security Alert"
        case .buildSuccess: return "Build Successful"
        case .buildFailed: return "Build Failed"
        case .testsPassed: return "Tests Passed"
        case .testsFailed: return "Tests Failed"
        case .voiceCommandReceived: return "Voice Command"
        case .systemAlert: return "System Alert"
        }
    }

    var icon: String {
        switch self {
        case .projectCompleted: return "checkmark.circle.fill"
        case .projectFailed: return "xmark.circle.fill"
        case .agentStarted: return "play.circle.fill"
        case .agentCompleted: return "checkmark.circle"
        case .agentFailed: return "exclamationmark.circle"
        case .securityAlert: return "shield.exclamationmark"
        case .buildSuccess: return "hammer.fill"
        case .buildFailed: return "hammer"
        case .testsPassed: return "checkmark.seal.fill"
        case .testsFailed: return "xmark.seal"
        case .voiceCommandReceived: return "mic.fill"
        case .systemAlert: return "bell.fill"
        }
    }

    var defaultSound: NotificationSound {
        switch self {
        case .projectCompleted, .buildSuccess, .testsPassed, .agentCompleted:
            return .success
        case .projectFailed, .buildFailed, .testsFailed, .agentFailed:
            return .failure
        case .securityAlert:
            return .alert
        case .agentStarted:
            return .subtle
        case .voiceCommandReceived:
            return .subtle
        case .systemAlert:
            return .alert
        }
    }

    var priority: NotificationPriority {
        switch self {
        case .securityAlert: return .critical
        case .projectFailed, .buildFailed, .testsFailed, .agentFailed: return .high
        case .projectCompleted, .buildSuccess, .testsPassed, .agentCompleted: return .normal
        case .agentStarted, .voiceCommandReceived, .systemAlert: return .low
        }
    }
}

enum NotificationSound: String, Codable, CaseIterable {
    case none = "none"
    case subtle = "subtle"
    case success = "success"
    case failure = "failure"
    case alert = "alert"

    var systemSound: NSSound.Name? {
        switch self {
        case .none: return nil
        case .subtle: return NSSound.Name("Pop")
        case .success: return NSSound.Name("Glass")
        case .failure: return NSSound.Name("Basso")
        case .alert: return NSSound.Name("Sosumi")
        }
    }
}

enum NotificationPriority: Int, Codable, Comparable {
    case low = 0
    case normal = 1
    case high = 2
    case critical = 3

    static func < (lhs: NotificationPriority, rhs: NotificationPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - App Notification

struct AppNotification: Identifiable, Codable {
    let id: UUID
    let type: NotificationType
    let title: String
    let message: String
    let timestamp: Date
    var isRead: Bool
    var projectId: UUID?
    var agentType: AgentType?
    var metadata: [String: String]?

    init(
        id: UUID = UUID(),
        type: NotificationType,
        title: String? = nil,
        message: String,
        projectId: UUID? = nil,
        agentType: AgentType? = nil,
        metadata: [String: String]? = nil
    ) {
        self.id = id
        self.type = type
        self.title = title ?? type.title
        self.message = message
        self.timestamp = Date()
        self.isRead = false
        self.projectId = projectId
        self.agentType = agentType
        self.metadata = metadata
    }
}

// MARK: - Notification Preferences

struct NotificationPreferences: Codable, Equatable {
    var enableSystemNotifications: Bool = true
    var enableSoundAlerts: Bool = true
    var enableInAppBanners: Bool = true
    var enabledTypes: Set<NotificationType> = Set(NotificationType.allCases)
    var soundVolume: Float = 0.7
    var bannerDuration: TimeInterval = 5.0
    var doNotDisturbEnabled: Bool = false
    var doNotDisturbStart: Date?
    var doNotDisturbEnd: Date?
    var criticalOnlyDuringDoNotDisturb: Bool = true

    var isDoNotDisturbActive: Bool {
        guard doNotDisturbEnabled else { return false }
        guard let start = doNotDisturbStart, let end = doNotDisturbEnd else { return false }

        let now = Date()
        let calendar = Calendar.current

        let nowComponents = calendar.dateComponents([.hour, .minute], from: now)
        let startComponents = calendar.dateComponents([.hour, .minute], from: start)
        let endComponents = calendar.dateComponents([.hour, .minute], from: end)

        guard let nowMinutes = nowComponents.hour.map({ $0 * 60 + (nowComponents.minute ?? 0) }),
              let startMinutes = startComponents.hour.map({ $0 * 60 + (startComponents.minute ?? 0) }),
              let endMinutes = endComponents.hour.map({ $0 * 60 + (endComponents.minute ?? 0) }) else {
            return false
        }

        if startMinutes <= endMinutes {
            return nowMinutes >= startMinutes && nowMinutes < endMinutes
        } else {
            return nowMinutes >= startMinutes || nowMinutes < endMinutes
        }
    }
}

// MARK: - Notification Service

@MainActor
class NotificationService: NSObject, ObservableObject {
    static let shared = NotificationService()

    @Published var notifications: [AppNotification] = []
    @Published var unreadCount: Int = 0
    @Published var currentBanner: AppNotification?
    @Published var preferences: NotificationPreferences = NotificationPreferences()
    @Published var isAuthorized: Bool = false

    private var bannerDismissTask: Task<Void, Never>?
    private let maxNotificationHistory = 100

    private override init() {
        super.init()
        loadPreferences()
        requestAuthorization()
    }

    // MARK: - Authorization

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
                if let error = error {
                    print("Notification authorization error: \(error)")
                }
            }
        }
    }

    // MARK: - Send Notifications

    func send(
        type: NotificationType,
        title: String? = nil,
        message: String,
        projectId: UUID? = nil,
        agentType: AgentType? = nil,
        metadata: [String: String]? = nil
    ) {
        // Check if type is enabled
        guard preferences.enabledTypes.contains(type) else { return }

        // Check Do Not Disturb
        if preferences.isDoNotDisturbActive {
            if preferences.criticalOnlyDuringDoNotDisturb && type.priority != .critical {
                return
            }
        }

        let notification = AppNotification(
            type: type,
            title: title,
            message: message,
            projectId: projectId,
            agentType: agentType,
            metadata: metadata
        )

        // Add to history
        notifications.insert(notification, at: 0)
        if notifications.count > maxNotificationHistory {
            notifications.removeLast()
        }
        updateUnreadCount()

        // Show in-app banner
        if preferences.enableInAppBanners {
            showBanner(notification)
        }

        // Play sound
        if preferences.enableSoundAlerts {
            playSound(type.defaultSound)
        }

        // Send system notification
        if preferences.enableSystemNotifications && isAuthorized {
            sendSystemNotification(notification)
        }

        // Log to database
        if let projectId = projectId {
            DatabaseService.shared.logActivity(AgentActivity(
                agentType: agentType ?? .lead,
                projectId: projectId,
                action: "Notification: \(type.title)",
                details: message
            ))
        }
    }

    // MARK: - Convenience Methods

    func notifyProjectCompleted(projectName: String, projectId: UUID) {
        send(
            type: .projectCompleted,
            message: "Project '\(projectName)' has been completed successfully.",
            projectId: projectId
        )
    }

    func notifyProjectFailed(projectName: String, projectId: UUID, error: String) {
        send(
            type: .projectFailed,
            message: "Project '\(projectName)' failed: \(error)",
            projectId: projectId
        )
    }

    func notifyAgentStarted(agentType: AgentType, projectId: UUID, task: String) {
        send(
            type: .agentStarted,
            title: "\(agentType.displayName) Started",
            message: task.prefix(100).description,
            projectId: projectId,
            agentType: agentType
        )
    }

    func notifyAgentCompleted(agentType: AgentType, projectId: UUID) {
        send(
            type: .agentCompleted,
            title: "\(agentType.displayName) Completed",
            message: "Agent has finished its task successfully.",
            projectId: projectId,
            agentType: agentType
        )
    }

    func notifyAgentFailed(agentType: AgentType, projectId: UUID, error: String) {
        send(
            type: .agentFailed,
            title: "\(agentType.displayName) Failed",
            message: error,
            projectId: projectId,
            agentType: agentType
        )
    }

    func notifySecurityAlert(issue: String, severity: String, projectId: UUID? = nil) {
        send(
            type: .securityAlert,
            title: "Security Alert - \(severity)",
            message: issue,
            projectId: projectId,
            agentType: .security,
            metadata: ["severity": severity]
        )
    }

    func notifyBuildResult(success: Bool, projectId: UUID, details: String? = nil) {
        send(
            type: success ? .buildSuccess : .buildFailed,
            message: details ?? (success ? "Build completed successfully" : "Build failed"),
            projectId: projectId
        )
    }

    func notifyTestResult(passed: Bool, projectId: UUID, summary: String) {
        send(
            type: passed ? .testsPassed : .testsFailed,
            message: summary,
            projectId: projectId,
            agentType: .qa
        )
    }

    func notifyVoiceCommand(command: String) {
        send(
            type: .voiceCommandReceived,
            message: "Received: \"\(command)\""
        )
    }

    // MARK: - Banner Management

    private func showBanner(_ notification: AppNotification) {
        bannerDismissTask?.cancel()

        currentBanner = notification

        bannerDismissTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(preferences.bannerDuration * 1_000_000_000))
            if !Task.isCancelled {
                dismissBanner()
            }
        }
    }

    func dismissBanner() {
        bannerDismissTask?.cancel()
        currentBanner = nil
    }

    // MARK: - Sound

    private func playSound(_ sound: NotificationSound) {
        guard let soundName = sound.systemSound else { return }

        if let nsSound = NSSound(named: soundName) {
            nsSound.volume = preferences.soundVolume
            nsSound.play()
        }
    }

    // MARK: - System Notifications

    private func sendSystemNotification(_ notification: AppNotification) {
        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.message

        if let soundName = notification.type.defaultSound.systemSound {
            content.sound = UNNotificationSound(named: UNNotificationSoundName(soundName))
        }

        let request = UNNotificationRequest(
            identifier: notification.id.uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Mark as Read

    func markAsRead(_ notificationId: UUID) {
        if let index = notifications.firstIndex(where: { $0.id == notificationId }) {
            notifications[index].isRead = true
            updateUnreadCount()
        }
    }

    func markAllAsRead() {
        for index in notifications.indices {
            notifications[index].isRead = true
        }
        updateUnreadCount()
    }

    private func updateUnreadCount() {
        unreadCount = notifications.filter { !$0.isRead }.count
    }

    // MARK: - Clear

    func clearAll() {
        notifications.removeAll()
        unreadCount = 0
    }

    func clearOlderThan(_ date: Date) {
        notifications.removeAll { $0.timestamp < date }
        updateUnreadCount()
    }

    // MARK: - Preferences

    private func loadPreferences() {
        if let data = UserDefaults.standard.data(forKey: "notificationPreferences"),
           let prefs = try? JSONDecoder().decode(NotificationPreferences.self, from: data) {
            preferences = prefs
        }
    }

    func savePreferences() {
        if let data = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(data, forKey: "notificationPreferences")
        }
    }

    // MARK: - Filtering

    func notifications(for type: NotificationType) -> [AppNotification] {
        notifications.filter { $0.type == type }
    }

    func notifications(for projectId: UUID) -> [AppNotification] {
        notifications.filter { $0.projectId == projectId }
    }

    func notifications(for agentType: AgentType) -> [AppNotification] {
        notifications.filter { $0.agentType == agentType }
    }

    var criticalNotifications: [AppNotification] {
        notifications.filter { $0.type.priority == .critical && !$0.isRead }
    }
}

// MARK: - Notification Banner View

import SwiftUI

struct NotificationBannerView: View {
    let notification: AppNotification
    let onDismiss: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.2))
                    .frame(width: 36, height: 36)

                Image(systemName: notification.type.icon)
                    .foregroundColor(iconColor)
            }

            // Content
            VStack(alignment: .leading, spacing: 2) {
                Text(notification.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text(notification.message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            // Dismiss
            if isHovered {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            // Time
            Text(notification.timestamp.formatted(.relative(presentation: .named)))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.windowBackgroundColor))
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(iconColor.opacity(0.3), lineWidth: 1)
        )
        .onHover { hovering in
            isHovered = hovering
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var iconColor: Color {
        switch notification.type.priority {
        case .critical: return .red
        case .high: return .orange
        case .normal: return .blue
        case .low: return .gray
        }
    }
}

// MARK: - Notification List View

struct NotificationListView: View {
    @ObservedObject var notificationService = NotificationService.shared
    @State private var filterType: NotificationType?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Notifications")
                    .font(.headline)

                if notificationService.unreadCount > 0 {
                    Text("\(notificationService.unreadCount)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.red))
                }

                Spacer()

                Menu {
                    Button("All") { filterType = nil }
                    Divider()
                    ForEach(NotificationType.allCases, id: \.self) { type in
                        Button(type.title) { filterType = type }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                }

                Button(action: { notificationService.markAllAsRead() }) {
                    Image(systemName: "checkmark.circle")
                }
                .disabled(notificationService.unreadCount == 0)

                Button(action: { notificationService.clearAll() }) {
                    Image(systemName: "trash")
                }
                .disabled(notificationService.notifications.isEmpty)
            }
            .padding()

            Divider()

            // List
            if filteredNotifications.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "bell.slash")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)

                    Text("No notifications")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(filteredNotifications) { notification in
                            NotificationRow(notification: notification)
                                .onTapGesture {
                                    notificationService.markAsRead(notification.id)
                                }
                        }
                    }
                }
            }
        }
    }

    private var filteredNotifications: [AppNotification] {
        if let type = filterType {
            return notificationService.notifications.filter { $0.type == type }
        }
        return notificationService.notifications
    }
}

// MARK: - Notification Row

struct NotificationRow: View {
    let notification: AppNotification

    var body: some View {
        HStack(spacing: 12) {
            // Unread indicator
            Circle()
                .fill(notification.isRead ? Color.clear : Color.blue)
                .frame(width: 8, height: 8)

            // Icon
            Image(systemName: notification.type.icon)
                .foregroundColor(iconColor)
                .frame(width: 24)

            // Content
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(notification.title)
                        .font(.subheadline)
                        .fontWeight(notification.isRead ? .regular : .semibold)

                    Spacer()

                    Text(notification.timestamp.formatted(.relative(presentation: .named)))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Text(notification.message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                if let agentType = notification.agentType {
                    HStack(spacing: 4) {
                        Image(systemName: agentType.icon)
                            .font(.caption2)
                        Text(agentType.shortName)
                            .font(.caption2)
                    }
                    .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(notification.isRead ? Color.clear : Color.blue.opacity(0.05))
    }

    private var iconColor: Color {
        switch notification.type {
        case .projectCompleted, .agentCompleted, .buildSuccess, .testsPassed:
            return .green
        case .projectFailed, .agentFailed, .buildFailed, .testsFailed:
            return .red
        case .securityAlert:
            return .orange
        case .agentStarted:
            return .blue
        case .voiceCommandReceived:
            return .purple
        case .systemAlert:
            return .yellow
        }
    }
}

// MARK: - Notification Settings View

struct NotificationSettingsView: View {
    @ObservedObject var notificationService = NotificationService.shared

    var body: some View {
        Form {
            Section("General") {
                Toggle("Enable System Notifications", isOn: $notificationService.preferences.enableSystemNotifications)
                Toggle("Enable Sound Alerts", isOn: $notificationService.preferences.enableSoundAlerts)
                Toggle("Enable In-App Banners", isOn: $notificationService.preferences.enableInAppBanners)

                if notificationService.preferences.enableSoundAlerts {
                    Slider(
                        value: $notificationService.preferences.soundVolume,
                        in: 0...1
                    ) {
                        Text("Sound Volume")
                    }
                }

                if notificationService.preferences.enableInAppBanners {
                    Stepper(
                        "Banner Duration: \(Int(notificationService.preferences.bannerDuration))s",
                        value: $notificationService.preferences.bannerDuration,
                        in: 2...15,
                        step: 1
                    )
                }
            }

            Section("Do Not Disturb") {
                Toggle("Enable Do Not Disturb", isOn: $notificationService.preferences.doNotDisturbEnabled)

                if notificationService.preferences.doNotDisturbEnabled {
                    DatePicker(
                        "Start Time",
                        selection: Binding(
                            get: { notificationService.preferences.doNotDisturbStart ?? Date() },
                            set: { notificationService.preferences.doNotDisturbStart = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )

                    DatePicker(
                        "End Time",
                        selection: Binding(
                            get: { notificationService.preferences.doNotDisturbEnd ?? Date() },
                            set: { notificationService.preferences.doNotDisturbEnd = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )

                    Toggle("Allow Critical Alerts", isOn: $notificationService.preferences.criticalOnlyDuringDoNotDisturb)
                }
            }

            Section("Notification Types") {
                ForEach(NotificationType.allCases, id: \.self) { type in
                    Toggle(type.title, isOn: Binding(
                        get: { notificationService.preferences.enabledTypes.contains(type) },
                        set: { enabled in
                            if enabled {
                                notificationService.preferences.enabledTypes.insert(type)
                            } else {
                                notificationService.preferences.enabledTypes.remove(type)
                            }
                        }
                    ))
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: notificationService.preferences) { _, _ in
            notificationService.savePreferences()
        }
    }
}
