import WidgetKit
import SwiftUI

struct DailyVerseEntry: TimelineEntry {
    let date: Date
    let verseId: String
    let reference: String
    let russianText: String
    let englishText: String
    let streak: Int
}

struct DailyVerseProvider: TimelineProvider {
    private let suiteName = "group.learnrussianviabible.widget"

    func placeholder(in context: Context) -> DailyVerseEntry {
        DailyVerseEntry(
            date: Date(),
            verseId: "GEN_01_01",
            reference: "Бытие 1:1",
            russianText: "В нача́ле сотвори́л Бог не́бо и зе́млю.",
            englishText: "In the beginning God created the heavens and the earth.",
            streak: 1
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyVerseEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyVerseEntry>) -> Void) {
        let entry = loadEntry()
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry() -> DailyVerseEntry {
        let defaults = UserDefaults(suiteName: suiteName)
        return DailyVerseEntry(
            date: Date(),
            verseId: defaults?.string(forKey: "verseId") ?? "GEN_01_01",
            reference: defaults?.string(forKey: "reference") ?? "Бытие 1:1",
            russianText: defaults?.string(forKey: "russianStressedText") ?? "В нача́ле сотвори́л Бог не́бо и зе́млю.",
            englishText: defaults?.string(forKey: "englishText") ?? "In the beginning God created the heavens and the earth.",
            streak: defaults?.integer(forKey: "currentStreak") ?? 0
        )
    }
}

struct DailyVerseWidgetEntryView: View {
    var entry: DailyVerseEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.reference)
                    .font(.caption.bold())
                    .foregroundColor(.orange)
                Spacer()
                Text("🔥 \(entry.streak)")
                    .font(.caption.bold())
            }
            Text(entry.russianText)
                .font(.subheadline.bold())
                .lineLimit(3)
            Text(entry.englishText)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.45), .white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
        )
        .widgetURL(URL(string: "learnrussianviabible://daily-drill/\(entry.verseId)"))
    }
}

struct DailyVerseWidget: Widget {
    let kind: String = "DailyVerseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyVerseProvider()) { entry in
            DailyVerseWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Verse of the Day")
        .description("Bilingual stressed Russian verse with 60s daily drill.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
