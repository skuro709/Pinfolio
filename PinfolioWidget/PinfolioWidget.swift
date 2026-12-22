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
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct StickyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinfolioSticky", provider: Provider()) { entry in
            StickyWidgetView(entry: entry)
        }
        .configurationDisplayName("付箋")
        .description("ピン留めした次の予定を付箋で表示します。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct PinfolioWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        CalendarWidget()
        StickyWidget()
    }
}
