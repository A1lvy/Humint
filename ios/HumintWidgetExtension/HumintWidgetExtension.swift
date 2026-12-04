import SwiftUI
import WidgetKit

private let humintAppGroupId = "group.com.humint.app"

private enum HumintWidgetPalette {
  static let background = Color(red: 22.0 / 255.0, green: 26.0 / 255.0, blue: 30.0 / 255.0)
  static let ember = Color(red: 255.0 / 255.0, green: 107.0 / 255.0, blue: 53.0 / 255.0)
  static let emberBadgeBg = Color(red: 255.0 / 255.0, green: 107.0 / 255.0, blue: 53.0 / 255.0).opacity(0.16)
  static let ink = Color(red: 243.0 / 255.0, green: 245.0 / 255.0, blue: 244.0 / 255.0)
  static let muted = Color(red: 154.0 / 255.0, green: 164.0 / 255.0, blue: 173.0 / 255.0)
  static let divider = Color.white.opacity(0.12)
  static let neutralDotArgb: Int = Int(0xFF8A949E)

  static func color(fromArgb argb: Int?) -> Color {
    let raw = UInt32(bitPattern: Int32(truncatingIfNeeded: argb ?? neutralDotArgb))
    let r = Double((raw >> 16) & 0xFF) / 255.0
    let g = Double((raw >> 8) & 0xFF) / 255.0
    let b = Double(raw & 0xFF) / 255.0
    return Color(red: r, green: g, blue: b)
  }
}

struct HumintWidgetTaskItem: Identifiable {
  let id: String
  let title: String
  let dueAtMillis: Int64
  let priority: Int
  let createdAtMillis: Int64
  let subjectName: String?
  let subjectColor: Int?

  var effectiveColor: Color {
    HumintWidgetPalette.color(fromArgb: subjectColor)
  }
}

struct HumintWidgetEntry: TimelineEntry {
  let date: Date
  let todayCount: Int
  let overdueCount: Int
  let deadlines: [HumintWidgetTaskItem]
}

private enum HumintWidgetDataLoader {
  private static let shortMonths = [
    "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
    "Jul", "Agu", "Sep", "Okt", "Nov", "Des",
  ]

  static func loadEntry(at date: Date = Date(), isPreview: Bool = false) -> HumintWidgetEntry {
    let defaults = UserDefaults(suiteName: humintAppGroupId)
    let nowMillis = Int64(date.timeIntervalSince1970 * 1000.0)

    if let rawJson = defaults?.string(forKey: "widget_tasks_json"), !rawJson.isEmpty {
      return entryFromJson(rawJson, date: date, nowMillis: nowMillis)
    }

    if let defaults = defaults {
      let fallback = entryFromFallback(defaults: defaults, date: date, nowMillis: nowMillis)
      if fallback.todayCount > 0 || fallback.overdueCount > 0 || !fallback.deadlines.isEmpty {
        return fallback
      }
    }

    if isPreview {
      return HumintWidgetEntry(
        date: date,
        todayCount: 2,
        overdueCount: 0,
        deadlines: [
          HumintWidgetTaskItem(
            id: "preview-1",
            title: "Laporan Praktikum Jaringan",
            dueAtMillis: nowMillis + 3_600_000,
            priority: 2,
            createdAtMillis: nowMillis,
            subjectName: "TKJ",
            subjectColor: Int(0xFF8FB4D6)
          ),
          HumintWidgetTaskItem(
            id: "preview-2",
            title: "Latihan Soal Matematika",
            dueAtMillis: nowMillis + 10_800_000,
            priority: 1,
            createdAtMillis: nowMillis + 1,
            subjectName: "Matematika",
            subjectColor: Int(0xFF8DB8A0)
          ),
        ]
      )
    }

    return HumintWidgetEntry(date: date, todayCount: 0, overdueCount: 0, deadlines: [])
  }

  private static func entryFromJson(
    _ rawJson: String,
    date: Date,
    nowMillis: Int64
  ) -> HumintWidgetEntry {
    guard let data = rawJson.data(using: .utf8),
          let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
    else {
      return HumintWidgetEntry(date: date, todayCount: 0, overdueCount: 0, deadlines: [])
    }

    var byId: [String: HumintWidgetTaskItem] = [:]
    for obj in array {
      guard let id = (obj["id"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
            let title = (obj["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
            !id.isEmpty,
            !title.isEmpty,
            let dueNumber = obj["dueAtMillis"] as? NSNumber
      else {
        continue
      }

      let dueAtMillis = dueNumber.int64Value
      let priority = (obj["priority"] as? NSNumber)?.intValue ?? 0
      let createdAtMillis = (obj["createdAtMillis"] as? NSNumber)?.int64Value ?? 0

      let subjectName: String?
      if let rawName = obj["subjectName"] as? String, !rawName.isEmpty {
        subjectName = rawName
      } else {
        subjectName = nil
      }

      let subjectColor = (obj["subjectColor"] as? NSNumber)?.intValue

      byId[id] = HumintWidgetTaskItem(
        id: id,
        title: title,
        dueAtMillis: dueAtMillis,
        priority: priority,
        createdAtMillis: createdAtMillis,
        subjectName: subjectName,
        subjectColor: subjectColor
      )
    }

    let calendar = Calendar.current
    let nowComponents = calendar.dateComponents([.year, .month, .day], from: date)
    var todayCount = 0
    var overdueCount = 0

    for item in byId.values {
      let dueDate = Date(timeIntervalSince1970: TimeInterval(item.dueAtMillis) / 1000.0)
      let dueComponents = calendar.dateComponents([.year, .month, .day], from: dueDate)
      if dueComponents.year == nowComponents.year
        && dueComponents.month == nowComponents.month
        && dueComponents.day == nowComponents.day
      {
        todayCount += 1
      }
      if item.dueAtMillis < nowMillis {
        overdueCount += 1
      }
    }

    let sorted = byId.values.sorted { a, b in
      let aOverdue = a.dueAtMillis < nowMillis
      let bOverdue = b.dueAtMillis < nowMillis
      if aOverdue != bOverdue {
        return aOverdue
      }

      if a.dueAtMillis != b.dueAtMillis {
        return aOverdue ? (a.dueAtMillis > b.dueAtMillis) : (a.dueAtMillis < b.dueAtMillis)
      }
      if a.priority != b.priority {
        return a.priority > b.priority
      }
      if a.createdAtMillis != b.createdAtMillis {
        return a.createdAtMillis < b.createdAtMillis
      }
      return a.id < b.id
    }

    return HumintWidgetEntry(
      date: date,
      todayCount: todayCount,
      overdueCount: overdueCount,
      deadlines: sorted
    )
  }

  private static func entryFromFallback(
    defaults: UserDefaults,
    date: Date,
    nowMillis: Int64
  ) -> HumintWidgetEntry {
    let todayCount: Int
    if defaults.object(forKey: "medium_widget_today_count") != nil {
      todayCount = defaults.integer(forKey: "medium_widget_today_count")
    } else {
      todayCount = defaults.integer(forKey: "small_widget_task_count")
    }

    let overdueCount: Int
    if defaults.object(forKey: "medium_widget_overdue_count") != nil {
      overdueCount = defaults.integer(forKey: "medium_widget_overdue_count")
    } else {
      overdueCount = defaults.integer(forKey: "small_widget_overdue_count")
    }

    var items: [HumintWidgetTaskItem] = []
    for index in 1...3 {
      let title = defaults.string(forKey: "medium_widget_task_\(index)") ?? ""
      if title.isEmpty { continue }
      let rawId = defaults.string(forKey: "medium_widget_task_\(index)_id") ?? ""
      let color = defaults.object(forKey: "medium_widget_task_\(index)_color") != nil
        ? defaults.integer(forKey: "medium_widget_task_\(index)_color")
        : HumintWidgetPalette.neutralDotArgb
      let isOverdue = defaults.bool(forKey: "medium_widget_task_\(index)_overdue")
      items.append(
        HumintWidgetTaskItem(
          id: rawId.isEmpty ? "fallback-\(index)" : rawId,
          title: title,
          dueAtMillis: isOverdue ? (nowMillis - 60_000) : (nowMillis + 60_000),
          priority: 0,
          createdAtMillis: Int64(index),
          subjectName: defaults.string(forKey: "medium_widget_task_\(index)_subject"),
          subjectColor: color
        )
      )
    }

    return HumintWidgetEntry(
      date: date,
      todayCount: todayCount,
      overdueCount: overdueCount,
      deadlines: items
    )
  }

  static func formatDeadline(_ dueAtMillis: Int64, now: Date) -> String {
    let nowMillis = Int64(now.timeIntervalSince1970 * 1000.0)
    let dueDate = Date(timeIntervalSince1970: TimeInterval(dueAtMillis) / 1000.0)
    let calendar = Calendar.current

    let nowDay = calendar.startOfDay(for: now)
    let dueDay = calendar.startOfDay(for: dueDate)
    let dayDiff = calendar.dateComponents([.day], from: nowDay, to: dueDay).day ?? 0

    let hour = calendar.component(.hour, from: dueDate)
    let minute = calendar.component(.minute, from: dueDate)
    let clock = String(format: "%02d.%02d", hour, minute)

    if dueAtMillis < nowMillis {
      let diffMinutes = max(0, (nowMillis - dueAtMillis) / 60_000)
      if diffMinutes < 60 {
        return "Terlambat \(diffMinutes) menit"
      }
      let diffHours = (nowMillis - dueAtMillis) / 3_600_000
      if diffHours < 24 && dayDiff == 0 {
        return "Terlambat \(diffHours) jam"
      }
      let overdueDays = max(1, -dayDiff)
      return "Terlambat \(overdueDays) hari"
    }

    let minutesLeft = (dueAtMillis - nowMillis) / 60_000
    if minutesLeft < 60 {
      return "\(minutesLeft) menit lagi"
    }

    if dayDiff == 0 {
      return "Hari ini, \(clock)"
    }
    if dayDiff == 1 {
      return "Besok, \(clock)"
    }

    let monthIdx = max(0, min(11, calendar.component(.month, from: dueDate) - 1))
    let day = calendar.component(.day, from: dueDate)
    return "\(day) \(shortMonths[monthIdx]), \(clock)"
  }

  static func taskDeepLinkURL(for taskId: String?) -> URL {
    if let taskId = taskId, !taskId.isEmpty, !taskId.hasPrefix("fallback-"), !taskId.hasPrefix("preview-"),
       let url = URL(string: "humint://task/\(taskId)?homeWidget")
    {
      return url
    }
    return URL(string: "humint://home?homeWidget")!
  }
}

struct HumintTimelineProvider: TimelineProvider {
  func placeholder(in context: Context) -> HumintWidgetEntry {
    HumintWidgetDataLoader.loadEntry(at: Date(), isPreview: true)
  }

  func getSnapshot(in context: Context, completion: @escaping (HumintWidgetEntry) -> Void) {
    completion(HumintWidgetDataLoader.loadEntry(at: Date(), isPreview: context.isPreview))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<HumintWidgetEntry>) -> Void) {
    let now = Date()
    let entry = HumintWidgetDataLoader.loadEntry(at: now, isPreview: false)
    let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: now)
      ?? now.addingTimeInterval(900)
    completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
  }
}

private extension View {
  @ViewBuilder
  func humintTracking(_ tracking: CGFloat) -> some View {
    if #available(iOSApplicationExtension 16.0, *) {
      self.tracking(tracking)
    } else {
      self
    }
  }

  @ViewBuilder
  func humintWidgetSurface(padding: CGFloat) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      self
        .containerBackground(for: .widget) {
          HumintWidgetPalette.background
        }
    } else {
      self
        .padding(padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(HumintWidgetPalette.background)
    }
  }
}

struct HumintSmallWidgetView: View {
  let entry: HumintWidgetEntry

  var body: some View {
    let nearest = entry.deadlines.first
    let isOverdue = nearest.map { $0.dueAtMillis < Int64(entry.date.timeIntervalSince1970 * 1000.0) } ?? false

    VStack(alignment: .leading, spacing: 4) {
      HStack(alignment: .center) {
        Text("HUMINT")
          .font(.system(size: 10, weight: .bold))
          .foregroundColor(HumintWidgetPalette.ember)
          .lineLimit(1)
          .humintTracking(0.8)

        Spacer(minLength: 4)

        if entry.overdueCount > 0 {
          Text("\(entry.overdueCount) telat")
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(HumintWidgetPalette.ember)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(HumintWidgetPalette.emberBadgeBg)
            .clipShape(Capsule())
            .lineLimit(1)
        }
      }

      Spacer(minLength: 2)

      HStack(alignment: .firstTextBaseline, spacing: 6) {
        Text("\(entry.todayCount)")
          .font(.system(size: 28, weight: .bold))
          .foregroundColor(HumintWidgetPalette.ink)
          .lineLimit(1)

        Text("tugas hari ini")
          .font(.system(size: 11, weight: .medium))
          .foregroundColor(HumintWidgetPalette.muted)
          .lineLimit(1)
      }

      Spacer(minLength: 2)

      if let nearest = nearest {
        HStack(spacing: 5) {
          Circle()
            .fill(nearest.effectiveColor)
            .frame(width: 7, height: 7)

          Text(nearest.title)
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(HumintWidgetPalette.ink)
            .lineLimit(1)
        }

        Text(HumintWidgetDataLoader.formatDeadline(nearest.dueAtMillis, now: entry.date))
          .font(.system(size: 10, weight: .regular))
          .foregroundColor(isOverdue ? HumintWidgetPalette.ember : HumintWidgetPalette.muted)
          .lineLimit(1)
      } else {
        Text("Tidak ada tenggat")
          .font(.system(size: 11, weight: .medium))
          .foregroundColor(HumintWidgetPalette.muted)
          .lineLimit(1)
      }
    }
    .humintWidgetSurface(padding: 12)
    .widgetURL(HumintWidgetDataLoader.taskDeepLinkURL(for: nearest?.id))
  }
}

struct HumintMediumWidgetView: View {
  let entry: HumintWidgetEntry

  var body: some View {
    let topThree = Array(entry.deadlines.prefix(3))
    let nowMillis = Int64(entry.date.timeIntervalSince1970 * 1000.0)

    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .center, spacing: 6) {
        Text("HUMINT · Tenggat terdekat")
          .font(.system(size: 11, weight: .bold))
          .foregroundColor(HumintWidgetPalette.ember)
          .lineLimit(1)
          .humintTracking(0.4)

        Spacer(minLength: 4)

        Text("\(entry.todayCount) hari ini")
          .font(.system(size: 11, weight: .regular))
          .foregroundColor(HumintWidgetPalette.muted)
          .lineLimit(1)

        if entry.overdueCount > 0 {
          Text("\(entry.overdueCount) telat")
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(HumintWidgetPalette.ember)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(HumintWidgetPalette.emberBadgeBg)
            .clipShape(Capsule())
            .lineLimit(1)
        }
      }

      Rectangle()
        .fill(HumintWidgetPalette.divider)
        .frame(height: 1)

      if topThree.isEmpty {
        Spacer(minLength: 0)
        VStack(alignment: .leading, spacing: 2) {
          Text("Tidak ada tenggat terdekat")
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(HumintWidgetPalette.ink)
            .lineLimit(1)
          Text("Semua tugas selesai atau belum ada tenggat.")
            .font(.system(size: 11, weight: .regular))
            .foregroundColor(HumintWidgetPalette.muted)
            .lineLimit(1)
        }
        Spacer(minLength: 0)
      } else {
        VStack(alignment: .leading, spacing: 7) {
          ForEach(topThree) { item in
            let isOverdue = item.dueAtMillis < nowMillis
            Link(destination: HumintWidgetDataLoader.taskDeepLinkURL(for: item.id)) {
              HStack(spacing: 8) {
                Circle()
                  .fill(item.effectiveColor)
                  .frame(width: 8, height: 8)

                Text(item.title)
                  .font(.system(size: 13, weight: .medium))
                  .foregroundColor(HumintWidgetPalette.ink)
                  .lineLimit(1)

                Spacer(minLength: 6)

                Text(HumintWidgetDataLoader.formatDeadline(item.dueAtMillis, now: entry.date))
                  .font(.system(size: 11, weight: .regular))
                  .foregroundColor(isOverdue ? HumintWidgetPalette.ember : HumintWidgetPalette.muted)
                  .lineLimit(1)
              }
            }
          }
        }
        Spacer(minLength: 0)
      }
    }
    .humintWidgetSurface(padding: 14)
    .widgetURL(HumintWidgetDataLoader.taskDeepLinkURL(for: nil))
  }
}

struct HumintSmallWidget: Widget {
  let kind: String = "HumintSmallWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: HumintTimelineProvider()) { entry in
      HumintSmallWidgetView(entry: entry)
    }
    .configurationDisplayName("Humint Ringkas")
    .description("Jumlah tugas hari ini dan tenggat terdekat.")
    .supportedFamilies([.systemSmall])
  }
}

struct HumintMediumWidget: Widget {
  let kind: String = "HumintMediumWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: HumintTimelineProvider()) { entry in
      HumintMediumWidgetView(entry: entry)
    }
    .configurationDisplayName("Humint Tenggat")
    .description("Daftar hingga 3 tugas dengan tenggat terdekat.")
    .supportedFamilies([.systemMedium])
  }
}

@main
struct HumintWidgetBundle: WidgetBundle {
  var body: some Widget {
    HumintSmallWidget()
    HumintMediumWidget()
  }
}
