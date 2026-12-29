import ImageIO
import SwiftUI
import WidgetKit

struct Mood {
    let art: String
    let message: String
    let top, bottom, ink: Int

    static let welcome = Mood(art: "izi_map_wave", message: "İzi səni gözləyir!", top: 0xFFF2BC, bottom: 0xFFCA72, ink: 0x602A13)
    static let away = [
        "IziSad": Mood(art: "izi_sad", message: "Sənin üçün darıxdım!", top: 0xD8E6FF, bottom: 0x94AAEF, ink: 0x192D60),
        "IziAngry": Mood(art: "izi_angry", message: "Hələ də gözləyirəm!", top: 0xFFDAC6, bottom: 0xFF9684, ink: 0x64122D),
        "IziSpooky": Mood(art: "izi_spooky", message: "Buu! Haradasan?", top: 0x612A83, bottom: 0x1A103D, ink: 0xFFFFFF)
    ]
    static let morning = Mood(art: "streak_sun", message: "Bir sual həll edək?", top: 0xFFF4AD, bottom: 0xFFBF60, ink: 0x622813)
    static let noon = Mood(art: "streak_wait", message: "Məşq vaxtıdır!", top: 0xC6F6FF, bottom: 0x78D8FF, ink: 0x123B62)
    static let evening = Mood(art: "streak_miss", message: "Seriyanı qoru!", top: 0xE3C7FF, bottom: 0xFFAA85, ink: 0x601A34)
    static let night = Mood(art: "streak_moon", message: "Son bir sual?", top: 0x544398, bottom: 0x211B52, ink: 0xFFFFFF)
    static let sleep = Mood(art: "izi_map_sleep", message: "Şirin yuxular!", top: 0x48448F, bottom: 0x19163E, ink: 0xFFFFFF)
    static let focus = Mood(art: "streak_read", message: "Davam edək!", top: 0xC4FFF4, bottom: 0x66E1D4, ink: 0x064754)
    static let finish = Mood(art: "streak_rush", message: "Az qaldı!", top: 0xFFECAA, bottom: 0xFFA758, ink: 0x67260A)
    static let first = Mood(art: "izi_map_star", message: "Seriya başladı!", top: 0xD5FFBE, bottom: 0x80E9B7, ink: 0x0B4938)
    static let done = Mood(art: "streak_cool", message: "Hədəfə çatdın!", top: 0xC8FFF0, bottom: 0x51D9BD, ink: 0x074935)
    static let milestone = Mood(art: "streak_cup", message: "Möhtəşəm seriya!", top: 0xFFF5A4, bottom: 0xFFBE3B, ink: 0x662907)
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
    var expressions: [(date: Date, mood: Mood)] {
        Mood.away.compactMap { name, mood in
            guard let ms = data[name] else { return nil }
            return (date: Date(timeIntervalSince1970: Double(ms) / 1000), mood: mood)
        }.sorted { $0.date < $1.date }
    }
    var mood: Mood {
        if goal == 0 { return .welcome }
        if let due = expressions.last(where: { $0.date <= date }) { return due.mood }
        if solved >= goal {
            if streak == 1 { return .first }
            // Match the milestones shown on the in-app streak calendar.
            let milestone = [7, 14, 30, 50, 100, 180, 365].contains(streak)
                || (streak > 365 && streak.isMultiple(of: 100))
            return milestone ? .milestone : .done
        }
        if hour < 6 && solved == 0 { return .sleep }
        if hour >= 22 && solved == 0 { return .night }
        if solved > 0 { return goal - solved <= 2 ? .finish : .focus }
        if hour < 12 { return .morning }
        if hour < 18 || streak == 0 { return .noon }
        return .evening
    }

    var message: String {
        let left = goal - solved
        if solved > 0 && (1...2).contains(left) { return "Son \(left) sual!" }
        return mood.message
    }
}

struct StudyProvider: TimelineProvider {
    func placeholder(in context: Context) -> StudyEntry {
        let now = StudyEntry(date: Date(), data: [:])
        return StudyEntry(date: now.date, data: ["day": now.day, "goal": 10, "solved": 10, "streak": 8, "week": 111, "frozen": 16])
    }

    func read() -> StudyEntry {
        let defaults = UserDefaults(suiteName: "group.com.hazirol.mobile")
        var data = defaults?.dictionary(forKey: "study") as? [String: Int] ?? [:]
        if let deadlines = defaults?.dictionary(forKey: "iconSchedule") as? [String: Int] {
            data.merge(deadlines) { _, new in new }
        }
        return StudyEntry(date: Date(), data: data)
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : read())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyEntry>) -> Void) {
        let now = read()
        let start = now.day * 86400 - 14400
        var dates: Set<Date> = [now.date]
        for hour in [6, 12, 18, 22, 24, 30, 36, 42, 46, 48] {
            let date = Date(timeIntervalSince1970: Double(start + hour * 3600))
            if date > now.date { dates.insert(date) }
        }
        // Keep the usual calendar refreshes even if the last expression is a week away.
        let end = Date(timeIntervalSince1970: Double(start + 48 * 3600))
        for item in now.expressions where item.date > now.date && item.date <= end {
            dates.insert(item.date)
        }
        let entries = dates.sorted().map { StudyEntry(date: $0, data: now.data) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct WeekStrip: View {
    let entry: StudyEntry
    private let labels = ["B.e", "Ç.a", "Ç", "C.a", "C", "Ş", "B"]

    var body: some View {
        GeometryReader { proxy in
            let step = proxy.size.width / 7
            let size = min(step * 0.86, proxy.size.height * 0.56)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    let bit = 1 << (6 - i)
                    let frozen = entry.frozen & bit != 0
                    let active = entry.week & bit != 0
                    VStack(spacing: 4) {
                        // Epoch day zero was Thursday.
                        Text(labels[(entry.day - 6 + i + 3) % 7])
                            .font(.system(size: min(step * 0.47, 12), weight: .bold, design: .rounded))
                        ZStack {
                            Circle().fill(frozen ? Color(rgb: 0x087DC0) : active ? Color(rgb: 0xDB165F) : .white.opacity(0.42))
                            if active || frozen {
                                Image(systemName: frozen ? "snowflake" : "checkmark")
                                    .font(.system(size: size * (frozen ? 0.65 : 0.53), weight: .black))
                                    .foregroundColor(.white)
                            }
                            if i == 6 {
                                Circle().strokeBorder(Color.white, lineWidth: 1.5)
                            }
                        }.frame(width: size, height: size)
                    }.frame(width: step)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Son 7 gündə \(entry.week.nonzeroBitCount) aktiv, \(entry.frozen.nonzeroBitCount) qorunan gün")
    }
}

// The PNGs are loose resources in the extension. Embed decoded pixels in the
// widget snapshot so the Home Screen doesn't have to resolve a named image.
private struct WidgetArtwork: View {
    let name: String
    var flame = false

    private func decode(_ resource: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: flame ? 96 : 384,
            kCGImageSourceShouldCacheImmediately: true
        ] as CFDictionary)
    }

    private var image: Image {
        if let pixels = decode(name) ?? (flame ? nil : decode("izi_map_wave")) {
            return Image(decorative: pixels, scale: 1)
        }
        return Image(systemName: flame ? "flame.fill" : "pawprint.fill")
    }

    var body: some View {
        Group {
            if #available(iOS 18, *) {
                image.resizable().widgetAccentedRenderingMode(.fullColor)
            } else {
                image.resizable()
            }
        }
        .scaledToFit()
        .accessibilityHidden(true)
    }
}

struct StudyView: View {
    @Environment(\.widgetFamily) var family
    let entry: StudyEntry
    var small: Bool { family == .systemSmall }
    var background: LinearGradient {
        LinearGradient(colors: [Color(rgb: entry.mood.top), Color(rgb: entry.mood.bottom)],
                       startPoint: .top, endPoint: .bottom)
    }
    var headline: some View {
        HStack(spacing: 4) {
            if entry.goal > 0 {
                WidgetArtwork(name: "streak_flame", flame: true)
                    .frame(width: small ? 24 : 31, height: small ? 24 : 31)
            }
            Text(entry.goal == 0 ? "Daxil ol" : "\(entry.streak) gün")
                .font(.system(size: small ? 23 : 30, weight: .black, design: .rounded))
        }
        .foregroundColor(Color(rgb: entry.mood.ink == 0xFFFFFF ? 0xFF97D0 : 0xA50749))
    }
    var message: some View {
        Text(entry.message)
            .font(.system(size: small ? 14 : 17, weight: .bold, design: .rounded))
    }
    var progress: some View {
        HStack(spacing: 7) {
            GeometryReader { proxy in
                let fraction = min(1, CGFloat(entry.solved) / CGFloat(max(1, entry.goal)))
                Capsule().fill(Color.white.opacity(0.55))
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color(rgb: 0xE41869))
                            .frame(width: proxy.size.width * fraction)
                    }
            }.frame(height: 6)
            if !small {
                Text("\(entry.solved)/\(entry.goal)")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .layoutPriority(1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Gündəlik hədəf, \(entry.goal) sualdan \(entry.solved)")
    }
    var content: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let art = WidgetArtwork(name: entry.mood.art)
            if small {
                VStack(spacing: 2) {
                    headline
                    message
                    art.frame(maxWidth: .infinity, maxHeight: .infinity)
                    if entry.goal > 0 { progress.padding(.horizontal, 10) }
                }
                .padding(10)
            } else {
                let side = min(size.width * 0.47, size.height * 0.97)
                HStack(alignment: .bottom, spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        headline.fixedSize(horizontal: false, vertical: true)
                        message
                        if entry.goal > 0 {
                            progress
                            Spacer(minLength: 0)
                            WeekStrip(entry: entry).frame(height: min(42, size.height * 0.26))
                        }
                    }
                    .padding(.leading, 16)
                    .padding(.vertical, min(14, size.height * 0.085))
                    .frame(width: size.width * 0.53, height: size.height, alignment: .leading)
                    art.frame(width: side, height: side)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .foregroundColor(Color(rgb: entry.mood.ink))
    }
    var body: some View {
        if #available(iOS 17, *) {
            content.containerBackground(for: .widget) { background }
        } else {
            content.background(background)
        }
    }
}

@main
struct StudyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StudyWidget", provider: StudyProvider()) { StudyView(entry: $0) }
            .configurationDisplayName("HazırOl · Seriya")
            .description("Seriyanı və son 7 gündəki məşqlərini izlə.")
            .supportedFamilies([.systemSmall, .systemMedium])
            .contentMarginsDisabled()
    }
}
