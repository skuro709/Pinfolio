import SwiftUI
import WidgetKit

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinfolioToday", provider: Provider()) { entry in
            TodayView(entry: entry)
        }
        .configurationDisplayName("今日の予定")
        .description("今日の予定と進み具合を表示します。")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct CalendarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinfolioCalendar", provider: Provider()) { entry in
            CalendarWidgetView(entry: entry)
        }
        .configurationDisplayName("カレンダー")
        .description("今月のカレンダーと付箋の印を表示します。")
        .supportedFamilies([.systemLarge])
    }
}

struct StickyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinfolioSticky", provider: Provider()) { entry in
            StickyWidgetView(entry: entry)
        }
        .configurationDisplayName("付箋")
        .description("ピン留めした次の予定を付箋で表示します。")
        .supportedFamilies([.systemMedium])
    }
}

struct TimerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinfolioTimer", provider: Provider()) { entry in
            TimerWidgetView(entry: entry)
        }
        .configurationDisplayName("集中タイマー")
        .description("ダイヤルと残り時間を表示します。")
        .supportedFamilies([.systemSmall])
    }
}

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinfolioWeek", provider: Provider()) { entry in
            WeekWidgetView(entry: entry)
        }
        .configurationDisplayName("今週の予定")
        .description("1週間の予定を曜日ごとに表示します。")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct PinfolioWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        CalendarWidget()
        StickyWidget()
        TimerWidget()
        WeekWidget()
    }
}
