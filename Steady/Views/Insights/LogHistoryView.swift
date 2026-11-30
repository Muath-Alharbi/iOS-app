import SwiftData
import SwiftUI

/// All daily check-ins, editable, plus a link to the urge history.
struct LogHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \DailyCheckIn.day, order: .reverse) private var checkIns: [DailyCheckIn]
    @State private var editingDate: EditingDate?
    @State private var error: AppError?

    struct EditingDate: Identifiable {
        let date: Date
        var id: Date { date }
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    UrgeHistoryView()
                } label: {
                    Label("Urge history", systemImage: "water.waves")
                }
                Button {
                    editingDate = EditingDate(date: .now)
                } label: {
                    Label("Check in for today", systemImage: "plus.circle")
                }
            }
            .listRowBackground(Theme.surface)

            Section("Daily check-ins") {
                let logged = checkIns.filter(\.hasTrackingData)
                if logged.isEmpty {
                    Text("No check-ins yet.")
                        .foregroundStyle(.secondary)
                }
                ForEach(logged) { checkIn in
                    Button {
                        editingDate = EditingDate(date: checkIn.day)
                    } label: {
                        CheckInRow(checkIn: checkIn, showsPrivate: settings.allowsPrivateLogging)
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    offsets.map { logged[$0] }.forEach { modelContext.delete($0) }
                    do { try modelContext.save() } catch { self.error = AppError(error, action: "Deleting") }
                }
            }
            .listRowBackground(Theme.surface)
        }
        .listScreenStyle()
        .navigationTitle("History")
        .sheet(item: $editingDate) { item in
            CheckInView(date: item.date)
        }
        .errorAlert($error)
    }
}

struct CheckInRow: View {
    let checkIn: DailyCheckIn
    let showsPrivate: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(checkIn.day.formatted(.dateTime.weekday(.wide).month().day()))
                .font(.subheadline.weight(.semibold))
            FlowLayout(spacing: 6) {
                if let sleep = checkIn.sleepHours { pill("bed.double", "\(Stats.oneDecimal(sleep)) h") }
                if let exercise = checkIn.exerciseMinutes { pill("figure.walk", "\(exercise) min") }
                if let stress = checkIn.stressLevel { pill("waveform.path.ecg", "Stress \(stress)") }
                if let exposure = checkIn.exposure { pill("eye.slash", exposure.title) }
                if showsPrivate, let count = checkIn.masturbationCount { pill("lock", "Private: \(count)") }
                if !checkIn.copingActions.isEmpty { pill("lifepreserver", "\(checkIn.copingActions.count) coping") }
            }
            if !checkIn.note.isEmpty {
                Text(checkIn.note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func pill(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Theme.surfaceRaised, in: Capsule())
    }
}
