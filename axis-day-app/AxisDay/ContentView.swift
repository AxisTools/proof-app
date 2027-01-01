import SwiftUI

struct ContentView: View {
    private var now: Date { Date() }
    private var tasks: [DayTask] { DayData.tasks(for: now) }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.04, green: 0.04, blue: 0.04),
                                    Color(red: 0.16, green: 0.03, blue: 0.02),
                                    .black],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("AXIS").font(.caption).tracking(2)
                        .foregroundStyle(Color(red: 1, green: 0.42, blue: 0.33))
                    Spacer()
                    Text(DayData.moneyPill).font(.caption)
                        .foregroundStyle(Color(red: 0.19, green: 0.82, blue: 0.35))
                }
                Text(DayData.greeting(for: now)).font(.title2)
                Text(DayData.dateLine(for: now)).font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("NEXT").font(.caption2).tracking(2)
                    .foregroundStyle(Color(red: 1, green: 0.42, blue: 0.33))
                    .padding(.top, 10)
                Text(tasks[0].title).font(.largeTitle)
                Text(tasks[0].sub).foregroundStyle(.secondary)
                ForEach(Array(tasks.dropFirst().enumerated()), id: \.offset) { _, task in
                    HStack {
                        Text("○").foregroundStyle(.red)
                        Text(task.title)
                        Spacer()
                        Text(task.sub).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("Add The Widget")
                    .font(.headline)
                Text("Long-press your Home Screen, tap +, pick Axis Day, choose Medium.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .foregroundStyle(.white)
            .padding(24)
        }
    }
}
