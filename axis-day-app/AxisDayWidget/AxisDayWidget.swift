import WidgetKit
import SwiftUI

struct DayEntry: TimelineEntry {
    let date: Date
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { DayEntry(date: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        completion(DayEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let now = Date()
        var entries: [DayEntry] = []
        for step in 0..<12 {
            entries.append(DayEntry(date: now.addingTimeInterval(TimeInterval(step * 30 * 60))))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct AxisDayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry

    private var tasks: [DayTask] { DayData.tasks(for: entry.date) }
    private var accent: Color { Color(red: 1, green: 0.42, blue: 0.33) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("AXIS").font(.caption2).tracking(2).foregroundStyle(accent)
                Spacer()
                Text(DayData.moneyPill).font(.caption2)
                    .foregroundStyle(Color(red: 0.19, green: 0.82, blue: 0.35))
            }
            Text(DayData.greeting(for: entry.date))
                .font(family == .systemSmall ? .subheadline : .headline)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(DayData.dateLine(for: entry.date))
                .font(.caption2).foregroundStyle(.secondary)
            Text("NEXT").font(.caption2).tracking(2).foregroundStyle(accent)
                .padding(.top, 6)
            Text(tasks[0].title)
                .font(family == .systemSmall ? .title3 : .title2)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(tasks[0].sub).font(.caption).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.7)
            if family != .systemSmall {
                ForEach(Array(tasks.dropFirst().prefix(family == .systemLarge ? 4 : 2).enumerated()),
                        id: \.offset) { _, task in
                    HStack(spacing: 6) {
                        Text("○").foregroundStyle(.red).font(.caption)
                        Text(task.title).font(.subheadline)
                        Spacer()
                        Text(task.sub).font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.top, 3)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.04, green: 0.04, blue: 0.04),
                                    Color(red: 0.16, green: 0.03, blue: 0.02),
                                    .black],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

struct AxisDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AxisDayWidget", provider: Provider()) { entry in
            AxisDayWidgetView(entry: entry)
        }
        .configurationDisplayName("Axis Day")
        .description("Your next move, right on your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct AxisDayWidgetBundle: WidgetBundle {
    var body: some Widget {
        AxisDayWidget()
    }
}
