import ImageIO
import SwiftUI
import UIKit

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
            .tint(SproutColor.plum)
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
    static let pink = swatch(0xFFE5F3)
    static let paper = swatch(0xFFF2F9)
    static let card = swatch(0xFFFAFD)
    static let ink = swatch(0x321D2B)
    static let muted = swatch(0x694759)
    static let plum = swatch(0x77385F)
    static let sage = swatch(0xE4F1D9)
    static let line = swatch(0xEBCBDB)
    static let blush = swatch(0xF8D6E3)
    static let gold = swatch(0xFBEABB)

    private static func swatch(_ rgb: UInt32) -> Color {
        Color(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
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
        .background {
            LinearGradient(
                colors: [SproutColor.pink, SproutColor.paper, SproutColor.paper],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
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
            .background(enabled ? SproutColor.plum : SproutColor.muted, in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.84 : 1)
    }
}

struct NowView: View {
    @ObservedObject var grid: GridStore
    let openPlanner: () -> Void

    var body: some View {
        SproutPage {
            headline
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
            HStack {
                Label("Sprout", systemImage: "leaf.fill")
                    .font(.headline)
                    .foregroundStyle(SproutColor.plum)
                Spacer()
                mascot
            }
            SproutTitle(title: "Your grid at a glance", subtitle: "California ISO · Regional electricity demand")
        }
    }

    private var mascot: some View {
        DancingSprout()
            .padding(3)
            .frame(width: 48, height: 48)
            .background(SproutColor.card, in: RoundedRectangle(cornerRadius: 13))
            .accessibilityHidden(true)
    }

    private var gridCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                Text("GRID CONDITIONS")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(SproutColor.plum)
                Spacer()
                Button {
                    Task { await grid.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: 44, height: 44)
                        .background(SproutColor.card, in: Circle())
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
                    .tint(SproutColor.plum)
                    .accessibilityLabel("Share of today's forecast peak")
                    .accessibilityValue(reading.pctOfPeak.formatted() + " percent")
                Text(reading.pctOfPeak.formatted() + "% of forecast peak • " + reading.asOf)
                    .font(.subheadline)
                if let price = reading.price {
                    Divider().overlay(SproutColor.plum.opacity(0.2))
                    Text("NP15 wholesale price")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SproutColor.plum)
                    Text(price.usdPerMWh.formatted(.currency(code: "USD")) + " / MWh")
                        .font(.headline)
                    Text("Your household rate depends on your utility plan.")
                        .font(.caption)
                        .foregroundStyle(SproutColor.muted)
                }
                if !isLive {
                    Text("Current conditions may differ. Refresh to check for a newer reading.")
                        .font(.caption)
                }
            } else if grid.isRefreshing {
                ProgressView("Checking the CAISO feed…").tint(SproutColor.plum)
            } else {
                Text("Grid reading unavailable")
                    .font(.title2.bold())
                Text("Refresh to try again or use a planning scenario in Ask Sprout.")
                    .font(.subheadline)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(SproutColor.ink)
        .background(
            LinearGradient(colors: [SproutColor.pink, SproutColor.paper], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 26)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 26).strokeBorder(SproutColor.line)
        }
    }

    private func stateColor(_ state: GridState) -> Color {
        switch state {
        case .low: SproutColor.sage
        case .rising: SproutColor.gold
        case .peak: SproutColor.blush
        }
    }
}

private struct DancingSprout: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    // The website's GIF uses the same 120 ms delay for each frame.
    private static let frameDuration = 0.12
    private static let frames: [CGImage] = {
        guard let animation = NSDataAsset(name: "SproutDance"),
              let source = CGImageSourceCreateWithData(animation.data as CFData, nil) else { return [] }
        return (0..<CGImageSourceGetCount(source)).compactMap {
            CGImageSourceCreateImageAtIndex(source, $0, nil)
        }
    }()

    var body: some View {
        if Self.frames.isEmpty {
            Image("SproutMascot")
                .resizable()
                .interpolation(.none)
                .scaledToFit()
        } else {
            let paused = reduceMotion || phase != .active
            TimelineView(.animation(minimumInterval: Self.frameDuration, paused: paused)) { context in
                let elapsed = context.date.timeIntervalSinceReferenceDate
                let frame = paused ? 0 : Int(elapsed / Self.frameDuration) % Self.frames.count
                Image(decorative: Self.frames[frame], scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
            }
        }
    }
}
