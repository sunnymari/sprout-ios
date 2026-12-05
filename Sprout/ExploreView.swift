import MapKit
import SwiftUI

struct ExploreView: View {
    private struct Hub: Identifiable {
        var id: String { name }
        let name: String
        let region: String
        let latitude: Double
        let longitude: Double
        var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

        static let locations: [Self] = [
            .init(name: "Northern Virginia", region: "PJM", latitude: 38.95, longitude: -77.45),
            .init(name: "Silicon Valley", region: "CAISO", latitude: 37.37, longitude: -121.97),
            .init(name: "Dallas–Fort Worth", region: "ERCOT", latitude: 32.93, longitude: -97.04),
            .init(name: "Chicago", region: "PJM", latitude: 41.88, longitude: -87.63),
            .init(name: "Phoenix", region: "Desert Southwest", latitude: 33.45, longitude: -112.07),
            .init(name: "Columbus", region: "PJM", latitude: 40.00, longitude: -83.02),
            .init(name: "Atlanta", region: "Southern Company balancing area", latitude: 33.75, longitude: -84.39)
        ]
    }

    @State private var hubID: String?
    @State private var logs = ResearchLog.milestones
    @State private var researchLabel = "Project milestones"
    @State private var researchNote: String?
    @State private var refreshing = false

    var body: some View {
        SproutPage {
            SproutTitle(title: "Explore Sprout", subtitle: "Find U.S. data center hubs and follow the research behind Sprout.")
            SproutCard {
                Text("Data center hubs").font(.headline).accessibilityAddTraits(.isHeader)
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: 39, longitude: -97),
                    span: MKCoordinateSpan(latitudeDelta: 41, longitudeDelta: 75)
                )), selection: $hubID) {
                    ForEach(Hub.locations) { hub in
                        Marker(hub.name, systemImage: "server.rack", coordinate: hub.coordinate)
                            .tint(SproutColor.green)
                            .tag(hub.id)
                    }
                }
                .frame(height: 248)
                .clipShape(RoundedRectangle(cornerRadius: 15))
                Picker("Data center hub", selection: $hubID) {
                    Text("Select a hub").tag(nil as String?)
                    ForEach(Hub.locations) { hub in
                        Text(hub.name).tag(Optional(hub.id))
                    }
                }
                if let hub = Hub.locations.first(where: { $0.id == hubID }) {
                    Label(hub.region, systemImage: "bolt.horizontal.fill")
                        .font(.subheadline.weight(.semibold))
                }
                Text("Markers show known hub locations. The grid reading covers CAISO and measures regional demand.")
                    .font(.caption)
                    .foregroundStyle(SproutColor.muted)
            }

            SproutCard {
                Text("Research log").font(.headline).accessibilityAddTraits(.isHeader)
                StatusPill(text: researchLabel, symbol: "book.closed", background: SproutColor.sage)
                if let researchNote {
                    Text(researchNote)
                        .font(.caption)
                        .foregroundStyle(SproutColor.muted)
                }
                ForEach(logs) { log in
                    Divider()
                    VStack(alignment: .leading, spacing: 4) {
                        Text(log.logDate)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(SproutColor.muted)
                        Text(log.title).font(.subheadline.weight(.semibold))
                        Text(log.summary).font(.subheadline)
                    }
                }
            }

            SproutCard {
                Link(destination: SproutAPI.website) {
                    HStack {
                        Label("Sprout website & hardware waitlist", systemImage: "globe")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SproutColor.green)
                }
            }
        }
        .task { await refreshResearch() }
        .refreshable { await refreshResearch() }
    }

    @MainActor
    private func refreshResearch() async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        do {
            let feed = try await SproutAPI().research()
            try Task.checkCancellation()
            logs = Array(feed.logs.prefix(8))
            researchLabel = feed.live ? "Public research feed" : "Project milestones"
            researchNote = nil
        } catch {
            guard !Task.isCancelled else { return }
            logs = ResearchLog.milestones
            researchLabel = "Project milestones"
            researchNote = "The public research feed is temporarily unavailable."
        }
    }
}
