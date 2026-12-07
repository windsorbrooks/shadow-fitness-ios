import Foundation
import Capacitor
import HealthKit

/// ShadowHealth: a tiny read-only Apple Health bridge for the Shadow Fitness web app.
/// JS name: "ShadowHealth". See INTERFACE.md in the repo root for the exact contract.
@objc(ShadowHealthPlugin)
public class ShadowHealthPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "ShadowHealthPlugin"
    public let jsName = "ShadowHealth"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "isAvailable", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestAuthorization", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getSleep", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getSteps", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getActiveEnergy", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getRestingEnergy", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getDailySummary", returnType: CAPPluginReturnPromise)
    ]

    static let store = HKHealthStore()

    /// Types we READ. We never write to Health.
    static var readTypes: Set<HKObjectType> {
        var s = Set<HKObjectType>()
        if let t = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) { s.insert(t) }
        if let t = HKObjectType.quantityType(forIdentifier: .stepCount) { s.insert(t) }
        if let t = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) { s.insert(t) }
        if let t = HKObjectType.quantityType(forIdentifier: .basalEnergyBurned) { s.insert(t) }
        return s
    }

    /// Shows the Health permission sheet (iOS only shows it once per type; later calls return immediately).
    static func requestAuth(_ done: @escaping (Bool, Error?) -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else { done(false, nil); return }
        store.requestAuthorization(toShare: nil, read: readTypes) { ok, err in done(ok, err) }
    }

    // MARK: - JS methods

    @objc func isAvailable(_ call: CAPPluginCall) {
        call.resolve(["available": HKHealthStore.isHealthDataAvailable(), "platform": "ios"])
    }

    @objc func requestAuthorization(_ call: CAPPluginCall) {
        guard HKHealthStore.isHealthDataAvailable() else {
            call.resolve(["available": false, "requested": false]); return
        }
        ShadowHealthPlugin.requestAuth { ok, err in
            if let err = err { call.reject(err.localizedDescription, "AUTH_FAILED", err); return }
            // HealthKit never reveals whether READ access was granted (privacy). `requested` just
            // means the sheet was shown/answered. If the user denied, queries simply return 0 / no data.
            call.resolve(["available": true, "requested": ok])
        }
    }

    @objc func getSleep(_ call: CAPPluginCall) {
        guard let day = dayFrom(call) else { return }
        fetchSleep(day) { res in call.resolve(res) }
    }

    @objc func getSteps(_ call: CAPPluginCall) {
        guard let day = dayFrom(call) else { return }
        sum(.stepCount, unit: .count(), day: day) { v in
            call.resolve(["date": Self.ymd(day), "steps": Int(v.rounded())])
        }
    }

    @objc func getActiveEnergy(_ call: CAPPluginCall) {
        guard let day = dayFrom(call) else { return }
        sum(.activeEnergyBurned, unit: .kilocalorie(), day: day) { v in
            call.resolve(["date": Self.ymd(day), "kcal": Int(v.rounded())])
        }
    }

    @objc func getRestingEnergy(_ call: CAPPluginCall) {
        guard let day = dayFrom(call) else { return }
        sum(.basalEnergyBurned, unit: .kilocalorie(), day: day) { v in
            call.resolve(["date": Self.ymd(day), "kcal": Int(v.rounded())])
        }
    }

    /// Everything in one round trip: last night's sleep + today's steps / active / resting kcal.
    @objc func getDailySummary(_ call: CAPPluginCall) {
        guard let day = dayFrom(call) else { return }
        let group = DispatchGroup()
        var sleep: [String: Any] = [:]
        var steps = 0.0, active = 0.0, resting = 0.0
        group.enter(); fetchSleep(day) { sleep = $0; group.leave() }
        group.enter(); sum(.stepCount, unit: .count(), day: day) { steps = $0; group.leave() }
        group.enter(); sum(.activeEnergyBurned, unit: .kilocalorie(), day: day) { active = $0; group.leave() }
        group.enter(); sum(.basalEnergyBurned, unit: .kilocalorie(), day: day) { resting = $0; group.leave() }
        group.notify(queue: .main) {
            call.resolve([
                "date": Self.ymd(day),
                "sleep": sleep,
                "steps": Int(steps.rounded()),
                "activeKcal": Int(active.rounded()),
                "restingKcal": Int(resting.rounded()),
                "source": "healthkit"
            ])
        }
    }

    // MARK: - Helpers

    private static let ymdFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        f.timeZone = TimeZone.current
        return f
    }()
    static func ymd(_ d: Date) -> String { ymdFormatter.string(from: d) }

    /// Reads optional { date: "YYYY-MM-DD" } (local). Defaults to today. Returns local midnight of that day.
    private func dayFrom(_ call: CAPPluginCall) -> Date? {
        guard HKHealthStore.isHealthDataAvailable() else {
            call.reject("Health data is not available on this device", "UNAVAILABLE"); return nil
        }
        if let s = call.getString("date"), !s.isEmpty {
            guard let d = Self.ymdFormatter.date(from: s) else {
                call.reject("date must be YYYY-MM-DD", "BAD_DATE"); return nil
            }
            return Calendar.current.startOfDay(for: d)
        }
        return Calendar.current.startOfDay(for: Date())
    }

    private func sum(_ id: HKQuantityTypeIdentifier, unit: HKUnit, day: Date, _ done: @escaping (Double) -> Void) {
        guard let type = HKQuantityType.quantityType(forIdentifier: id) else { done(0); return }
        let end = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? Date()
        let pred = HKQuery.predicateForSamples(withStart: day, end: end, options: .strictStartDate)
        // .cumulativeSum de-duplicates overlapping iPhone + Apple Watch samples the same way the Health app does.
        let q = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: pred, options: .cumulativeSum) { _, stats, _ in
            done(stats?.sumQuantity()?.doubleValue(for: unit) ?? 0)
        }
        Self.store.execute(q)
    }

    /// "Last night" for a given day = sleep samples between 6:00 PM the previous evening and 6:00 PM that day.
    private func fetchSleep(_ day: Date, _ done: @escaping ([String: Any]) -> Void) {
        let cal = Calendar.current
        let empty: [String: Any] = ["date": Self.ymd(day), "hasData": false, "start": NSNull(), "end": NSNull(),
                                    "asleepMinutes": 0, "inBedMinutes": 0, "hours": 0,
                                    "stages": ["core": 0, "deep": 0, "rem": 0, "unspecified": 0, "awake": 0],
                                    "source": "healthkit"]
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis),
              let winStart = cal.date(byAdding: .hour, value: -6, to: day),
              let winEnd = cal.date(byAdding: .hour, value: 18, to: day) else { done(empty); return }
        let pred = HKQuery.predicateForSamples(withStart: winStart, end: winEnd, options: [])
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
        let q = HKSampleQuery(sampleType: type, predicate: pred, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, _ in
            let cats = (samples as? [HKCategorySample]) ?? []
            if cats.isEmpty { done(empty); return }
            var asleep: [(Date, Date)] = [], inBed: [(Date, Date)] = []
            var core: [(Date, Date)] = [], deep: [(Date, Date)] = [], rem: [(Date, Date)] = []
            var unspec: [(Date, Date)] = [], awake: [(Date, Date)] = []
            for s in cats {
                let iv = (max(s.startDate, winStart), min(s.endDate, winEnd))
                if iv.0 >= iv.1 { continue }
                guard let v = HKCategoryValueSleepAnalysis(rawValue: s.value) else { continue }
                switch v {
                case .inBed: inBed.append(iv)
                case .awake: awake.append(iv)
                case .asleepCore: core.append(iv); asleep.append(iv)
                case .asleepDeep: deep.append(iv); asleep.append(iv)
                case .asleepREM: rem.append(iv); asleep.append(iv)
                case .asleepUnspecified: unspec.append(iv); asleep.append(iv)
                default: break
                }
            }
            let asleepU = Self.union(asleep), bedU = Self.union(inBed)
            // Window = first/last moment asleep (falls back to in-bed if a source only logs in-bed time).
            let base = asleepU.isEmpty ? bedU : asleepU
            guard let first = base.first?.0, let last = base.map({ $0.1 }).max() else { done(empty); return }
            let asleepMin = Self.minutes(asleepU)
            let bedMin = Self.minutes(Self.union(inBed + asleep))
            done([
                "date": Self.ymd(day),
                "hasData": true,
                "start": Self.iso.string(from: first),
                "end": Self.iso.string(from: last),
                "asleepMinutes": asleepMin,
                "inBedMinutes": bedMin,
                "hours": (Double(asleepU.isEmpty ? bedMin : asleepMin) / 60.0 * 10).rounded() / 10,
                "stages": [
                    "core": Self.minutes(Self.union(core)),
                    "deep": Self.minutes(Self.union(deep)),
                    "rem": Self.minutes(Self.union(rem)),
                    "unspecified": Self.minutes(Self.union(unspec)),
                    "awake": Self.minutes(Self.union(awake))
                ],
                "source": "healthkit"
            ])
        }
        Self.store.execute(q)
    }

    /// Merge overlapping intervals so iPhone + Apple Watch + 3rd-party sources are not double counted.
    static func union(_ ivs: [(Date, Date)]) -> [(Date, Date)] {
        let sorted = ivs.sorted { $0.0 < $1.0 }
        var out: [(Date, Date)] = []
        for iv in sorted {
            if let lastIv = out.last, iv.0 <= lastIv.1 {
                out[out.count - 1].1 = max(lastIv.1, iv.1)
            } else {
                out.append(iv)
            }
        }
        return out
    }

    static func minutes(_ ivs: [(Date, Date)]) -> Int {
        Int((ivs.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) } / 60).rounded())
    }
}
