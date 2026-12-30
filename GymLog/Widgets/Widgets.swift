import SwiftUI
import WidgetKit

@main
struct GymLogWidgets: WidgetBundle {
    var body: some Widget {
        WorkoutWidget()
        WeekWidget()
    }
}

struct Moment: TimelineEntry {
    let date: Date
    let book: Logbook
}

// The app reloads the widgets when a workout changes, so entries only cover what time alone changes.
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Moment { Moment(date:Date(),book:Logbook()) }
    func getSnapshot(in context: Context, completion: @escaping (Moment)->Void) {
        completion(Moment(date:Date(),book:.shared()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Moment>)->Void) {
        let now = Date()
        let book = Logbook.shared()
        var dates = [now]
        if let end = book.active?.restUntil, end > now { dates.append(end) }
        // Each midnight moves the highlighted day, and on Monday starts a new week.
        let today = Calendar.current.startOfDay(for:now)
        dates += (1...7).compactMap { Calendar.current.date(byAdding:.day,value:$0,to:today) }
        completion(Timeline(entries:dates.sorted().map { Moment(date:$0,book:book) },policy:.atEnd))
    }
}

// Same colors as `base` in GymLog.swift.
struct Backdrop: View {
    @Environment(\.colorScheme) var scheme
    var body: some View { scheme == .dark ? Color(white:0.059) : Color.white }
}

// MARK: Workout

struct WorkoutWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:"Workout",provider:Provider()) { entry in
            WorkoutView(date:entry.date,book:entry.book)
                .widgetURL(URL(string:"gymlog://workout"))
                .containerBackground(for:.widget) { Backdrop() }
        }
        .configurationDisplayName("Workout")
        .description("Your next workout, or the set and rest timer of the one in progress.")
        .supportedFamilies([.systemSmall,.systemMedium,.accessoryRectangular])
    }
}

struct WorkoutView: View {
    @Environment(\.widgetFamily) var family
    let date: Date
    let book: Logbook

    var lift: String? {
        guard let active = book.active else { return library[plans[book.nextRoutine][0]].id }
        return active.upNext.map { active.lifts[$0] }
    }
    var title: String {
        guard let active = book.active else { return routines[book.nextRoutine] }
        return lift.map { book.lift($0).name } ?? (active.lifts.isEmpty ? active.name : "All sets done")
    }
    var caption: String {
        guard let active = book.active else { return "Next workout" }
        return family == .systemSmall ? setCount(active.count) + " logged" : active.name + " · " + setCount(active.count)
    }
    var detail: Text {
        guard let active = book.active else { return Text("\(plans[book.nextRoutine].count) exercises") }
        if active.pausedRest != nil { return Text("Rest paused " + clock(active.secondsLeft(at:date))) }
        if let end = active.restUntil, end > date { return Text("Rest \(Text(timerInterval:date...end,countsDown:true))") }
        guard let lift else { return Text("Ready to finish") }
        return Text("Set \(active.entries(lift).count+1)")
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment:.leading,spacing:1) {
                Text(caption).font(.caption).foregroundStyle(.secondary)
                Text(title).font(.headline.weight(.medium)).widgetAccentable()
                detail.font(.subheadline).monospacedDigit()
            }.lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth:.infinity,alignment:.leading)
        case .systemMedium:
            HStack(spacing:18) {
                artwork.frame(maxHeight:.infinity).aspectRatio(1,contentMode:.fit)
                words(22)
            }
        default:
            VStack(alignment:.leading,spacing:6) {
                artwork.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading)
                words(16)
            }
        }
    }
    func words(_ size: CGFloat) -> some View {
        VStack(alignment:.leading,spacing:2) {
            Text(caption).font(.system(size:13)).foregroundStyle(.secondary)
            Text(title).font(.system(size:size,weight:.medium)).minimumScaleFactor(0.75).widgetAccentable()
            detail.font(.system(size:15)).monospacedDigit().foregroundStyle(.secondary)
        }.lineLimit(1).frame(maxWidth:.infinity,alignment:.leading)
    }
    @ViewBuilder var artwork: some View {
        if let lift, let image = UIImage(named:"Thumbnails/" + lift) {
            Image(uiImage:image).resizable().widgetAccentedRenderingMode(.desaturated).scaledToFit()
                .accessibilityHidden(true)
        } else {
            Image(systemName:lift == nil ? "checkmark" : "dumbbell.fill").font(.system(size:32)).foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }
}

// MARK: Week

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:"Week",provider:Provider()) { entry in
            WeekView(date:entry.date,book:entry.book)
                .widgetURL(URL(string:"gymlog://week"))
                .containerBackground(for:.widget) { Backdrop() }
        }
        .configurationDisplayName("This week")
        .description("Workouts this week against your goal.")
        .supportedFamilies([.systemSmall,.systemMedium,.accessoryCircular,.accessoryRectangular,.accessoryInline])
    }
}

struct WeekView: View {
    @Environment(\.widgetFamily) var family
    let date: Date
    let book: Logbook

    var count: Int { book.weeklyHistory(date).count }
    var goal: String { "of \(book.goal) workouts" }
    var spoken: String { "\(count) \(goal) this week" }

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("\(count) \(goal)",systemImage:"dumbbell")
        case .accessoryCircular:
            Gauge(value:Double(min(count,book.goal)),in:0...Double(max(1,book.goal))) {
                Image(systemName:"dumbbell")
            } currentValueLabel: { Text("\(count)") }
                .gaugeStyle(.accessoryCircular).widgetAccentable()
                .accessibilityElement(children:.ignore).accessibilityLabel(spoken)
        case .accessoryRectangular:
            VStack(alignment:.leading,spacing:4) {
                Text("This week").font(.caption).foregroundStyle(.secondary)
                Text("\(count) \(goal)").font(.headline.weight(.medium)).widgetAccentable()
                days(8,spacing:6)
            }.lineLimit(1).frame(maxWidth:.infinity,alignment:.leading)
        case .systemMedium:
            VStack(alignment:.leading,spacing:0) {
                Text("This week").font(.system(size:13)).foregroundStyle(.secondary)
                figure(40)
                Spacer(minLength:8)
                HStack(spacing:0) {
                    ForEach(book.week(date),id:\.self) { day in
                        VStack(spacing:5) {
                            Text(["S","M","T","W","T","F","S"][Calendar.current.component(.weekday,from:day)-1])
                                .font(.system(size:12)).foregroundStyle(.secondary)
                            mark(day)
                        }.frame(maxWidth:.infinity).accessibilityElement(children:.ignore)
                            .accessibilityLabel(stamp(day) + (book.sessions(day) > 0 ? ", workout done" : ""))
                    }
                }
            }
        default:
            VStack(alignment:.leading,spacing:0) {
                Text("This week").font(.system(size:13)).foregroundStyle(.secondary)
                Spacer(minLength:0)
                Text("\(count)").font(.system(size:56)).tracking(-1.7).widgetAccentable()
                Text(goal).font(.system(size:15)).foregroundStyle(.secondary)
                Spacer(minLength:0)
                days(12,spacing:nil)
            }.lineLimit(1).frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    func figure(_ size: CGFloat) -> some View {
        HStack(alignment:.firstTextBaseline,spacing:7) {
            Text("\(count)").font(.system(size:size)).tracking(-size*0.03).widgetAccentable()
            Text(goal).font(.system(size:15)).foregroundStyle(.secondary)
        }.lineLimit(1)
    }
    func mark(_ day: Date) -> some View {
        ZStack {
            // The symbol's check is cut out, so it still reads when the system tints everything one color.
            if book.sessions(day) > 0 {
                Image(systemName:"checkmark.circle.fill").resizable().widgetAccentable()
            } else {
                Circle().fill(.primary.opacity(isToday(day) ? 0.14 : 0))
                Text(String(Calendar.current.component(.day,from:day))).font(.system(size:14))
            }
        }.frame(width:30,height:30)
    }
    // Filled for a workout, outlined for today, faint otherwise.
    func days(_ size: CGFloat, spacing: CGFloat?) -> some View {
        let week = book.week(date)
        return HStack(spacing:spacing ?? 0) {
            ForEach(week,id:\.self) { day in
                let done = book.sessions(day) > 0
                Circle().fill(.primary.opacity(done ? 1 : 0.16))
                    .overlay { if isToday(day) && !done { Circle().strokeBorder(.primary,lineWidth:1.5) } }
                    .frame(width:size,height:size)
                if spacing == nil && day != week.last { Spacer(minLength:0) }
            }
        }.accessibilityHidden(true)
    }
    func isToday(_ day: Date) -> Bool { Calendar.current.isDate(day,inSameDayAs:date) }
}
