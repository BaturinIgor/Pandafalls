//
//  Perf.swift
//  Real-device heat and lag numbers from players' phones (MetricKit, once a day, no extra work in
//  the app): hangs, CPU time, peak memory, launch time and thermal state go to analytics as
//  `perf_daily`, so a hot or laggy build shows up after release, not only in CI.
//

import Foundation
import MetricKit

final class Perf: NSObject, MXMetricManagerSubscriber {
    static let shared = Perf()

    func start() {
        guard !Services.isTesting else { return }
        MXMetricManager.shared.add(self)
        // a hot phone shows up as soon as it happens, not only in the next daily payload
        NotificationCenter.default.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification,
                                               object: nil, queue: .main) { _ in
            let st = ProcessInfo.processInfo.thermalState
            if st == .serious || st == .critical {
                Track.log("perf_thermal", ["state": st == .critical ? "critical" : "serious"])
            }
        }
    }

    func didReceive(_ payloads: [MXMetricPayload]) {
        for p in payloads {
            var e: [String: Any] = [:]
            if let c = p.cpuMetrics { e["cpu_s"] = Int(c.cumulativeCPUTime.converted(to: .seconds).value) }
            if let m = p.memoryMetrics { e["peak_mem_mb"] = Int(m.peakMemoryUsage.converted(to: .megabytes).value) }
            if let r = p.applicationResponsivenessMetrics {
                // hang time histogram: the bucket starts give a rough "hang_ms" (sum of start × count)
                var ms = 0.0
                for b in r.histogrammedApplicationHangTime.bucketEnumerator.allObjects.compactMap({ $0 as? MXHistogramBucket<UnitDuration> }) {
                    ms += b.bucketStart.converted(to: .milliseconds).value * Double(b.bucketCount)
                }
                e["hang_ms"] = Int(ms)
            }
            if let l = p.applicationLaunchMetrics {
                let b = l.histogrammedTimeToFirstDraw.bucketEnumerator.allObjects.compactMap { $0 as? MXHistogramBucket<UnitDuration> }
                if let top = b.max(by: { $0.bucketCount < $1.bucketCount }) {
                    e["launch_ms"] = Int(top.bucketStart.converted(to: .milliseconds).value)
                }
            }
            if let g = p.gpuMetrics { e["gpu_s"] = Int(g.cumulativeGPUTime.converted(to: .seconds).value) }
            if let fg = p.applicationTimeMetrics { e["fg_min"] = Int(fg.cumulativeForegroundTime.converted(to: .minutes).value) }
            e["thermal"] = ProcessInfo.processInfo.thermalState.rawValue
            Track.log("perf_daily", e)
        }
    }
}
