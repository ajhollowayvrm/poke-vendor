#if DEBUG
import Foundation
import MetricKit

/// DEBUG only. MetricKit gives the app its hang and crash reports at a later launch. Each payload goes to
/// Documents/diagnostics/, so a developer can copy the file from the phone (devicectl, appDataContainer).
final class HangReports: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    static let shared = HangReports()

    func start() {
        MXMetricManager.shared.add(self)
        // The reports that came before this launch.
        didReceive(MXMetricManager.shared.pastDiagnosticPayloads)
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        guard !payloads.isEmpty,
              let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let dir = docs.appendingPathComponent("diagnostics")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for p in payloads {
            let name = "diag-\(Int(p.timeStampEnd.timeIntervalSince1970))-\(UUID().uuidString.prefix(6)).json"
            try? p.jsonRepresentation().write(to: dir.appendingPathComponent(name))
        }
    }
}
#endif
