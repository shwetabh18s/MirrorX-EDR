import Foundation
import Combine
import CryptoKit

enum ScanRiskLevel: String, CaseIterable, Codable {
    case clean = "Clean"
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"

    var score: Int {
        switch self {
        case .clean:
            return 0
        case .low:
            return 25
        case .medium:
            return 50
        case .high:
            return 75
        case .critical:
            return 100
        }
    }

    var symbol: String {
        switch self {
        case .clean:
            return "checkmark.shield.fill"
        case .low:
            return "info.circle.fill"
        case .medium:
            return "exclamationmark.triangle.fill"
        case .high:
            return "exclamationmark.shield.fill"
        case .critical:
            return "xmark.shield.fill"
        }
    }
}

struct ScanFinding: Identifiable, Hashable {
    let id: UUID
    let fileURL: URL
    let fileName: String
    let level: ScanRiskLevel
    let score: Int
    let reasons: [String]
    let sha256: String

    init(
        fileURL: URL,
        level: ScanRiskLevel,
        reasons: [String],
        sha256: String
    ) {
        self.id = UUID()
        self.fileURL = fileURL
        self.fileName = fileURL.lastPathComponent
        self.level = level
        self.score = level.score
        self.reasons = reasons
        self.sha256 = sha256
    }
}

@MainActor
final class SecureScanner: ObservableObject {
    @Published private(set) var findings: [ScanFinding] = []
    @Published private(set) var isScanning = false
    @Published private(set) var scannedFiles = 0
    @Published private(set) var totalFiles = 0
    @Published private(set) var progress = 0.0
    @Published private(set) var currentFile = "Ready to scan"
    @Published private(set) var scanFinished: Date?

    func scan(url: URL) async {
        isScanning = true
        scannedFiles = 0
        totalFiles = 0
        progress = 0
        currentFile = url.path
        findings = []
        scanFinished = nil

        let files = filesToScan(at: url)
        totalFiles = files.count

        for fileURL in files {
            currentFile = fileURL.lastPathComponent
            if let finding = finding(for: fileURL) {
                findings.append(finding)
            }
            scannedFiles += 1
            progress = totalFiles == 0 ? 1 : Double(scannedFiles) / Double(totalFiles)
            await Task.yield()
        }

        isScanning = false
        currentFile = totalFiles == 0 ? "No files found" : "Scan complete"
        scanFinished = Date()
    }

    private func filesToScan(at url: URL) -> [URL] {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: url.path,
            isDirectory: &isDirectory
        ) else {
            return []
        }

        if !isDirectory.boolValue {
            return [url]
        }

        return (FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )?.compactMap { item in
            guard let fileURL = item as? URL else {
                return nil
            }
            return (try? fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
                ? fileURL
                : nil
        } ?? [])
    }

    private func finding(for url: URL) -> ScanFinding? {
        let name = url.lastPathComponent.lowercased()
        let suspiciousExtensions = ["sh", "command", "appimage", "dmg"]
        let suspiciousNames = ["keylogger", "ransom", "malware", "payload", "backdoor"]

        var reasons: [String] = []
        if suspiciousExtensions.contains(url.pathExtension.lowercased()) {
            reasons.append("Executable or disk-image file")
        }
        for suspiciousName in suspiciousNames where name.contains(suspiciousName) {
            reasons.append("Filename matches a suspicious indicator")
        }

        guard !reasons.isEmpty else {
            return nil
        }

        let level: ScanRiskLevel = suspiciousNames.contains(where: name.contains)
            ? .high
            : .medium

        return ScanFinding(
            fileURL: url,
            level: level,
            reasons: reasons,
            sha256: sha256(for: url)
        )
    }

    private func sha256(for url: URL) -> String {
        guard let data = try? Data(contentsOf: url, options: [.mappedIfSafe]) else {
            return "Unavailable"
        }
        return SHA256.hash(data: data)
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
