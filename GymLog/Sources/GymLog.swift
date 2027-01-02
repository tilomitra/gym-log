import SwiftUI
import Foundation
#if os(iOS)
import WidgetKit
#endif

@main
struct GymLogApp: App {
    #if os(iOS)
    init() {
        // Keep the system's bars and glass. Only lighten the title weights.
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font:UIFont.systemFont(ofSize:30,weight:.medium)]
        bar.titleTextAttributes = [.font:UIFont.systemFont(ofSize:17,weight:.medium)]
    }
    #endif
    var body: some Scene {
        WindowGroup { GymLog() }
    }
}

// Every custom button gives a little when pressed and springs back.
struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response:0.3,dampingFraction:0.55),value:configuration.isPressed)
    }
}

struct GymLog: View {
    @Environment(\.colorScheme) var system
    // Read before anything is saved, so it is true only on the launch that finds the problem.
    @State var unreadable = Logbook.isUnreadable()
    @State var book = Logbook.load()
    // The visible destination, and the screen underneath when that destination is a sheet or alert.
    @State var page = "Train"
    @State var root = "Train"
    @State var tab = "Train"
    @State var pending: String?
    // The workout offered on Train until one is in progress.
    @State var plan = Logbook.load().suggestedPlan
    @State var planNote = ""
    @State var swapping: Int?
    // The stretching session, running or paused.
    @State var stretch: StretchSession?
    @State var picked: [String] = []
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
    @State var query = ""
    @State var field = "Weight"
    @State var value = ""
    @State var error = ""
    @State var paused = false
    @State var adding = false
    @State var openRow = ""
    @State var date = Date()
    @Environment(\.scenePhase) var applicationPhase
    @State var savedIndex = -1
    // The set open for editing in Workout details, and the way back from the last change there.
    @State var past: PastSet?
    @State var undo: PastUndo?
    @State var metric = 0
    @State var finishBack = "Workout"
    #if os(iOS)
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Namespace var zoom
    @State var zoomSource = "panel"
    @State var healthDenied = false
    @State var healthBusy = false
    #endif
    @State var choosingNext = false
    @State var planBack = "Train"

    // Black, white and gray. Red is reserved for new records and destructive actions.
    var dark: Bool { book.appearance == 2 || (book.appearance == 0 && system == .dark) }
    var ink: Color { dark ? Color(white:0.953) : Color(white:0.051) }
    var base: Color { dark ? Color(white:0.059) : .white }
    var surface: Color { dark ? Color(white:0.114) : Color(white:0.961) }
    var control: Color { dark ? Color(white:0.19) : .white }
    var muted: Color { dark ? Color(white:0.64) : Color(white:0.4) }
    var edge: Color { dark ? Color(white:0.22) : Color(white:0.894) }
    // The muscle map and the scale that explains its shades, nothing else.
    var accent: Color { dark ? Color(red:0.357,green:0.549,blue:1) : Color(red:0.141,green:0.337,blue:0.902) }
    var red: Color { dark ? Color(red:1,green:0.353,blue:0.384) : Color(red:0.827,green:0.078,blue:0.165) }
    var swap: String { "arrow.left.arrow.right" }
    var spring: Animation? {
        #if os(iOS)
        reduceMotion ? nil : .spring(duration:0.45,bounce:0.28)
        #else
        .spring(response:0.4,dampingFraction:0.7)
        #endif
    }

    var tabs: [String] { ["Train","Progress","History","Library"] }
    var active: Workout { book.active ?? Workout(name:"",lifts:[]) }
    var id: String { active.current }
    var lift: Lift { book.lift(id) }
    var entries: [Entry] { active.entries(id) }
    var heading: String { book.active?.name ?? "Train" }

    // MARK: Navigation

    func isModal(_ target: String) -> Bool {
        ["Settings","Swap","Muscles","Guide","Select","Adjust","Exercises","Finish","Discard","Delete"].contains(target)
    }
    func isCover(_ target: String) -> Bool { ["Workout","Rest","Summary","Stretch"].contains(target) }
    func go(_ target: String) {
        error = ""
        date = Date()
        #if os(iOS)
        // A sheet has to finish closing before the workout can open over the tabs.
        if isModal(page) && isCover(target) && !isCover(root) {
            pending = target
            page = root
            return
        }
        #endif
        if tabs.contains(target) { tab = target }
        if !isModal(target) { root = target }
        if root != "Details" { past = nil; undo = nil }
        if root != "Stretch" { leaveStretch() }
        page = target
    }

    #if os(iOS)
    // Widget taps. A workout already on screen stays as it is, so an unsaved set is kept.
    func open(_ url: URL) {
        if url.host() == "week" { go("Progress") }
        else if book.active == nil {
            if plan.focus != book.suggestedFocus { suggest() }
            go("Train")
        } else if !isCover(root) {
            zoomSource = "panel"
            resume()
        }
    }
    var body: some View {
        tabView
            .tint(ink)
            .foregroundStyle(ink)
            .preferredColorScheme(book.appearance == 0 ? nil : dark ? .dark : .light)
            .sheet(isPresented:sheet(overWorkout:false),onDismiss:{
                if let target = pending { pending = nil; go(target) }
            }) { sheetContent }
            .fullScreenCover(isPresented:Binding(get:{ isCover(root) },set:{ if !$0 && isCover(root) { go(tab) } })) {
                workoutCover
            }
            .onAppear {
                date = Date()
                // Covers history saved before the widgets existed.
                book.save()
                WidgetCenter.shared.reloadAllTimelines()
            }
            .onChange(of:book) { old, updated in
                updated.save()
                if old.active != updated.active || old.history != updated.history || old.goal != updated.goal {
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
            .onOpenURL { open($0) }
            .alert("Your saved log can’t be read",isPresented:$unreadable) {
                Button("OK",role:.cancel) {}
            } message: {
                Text("A copy is kept on this iPhone. Don’t delete the app. Your workouts come back when a version of Gym Log can read them. Until then, new workouts are saved to a new log.")
            }
            .onChange(of:applicationPhase) { _, phase in
                if phase == .active { date = Date(); syncHealth() }
                // Nothing can signal the next stretch from the background.
                if phase == .background { stretch?.pause(at:Date()) }
            }
    }
    @ViewBuilder var tabView: some View {
        let views = TabView(selection:Binding(get:{ tab },set:{ go($0) })) {
            Tab("Train",systemImage:"dumbbell",value:"Train") {
                stack("Train",heading) { train }
            }
            Tab("Progress",systemImage:"chart.bar",value:"Progress") {
                stack("Progress","Progress") { progress }
            }
            Tab("History",systemImage:"clock",value:"History") {
                stack("History","History") { history }
            }
            Tab(value:"Library",role:.search) {
                stack("Library","Exercises") { libraryView }
                    .searchable(text:$query,prompt:"Name, muscle or equipment")
            }
        }.tabBarMinimizeBehavior(.onScrollDown)
        if #available(iOS 26.1, *) {
            views.tabViewBottomAccessory(isEnabled:book.active != nil) { workoutBar }
        } else if book.active != nil {
            views.tabViewBottomAccessory { workoutBar }
        } else { views }
    }
    func screen<Content: View>(_ name: String, @ViewBuilder _ content: ()->Content) -> some View {
        ScrollView {
            VStack(alignment:.leading,spacing:24) { content() }
                .padding(.horizontal,20).padding(.top,8).padding(.bottom,28)
                .frame(maxWidth:610,alignment:.leading).frame(maxWidth:.infinity)
        }
        .background(base)
        .buttonStyle(Press())
        .navigationTitle(name)
    }
    func stack<Content: View>(_ key: String, _ name: String, @ViewBuilder _ content: ()->Content) -> some View {
        NavigationStack {
            screen(name,content)
                .toolbarTitleDisplayMode(.inlineLarge)
                .toolbar {
                    if key == "Train" {
                        ToolbarItemGroup(placement:.topBarTrailing) {
                            Button(dark ? "Light mode" : "Dark mode",systemImage:dark ? "sun.max" : "moon") {
                                book.appearance = dark ? 1 : 2
                            }
                            Button("Settings",systemImage:"slider.horizontal.3") { go("Settings") }
                        }
                    }
                }
                .navigationDestination(isPresented:Binding(
                    get:{ root == "Details" && tab == key },
                    set:{ if !$0 && root == "Details" { go(tab) } }
                )) {
                    pastWorkout
                }
        }
    }
    // Sits above the tab bar, and slides into it when the bar minimizes.
    var workoutBar: some View {
        Button { zoomSource = "bar"; resume() } label: {
            HStack(spacing:10) {
                equipmentIcon(lift).frame(width:34,height:34)
                VStack(alignment:.leading,spacing:1) {
                    text(lift.name,15,.medium).lineLimit(1)
                    TimelineView(.periodic(from:active.started,by:1)) { context in
                        let left = active.secondsLeft(at:context.date)
                        text(left > 0 ? "Rest " + clock(left) : "Set \(entries.count+1)",13,.regular,muted).monospacedDigit()
                    }
                }
                Spacer(minLength:0)
                text("Resume",15,.medium)
            }.padding(.horizontal,16).frame(maxHeight:.infinity).contentShape(Rectangle())
        }
        .buttonStyle(Press())
        .matchedTransitionSource(id:"bar",in:zoom)
        .accessibilityLabel("Resume workout, " + lift.name)
    }
    var workoutCover: some View {
        NavigationStack {
            GeometryReader { bounds in
                ScrollView {
                    Group {
                        if root == "Rest" { recovery(bounds.size.height).transition(.blurReplace) }
                        else if root == "Stretch" { stretching(bounds.size.height,bounds.size.width).transition(.blurReplace) }
                        else if root == "Summary" { celebration.transition(.blurReplace) }
                        else if book.active != nil { logger(bounds.size.height,bounds.size.width).transition(.blurReplace) }
                    }
                    .padding(.horizontal,20)
                    .frame(maxWidth:610).frame(maxWidth:.infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
                .animation(spring,value:root)
            }
            .background(base)
            .buttonStyle(Press())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if root == "Summary" {
                    ToolbarItem(placement:.cancellationAction) {
                        Button("Done",systemImage:"xmark") { go("Train") }
                    }
                    ToolbarItem(placement:.topBarTrailing) { shareButton }
                } else if root == "Stretch" {
                    ToolbarItem(placement:.cancellationAction) {
                        Button("Close stretching",systemImage:"xmark") { go("Train") }
                    }
                } else {
                    ToolbarItem(placement:.cancellationAction) {
                        Button("Minimize workout",systemImage:"chevron.down") { go(tab) }
                    }
                    ToolbarItem(placement:.principal) {
                        TimelineView(.periodic(from:active.started,by:1)) { context in
                            text(clock(Int(context.date.timeIntervalSince(active.started))),16,.regular,muted).monospacedDigit()
                        }.accessibilityLabel("Workout time")
                    }
                    ToolbarItem(placement:.topBarTrailing) {
                        Button("Finish") { finishPrompt() }
                    }
                }
            }
        }
        .tint(ink)
        .foregroundStyle(ink)
        .navigationTransition(.zoom(sourceID:zoomSource,in:zoom))
        .sheet(isPresented:sheet(overWorkout:true)) { sheetContent }
    }
    func sheet(overWorkout: Bool) -> Binding<Bool> {
        Binding(
            get:{ isModal(page) && page != "Delete" && isCover(root) == overWorkout },
            set:{ if !$0 && isModal(page) && page != "Delete" { page = root } }
        )
    }
    @ViewBuilder var sheetContent: some View {
        NavigationStack {
            Group {
                switch page {
                case "Settings": settingsForm
                case "Exercises": screen("Exercises") { workoutList }
                case "Adjust": screen(field == "Weight" ? "Weight (\(book.unit))" : field) { keypad }
                case "Guide": screen(book.lift(guideID).name) { guide }
                case "Select":
                    screen(adding ? "Add exercise" : "Choose exercise") { picker }
                        .searchable(text:$search,prompt:"Name, muscle or equipment")
                case "Swap": screen("Swap exercise") { swapView }
                case "Muscles": screen("Pick muscles") { musclePicker }
                case "Finish","Discard": screen(active.name) { confirmation }
                default: Color.clear
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) {
                    Button("Close",systemImage:"xmark") { page = root }
                }
            }
        }
        .tint(ink)
        .foregroundStyle(ink)
        .presentationDetents(page == "Adjust" ? [.height(520)] : ["Finish","Discard"].contains(page) ? [.height(400)] : [.large])
        .presentationBackground(base)
    }
    var settingsForm: some View {
        Form {
            Section {
                Picker("Appearance",selection:$book.appearance) {
                    Text("System").tag(0); Text("Light").tag(1); Text("Dark").tag(2)
                }
                Picker("Weight unit",selection:$book.kg) {
                    Text("Pounds").tag(false); Text("Kilograms").tag(true)
                }
            }
            Section {
                Stepper(value:$book.goal,in:1...14) { LabeledContent("Weekly goal",value:"\(book.goal)") }
                Stepper(value:$book.rest,in:0...600,step:15) {
                    LabeledContent("Auto rest",value:book.rest == 0 ? "Off" : clock(book.rest))
                }
            } footer: { Text("Rest starts after each set. Go down to Off to stop it.") }
            Section {
                Toggle("Save to Apple Health",isOn:Binding(get:{ book.health == true },set:{ setHealth($0) }))
            } footer: {
                if healthDenied || (book.health == true && !healthAllowed) {
                    Text("Apple Health does not allow this yet. In the Health app, let Gym Log save workouts, then try again.")
                } else { Text("Saves the time and length of each workout you finish from now on. Sets and weights stay in Gym Log.") }
            }
            Section {} footer: {
                Text("Workouts, notes and preferences are saved on this iPhone. Dumbbell weights are per hand.")
            }
            if !Logbook.unread().isEmpty {
                Section {} footer: {
                    Text("An earlier log can’t be read. A copy is kept on this iPhone, so don’t delete the app.")
                }
            }
        }.navigationTitle("Settings")
    }
    #else
    // The WebAssembly preview has no system bars or sheets, so it swaps full pages.
    var body: some View {
        GeometryReader { bounds in
            VStack(spacing:0) {
                ScrollView(.vertical,showsIndicators:false) {
                    VStack(alignment:.leading,spacing:22) {
                        if page == "Workout" { workoutHeader; logger(bounds.size.height-70,bounds.size.width) }
                        else if page == "Rest" { workoutHeader; recovery(bounds.size.height-70) }
                        else if page == "Stretch" { header("Stretch") { go("Train") }; stretching(bounds.size.height-98,bounds.size.width) }
                        else { content }
                    }
                    .padding(.horizontal,20)
                    .padding(.top,10)
                    .padding(.bottom,22)
                    .frame(maxWidth:610,alignment:.leading)
                    .frame(maxWidth:.infinity)
                }.id(page)
                if tabs.contains(page) { navigation }
            }
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
        .foregroundColor(ink)
        .background(base.ignoresSafeArea())
        .buttonStyle(Press())
        .preferredColorScheme(book.appearance == 0 ? nil : dark ? .dark : .light)
        .onAppear { date = Date() }
        .onChange(of:book) { newValue in newValue.save() }
        .onChange(of:applicationPhase) { phase in
            if phase == .active { date = Date() }
        }
    }
    @ViewBuilder var content: some View {
        switch page {
        case "Settings": settings
        case "Swap": swapView
        case "Muscles": musclePicker
        case "Summary": celebration
        case "Exercises": workoutList
        case "Adjust": keypad
        case "Guide": guide
        case "Select": picker
        case "Progress": progress
        case "History": history
        case "Library": libraryView
        case "Details": details
        case "Finish","Discard","Delete": confirmation
        default:
            HStack {
                text(heading,30,.medium)
                Spacer()
                circle(dark ? "sun.max" : "moon",dark ? "Light mode" : "Dark mode") { book.appearance = dark ? 1 : 2 }
                circle("slider.horizontal.3","Settings") { go("Settings") }
            }
            train
        }
    }
    var workoutHeader: some View {
        HStack {
            circle("chevron.down","Minimize workout") { go("Train") }
            Spacer()
            TimelineView(.periodic(from:active.started,by:1)) { context in
                text(clock(Int(context.date.timeIntervalSince(active.started))),16,.regular,muted)
            }
            Spacer()
            Button { finishPrompt() } label: { text("Finish",16).frame(height:44) }
        }
    }
    var navigation: some View {
        HStack(spacing:0) {
            ForEach(tabs.indices,id:\.self) { i in
                Button { go(tabs[i]) } label: {
                    VStack(spacing:4) {
                        symbol(["dumbbell.fill","chart.bar.fill","clock.arrow.circlepath","magnifyingglass"][i],page == tabs[i] ? ink : muted,20).frame(height:24)
                        text(tabs[i],12,.medium,page == tabs[i] ? ink : muted)
                    }.frame(maxWidth:.infinity).frame(height:54)
                        .background(page == tabs[i] ? edge : Color.clear).clipShape(Capsule()).contentShape(Rectangle())
                }
            }
        }.padding(4).background(surface).clipShape(Capsule()).padding(.horizontal,16).padding(.vertical,8)
    }
    @ViewBuilder var settings: some View {
        header("Settings") { go("Train") }
        text("Appearance",15,.regular,muted)
        segment(["System","Light","Dark"],book.appearance) { book.appearance = $0 }
        text("Weight unit",15,.regular,muted)
        segment(["Pounds","Kilograms"],book.kg ? 1 : 0) { book.kg = $0 == 1 }
        stepRow("Weekly goal","\(book.goal)") { book.goal = min(14,max(1,book.goal+$0)) }
        stepRow("Auto rest",book.rest == 0 ? "Off" : clock(book.rest)) { book.rest = min(600,max(0,book.rest+15*$0)) }
        text("Preview data is temporary. Dumbbell weights are per hand.",14,.regular,muted)
    }
    func stepRow(_ label:String,_ value:String, step:@escaping (Int)->Void) -> some View {
        HStack {
            text(label,17)
            Spacer()
            circle("minus","Decrease "+label) { step(-1) }
            text(value,17).frame(minWidth:50)
            circle("plus","Increase "+label) { step(1) }
        }
    }
    #endif

    // MARK: Shared pieces

    func text(_ s: String, _ size: CGFloat = 15, _ weight: Font.Weight = .regular, _ color: Color? = nil) -> Text {
        Text(s).font(.system(size:size,weight:weight)).foregroundColor(color ?? ink)
    }
    // Large figures. Digits roll on iOS when the value changes inside an animation.
    @ViewBuilder func figure(_ s: String, _ size: CGFloat, _ weight: Font.Weight = .regular) -> some View {
        #if os(iOS)
        text(s,size,weight).monospacedDigit().tracking(-size*0.03).contentTransition(.numericText())
            .lineLimit(1).minimumScaleFactor(0.4)
        #else
        text(s,size,weight).lineLimit(1).minimumScaleFactor(0.4)
        #endif
    }
    @ViewBuilder func symbol(_ s: String, _ color: Color? = nil, _ size: CGFloat = 18) -> some View {
        #if os(iOS)
        Image(systemName:s).font(.system(size:size)).foregroundColor(color ?? ink)
        #else
        if s == "trophy.fill" || s == "trophy" {
            text("★",size,.regular,color)
        } else if s == "sun.max" || s == "moon" {
            text(s == "sun.max" ? "☀" : "☾",23,.regular,color)
        } else {
            Image(systemName:s).font(.system(size:size)).foregroundColor(color ?? ink)
        }
        #endif
    }
    @ViewBuilder func circle(_ s: String, _ label: String, filled: Bool = false, size: CGFloat = 44, _ action: @escaping ()->Void) -> some View {
        #if os(iOS)
        if filled {
            Button(action:action) { symbol(s).frame(width:size,height:size).background(control,in:.circle) }.accessibilityLabel(label)
        } else {
            Button(action:action) { symbol(s).frame(width:size,height:size).glassEffect(.regular.interactive(),in:.circle) }.accessibilityLabel(label)
        }
        #else
        Button(action:action) { symbol(s).frame(width:size,height:size).background(filled ? control : surface).clipShape(Circle()) }.accessibilityLabel(label)
        #endif
    }
    func primary(_ label: String, action: @escaping ()->Void) -> some View {
        Button(action:action) {
            text(label,17,.medium,base).frame(maxWidth:.infinity).frame(height:56).background(ink).clipShape(Capsule())
        }
    }
    func quiet(_ label: String, _ color: Color? = nil, action: @escaping ()->Void) -> some View {
        Button(action:action) { text(label,16,.medium,color).frame(maxWidth:.infinity,minHeight:44).contentShape(Rectangle()) }
    }
    // iOS sheets and stacks supply their own title and close button.
    @ViewBuilder func header(_ s: String, _ go: @escaping ()->Void) -> some View {
        #if !os(iOS)
        HStack {
            circle("chevron.left","Back",go)
            Spacer()
            text(s,17,.medium)
            Spacer()
            Color.clear.frame(width:44,height:1)
        }
        #endif
    }
    func segment(_ labels:[String], _ current:Int, action:@escaping (Int)->Void) -> some View {
        #if os(iOS)
        Picker("View",selection:Binding(get:{ current },set:{ i in withAnimation(spring) { action(i) } })) {
            ForEach(labels.indices,id:\.self) { Text(labels[$0]).tag($0) }
        }.pickerStyle(.segmented).controlSize(.large).labelsHidden()
        #else
        HStack(spacing:0) {
            ForEach(labels.indices,id:\.self) { i in
                Button { action(i) } label: {
                    text(labels[i],15,.regular,current == i ? ink : muted).lineLimit(1).minimumScaleFactor(0.75)
                        .frame(maxWidth:.infinity).frame(height:38)
                        .background(current == i ? control : Color.clear).clipShape(Capsule()).contentShape(Rectangle())
                }
            }
        }.padding(3).background(surface).clipShape(Capsule())
        #endif
    }

    // MARK: Train

    @ViewBuilder var train: some View {
        if book.active == nil {
            focusBar
            panel
            planList
            stretchRow
        } else {
            panel
            activeList
        }
        weekly
    }
    // The one filled card on this screen.
    var panel: some View {
        VStack(spacing:14) {
            if book.active == nil { planPanel } else { activePanel }
        }
        .padding(16)
        .frame(maxWidth:.infinity)
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius:32,style:.continuous))
        #if os(iOS)
        .matchedTransitionSource(id:"panel",in:zoom) { $0.clipShape(.rect(cornerRadius:32)) }
        #endif
    }
    @ViewBuilder var activePanel: some View {
        equipmentIcon(lift,full:true).frame(height:196).frame(maxWidth:.infinity)
            .id(id).transition(.scale(scale:0.92).combined(with:.opacity))
        TimelineView(.periodic(from:active.started,by:1)) { context in
            text(clock(Int(context.date.timeIntervalSince(active.started))) + " · " + setCount(active.count) + " logged",15,.regular,muted)
        }
        primary("Resume workout") {
            #if os(iOS)
            zoomSource = "panel"
            #endif
            resume()
        }
    }
    var weekly: some View {
        let week = book.week(date)
        let count = week.reduce(0) { $0 + book.sessions($1) }
        return VStack(spacing:14) {
            HStack {
                text("This week")
                Spacer()
                text("\(count) of \(book.goal) workouts",15,.regular,muted)
            }
            HStack(spacing:0) {
                ForEach(week.indices,id:\.self) { i in day(week[i],i) }
            }
        }
    }
    func day(_ d:Date, _ i:Int) -> some View {
        let done = book.sessions(d) > 0
        let today = Calendar.current.isDate(d,inSameDayAs:date)
        return VStack(spacing:6) {
            text(["M","T","W","T","F","S","S"][i],13,.regular,muted)
            ZStack {
                Circle().fill(done ? ink : today ? edge : Color.clear).frame(width:36,height:36)
                if done { symbol("checkmark",base,14) }
                else { text(String(Calendar.current.component(.day,from:d))) }
            }
        }.frame(maxWidth:.infinity).accessibilityElement(children:.ignore)
            .accessibilityLabel(stamp(d) + (today ? ", today" : "") + (done ? ", workout done" : ""))
    }
    var activeList: some View {
        VStack(alignment:.leading,spacing:4) {
            ForEach(active.lifts,id:\.self) { key in
                liftRow(key,setCount(active.entries(key).count)) {
                    if let i = active.lifts.firstIndex(of:key) { switchLift(i) }
                }
            }
        }
    }
    @ViewBuilder var libraryView: some View {
        let found = book.all.filter { $0.matches(query) }
        #if !os(iOS)
        text("Exercises",30,.medium)
        TextField("Name, muscle or equipment",text:$query).padding(14).background(surface).cornerRadius(20)
        #endif
        if found.isEmpty { text("No exercises match that search.",16,.regular,muted) }
        VStack(spacing:4) {
            ForEach(found,id:\.id) { item in cueRow(item.id,item.equipment + " · " + item.muscle) }
        }
    }
    @ViewBuilder func equipmentIcon(_ item:Lift, full: Bool = false) -> some View {
        if item.cues.isEmpty { symbol("dumbbell.fill",muted,full ? 60 : 22).frame(maxWidth:.infinity,maxHeight:.infinity) }
        else { Still(id:item.id,thumbnail:!full) }
    }
    func rowLabel(_ item: Lift, _ detail: String, _ turn: Double = 0, chevron: Bool = true) -> some View {
        HStack(spacing:16) {
            equipmentIcon(item).frame(width:60,height:60)
            VStack(alignment:.leading,spacing:2) {
                text(item.name,17)
                text(detail,15,.regular,muted)
            }
            Spacer(minLength:0)
            if chevron { symbol("chevron.right",muted,14).rotationEffect(.degrees(turn)) }
        }.frame(maxWidth:.infinity,minHeight:72,alignment:.leading).contentShape(Rectangle())
    }
    func liftRow(_ key:String, _ detail:String, _ action:@escaping ()->Void) -> some View {
        Button(action:action) { rowLabel(book.lift(key),detail) }
    }
    // Opens in place to show the cues, with the full demonstration one tap further.
    func cueRow(_ key: String, _ detail: String, swappable: Bool = false) -> some View {
        let item = book.lift(key)
        let open = openRow == key
        return VStack(alignment:.leading,spacing:0) {
            HStack(spacing:0) {
                Button { withAnimation(spring) { openRow = open ? "" : key } } label: {
                    rowLabel(item,detail,open ? 90 : 0,chevron:!swappable)
                }.accessibilityHint(open ? "Hides the cues" : "Shows the cues")
                if swappable {
                    Button { swapLift(key) } label: {
                        symbol(swap,muted,16).frame(width:44,height:44).contentShape(Rectangle())
                    }.padding(.trailing,-12).accessibilityLabel("Swap " + item.name)
                }
            }
            if open {
                VStack(alignment:.leading,spacing:8) {
                    ForEach(item.cues,id:\.self) { cue in
                        text(cue,15,.regular,muted).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
                    }
                    Button { showGuide(key) } label: {
                        text(item.cues.isEmpty ? "Setup notes" : "Demo and setup",15,.medium).frame(minHeight:44).contentShape(Rectangle())
                    }
                }.padding(.leading,76).padding(.trailing,12)
                    .transition(.opacity.combined(with:.move(edge:.top)))
            }
        }.clipped()
    }
}
