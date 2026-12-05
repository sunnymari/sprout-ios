import SwiftUI

@main
struct SproutApp: App {
    @Environment(\.scenePhase) private var phase
    @StateObject private var grid = GridStore()
    @State private var tab = SproutTab.now

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                NowView(grid: grid) { tab = .plan }
                    .tabItem { Label("Now", systemImage: "bolt.horizontal.fill") }
                    .tag(SproutTab.now)
                AskSproutView(grid: grid)
                    .tabItem { Label("Ask Sprout", systemImage: "leaf.fill") }
                    .tag(SproutTab.plan)
                ExploreView()
                    .tabItem { Label("Explore", systemImage: "map") }
                    .tag(SproutTab.explore)
            }
            .tint(SproutColor.green)
            .preferredColorScheme(.light)
            .task(id: phase) {
                guard phase == .active else { return }
                while !Task.isCancelled {
                    await grid.refresh()
                    try? await Task.sleep(for: .seconds(300))
                }
            }
        }
    }
}

private enum SproutTab { case now, plan, explore }

enum SproutColor {
    static let paper = Color(red: 250/255, green: 247/255, blue: 239/255)
    static let card = Color(red: 255/255, green: 253/255, blue: 248/255)
    static let ink = Color(red: 35/255, green: 47/255, blue: 37/255)
    static let muted = Color(red: 87/255, green: 96/255, blue: 79/255)
    static let green = Color(red: 52/255, green: 93/255, blue: 60/255)
    static let sage = Color(red: 226/255, green: 236/255, blue: 213/255)
    static let line = Color(red: 225/255, green: 225/255, blue: 210/255)
    static let blush = Color(red: 250/255, green: 231/255, blue: 226/255)
    static let gold = Color(red: 248/255, green: 232/255, blue: 185/255)
}

struct SproutPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                content
            }
            .frame(maxWidth: 570, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
        }
        .background(SproutColor.paper.ignoresSafeArea())
        .foregroundStyle(SproutColor.ink)
    }
}

struct SproutTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(.largeTitle, design: .serif, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(SproutColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct SproutCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SproutColor.card, in: RoundedRectangle(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24).strokeBorder(SproutColor.line)
            }
    }
}

struct StatusPill: View {
    let text: String
    let symbol: String
    let background: Color
    var foreground = SproutColor.ink

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 14)
            .foregroundStyle(.white)
            .background(enabled ? SproutColor.green : SproutColor.muted, in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.84 : 1)
    }
}

struct NowView: View {
    @ObservedObject var grid: GridStore
    let openPlanner: () -> Void

    var body: some View {
        SproutPage {
            ViewThatFits(in: .horizontal) {
                HStack {
                    headline
                    Spacer()
                    mascot
                }
                headline
            }
            gridCard

            SproutCard {
                Label("When to run appliances", systemImage: "lightbulb")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(grid.liveReading?.stateKey.guidance ??
                     "Check current demand and your utility's off-peak hours before running a flexible load.")
                    .font(.subheadline)
                    .foregroundStyle(SproutColor.muted)
                Button(action: openPlanner) {
                    Label("Make an appliance plan", systemImage: "leaf")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .refreshable { await grid.refresh() }
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label("Sprout", systemImage: "leaf.fill")
                .font(.headline)
                .foregroundStyle(SproutColor.green)
            SproutTitle(title: "Your grid at a glance", subtitle: "California ISO · Regional electricity demand")
        }
    }

    private var mascot: some View {
        Image("SproutMascot")
            .resizable()
            .interpolation(.none)
            .scaledToFit()
            .padding(10)
            .frame(width: 72, height: 72)
            .background(SproutColor.blush, in: RoundedRectangle(cornerRadius: 22))
            .accessibilityHidden(true)
    }

    private var gridCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                Text("GRID CONDITIONS")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(SproutColor.sage)
                Spacer()
                Button {
                    Task { await grid.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: Circle())
                }
                .accessibilityLabel("Refresh grid conditions")
                .disabled(grid.isRefreshing)
            }

            if let reading = grid.reading {
                let isLive = grid.liveReading != nil
                StatusPill(
                    text: isLive ? reading.stateKey.title : "Last available reading",
                    symbol: isLive ? reading.stateKey.symbol : "clock",
                    background: isLive ? stateColor(reading.stateKey) : SproutColor.gold
                )
                Text((Double(reading.currentMW) / 1000).formatted(.number.precision(.fractionLength(1))) + " GW")
                    .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .accessibilityLabel("Regional demand " + (Double(reading.currentMW) / 1000).formatted(.number.precision(.fractionLength(1))) + " gigawatts")
                ProgressView(value: min(reading.pctOfPeak / 100, 1))
                    .tint(SproutColor.sage)
                    .accessibilityLabel("Share of today's forecast peak")
                    .accessibilityValue(reading.pctOfPeak.formatted() + " percent")
                Text(reading.pctOfPeak.formatted() + "% of forecast peak • " + reading.asOf)
                    .font(.subheadline)
                if let price = reading.price {
                    Divider().overlay(.white.opacity(0.18))
                    Text("NP15 wholesale price")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SproutColor.sage)
                    Text(price.usdPerMWh.formatted(.currency(code: "USD")) + " / MWh")
                        .font(.headline)
                    Text("Your household rate depends on your utility plan.")
                        .font(.caption)
                        .foregroundStyle(SproutColor.sage)
                }
                if !isLive {
                    Text("Current conditions may differ. Refresh to check for a newer reading.")
                        .font(.caption)
                }
            } else if grid.isRefreshing {
                ProgressView("Checking the CAISO feed…").tint(.white)
            } else {
                Text("Grid reading unavailable")
                    .font(.title2.bold())
                Text("Refresh to try again or use a planning scenario in Ask Sprout.")
                    .font(.subheadline)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(
            LinearGradient(colors: [SproutColor.ink, SproutColor.green], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 26)
        )
    }

    private func stateColor(_ state: GridState) -> Color {
        switch state {
        case .low: SproutColor.sage
        case .rising: SproutColor.gold
        case .peak: SproutColor.blush
        }
    }
}
