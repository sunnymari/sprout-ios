import Foundation
import Combine

enum GridState: String, CaseIterable, Codable, Identifiable {
    case low, rising, peak
    var id: Self { self }

    var title: String {
        switch self {
        case .low: "Grid relaxed"
        case .rising: "Demand climbing"
        case .peak: "Near forecast peak"
        }
    }

    var symbol: String {
        switch self {
        case .low: "leaf.fill"
        case .rising: "arrow.up.right"
        case .peak: "bolt.fill"
        }
    }

    var guidance: String {
        switch self {
        case .low: "Regional demand is lower right now. Check your utility’s rate window before starting a flexible load."
        case .rising: "If it fits your plans, move flexible loads to a lower-demand or off-peak window."
        case .peak: "Consider waiting on flexible loads like laundry or EV charging. Check your utility’s off-peak hours."
        }
    }
}

struct GridReading: Codable {
    struct Price: Codable {
        let usdPerMWh: Double
        let hub: String
        let intervalStart: String
    }

    let ok: Bool
    let source: String
    let region: String
    let asOf: String
    let currentMW: Int
    let forecastPeakMW: Int
    let pctOfPeak: Double
    let stateKey: GridState
    let price: Price?

    var isValid: Bool {
        ok && currentMW > 0 && forecastPeakMW > 0 && pctOfPeak.isFinite && pctOfPeak > 0
    }

    func observationTime(relativeTo now: Date) -> Date? {
        let fields = asOf.prefix { !$0.isWhitespace }.split(separator: ":")
        guard fields.count >= 2, let hour = Int(fields[0]), let minute = Int(fields[1]),
              (0..<24).contains(hour), (0..<60).contains(minute),
              let pacific = TimeZone(identifier: "America/Los_Angeles") else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = pacific
        guard let time = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) else { return nil }
        if time.timeIntervalSince(now) > 300 {
            return calendar.date(byAdding: .day, value: -1, to: time)
        }
        return time
    }

    func isFresh(at now: Date) -> Bool {
        guard let measuredAt = observationTime(relativeTo: now) else { return false }
        return now.timeIntervalSince(measuredAt) <= 20 * 60
    }
}

enum Appliance: String, CaseIterable, Encodable, Identifiable {
    case dishwasher, laundry, ev, ac
    case waterHeater = "water_heater"
    var id: Self { self }

    var title: String {
        switch self {
        case .dishwasher: "Dishwasher"
        case .laundry: "Washer + dryer"
        case .ev: "EV charging"
        case .ac: "AC pre-cooling"
        case .waterHeater: "Water heater"
        }
    }

    var symbol: String {
        switch self {
        case .dishwasher: "dishwasher"
        case .laundry: "washer"
        case .ev: "ev.charger"
        case .ac: "snowflake"
        case .waterHeater: "drop"
        }
    }
}

enum PlannerProvider: String, CaseIterable, Encodable, Identifiable {
    case auto, runware, openai, trustedrouter, gemini
    var id: Self { self }

    var title: String {
        switch self {
        case .auto: "Auto"
        case .runware: "GPT-6 Luna · Runware"
        case .openai: "GPT-6 Luna · OpenAI"
        case .trustedrouter: "GPT-6 Luna · NYTE"
        case .gemini: "Gemini"
        }
    }
}

struct PlanRequest: Encodable {
    let provider: PlannerProvider
    let grid: GridState
    let appliances: [Appliance]
    let city: String
    let utility: String
    let planNotes: String
    let live: GridReading?
    let localTime: String
    let timeZone: String
}

struct PlanResponse: Decodable {
    let provider: String?
    let model: String?
    let plan: AppliancePlan

    var modelTitle: String {
        if let provider, let route = PlannerProvider(rawValue: provider), route != .auto {
            return route == .gemini ? model ?? route.title : route.title
        }
        return model ?? "Sprout"
    }
}

struct AppliancePlan: Decodable {
    struct Step: Decodable {
        let appliance: String
        let action: String
        let when: String
        let why: String

        var actionTitle: String {
            switch action {
            case "run_now": "Run now"
            case "wait": "Wait"
            default: "Flexible"
            }
        }
    }

    let summary: String
    let assumption: String
    let steps: [Step]
}

struct ResearchLog: Decodable, Identifiable {
    let id: String
    let logDate: String
    let title: String
    let summary: String

    enum CodingKeys: String, CodingKey {
        case id, title, summary
        case logDate = "log_date"
    }

    static let milestones = [
        Self(id: "tracker", logDate: "2026-09-14", title: "Live data tracker opened",
             summary: "Sprout began publishing dated signals about the grid, energy facts, and interest in its hardware."),
        Self(id: "instrument", logDate: "2026-08-31", title: "Hardware waitlist and daily fact launched",
             summary: "Sprout added a hardware interest form and a daily AI energy tip."),
        Self(id: "launch", logDate: "2026-08-28", title: "Sprout went live",
             summary: "The public map introduced known U.S. data center hubs alongside a regional grid reading.")
    ]
}

struct ResearchFeed: Decodable {
    let ok: Bool
    let live: Bool
    let logs: [ResearchLog]
}

struct SproutAPI {
    private struct ErrorBody: Decodable { let error: String }

    static let website = URL(string: "https://marissacodes.com/sprout")!
    private let origin = URL(string: "https://marissacodes.com")!

    func grid() async throws -> GridReading {
        let reading: GridReading = try await send(path: "api/grid")
        guard reading.isValid else { throw ServiceError.invalidResponse }
        return reading
    }

    func plan(_ input: PlanRequest) async throws -> PlanResponse {
        let response: PlanResponse = try await send(
            path: "api/ask-sprout",
            body: JSONEncoder().encode(input),
            timeout: 50
        )
        guard !response.plan.steps.isEmpty else { throw ServiceError.invalidResponse }
        return response
    }

    func research() async throws -> ResearchFeed {
        let response: ResearchFeed = try await send(path: "api/sprout-logs")
        guard response.ok, !response.logs.isEmpty else { throw ServiceError.invalidResponse }
        return response
    }

    private func send<T: Decodable>(path: String, body: Data? = nil, timeout: TimeInterval = 15) async throws -> T {
        var request = URLRequest(url: origin.appending(path: path), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpMethod = "POST"
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ServiceError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = try? JSONDecoder().decode(ErrorBody.self, from: data).error
            throw ServiceError.status(http.statusCode, message)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw ServiceError.invalidResponse
        }
    }

    enum ServiceError: LocalizedError {
        case invalidResponse
        case status(Int, String?)

        var errorDescription: String? {
            switch self {
            case .status(429, _): "Too many requests. Please try again in a minute."
            case .status(_, let message?): String(message.prefix(220))
            default: "Sprout can’t get a response right now. Please try again."
            }
        }
    }
}

@MainActor
final class GridStore: ObservableObject {
    @Published private(set) var reading: GridReading?
    @Published private(set) var isRefreshing = false
    @Published private(set) var failed = false
    private let api = SproutAPI()

    var liveReading: GridReading? {
        guard !failed, let reading, reading.isFresh(at: .now) else { return nil }
        return reading
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let latest = try await api.grid()
            try Task.checkCancellation()
            reading = latest
            failed = false
        } catch {
            guard !Task.isCancelled else { return }
            failed = true
        }
    }
}
