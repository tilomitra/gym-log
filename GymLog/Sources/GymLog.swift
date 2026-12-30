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
    @State var metric = 0
    @State var finishBack = "Workout"
    #if os(iOS)
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    #endif
    @State var allBests = false
    @State var showAllSets = false
    @State var choosingNext = false
    @State var planBack = "Train"

    var accent: Color { Color(red:0.96,green:0.17,blue:0.15) }
    var photo: Color { dark ? Color(red:0.137,green:0.145,blue:0.169) : Color(red:0.941,green:0.945,blue:0.953) }
    var positive: Color { dark ? Color(red:0.55,green:0.9,blue:0.74) : Color(red:0,green:0.43,blue:0.31) }
    var control: Color { dark ? Color(white:0.17) : Color(white:0.91) }
    var swap: String { "arrow.left.arrow.right" }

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
        GeometryReader { bounds in
            VStack(spacing:0) {
                ScrollView(.vertical,showsIndicators:false) {
                    VStack(alignment:.leading,spacing:18) {
                        if page == "Workout" { logger(bounds.size.height) }
                        else if page == "Rest" { recovery(bounds.size.height) }
                        else { content }
                    }
                    .padding(.horizontal,20)
                    .padding(.top,10)
                    .padding(.bottom,tabs.contains(page) ? 22 : 10)
                    .frame(maxWidth:610,alignment:.leading)
                    .frame(maxWidth:.infinity)
                }.id(page)
                #if os(iOS)
                .background(base)
                .transition(page == "Rest" ? .asymmetric(insertion:.move(edge:.bottom),removal:.identity) : .identity)
                .zIndex(page == "Rest" ? 1 : 0)
                #endif
                if tabs.contains(page) { navigation }
            }
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
        .foregroundColor(ink)
        .background(base.ignoresSafeArea())
        .buttonStyle(.plain)
        .preferredColorScheme(book.appearance == 0 ? nil : dark ? .dark : .light)
        .onAppear { date = Date() }
        #if os(iOS)
        .onChange(of:book) { _, updated in updated.save() }
        .onChange(of:applicationPhase) { _, phase in
            if phase == .active { date = Date() }
        }
        #else
        .onChange(of:book) { newValue in newValue.save() }
        .onChange(of:applicationPhase) { phase in
            if phase == .active { date = Date() }
        }
        #endif
    }

    @ViewBuilder var content: some View {
        switch page {
        case "Train": train
        case "Settings": settings
        case "Plans": plansView
        case "Summary": celebration
        case "Exercises": workoutList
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
        Text(s.uppercased()).font(.custom("Anton-Regular",fixedSize:size)).lineLimit(1).minimumScaleFactor(0.48)
        #else
        Text(s.uppercased()).font(.system(size:size*0.8,weight:.black)).lineLimit(1).minimumScaleFactor(0.44)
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
        } else if s == "sun.max" || s == "moon" {
            text(s == "sun.max" ? "☀" : "☾",23,.medium,color)
        } else if s == "arrow.up.left.and.arrow.down.right" {
            text("↗",21,.bold,color)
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
        let color: Color = hero && !dark ? .black : .white
        return Button(action:action) {
            HStack(spacing:12) {
                text(label,17,.bold,color)
                symbol(icon,color,17)
            }
            .frame(maxWidth:.infinity).frame(height:56)
            .background(hero && !dark ? Color.white : accent).clipShape(Capsule())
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
                            text(tabs[i],12,.semibold,page == tabs[i] ? red : muted)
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
    var brand: some View {
        HStack(spacing:9) {
            HStack(spacing:3) {
                ForEach(0..<3,id:\.self) { _ in Rectangle().fill(accent).frame(width:6,height:18) }
            }.rotationEffect(.degrees(23)).padding(.leading,4)
            title("Gym Log",24)
            Spacer()
            circle(dark ? "sun.max" : "moon",dark ? "Light mode" : "Dark mode") {
                book.appearance = dark ? 1 : 2
            }
            circle("slider.horizontal.3","Settings") { go("Settings") }
        }
    }
    @ViewBuilder var train: some View {
        if dark {
            VStack(alignment:.leading,spacing:0) {
                brand
                Spacer().frame(height:68)
                hero
            }
            .padding(.bottom,26)
            .background(Cover(plate: routine == 0).padding(.horizontal,-20).padding(.top,-80))
        } else {
            brand
            hero.padding(17).padding(.top,30).background(Cover(plate:routine == 0)).cornerRadius(22)
        }
        weekly
        liftList
    }
    var hero: some View {
        let open = routine == 2 && book.active == nil
        let name = book.active?.name ?? (open ? "Open workout" : routines[routine])
        return VStack(alignment:.leading,spacing:9) {
            HStack(spacing:8) {
                Rectangle().fill(accent).frame(width:22,height:3)
                text(book.active != nil ? "IN PROGRESS" : open ? "FREESTYLE" : "TODAY’S WORKOUT",11,.bold,.white).tracking(1)
            }
            title(name,dark ? 65 : 56).foregroundColor(.white)
            HStack(spacing:7) {
                if !open {
                    symbol("clock",.white,14)
                    if book.active == nil {
                        text("45 min",15,.semibold,.white)
                    } else {
                        TimelineView(.periodic(from:active.started,by:1)) { context in
                            text(clock(Int(context.date.timeIntervalSince(active.started))),15,.semibold,.white)
                        }
                    }
                    text("·",16,.bold,.white)
                }
                symbol("dumbbell.fill",.white,15)
                text(open ? "Choose your exercises" : book.active == nil ? "7 exercises" : setCount(active.count) + " logged",15,.semibold,.white)
            }
            HStack(spacing:12) {
                primary(open ? "Choose exercise" : book.active == nil ? "Start workout" : "Resume workout","play.fill",hero:true) {
                    if book.active != nil { resume() }
                    else if open { choose(true) }
                    else { begin(choices) }
                }
                Button {
                    if book.active == nil { go("Plans") }
                    else { exerciseList() }
                } label: {
                    symbol(book.active == nil ? swap : "list.bullet",.white,20).frame(width:55,height:55)
                        .background(Color(white:0.17)).clipShape(Circle())
                }.accessibilityLabel(book.active == nil ? "Change workout" : "Exercises")
            }.padding(.top,12)
        }
    }
    @ViewBuilder var plansView: some View {
        header("Choose workout") { go("Train") }
        ForEach(0..<3,id:\.self) { i in
            Button {
                routine = i
                expanded = false
                go("Train")
                if i == 2 { choose(true) }
            } label: {
                if i < 2 {
                    VStack(alignment:.leading,spacing:7) {
                        title(routines[i],43).foregroundColor(.white)
                        text(plans[i].prefix(3).map { library[$0].name }.joined(separator:" · "),14,.semibold,.white)
                    }.padding(20).frame(maxWidth:.infinity,minHeight:188,alignment:.bottomLeading)
                        .background(Cover(plate:i == 0)).cornerRadius(21)
                } else {
                    HStack { symbol("plus"); text("Open workout",18,.bold); Spacer(); symbol("chevron.right") }
                        .padding(22).background(surface).cornerRadius(19)
                }
            }
        }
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
            text(["M","T","W","T","F","S","S"][i],12,today ? .bold : .medium,today ? red : muted)
            ZStack {
                Circle().fill(done ? ink : Color.clear).frame(width:37,height:37)
                if today { Circle().stroke(red,lineWidth:2).frame(width:37,height:37) }
                if done { symbol("checkmark",base,16) }
                else { text(String(Calendar.current.component(.day,from:d)),15,.semibold,today ? red : ink) }
            }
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
                    if book.active != nil { switchLift(i) } else { showGuide(list[i]) }
                }
            }
        }
    }
    @ViewBuilder func equipmentIcon(_ item:Lift) -> some View {
        if item.cues.isEmpty { symbol("dumbbell.fill",ink,22) }
        else { Still(id:item.id,thumbnail:true) }
    }
    func liftRow(_ key:String, _ detail:String = "", _ action:@escaping ()->Void) -> some View {
        let item = book.lift(key)
        return Button(action:action) {
            HStack(spacing:12) {
                equipmentIcon(item)
                    .frame(width:64,height:64).background(photo).clipShape(RoundedRectangle(cornerRadius:11))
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
