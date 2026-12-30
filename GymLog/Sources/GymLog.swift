import SwiftUI
import Foundation

@main
struct GymLogApp: App {
    var body: some Scene {
        WindowGroup { GymLog() }
    }
}

struct GymLog: View {
    @Environment(\.colorScheme) var system
    @State var book = Logbook.load()
    @State var page = "Train"
    @State var routine = 0
    @State var guideID = "chest"
    @State var back = "Train"
    @State var selected = "chest"
    @State var range = 1
    @State var sessionIndex = 0
    @State var draft = Entry(pounds:0,reps:10)
    @State var editing = -1
    @State var note = ""
    @State var name = ""
    @State var search = ""
    @State var field = "Weight"
    @State var value = ""
    @State var error = ""
    @State var paused = false
    @State var adding = false
    @State var expanded = false
    @State var date = Date()
    @Environment(\.scenePhase) var applicationPhase
    @State var savedIndex = -1

    var dark: Bool { book.appearance == 2 || (book.appearance == 0 && system == .dark) }
    var ink: Color { dark ? .white : Color(white:0.07) }
    var base: Color { dark ? Color(red:0.05,green:0.055,blue:0.065) : .white }
    var surface: Color { dark ? Color(red:0.11,green:0.115,blue:0.13) : Color(white:0.95) }
    var raised: Color { dark ? Color(white:0.215) : .white }
    var muted: Color { dark ? Color(white:0.70) : Color(white:0.37) }
    var edge: Color { ink.opacity(0.13) }
    var red: Color { Color(red:dark ? 1 : 0.84,green:dark ? 0.27 : 0.08,blue:dark ? 0.3 : 0.14) }
    var tint: Color { dark ? Color(red:0.22,green:0.115,blue:0.13) : Color(red:1,green:0.92,blue:0.92) }
    var tabs: [String] { ["Train","Progress","History"] }
    var active: Workout { book.active ?? Workout(name:"",lifts:[]) }
    var id: String { active.current }
    var lift: Lift { book.lift(id) }
    var entries: [Entry] { active.entries(id) }
    var choices: [String] { plans[routine].map { library[$0].id } }
    var body: some View {
        VStack(spacing:0) {
            ScrollView(.vertical,showsIndicators:false) {
                VStack(alignment:.leading,spacing:18) {
                    content
                }
                .padding(.horizontal,19)
                .padding(.top,12)
                .padding(.bottom,22)
                .frame(maxWidth:610,alignment:.leading)
                .frame(maxWidth:.infinity)
            }.id(page)
            if tabs.contains(page) { navigation }
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
        .foregroundColor(ink)
        .background(base.ignoresSafeArea())
        .buttonStyle(.plain)
        .preferredColorScheme(book.appearance == 0 ? nil : dark ? .dark : .light)
        .onChange(of:book) { newValue in newValue.save() }
        .onAppear { date = Date() }
        .onChange(of:applicationPhase) { phase in
            if phase == .active { date = Date() }
        }
    }

    @ViewBuilder var content: some View {
        switch page {
        case "Train": train
        case "Settings": settings
        case "Workout": workout
        case "Adjust": keypad
        case "Guide": guide
        case "Select": picker
        case "Progress": progress
        case "History": history
        case "Details": details
        case "Finish","Discard","Delete": confirmation
        default: train
        }
    }
    func text(_ s: String, _ size: CGFloat = 15, _ weight: Font.Weight = .medium, _ color: Color? = nil) -> some View {
        Text(s).font(.system(size:size,weight:weight)).foregroundColor(color ?? ink)
    }
    func title(_ s: String, _ size: CGFloat = 40) -> some View {
        #if os(iOS)
        Text(s.uppercased()).font(.custom("BarlowCondensed-ExtraBoldItalic",size:size)).lineLimit(1).minimumScaleFactor(0.48)
        #else
        Text(s.uppercased()).font(.system(size:size*0.8,weight:.black)).italic().lineLimit(1).minimumScaleFactor(0.44)
        #endif
    }
    func caption(_ s: String) -> some View {
        text(s.uppercased(),11,.bold,muted).tracking(0.9)
    }
    @ViewBuilder func symbol(_ s: String, _ color: Color? = nil, _ size: CGFloat = 19) -> some View {
        #if os(iOS)
        Image(systemName:s).font(.system(size:size,weight:.semibold)).foregroundColor(color ?? ink)
        #else
        if s == "trophy.fill" || s == "trophy" {
            text("★",size,.bold,color)
        } else if s == "record.circle" {
            Circle().stroke(red,lineWidth:1.8).frame(width:18,height:18)
                .overlay(Circle().fill(red).frame(width:8,height:8))
        } else {
            Image(systemName:s).font(.system(size:size,weight:.semibold)).foregroundColor(color ?? ink)
        }
        #endif
    }
    func circle(_ s: String, _ label: String, _ action: @escaping ()->Void) -> some View {
        Button(action:action) { symbol(s).frame(width:44,height:44).background(surface).clipShape(Circle()) }.accessibilityLabel(label)
    }
    func primary(_ label: String, _ icon: String = "arrow.right", hero: Bool = false, action: @escaping ()->Void) -> some View {
        let color: Color = hero ? .black : base
        return Button(action:action) {
            HStack(spacing:12) {
                text(label,17,.bold,color)
                symbol(icon,color,17)
            }
            .frame(maxWidth:.infinity).frame(height:56)
            .background(hero ? Color.white : ink).clipShape(Capsule())
        }
    }
    func header(_ s: String, _ go: @escaping ()->Void) -> some View {
        HStack {
            circle("chevron.left","Back",go)
            Spacer()
            text(s,19,.bold)
            Spacer()
            Color.clear.frame(width:44,height:1)
        }
    }
    func go(_ target: String) {
        error = ""
        date = Date()
        page = target
    }
    var rule: some View { Rectangle().fill(edge).frame(height:1) }
    var navigation: some View {
        VStack(spacing:0) {
            rule
            HStack(spacing:0) {
                ForEach(0..<3,id:\.self) { i in
                    Button { go(tabs[i]) } label: {
                        VStack(spacing:5) {
                            Capsule().fill(page == tabs[i] ? red : Color.clear).frame(width:40,height:3)
                            symbol(["dumbbell.fill","chart.bar.fill","clock.arrow.circlepath"][i],page == tabs[i] ? red : muted,20).frame(height:26)
                            text(tabs[i],12,.semibold,page == tabs[i] ? ink : muted)
                        }.frame(maxWidth:.infinity).padding(.bottom,7).contentShape(Rectangle())
                    }
                }
            }
        }.background(base)
    }
    func segment(_ labels:[String], _ current:Int, action:@escaping (Int)->Void) -> some View {
        HStack(spacing:0) {
            ForEach(labels.indices,id:\.self) { i in
                Button { action(i) } label: {
                    VStack(spacing:0) {
                        text(labels[i],15,.bold,current == i ? ink : muted).lineLimit(1).minimumScaleFactor(0.75).frame(height:41)
                        Rectangle().fill(i == current ? red : edge).frame(height:3)
                    }.frame(maxWidth:.infinity).contentShape(Rectangle())
                }
            }
        }
    }
    @ViewBuilder var train: some View {
        HStack(spacing:8) {
            HStack(spacing:3) {
                ForEach(0..<3,id:\.self) { _ in Rectangle().fill(red).frame(width:6,height:19) }
            }.rotationEffect(.degrees(20)).padding(.horizontal,3)
            title("Gym Log",33)
            Spacer()
            circle("slider.horizontal.3","Settings") { go("Settings") }
        }
        if book.active == nil {
            segment(routines,routine) { i in routine = i; expanded = false }
        }
        hero
        weekly
        liftList
    }
    var hero: some View {
        let open = routine == 2 && book.active == nil
        let name = book.active?.name ?? routines[routine]
        return VStack(alignment:.leading,spacing:8) {
            HStack(spacing:7) {
                Rectangle().fill(red).frame(width:3,height:13)
                text(book.active != nil ? "IN PROGRESS" : open ? "FREESTYLE" : "STRENGTH",11,.bold,.white).tracking(1)
            }
            title(name,47).foregroundColor(.white).frame(maxWidth:240,alignment:.leading)
            HStack(spacing:6) {
                symbol("dumbbell.fill",.white,14)
                text(open ? "Choose your exercises" : book.active == nil ? "7 exercises" : setCount(active.count) + " logged",14,.semibold,.white)
                if !open {
                    symbol("clock",.white,14).padding(.leading,7)
                    if book.active == nil {
                        text("45 min",14,.semibold,.white)
                    } else {
                        TimelineView(.periodic(from:active.started,by:1)) { context in
                            text(clock(Int(context.date.timeIntervalSince(active.started))),14,.semibold,.white)
                        }
                    }
                }
            }
            primary(open ? "Choose exercises" : book.active == nil ? "Start workout" : "Resume workout",hero:true) {
                if book.active != nil { select(active.position) }
                else if open { choose(true) }
                else { begin(choices) }
            }.padding(.top,6)
        }.padding(17).frame(maxWidth:.infinity,alignment:.leading)
        .background(Cover()).clipShape(RoundedRectangle(cornerRadius:17))
    }
    var weekly: some View {
        let week = book.week(date)
        let count = week.reduce(0) { $0 + book.sessions($1) }
        return VStack(spacing:13) {
            HStack {
                text("This week",21,.bold)
                Spacer()
                text("\(count) of \(book.goal) workouts",14,.semibold,muted)
            }
            HStack(spacing:0) {
                ForEach(week.indices,id:\.self) { i in
                    day(week[i],i)
                }
            }
        }
    }
    func day(_ d:Date, _ i:Int) -> some View {
        let done = book.sessions(d) > 0
        let today = Calendar.current.isDate(d,inSameDayAs:date)
        return VStack(spacing:7) {
            ZStack {
                Circle().fill(done ? ink : surface).frame(width:35,height:35)
                if today { Circle().stroke(red,lineWidth:2).frame(width:35,height:35) }
                if done { symbol("checkmark",base,16) }
                else if today { Circle().fill(red).frame(width:7,height:7) }
            }
            text(["Mon","Tue","Wed","Thu","Fri","Sat","Sun"][i],12,today ? .bold : .medium,today ? ink : muted)
        }.frame(maxWidth:.infinity)
    }
    var liftList: some View {
        let list = book.active?.lifts ?? (routine == 2 ? book.all.map { $0.id } : choices)
        return VStack(spacing:3) {
            HStack {
                text(routine == 2 && book.active == nil ? "Exercise library" : "In this workout",21,.bold)
                Spacer()
                Button { expanded.toggle() } label: { text(expanded ? "Show less" : "See all",14,.semibold,muted).frame(height:44) }
            }
            ForEach(0..<(expanded ? list.count : min(3,list.count)),id:\.self) { i in
                liftRow(list[i],book.active == nil ? "" : setCount(active.entries(list[i]).count)) {
                    if book.active != nil { select(i) } else { showGuide(list[i]) }
                }
            }
        }
    }
    @ViewBuilder func equipmentIcon(_ item:Lift) -> some View {
        if item.dumbbell || item.cues.isEmpty {
            symbol("dumbbell.fill",ink,21)
        } else if item.id == "leg" || item.id == "hip" {
            ZStack {
                Circle().stroke(ink,lineWidth:2).frame(width:20,height:20)
                Circle().stroke(ink,lineWidth:1.6).frame(width:13,height:13)
                Circle().fill(ink).frame(width:4,height:4)
            }
        } else {
            ZStack {
                HStack(spacing:7) {
                    Rectangle().fill(ink).frame(width:2,height:18)
                    Rectangle().fill(ink).frame(width:2,height:18)
                }.offset(y:-2)
                VStack(spacing:1.5) {
                    ForEach(0..<3,id:\.self) { _ in
                        RoundedRectangle(cornerRadius:1.5).fill(ink).frame(width:19,height:4)
                            .overlay(Circle().fill(base).frame(width:2,height:2))
                    }
                }
            }
        }
    }
    func liftRow(_ key:String, _ detail:String = "", _ action:@escaping ()->Void) -> some View {
        let item = book.lift(key)
        return Button(action:action) {
            HStack(spacing:12) {
                equipmentIcon(item)
                    .frame(width:46,height:46).background(surface).clipShape(RoundedRectangle(cornerRadius:11))
                VStack(alignment:.leading,spacing:4) {
                    text(item.name,16,.bold)
                    text(item.equipment + "   ·   " + (detail.isEmpty ? "3 × 8–12" : detail),13,.medium,muted)
                }
                Spacer()
                symbol("chevron.right",muted,14)
            }.padding(.vertical,7).frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
        }
    }
    @ViewBuilder var settings: some View {
        header("Settings") { go("Train") }
        caption("Appearance")
        segment(["System","Light","Dark"],book.appearance) { book.appearance = $0 }
        caption("Weight unit")
        segment(["Pounds (lb)","Kilograms (kg)"],book.kg ? 1 : 0) { book.kg = $0 == 1 }
        stepRow("Weekly goal","\(book.goal)") { book.goal = min(14,max(1,book.goal+$0)) }
        stepRow("Auto rest",book.rest == 0 ? "Off" : clock(book.rest)) { book.rest = min(600,max(0,book.rest+15*$0)) }
        text("Rest starts after each set. Use 0:00 to switch it off.",14,.regular,muted)
        rule
        text("Workouts, notes and preferences are saved locally. Dumbbell weights are per hand.",14,.regular,muted)
    }
    func stepRow(_ label:String,_ value:String, step:@escaping (Int)->Void) -> some View {
        HStack {
            text(label,16,.semibold)
            Spacer()
            circle("minus","Decrease "+label) { step(-1) }
            text(value,17,.bold).frame(minWidth:50)
            circle("plus","Increase "+label) { step(1) }
        }
    }
}
