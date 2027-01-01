import Foundation

struct DayTask {
    let title: String
    let sub: String
}

enum DayData {
    static let moneyPill = "Stack $0"

    static func tasks(for date: Date) -> [DayTask] {
        var list = [
            DayTask(title: "Fix The Cruze", sub: "Oil first, then scan it"),
            DayTask(title: "Job Hunt", sub: "One real move"),
            DayTask(title: "Stack Money", sub: "Real money only")
        ]
        let weekday = Calendar.current.component(.weekday, from: date)
        if weekday == 2 || weekday == 4 || weekday == 6 {
            list.insert(DayTask(title: "Pushups", sub: "Even 5 counts"), at: 1)
        }
        return list
    }

    static func greeting(for date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        if hour < 12 { return "Morning, Kayden" }
        if hour < 18 { return "Afternoon, Kayden" }
        return "Evening, Kayden"
    }

    static func dateLine(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d"
        return f.string(from: date)
    }
}
