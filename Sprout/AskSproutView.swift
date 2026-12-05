import SwiftUI

struct AskSproutView: View {
    @ObservedObject var grid: GridStore
    @State private var selected: Set<Appliance> = [.dishwasher, .laundry]
    @State private var useLive = true
    @State private var scenario: GridState = .low
    @State private var city = ""
    @State private var utility = ""
    @State private var notes = ""
    @State private var provider: PlannerProvider = .auto
    @State private var loading = false
    @State private var pendingGuidance: String?
    @State private var answer: Answer?
    @State private var problem: String?
    private let api = SproutAPI()

    private struct Answer {
        let plan: AppliancePlan
        let context: String
        let modelTitle: String
        let elapsed: Duration
    }

    var body: some View {
        SproutPage {
            SproutTitle(title: "Ask Sprout", subtitle: "Get timing suggestions for your appliances based on regional demand and your utility plan.")
            SproutCard {
                Text("Grid context").font(.headline).accessibilityAddTraits(.isHeader)
                Toggle("Use current CAISO reading", isOn: $useLive)
                    .tint(SproutColor.plum)
                if useLive, let live = grid.liveReading {
                    StatusPill(text: live.stateKey.title, symbol: live.stateKey.symbol, background: SproutColor.pink)
                    Text("California ISO only · " + live.asOf)
                        .font(.caption)
                        .foregroundStyle(SproutColor.muted)
                } else {
                    Picker("Planning scenario", selection: $scenario) {
                        ForEach(GridState.allCases) { state in
                            Text(state.title).tag(state)
                        }
                    }
                    Text(useLive ? "A current CAISO reading isn’t available. This plan uses the selected scenario." :
                         "A scenario uses illustrative conditions.")
                        .font(.caption)
                        .foregroundStyle(SproutColor.muted)
                }
            }
            .disabled(loading)

            SproutCard {
                Text("Appliances").font(.headline).accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 136), spacing: 8)], spacing: 8) {
                    ForEach(Appliance.allCases) { appliance in
                        applianceButton(appliance)
                    }
                }
            }
            .disabled(loading)

            SproutCard {
                Text("Utility plan").font(.headline).accessibilityAddTraits(.isHeader)
                input("City (optional)", value: $city)
                input("Electric utility (optional)", value: $utility)
                input("Rate window or deadline (optional)", value: $notes, multiline: true)
                Text("Sprout sends the details you enter to the planner you select. Auto may try another provider if the first one is unavailable.")
                    .font(.caption)
                    .foregroundStyle(SproutColor.muted)
            }
            .disabled(loading)

            SproutCard {
                Picker("Planner model", selection: $provider) {
                    ForEach(PlannerProvider.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                if provider == .auto {
                    Text("Auto tries configured providers in this order: Runware, OpenAI, NYTE, Gemini.")
                        .font(.caption)
                        .foregroundStyle(SproutColor.muted)
                }
            }
            .disabled(loading)

            Button {
                Task { await submit() }
            } label: {
                if loading {
                    HStack {
                        ProgressView().tint(.white)
                        Text("Getting your plan…")
                    }
                } else {
                    Label("Get my plan", systemImage: "sparkle")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(loading || selected.isEmpty)

            if let pendingGuidance {
                SproutCard {
                    Label("Grid guidance", systemImage: "lightbulb")
                        .font(.headline)
                    Text(pendingGuidance)
                        .font(.subheadline)
                        .foregroundStyle(SproutColor.muted)
                }
            }

            if let problem {
                Text(problem)
                    .font(.subheadline)
                    .foregroundStyle(SproutColor.ink)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SproutColor.blush, in: RoundedRectangle(cornerRadius: 14))
            }

            if let answer { planCard(answer) }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func applianceButton(_ appliance: Appliance) -> some View {
        let isSelected = selected.contains(appliance)
        return Button {
            if isSelected {
                selected.remove(appliance)
            } else {
                selected.insert(appliance)
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: appliance.symbol)
                Text(appliance.title)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isSelected { Image(systemName: "checkmark").font(.caption.weight(.bold)) }
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(minHeight: 48)
            .background(isSelected ? SproutColor.pink : SproutColor.paper, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func input(_ title: String, value: Binding<String>, multiline: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.semibold))
                .accessibilityHidden(true)
            TextField(title, text: value, axis: multiline ? .vertical : .horizontal)
                .lineLimit(multiline ? 1...3 : 1...1)
                .padding(10)
                .background(SproutColor.paper, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func planCard(_ answer: Answer) -> some View {
        SproutCard {
            Text("Your appliance plan").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(answer.context)
                .font(.caption.weight(.semibold))
                .foregroundStyle(SproutColor.plum)
            Text(answer.modelTitle + " · " + answer.elapsed.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))
                .font(.caption)
                .foregroundStyle(SproutColor.muted)
            Text(answer.plan.summary)
            if !answer.plan.assumption.isEmpty {
                Text(answer.plan.assumption)
                    .font(.footnote)
                    .foregroundStyle(SproutColor.muted)
            }

            ForEach(answer.plan.steps.indices, id: \.self) { index in
                let step = answer.plan.steps[index]
                Divider()
                VStack(alignment: .leading, spacing: 5) {
                    Text(step.appliance).font(.headline)
                    StatusPill(text: step.actionTitle, symbol: step.action == "wait" ? "clock" : "bolt",
                               background: step.action == "wait" ? SproutColor.gold : SproutColor.sage)
                    Text(step.when).font(.subheadline.weight(.medium))
                    Text(step.why).font(.subheadline).foregroundStyle(SproutColor.muted)
                }
            }
            Text("Check specific rate windows with your utility.")
                .font(.caption)
                .foregroundStyle(SproutColor.muted)
        }
    }

    @MainActor
    private func submit() async {
        guard !selected.isEmpty, !loading else { return }
        let live = useLive ? grid.liveReading : nil
        let state = live?.stateKey ?? scenario
        let context = live.map { "CAISO at " + $0.asOf } ?? "Planning scenario · " + state.title
        let input = PlanRequest(
            provider: provider,
            grid: state,
            appliances: Appliance.allCases.filter { selected.contains($0) },
            city: String(city.prefix(60)),
            utility: String(utility.prefix(80)),
            planNotes: String(notes.prefix(300)),
            live: live,
            localTime: Date.now.formatted(date: .omitted, time: .shortened),
            timeZone: TimeZone.current.identifier
        )

        loading = true
        answer = nil
        problem = nil
        pendingGuidance = live == nil ? "Scenario guidance. " + state.guidance : state.guidance
        defer {
            loading = false
            pendingGuidance = nil
        }
        do {
            let started = ContinuousClock.now
            let result = try await api.plan(input)
            answer = Answer(
                plan: result.plan,
                context: context,
                modelTitle: result.modelTitle,
                elapsed: started.duration(to: .now)
            )
        } catch let error as SproutAPI.ServiceError {
            problem = error.errorDescription
        } catch {
            problem = "Couldn’t get a plan. Check your connection and try again."
        }
    }
}
