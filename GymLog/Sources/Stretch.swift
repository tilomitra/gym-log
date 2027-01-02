import SwiftUI
import Foundation
#if os(iOS)
import AudioToolbox
import UIKit
#endif

// The guided stretching session. It lives in @State only and is never saved.
extension GymLog {
    func openStretch() {
        #if os(iOS)
        zoomSource = "stretch"
        #endif
        if stretch == nil { stretch = StretchSession(since:Date()) }
        go("Stretch")
    }
    // Called when the session leaves the screen. Train offers the rest of it until it is complete.
    func leaveStretch() {
        guard var session = stretch else { return }
        session.pause(at:Date())
        stretch = session.step(at:Date()) == nil ? nil : session
    }
    var stretchRow: some View {
        let left = stretch.map { clock($0.secondsLeft(at:date)) + " left" }
        let row = Button { openStretch() } label: {
            HStack(spacing:16) {
                Still(id:"stretchbutterfly",thumbnail:true).frame(width:60,height:60)
                VStack(alignment:.leading,spacing:2) {
                    text("Stretch",17)
                    text(left ?? "\(StretchSession.length/60) min · Hips, legs and full body",15,.regular,muted)
                }
                Spacer(minLength:0)
                symbol("chevron.right",muted,14)
            }.frame(maxWidth:.infinity,minHeight:72,alignment:.leading).contentShape(Rectangle())
        }.accessibilityHint(left == nil ? "Starts the stretching session" : "Opens the paused session")
        #if os(iOS)
        return row.matchedTransitionSource(id:"stretch",in:zoom)
        #else
        return row
        #endif
    }
    func stretching(_ height: CGFloat, _ width: CGFloat) -> some View {
        let session = stretch ?? StretchSession()
        return TimelineView(.periodic(from:session.since ?? Date(),by:1)) { context in
            let index = session.step(at:context.date)
            VStack(spacing:18) {
                if let index { hold(session,index,context.date,max(160,min(width-40,height-456))) }
                else { stretched }
            }
            .padding(.bottom,12).frame(maxWidth:.infinity,minHeight:max(height,0))
            #if os(iOS)
            .onChange(of:index) { _, next in announce(next) }
            #endif
        }
        #if os(iOS)
        // The phone lies out of reach, so the screen has to stay on by itself.
        .onChange(of:session.since != nil,initial:true) { _, running in
            UIApplication.shared.isIdleTimerDisabled = running
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        #endif
    }
    #if os(iOS)
    // A full vibration, because a light tap can't be felt through the floor.
    func announce(_ index: Int?) {
        guard root == "Stretch" else { return }
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        if let index {
            let item = StretchSession.steps[index]
            UIAccessibility.post(notification:.announcement,argument:item.name + " " + item.side)
        } else {
            UIApplication.shared.isIdleTimerDisabled = false
            UIAccessibility.post(notification:.announcement,argument:"Stretching complete")
        }
    }
    #endif
    @ViewBuilder func hold(_ session: StretchSession, _ index: Int, _ now: Date, _ size: CGFloat) -> some View {
        let item = StretchSession.steps[index]
        let left = session.holdLeft(at:now)
        let paused = session.since == nil
        text("\(index+1) of \(StretchSession.steps.count) · " + clock(session.secondsLeft(at:now)) + " left",15,.regular,muted).monospacedDigit()
        Spacer(minLength:0)
        stretchDemo(item,paused).frame(width:size,height:size)
        VStack(spacing:6) {
            text(item.name,28,.medium).tracking(-0.4).lineLimit(1).minimumScaleFactor(0.6)
            text((item.side.isEmpty ? "" : item.side + " · ") + item.area,15,.regular,muted).multilineTextAlignment(.center)
        }.accessibilityElement(children:.combine)
        // Room for the longest cue, so the layout stays still between holds.
        text(item.cue,17).lineSpacing(3).multilineTextAlignment(.center).frame(maxWidth:.infinity,minHeight:96,alignment:.top)
        Spacer(minLength:0)
        VStack(spacing:8) {
            figure(clock(left),46).animation(spring,value:left)
            GeometryReader { g in
                ZStack(alignment:.leading) {
                    Capsule().fill(edge)
                    Capsule().fill(ink).frame(width:g.size.width*CGFloat(left)/CGFloat(StretchSession.hold)).animation(spring,value:left)
                }
            }.frame(height:4)
        }.accessibilityElement(children:.ignore).accessibilityLabel(clock(left) + " left in this stretch" + (paused ? ", paused" : ""))
        text(next(after:index),15,.regular,muted).lineLimit(1).minimumScaleFactor(0.7)
        HStack(spacing:8) {
            circle("backward.end","Previous stretch",size:56) { stretch?.back(at:Date()) }
            primary(paused ? "Continue" : "Pause") { withAnimation(spring) { stretch?.toggle(at:Date()) } }
            circle("forward.end","Next stretch",size:56) { stretch?.skip(at:Date()) }
        }
    }
    func stretchDemo(_ item: Stretch, _ paused: Bool) -> some View {
        Group {
            #if os(iOS)
            if reduceMotion { Still(id:item.id) }
            else { Motion(id:item.id,paused:paused).background(Still(id:item.id)) }
            #else
            Motion(id:item.id,paused:paused)
            #endif
        }.scaleEffect(x:item.side == "Left side" ? -1 : 1).accessibilityHidden(true)
    }
    func next(after index: Int) -> String {
        guard StretchSession.steps.indices.contains(index+1) else { return "Last stretch" }
        let item = StretchSession.steps[index+1]
        return "Next: " + item.name + (item.side.isEmpty ? "" : ", " + item.side.lowercased())
    }
    @ViewBuilder var stretched: some View {
        Spacer(minLength:0)
        symbol("checkmark",base,34).frame(width:88,height:88).background(ink).clipShape(Circle()).accessibilityHidden(true)
        VStack(spacing:6) {
            text("Stretching complete",28,.medium)
            text("Hips, legs and full body.",16,.regular,muted)
        }
        Spacer(minLength:0)
        primary("Done") { go("Train") }
    }
}
