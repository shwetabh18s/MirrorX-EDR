import SwiftUI
import AppKit
import UniformTypeIdentifiers

// MARK: - Navigation

enum SecureKitPage: String, CaseIterable, Identifiable {
    case dashboard
    case manualScan
    case history
    case detections
    case device
    case settings
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard:
            return "Dashboard"
        case .manualScan:
            return "Manual Scan"
        case .history:
            return "Scan History"
        case .detections:
            return "Detections"
        case .device:
            return "Device"
        case .settings:
            return "Settings"
        case .about:
            return "About SecureKit"
        }
    }

    var icon: String {
        switch self {
        case .dashboard:
            return "square.grid.2x2.fill"
        case .manualScan:
            return "doc.text.magnifyingglass"
        case .history:
            return "clock.arrow.circlepath"
        case .detections:
            return "shield.lefthalf.filled"
        case .device:
            return "desktopcomputer"
        case .settings:
            return "gearshape.fill"
        case .about:
            return "info.circle.fill"
        }
    }
}

// MARK: - Main Content View

struct ContentView: View {

    @StateObject private var scanner = SecureScanner()

    @State private var selectedPage: SecureKitPage = .dashboard
    @State private var sidebarExpanded = true
    @State private var showingFileImporter = false
    @State private var selectedFinding: ScanFinding?

    var body: some View {

        ZStack {

            SecureKitBackground()

            HStack(spacing: 0) {

                Sidebar(
                    selectedPage: $selectedPage,
                    expanded: $sidebarExpanded
                )

                mainContent
            }
            .padding(12)
        }
        .preferredColorScheme(.dark)
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.folder, .item],
            allowsMultipleSelection: false
        ) { result in

            switch result {

            case .success(let urls):

                guard let url = urls.first else {
                    return
                }

                let accessGranted =
                    url.startAccessingSecurityScopedResource()

                Task {

                    await scanner.scan(url: url)

                    if accessGranted {
                        url.stopAccessingSecurityScopedResource()
                    }
                }

            case .failure:
                break
            }
        }
        .sheet(item: $selectedFinding) { finding in

            FindingDetailView(
                finding: finding
            )
        }
    }

    // MARK: Main Content

    private var mainContent: some View {

        VStack(spacing: 0) {

            TopBar(
                selectedPage: selectedPage,
                onMenu: {

                    withAnimation(
                        .spring(
                            response: 0.35,
                            dampingFraction: 0.85
                        )
                    ) {
                        sidebarExpanded.toggle()
                    }
                },
                onManualScan: {

                    selectedPage = .manualScan
                    showingFileImporter = true
                }
            )

            Divider()
                .opacity(0.15)

            ScrollView(
                .vertical,
                showsIndicators: false
            ) {

                pageContent
                    .padding(28)
                    .frame(
                        maxWidth: 1250,
                        alignment: .top
                    )
                    .frame(
                        maxWidth: .infinity,
                        alignment: .center
                    )
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
        )
        .overlay {

            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
            .stroke(
                .white.opacity(0.08),
                lineWidth: 1
            )
        }
    }

    // MARK: Pages

    @ViewBuilder
    private var pageContent: some View {

        switch selectedPage {

        case .dashboard:

            DashboardView(
                scanner: scanner,
                onManualScan: {

                    selectedPage = .manualScan
                    showingFileImporter = true
                },
                onDetectionSelected: {

                    selectedFinding = $0
                }
            )

        case .manualScan:

            ManualScanView(
                scanner: scanner,
                onSelectTarget: {

                    showingFileImporter = true
                }
            )

        case .history:

            HistoryView(
                scanner: scanner
            )

        case .detections:

            DetectionsView(
                scanner: scanner,
                onSelect: {

                    selectedFinding = $0
                }
            )

        case .device:

            DeviceView()

        case .settings:

            SettingsView()

        case .about:

            AboutView()
        }
    }
}

// MARK: - Sidebar

struct Sidebar: View {

    @Binding var selectedPage: SecureKitPage
    @Binding var expanded: Bool

    var body: some View {

        VStack(spacing: 0) {

            // MARK: Brand

            HStack(spacing: 12) {

                ZStack {

                    Circle()
                        .fill(
                            .linearGradient(
                                colors: [
                                    .white.opacity(0.22),
                                    .white.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Image(
                        systemName:
                            "shield.lefthalf.filled"
                    )
                    .font(
                        .system(
                            size: 18,
                            weight: .semibold
                        )
                    )
                }
                .frame(
                    width: 38,
                    height: 38
                )

                if expanded {

                    VStack(
                        alignment: .leading,
                        spacing: 1
                    ) {

                        Text("SecureKit")
                            .font(
                                .system(
                                    size: 16,
                                    weight: .bold
                                )
                            )

                        Text("Security")
                            .font(.caption)
                            .foregroundStyle(
                                .secondary
                            )
                    }
                    .transition(
                        .opacity.combined(
                            with: .move(
                                edge: .leading
                            )
                        )
                    )
                }
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 24)

            // MARK: Navigation

            VStack(spacing: 5) {

                ForEach(
                    SecureKitPage.allCases
                ) { page in

                    SidebarItem(
                        page: page,
                        selected:
                            selectedPage == page,
                        expanded: expanded
                    ) {

                        withAnimation(
                            .easeOut(duration: 0.18)
                        ) {
                            selectedPage = page
                        }
                    }
                }
            }
            .padding(.horizontal, 9)

            Spacer()

            // MARK: Protection Status

            if expanded {

                HStack(spacing: 10) {

                    Circle()
                        .fill(.green)
                        .frame(
                            width: 8,
                            height: 8
                        )
                        .shadow(
                            color: .green.opacity(0.7),
                            radius: 5
                        )

                    VStack(
                        alignment: .leading,
                        spacing: 2
                    ) {

                        Text("Protection Active")
                            .font(
                                .caption.bold()
                            )

                        Text("System monitored")
                            .font(.caption2)
                            .foregroundStyle(
                                .secondary
                            )
                    }

                    Spacer()
                }
                .padding(12)
                .glassCard()
                .padding(10)

            } else {

                Circle()
                    .fill(.green)
                    .frame(
                        width: 9,
                        height: 9
                    )
                    .shadow(
                        color: .green.opacity(0.7),
                        radius: 6
                    )
                    .padding(.bottom, 20)
            }
        }
        .frame(
            width: expanded ? 225 : 72
        )
        .frame(maxHeight: .infinity)
        .background(
            .ultraThinMaterial
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 24,
                style: .continuous
            )
        )
        .overlay {

            RoundedRectangle(
                cornerRadius: 24,
                style: .continuous
            )
            .stroke(
                .white.opacity(0.08),
                lineWidth: 1
            )
        }
        .animation(
            .spring(
                response: 0.35,
                dampingFraction: 0.85
            ),
            value: expanded
        )
    }
}

// MARK: - Sidebar Item

struct SidebarItem: View {

    let page: SecureKitPage
    let selected: Bool
    let expanded: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {

        Button(action: action) {

            HStack(spacing: 13) {

                Image(systemName: page.icon)
                    .font(
                        .system(
                            size: 15,
                            weight: .medium
                        )
                    )
                    .frame(
                        width: 22
                    )

                if expanded {

                    Text(page.title)
                        .font(
                            .system(
                                size: 13,
                                weight:
                                    selected
                                    ? .semibold
                                    : .regular
                            )
                        )
                        .lineLimit(1)

                    Spacer()
                }
            }
            .foregroundStyle(
                selected
                    ? .white
                    : .secondary
            )
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background {

                if selected {

                    RoundedRectangle(
                        cornerRadius: 13,
                        style: .continuous
                    )
                    .fill(
                        .white.opacity(0.12)
                    )
                    .overlay {

                        RoundedRectangle(
                            cornerRadius: 13,
                            style: .continuous
                        )
                        .stroke(
                            .white.opacity(0.09),
                            lineWidth: 1
                        )
                    }

                } else if hovering {

                    RoundedRectangle(
                        cornerRadius: 13,
                        style: .continuous
                    )
                    .fill(
                        .white.opacity(0.055)
                    )

                } else {

                    Color.clear
                }
            }
            .contentShape(
                RoundedRectangle(
                    cornerRadius: 13
                )
            )
        }
        .buttonStyle(.plain)
        .onHover {
            hovering = $0
        }
        .help(
            expanded
                ? ""
                : page.title
        )
    }
}

// MARK: - Top Bar

struct TopBar: View {

    let selectedPage: SecureKitPage
    let onMenu: () -> Void
    let onManualScan: () -> Void

    var body: some View {

        HStack(spacing: 14) {

            Button(action: onMenu) {

                Image(
                    systemName:
                        "sidebar.left"
                )
                .font(
                    .system(
                        size: 15,
                        weight: .medium
                    )
                )
                .frame(
                    width: 34,
                    height: 34
                )
                .background(
                    .white.opacity(0.07),
                    in:
                        RoundedRectangle(
                            cornerRadius: 11,
                            style: .continuous
                        )
                )
            }
            .buttonStyle(.plain)

            VStack(
                alignment: .leading,
                spacing: 1
            ) {

                Text(selectedPage.title)
                    .font(
                        .system(
                            size: 18,
                            weight: .semibold
                        )
                    )

                Text("SecureKit")
                    .font(.caption2)
                    .foregroundStyle(
                        .secondary
                    )
            }

            Spacer()

            HStack(spacing: 8) {

                Circle()
                    .fill(.green)
                    .frame(
                        width: 7,
                        height: 7
                    )

                Text("Protected")
                    .font(
                        .caption.weight(
                            .medium
                        )
                    )
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(
                .white.opacity(0.055),
                in: Capsule()
            )

            Button(
                action: onManualScan
            ) {

                Label(
                    "Manual Scan",
                    systemImage:
                        "plus.magnifyingglass"
                )
                .font(
                    .system(
                        size: 13,
                        weight: .semibold
                    )
                )
            }
            .buttonStyle(
                .glassProminent
            )
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 13)
    }
}

// MARK: - Dashboard

struct DashboardView: View {

    @ObservedObject var scanner: SecureScanner

    let onManualScan: () -> Void
    let onDetectionSelected:
        (ScanFinding) -> Void

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 24
        ) {

            hero

            stats

            if scanner.isScanning {
                scanning
            }

            recentDetections
        }
    }

    // MARK: Hero

    private var hero: some View {

        HStack {

            VStack(
                alignment: .leading,
                spacing: 10
            ) {

                Text("Security Overview")
                    .font(
                        .system(
                            size: 32,
                            weight: .bold
                        )
                    )

                Text(
                    "SecureKit monitors your Mac for suspicious execution patterns and fileless-malware indicators."
                )
                .font(.body)
                .foregroundStyle(
                    .secondary
                )
                .frame(
                    maxWidth: 600,
                    alignment: .leading
                )

                Button(
                    action: onManualScan
                ) {

                    Label(
                        "Start Manual Scan",
                        systemImage:
                            "shield.checkered"
                    )
                }
                .buttonStyle(
                    .glassProminent
                )
                .padding(.top, 6)
            }

            Spacer()

            ZStack {

                Circle()
                    .fill(
                        .blue.opacity(0.08)
                    )
                    .frame(
                        width: 170,
                        height: 170
                    )
                    .blur(radius: 2)

                Circle()
                    .stroke(
                        .white.opacity(0.08),
                        lineWidth: 1
                    )
                    .frame(
                        width: 140,
                        height: 140
                    )

                Image(
                    systemName:
                        "shield.lefthalf.filled"
                )
                .font(
                    .system(
                        size: 58,
                        weight: .medium
                    )
                )
                .foregroundStyle(
                    .white.opacity(0.9)
                )
            }
            .frame(width: 200)
        }
        .padding(30)
        .glassCard()
    }

    // MARK: Stats

    private var stats: some View {

        HStack(spacing: 14) {

            DashboardStat(
                title: "Files Scanned",
                value:
                    "\(scanner.scannedFiles)",
                icon:
                    "doc.text.magnifyingglass"
            )

            DashboardStat(
                title: "Threats",
                value:
                    "\(scanner.findings.count)",
                icon:
                    "exclamationmark.shield"
            )

            DashboardStat(
                title: "Risk",
                value:
                    riskText,
                icon:
                    riskIcon
            )

            DashboardStat(
                title: "Scanner",
                value:
                    scanner.isScanning
                    ? "Active"
                    : "Ready",
                icon:
                    scanner.isScanning
                    ? "waveform.path.ecg"
                    : "checkmark.shield"
            )
        }
    }

    private var riskText: String {

        guard let highest =
            scanner.findings.max(
                by: {
                    $0.level.score <
                    $1.level.score
                }
            )
        else {
            return "Secure"
        }

        return highest.level.rawValue
    }

    private var riskIcon: String {

        guard let highest =
            scanner.findings.max(
                by: {
                    $0.level.score <
                    $1.level.score
                }
            )
        else {
            return "checkmark.shield.fill"
        }

        return highest.level.symbol
    }

    // MARK: Scanning

    private var scanning: some View {

        VStack(
            alignment: .leading,
            spacing: 15
        ) {

            HStack {

                Label(
                    "Scanning",
                    systemImage:
                        "waveform.path.ecg"
                )
                .font(.headline)

                Spacer()

                Text(
                    "\(scanner.scannedFiles) / \(scanner.totalFiles)"
                )
                .font(
                    .caption.monospacedDigit()
                )
                .foregroundStyle(
                    .secondary
                )
            }

            ProgressView(
                value: scanner.progress
            )

            Text(
                scanner.currentFile
            )
            .font(
                .caption.monospaced()
            )
            .foregroundStyle(
                .secondary
            )
            .lineLimit(1)
        }
        .padding(22)
        .glassCard()
    }

    // MARK: Detections

    private var recentDetections: some View {

        VStack(
            alignment: .leading,
            spacing: 13
        ) {

            HStack {

                Text("Recent Detections")
                    .font(
                        .title2.bold()
                    )

                Spacer()

                Text(
                    scanner.findings.isEmpty
                    ? "No threats"
                    : "\(scanner.findings.count) found"
                )
                .font(.caption)
                .foregroundStyle(
                    .secondary
                )
            }

            if scanner.findings.isEmpty {

                VStack(spacing: 10) {

                    Image(
                        systemName:
                            "checkmark.shield.fill"
                    )
                    .font(
                        .system(
                            size: 32
                        )
                    )
                    .foregroundStyle(
                        .green
                    )

                    Text(
                        "Your system looks clean"
                    )
                    .font(.headline)

                    Text(
                        "Run a manual scan to analyze files and folders."
                    )
                    .font(.caption)
                    .foregroundStyle(
                        .secondary
                    )
                }
                .frame(
                    maxWidth: .infinity
                )
                .padding(35)
                .glassCard()

            } else {

                ForEach(
                    scanner.findings.prefix(5)
                ) { finding in

                    Button {

                        onDetectionSelected(
                            finding
                        )

                    } label: {

                        DetectionRow(
                            finding: finding
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Dashboard Stat

struct DashboardStat: View {

    let title: String
    let value: String
    let icon: String

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(
                    .blue
                )

            Text(value)
                .font(
                    .system(
                        size: 25,
                        weight: .bold
                    )
                )

            Text(title)
                .font(.caption)
                .foregroundStyle(
                    .secondary
                )
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(18)
        .glassCard()
    }
}

// MARK: - Manual Scan

struct ManualScanView: View {

    @ObservedObject var scanner: SecureScanner

    let onSelectTarget: () -> Void

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            PageHeader(
                title: "Manual Scan",
                subtitle:
                    "Choose a file or folder to analyze locally."
            )

            HStack(spacing: 16) {

                ScanOption(
                    icon: "doc.fill",
                    title: "Scan File",
                    description:
                        "Analyze a single file."
                ) {
                    onSelectTarget()
                }

                ScanOption(
                    icon: "folder.fill",
                    title: "Scan Folder",
                    description:
                        "Recursively analyze a directory."
                ) {
                    onSelectTarget()
                }
            }

            if scanner.isScanning {

                VStack(
                    alignment: .leading,
                    spacing: 15
                ) {

                    HStack {

                        ProgressView()
                            .controlSize(.small)

                        Text(
                            "Analysis in progress"
                        )
                        .font(.headline)

                        Spacer()

                        Text(
                            "\(Int(scanner.progress * 100))%"
                        )
                        .font(
                            .caption.monospacedDigit()
                        )
                    }

                    ProgressView(
                        value: scanner.progress
                    )

                    Text(
                        scanner.currentFile
                    )
                    .font(
                        .caption.monospaced()
                    )
                    .foregroundStyle(
                        .secondary
                    )
                }
                .padding(22)
                .glassCard()
            }

            Spacer()
        }
    }
}

// MARK: - Scan Option

struct ScanOption: View {

    let icon: String
    let title: String
    let description: String
    let action: () -> Void

    var body: some View {

        Button(
            action: action
        ) {

            VStack(
                alignment: .leading,
                spacing: 12
            ) {

                Image(systemName: icon)
                    .font(
                        .system(
                            size: 26
                        )
                    )
                    .foregroundStyle(
                        .blue
                    )

                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.caption)
                    .foregroundStyle(
                        .secondary
                    )

                Spacer()
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .frame(height: 150)
            .padding(20)
            .glassCard()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - History

struct HistoryView: View {

    @ObservedObject var scanner: SecureScanner

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            PageHeader(
                title: "Scan History",
                subtitle:
                    "Previous SecureKit analysis sessions."
            )

            if let date = scanner.scanFinished {

                HStack {

                    Image(
                        systemName:
                            "clock.arrow.circlepath"
                    )
                    .font(.title2)

                    VStack(
                        alignment: .leading
                    ) {

                        Text("Latest Scan")
                            .font(.headline)

                        Text(
                            date.formatted(
                                date: .long,
                                time: .shortened
                            )
                        )
                        .font(.caption)
                        .foregroundStyle(
                            .secondary
                        )
                    }

                    Spacer()

                    Text(
                        "\(scanner.scannedFiles) files"
                    )
                    .font(
                        .caption.bold()
                    )
                }
                .padding(20)
                .glassCard()

            } else {

                EmptyState(
                    icon:
                        "clock.arrow.circlepath",
                    title:
                        "No Scan History",
                    message:
                        "Your completed scans will appear here."
                )
            }

            Spacer()
        }
    }
}

// MARK: - Detections

struct DetectionsView: View {

    @ObservedObject var scanner: SecureScanner

    let onSelect:
        (ScanFinding) -> Void

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            PageHeader(
                title: "Detections",
                subtitle:
                    "Suspicious indicators discovered by SecureKit."
            )

            if scanner.findings.isEmpty {

                EmptyState(
                    icon:
                        "checkmark.shield.fill",
                    title:
                        "No Detections",
                    message:
                        "SecureKit has not identified suspicious indicators."
                )

            } else {

                ForEach(
                    scanner.findings
                ) { finding in

                    Button {

                        onSelect(finding)

                    } label: {

                        DetectionRow(
                            finding: finding
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()
        }
    }
}

// MARK: - Device

struct DeviceView: View {

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            PageHeader(
                title: "Device",
                subtitle:
                    "Information about this Mac."
            )

            VStack(spacing: 0) {

                DeviceRow(
                    icon:
                        "desktopcomputer",
                    title:
                        "Mac",
                    value:
                        Host.current()
                            .localizedName
                        ?? "This Mac"
                )

                Divider()
                    .opacity(0.15)

                DeviceRow(
                    icon:
                        "gearshape.2",
                    title:
                        "Operating System",
                    value:
                        operatingSystemVersion
                )

                Divider()
                    .opacity(0.15)

                DeviceRow(
                    icon:
                        "cpu",
                    title:
                        "Architecture",
                    value:
                        architectureName
                )

                Divider()
                    .opacity(0.15)

                DeviceRow(
                    icon:
                        "shield.checkered",
                    title:
                        "SecureKit Engine",
                    value:
                        "Local Heuristic Engine"
                )
            }
            .padding(6)
            .glassCard()

            Spacer()
        }
    }

    private var architectureName: String {

        #if arch(arm64)

        return "Apple Silicon"

        #elseif arch(x86_64)

        return "Intel"

        #else

        return "Unknown"

        #endif
    }

    private var operatingSystemVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }
}

// MARK: - Device Row

struct DeviceRow: View {

    let icon: String
    let title: String
    let value: String

    var body: some View {

        HStack(spacing: 14) {

            Image(systemName: icon)
                .frame(
                    width: 25
                )
                .foregroundStyle(
                    .blue
                )

            Text(title)
                .font(.subheadline)

            Spacer()

            Text(value)
                .font(.subheadline)
                .foregroundStyle(
                    .secondary
                )
        }
        .padding(16)
    }
}

// MARK: - Settings

struct SettingsView: View {

    @AppStorage(
        "scanHiddenFiles"
    )
    private var scanHiddenFiles = false

    @AppStorage(
        "highRiskNotifications"
    )
    private var notifications = true

    @AppStorage(
        "automaticHashing"
    )
    private var automaticHashing = true

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            PageHeader(
                title: "Settings",
                subtitle:
                    "Configure SecureKit's analysis behavior."
            )

            VStack(spacing: 0) {

                SettingToggle(
                    icon:
                        "eye.slash",
                    title:
                        "Scan Hidden Files",
                    description:
                        "Include hidden files during directory scans.",
                    value:
                        $scanHiddenFiles
                )

                Divider()
                    .opacity(0.15)

                SettingToggle(
                    icon:
                        "bell.badge",
                    title:
                        "Threat Notifications",
                    description:
                        "Show notifications for high-risk findings.",
                    value:
                        $notifications
                )

                Divider()
                    .opacity(0.15)

                SettingToggle(
                    icon:
                        "number",
                    title:
                        "Automatic SHA-256",
                    description:
                        "Calculate cryptographic fingerprints during scans.",
                    value:
                        $automaticHashing
                )
            }
            .padding(6)
            .glassCard()

            Spacer()
        }
    }
}

// MARK: - Setting Toggle

struct SettingToggle: View {

    let icon: String
    let title: String
    let description: String

    @Binding var value: Bool

    var body: some View {

        HStack(spacing: 15) {

            Image(systemName: icon)
                .font(.title3)
                .frame(width: 30)
                .foregroundStyle(
                    .blue
                )

            VStack(
                alignment: .leading,
                spacing: 3
            ) {

                Text(title)
                    .font(
                        .subheadline.bold()
                    )

                Text(description)
                    .font(.caption)
                    .foregroundStyle(
                        .secondary
                    )
            }

            Spacer()

            Toggle(
                "",
                isOn: $value
            )
            .labelsHidden()
            .toggleStyle(.switch)
        }
        .padding(16)
    }
}

// MARK: - About

struct AboutView: View {

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            PageHeader(
                title:
                    "About SecureKit",
                subtitle:
                    "A local-first security analysis platform for macOS."
            )

            HStack(spacing: 20) {

                ZStack {

                    Circle()
                        .fill(
                            .white.opacity(0.08)
                        )
                        .frame(
                            width: 100,
                            height: 100
                        )

                    Image(
                        systemName:
                            "shield.lefthalf.filled"
                    )
                    .font(
                        .system(
                            size: 42,
                            weight: .medium
                        )
                    )
                }

                VStack(
                    alignment: .leading,
                    spacing: 7
                ) {

                    Text("SecureKit")
                        .font(
                            .title2.bold()
                        )

                    Text(
                        "Fileless Malware Detection"
                    )
                    .foregroundStyle(
                        .secondary
                    )

                    Text("Version 1.0")
                        .font(.caption)
                        .foregroundStyle(
                            .tertiary
                        )
                }

                Spacer()
            }
            .padding(24)
            .glassCard()

            VStack(
                alignment: .leading,
                spacing: 12
            ) {

                Text("Detection Engine")
                    .font(.headline)

                Text(
                    """
                    SecureKit analyzes files locally for suspicious execution patterns, encoded payloads, remote retrieval, living-off-the-land binaries, shell execution, persistence mechanisms and high-entropy payloads.
                    """
                )
                .font(.subheadline)
                .foregroundStyle(
                    .secondary
                )
            }
            .padding(24)
            .glassCard()

            Spacer()
        }
    }
}

// MARK: - Page Header

struct PageHeader: View {

    let title: String
    let subtitle: String

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 5
        ) {

            Text(title)
                .font(
                    .system(
                        size: 30,
                        weight: .bold
                    )
                )

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(
                    .secondary
                )
        }
    }
}

// MARK: - Empty State

struct EmptyState: View {

    let icon: String
    let title: String
    let message: String

    var body: some View {

        VStack(spacing: 12) {

            Image(systemName: icon)
                .font(
                    .system(
                        size: 38
                    )
                )
                .foregroundStyle(
                    .secondary
                )

            Text(title)
                .font(.headline)

            Text(message)
                .font(.caption)
                .foregroundStyle(
                    .secondary
                )
                .multilineTextAlignment(
                    .center
                )
        }
        .frame(
            maxWidth: .infinity
        )
        .padding(45)
        .glassCard()
    }
}

// MARK: - Detection Row

struct DetectionRow: View {

    let finding: ScanFinding

    var body: some View {

        HStack(spacing: 15) {

            Image(
                systemName:
                    finding.level.symbol
            )
            .font(.title2)
            .foregroundStyle(
                levelColor
            )

            VStack(
                alignment: .leading,
                spacing: 5
            ) {

                Text(finding.fileName)
                    .font(.headline)
                    .lineLimit(1)

                Text(
                    finding.fileURL.path
                )
                .font(
                    .caption.monospaced()
                )
                .foregroundStyle(
                    .secondary
                )
                .lineLimit(1)

                if let reason =
                    finding.reasons.first {

                    Text(reason)
                        .font(.caption)
                        .foregroundStyle(
                            .secondary
                        )
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(
                alignment: .trailing,
                spacing: 5
            ) {

                Text(
                    finding.level.rawValue
                )
                .font(
                    .caption.bold()
                )
                .foregroundStyle(
                    levelColor
                )

                Text(
                    "\(finding.score)/100"
                )
                .font(
                    .caption.monospacedDigit()
                )
                .foregroundStyle(
                    .secondary
                )
            }

            Image(
                systemName:
                    "chevron.right"
            )
            .font(.caption)
            .foregroundStyle(
                .tertiary
            )
        }
        .padding(17)
        .glassCard()
    }

    private var levelColor: Color {

        switch finding.level {

        case .clean:
            return .green

        case .low:
            return .yellow

        case .medium:
            return .orange

        case .high:
            return .red

        case .critical:
            return .purple
        }
    }
}

// MARK: - Finding Detail

struct FindingDetailView: View {

    let finding: ScanFinding

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 22
        ) {

            HStack {

                Image(
                    systemName:
                        finding.level.symbol
                )
                .font(.largeTitle)
                .foregroundStyle(
                    .red
                )

                VStack(
                    alignment: .leading
                ) {

                    Text(
                        "Security Finding"
                    )
                    .font(
                        .title2.bold()
                    )

                    Text(
                        finding.level.rawValue
                    )
                    .foregroundStyle(
                        .secondary
                    )
                }

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(
                    .glass
                )
            }

            Divider()

            DetailRow(
                title: "File",
                value:
                    finding.fileName
            )

            DetailRow(
                title: "Path",
                value:
                    finding.fileURL.path
            )

            DetailRow(
                title: "SHA-256",
                value:
                    finding.sha256
            )

            DetailRow(
                title: "Risk Score",
                value:
                    "\(finding.score) / 100"
            )

            VStack(
                alignment: .leading,
                spacing: 10
            ) {

                Text(
                    "Detection Reasons"
                )
                .font(.headline)

                ForEach(
                    finding.reasons,
                    id: \.self
                ) { reason in

                    Label(
                        reason,
                        systemImage:
                            "exclamationmark.triangle"
                    )
                    .foregroundStyle(
                        .secondary
                    )
                }
            }

            Spacer()
        }
        .padding(30)
        .frame(
            minWidth: 650,
            minHeight: 520
        )
        .background(
            .regularMaterial
        )
    }
}

// MARK: - Detail Row

struct DetailRow: View {

    let title: String
    let value: String

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 4
        ) {

            Text(
                title.uppercased()
            )
            .font(
                .caption.bold()
            )
            .foregroundStyle(
                .secondary
            )

            Text(value)
                .font(
                    .system(
                        .body,
                        design: .monospaced
                    )
                )
                .textSelection(
                    .enabled
                )
        }
    }
}

// MARK: - Background

struct SecureKitBackground: View {

    var body: some View {

        ZStack {

            Color.black

            RadialGradient(
                colors: [
                    .blue.opacity(0.12),
                    .clear
                ],
                center: .topLeading,
                startRadius: 20,
                endRadius: 700
            )

            RadialGradient(
                colors: [
                    .purple.opacity(0.08),
                    .clear
                ],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 650
            )

            LinearGradient(
                colors: [
                    .white.opacity(0.025),
                    .clear,
                    .white.opacity(0.015)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Glass Card

extension View {

    @ViewBuilder
    func glassCard() -> some View {

        if #available(macOS 26.0, *) {

            self
                .glassEffect(
                    .regular,
                    in:
                        .rect(
                            cornerRadius: 20
                        )
                )

        } else {

            self
                .background(
                    .regularMaterial
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 20,
                        style: .continuous
                    )
                )
                .overlay {

                    RoundedRectangle(
                        cornerRadius: 20,
                        style: .continuous
                    )
                    .stroke(
                        .white.opacity(0.08),
                        lineWidth: 1
                    )
                }
        }
    }
}
