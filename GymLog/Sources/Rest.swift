import Foundation
import SwiftUI

extension GymLog {
    var medal: some View {
        #if os(iOS)
        artwork("award").scaledToFit()
        #else
        Circle().fill(control).overlay(Circle().stroke(red,lineWidth:3))
            .overlay(symbol("trophy.fill",ink,25))
        #endif
    }

    func recovery(_ height: CGFloat) -> some View {
        let next = active.restTarget ?? active.nextPosition
        let previous = max(book.best(id) ?? 0,entries.dropLast().map { $0.pounds }.max() ?? 0)
        let record = book.best(id) != nil && book.beatsRecord(entries.last?.pounds ?? 0,previous:previous)
        return VStack(spacing:18) {
            workoutHeader
            HStack(spacing:12) {
                if record { medal.frame(width:56,height:56) }
                else { symbol("checkmark.circle.fill",positive,32) }
                VStack(alignment:.leading,spacing:5) {
                    text(record ? "New max weight" : "Set \(entries.count) logged",18,.bold)
                    if let entry = entries.last {
                        text(lift.name + "  ·  " + book.label(entry),14,.medium,muted)
                    }
                }
                Spacer()
                Button {
                    guard let last = entries.last else { return }
                    book.active?.sets[id]?.removeLast()
                    select(active.position)
                    draft = last
                } label: { text("Undo",15,.bold,red).frame(minWidth:48,minHeight:44) }
            }.frame(minHeight:58)
            TimelineView(.periodic(from:Date(),by:1)) { context in
                let seconds = active.secondsLeft(at:context.date)
                let diameter = min(285,max(163,height - 459))
                Button {
                    book.active?.toggleRest(at:Date())
                } label: {
                    ZStack {
                        ticks(Double(seconds) / Double(max(1,active.restLength ?? book.rest)))
                        VStack(spacing:8) {
                            caption(seconds == 0 ? "Ready" : active.pausedRest == nil ? "Rest" : "Paused")
                            title(clock(seconds),diameter*0.31)
                            symbol(seconds == 0 ? "checkmark" : active.pausedRest == nil ? "pause.fill" : "play.fill",ink,18)
                        }
                    }.frame(width:diameter,height:diameter)
                }.disabled(seconds == 0)
                .accessibilityLabel(seconds == 0 ? "Rest complete" : (active.pausedRest == nil ? "Pause rest " : "Resume rest ") + clock(seconds))
                #if os(iOS)
                .sensoryFeedback(.success,trigger:seconds == 0) { _, ready in ready }
                #endif
            }
            HStack(spacing:28) {
                ForEach([-15,15],id:\.self) { delta in
                    Button { book.active?.adjustRest(delta,at:Date()) } label: {
                        text(delta < 0 ? "−15 s" : "+15 s",16,.bold).frame(width:96,height:45)
                            .background(control).clipShape(Capsule())
                    }
                }
            }
            rule
            VStack(spacing:4) {
                HStack {
                    caption(next == active.position ? "Next set" : "Up next")
                    Spacer()
                    circle(swap,"Change next exercise") { exerciseList() }
                }
                if let i = next, active.lifts.indices.contains(i) {
                    let key = active.lifts[i]
                    let count = active.entries(key).count
                    let target = book.suggestion(key,count)
                    let description = count >= 3 ? "Extra set" : "Set \(count + 1) of 3"
                    liftRow(key,description + (target.pounds > 0 ? "  ·  " + book.label(target) : "")) { showGuide(key) }
                } else {
                    text("All planned sets complete",19,.bold).frame(maxWidth:.infinity,minHeight:60)
                }
            }
            TimelineView(.periodic(from:Date(),by:1)) { context in
                let ready = active.secondsLeft(at:context.date) == 0
                Button {
                    if let i = next { select(i) }
                    else { finishPrompt() }
                } label: {
                    HStack {
                        text(next == nil ? "Finish workout" : ready ? "Continue" : "Skip rest",17,.bold,base)
                        symbol("arrow.right",base,17)
                    }.frame(maxWidth:.infinity,minHeight:56).background(ink).clipShape(Capsule())
                }
            }
            if next == nil {
                Button { select(active.position) } label: { text("Add another set",15,.bold).frame(height:44) }
            }
        }
    }

    func ticks(_ portion: Double) -> some View {
        GeometryReader { g in
            let radius = g.size.width / 2
            ZStack {
                ForEach(0..<2,id:\.self) { layer in
                    Path { path in
                        for i in 0..<120 {
                            if layer == 0 || Double(i)/120 < portion {
                                let angle = Double(i) * Double.pi / 60
                                let x = CGFloat(sin(angle))
                                let y = CGFloat(-cos(angle))
                                let inner = radius - (i % 15 == 0 ? 24 : 19)
                                path.move(to:CGPoint(x:radius+x*inner,y:radius+y*inner))
                                path.addLine(to:CGPoint(x:radius+x*radius,y:radius+y*radius))
                            }
                        }
                    }.stroke(layer == 0 ? edge : red,lineWidth:3)
                }
            }
        }
    }
}
