import SwiftUI
import WidgetKit

struct Mood {
    let art: String
    let message: String
    let top, bottom, ink: Int

    static let morning = Mood(art: "streak_sun", message: "Günə bir sualla başlayaq?", top: 0xFFDA49, bottom: 0xFF990E, ink: 0x702D06)
    static let noon = Mood(art: "streak_wait", message: "Sənin üçün darıxdım!", top: 0xFFCC34, bottom: 0xFF8904, ink: 0x712804)
    static let evening = Mood(art: "streak_miss", message: "Alovu qoruyaq?", top: 0xFFB178, bottom: 0xFF6445, ink: 0x621C28)
    static let night = Mood(art: "streak_moon", message: "Sabah görüşərik!", top: 0x48388B, bottom: 0x201A51, ink: 0xFFFFFF)
    static let focus = Mood(art: "streak_read", message: "Birlikdə daha bir sual?", top: 0x97F4ED, bottom: 0x38C8DF, ink: 0x05475C)
    static let finish = Mood(art: "streak_rush", message: "Bir az da irəli!", top: 0xFFE052, bottom: 0xFF9615, ink: 0x762706)
    static let done = Mood(art: "streak_cool", message: "Alov səndədir!", top: 0xFFCF31, bottom: 0xFF8500, ink: 0x752801)
    static let milestone = Mood(art: "streak_cup", message: "Bu gün sənin günündür!", top: 0xFFF485, bottom: 0xFFAE10, ink: 0x743101)
}

extension Color {
    init(rgb: Int) {
        self.init(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

struct StudyEntry: TimelineEntry {
    let date: Date
    let data: [String: Int]

    var day: Int { Int(date.timeIntervalSince1970 + 14400) / 86400 }
    var age: Int { max(0, day - (data["day"] ?? day)) }
    var suffix: String { age == 0 ? "" : String(age) }
    var streak: Int { data["streak" + suffix] ?? 0 }
    var week: Int { ((data["week"] ?? 0) << min(age, 7)) & 127 }
    var frozen: Int { data["frozen" + suffix] ?? 0 }
    var current: Bool { data["day"] == day }
    var solved: Int { current ? data["solved"] ?? 0 : 0 }
    var goal: Int { data[current ? "goal" : "nextGoal"] ?? 0 }
    var hour: Int { Int(date.timeIntervalSince1970 + 14400) / 3600 % 24 }
    var night: Bool { hour < 6 || hour >= 22 }
    var mood: Mood {
        if goal == 0 { return .morning }
        if solved >= goal {
            return streak > 0 && streak.isMultiple(of: 7) ? .milestone : .done
        }
        if night { return solved == 0 ? .night : .focus }
        if solved > 0 { return hour >= 18 || goal - solved <= 2 ? .finish : .focus }
        if hour < 12 { return .morning }
        return hour < 18 ? .noon : .evening
    }
}

struct StudyProvider: TimelineProvider {
    func placeholder(in context: Context) -> StudyEntry {
        let now = StudyEntry(date: Date(), data: [:])
        return StudyEntry(date: now.date, data: ["day": now.day, "goal": 10, "solved": 10, "streak": 8, "week": 111, "frozen": 16])
    }

    func read() -> StudyEntry {
        let data = UserDefaults(suiteName: "group.com.hazirol.mobile")?.dictionary(forKey: "study")
        return StudyEntry(date: Date(), data: data as? [String: Int] ?? [:])
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : read())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyEntry>) -> Void) {
        let now = read()
        let start = now.day * 86400 - 14400
        var entries = [now]
        for hour in [6, 12, 18, 22, 24, 30, 36, 42, 46, 48] {
            let date = Date(timeIntervalSince1970: Double(start + hour * 3600))
            if date > now.date { entries.append(StudyEntry(date: date, data: now.data)) }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct WeekStrip: View {
    let entry: StudyEntry
    private let labels = ["B.e", "Ç.a", "Ç", "C.a", "C", "Ş", "B"]

    private func checked(_ index: Int) -> Bool {
        (entry.week & ~entry.frozen) & (1 << (6 - index)) != 0
    }

    var body: some View {
        GeometryReader { proxy in
            let step = proxy.size.width / 7
            let size = min(step * 0.91, proxy.size.height * 0.56)
            let pink = Color(rgb: 0xEF196F)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    let frozen = entry.frozen & (1 << (6 - i)) != 0
                    let active = checked(i)
                    VStack(spacing: 3) {
                        // Epoch day zero was Thursday.
                        Text(labels[(entry.day - 6 + i + 3) % 7])
                            .font(.system(size: min(step * 0.48, 12), weight: .bold, design: .rounded))
                        ZStack {
                            if active && i < 6 && checked(i + 1) {
                                Rectangle().fill(pink).frame(width: step, height: size).offset(x: step / 2)
                            }
                            Circle().fill(frozen ? Color(rgb: 0x139EE8) : active ? pink : .white.opacity(0.33))
                                .frame(width: size, height: size)
                            if active || frozen {
                                Image(systemName: "checkmark")
                                    .font(.system(size: size * 0.5, weight: .black)).foregroundColor(.white)
                            } else if i == 6 {
                                Circle().strokeBorder(Color.white, lineWidth: 1.5).frame(width: size, height: size)
                            }
                        }.frame(width: step, height: size)
                    }.frame(width: step)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Son 7 gündə \(entry.week.nonzeroBitCount) aktiv, \(entry.frozen.nonzeroBitCount) qorunan gün")
    }
}

struct StudyView: View {
    @Environment(\.widgetFamily) var family
    let entry: StudyEntry
    var small: Bool { family == .systemSmall }
    var background: LinearGradient {
        LinearGradient(colors: [Color(rgb: entry.mood.top), Color(rgb: entry.mood.bottom)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var title: String {
        if entry.goal == 0 { return "İzi səni gözləyir!" }
        if entry.night && entry.solved > 0 && entry.solved < entry.goal { return "Bu gün də alınır!" }
        return entry.mood.message
    }
    var art: some View {
        Image(entry.mood.art).resizable().scaledToFit().accessibilityHidden(true)
    }
    var headline: some View {
        HStack(spacing: 4) {
            Image("streak_flame").resizable().scaledToFit()
                .frame(width: small ? 23 : 30).accessibilityHidden(true)
            Text(entry.goal == 0 ? "Daxil ol" : "\(entry.streak) gün")
                .font(.system(size: small ? 23 : 30, weight: .black, design: .rounded))
                .foregroundColor(Color(rgb: entry.mood.ink == 0xFFFFFF ? 0xFF97D0 : 0xBD0048))
        }.frame(height: small ? 26 : 34)
    }
    var content: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                VStack(alignment: small ? .center : .leading, spacing: 4) {
                    headline
                    Text(title).font(.system(size: small ? 13 : 15, weight: .semibold, design: .rounded))
                    if small {
                        art
                    } else if entry.goal > 0 {
                        Spacer(minLength: 0)
                        WeekStrip(entry: entry).frame(height: min(46, proxy.size.height * 0.4))
                    }
                }
                .frame(width: proxy.size.width * (small ? 1 : 0.57), height: proxy.size.height,
                       alignment: small ? .center : .leading)
                if !small { art.frame(width: proxy.size.width * 0.43) }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.58)
        .foregroundColor(Color(rgb: entry.mood.ink))
    }
    var body: some View {
        if #available(iOS 17, *) {
            content.containerBackground(for: .widget) { background }
        } else {
            content.padding(14).background(background)
        }
    }
}

@main
struct StudyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StudyWidget", provider: StudyProvider()) { StudyView(entry: $0) }
            .configurationDisplayName("Hazır Ol · Seriya")
            .description("Seriyanı və son 7 gündəki məşqlərini izlə.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
