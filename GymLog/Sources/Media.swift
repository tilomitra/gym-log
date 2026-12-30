import SwiftUI
import Foundation
#if os(iOS)
import UIKit
import AVFoundation
import CoreImage.CIFilterBuiltins

// These are standalone bundle PNGs. Resolve them before the first SwiftUI frame.
func artwork(_ name: String) -> Image {
    let image = UIImage(named:name).map { Image(uiImage:$0) } ?? Image(name)
    return image.resizable().interpolation(.high)
}

// The looper owns its queue for the lifetime of a single exercise.
final class LoopView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    let player = AVQueuePlayer()
    var looper: AVPlayerLooper?
    var asset = ""
    func update(_ id: String, paused: Bool) {
        guard let url = Bundle.main.url(forResource:id,withExtension:"mp4") else { return }
        if id != asset {
            looper?.disableLooping()
            player.removeAllItems()
            asset = id
            let video = layer as! AVPlayerLayer
            video.videoGravity = .resizeAspect
            video.player = player
            player.isMuted = true
            load(AVURLAsset(url:url),light:id.hasSuffix("Light"))
        }
        if paused { player.pause() } else { player.play() }
    }
    // The loops are encoded on a gray backdrop. Shift it to the app's background so no box shows.
    // This works on encoded values, so it must skip Core Image's linear working space.
    private static let context = CIContext(options:[.workingColorSpace:NSNull()])
    private func load(_ video: AVURLAsset, light: Bool) {
        let name = asset
        let context = Self.context
        Task { @MainActor [weak self] in
            let composition = try? await AVVideoComposition.videoComposition(with:video) { request in
                let filter = CIFilter.colorMatrix()
                filter.inputImage = request.sourceImage
                if light {
                    // 0xF0F1F3 to white, with a small margin for compression noise.
                    filter.rVector = CIVector(x:1.075,y:0,z:0,w:0)
                    filter.gVector = CIVector(x:0,y:1.07,z:0,w:0)
                    filter.bVector = CIVector(x:0,y:0,z:1.062,w:0)
                } else {
                    // 0x23252B to 0x0F0F0F.
                    filter.biasVector = CIVector(x:-0.0784,y:-0.0863,z:-0.1098,w:0)
                }
                request.finish(with:(filter.outputImage ?? request.sourceImage).cropped(to:request.sourceImage.extent),context:context)
            }
            guard let self, self.asset == name else { return }
            let item = AVPlayerItem(asset:video)
            item.videoComposition = composition
            self.looper = AVPlayerLooper(player:self.player,templateItem:item)
        }
    }
}

struct Motion: UIViewRepresentable {
    let id: String
    let paused: Bool
    @Environment(\.colorScheme) var theme
    @Environment(\.scenePhase) private var phase
    func makeUIView(context: Context) -> LoopView { LoopView() }
    func updateUIView(_ uiView: LoopView, context: Context) {
        uiView.update(id + (theme == .light ? "Light" : ""),paused:paused || phase != .active)
    }
    static func dismantleUIView(_ uiView: LoopView, coordinator: ()) { uiView.player.pause() }
}
#endif

struct Still: View {
    let id: String
    // Avoid decoding every full guide when scrolling the library.
    var thumbnail = false
    var body: some View {
        #if os(iOS)
        artwork(thumbnail ? "Thumbnails/" + id : id).scaledToFit()
        #else
        Sketch(id:id,phase:0.4)
        #endif
    }
}
#if !os(iOS)
struct Motion: View {
    let id:String
    let paused:Bool
    var body: some View {
        TimelineView(.animation(minimumInterval:0.08,paused:paused)) { context in
            Sketch(id:id,phase:0.5-0.5*cos(context.date.timeIntervalSince1970*2.094395))
        }
    }
}
// The preview has no AVFoundation. Draw projected keyframes of the same rig.
struct Sketch: View {
    let id: String
    let phase: Double
    struct Piece {
        var paint: Int
        var polygons: [[CGPoint]]
    }
    let colors = [
        Color(white:0.20), Color(white:0.13), Color(red:0.26,green:0.29,blue:0.36),
        Color(white:0.62), Color(white:0.36), Color(white:0.24),
        Color(red:0.24,green:0.30,blue:0.4), Color(red:0.86,green:0.1,blue:0.14),
        Color(white:0.68), Color.red
    ]
    func layers(_ size:CGFloat) -> [Piece] {
        let frame = max(0,min(10,Int((phase*10).rounded())))
        guard let data = Data(base64Encoded:Poses.encoded(id,frame:frame)) else { return [] }
        let scale = size/250
        var pieces:[Piece] = []
        var i = 0
        while i+2 <= data.count {
            let paint = Int(data[i])
            let count = Int(data[i+1])
            i += 2
            var points:[CGPoint] = []
            for _ in 0..<count {
                points.append(CGPoint(x:CGFloat(data[i])*scale,y:CGFloat(data[i+1])*scale))
                i += 2
            }
            if pieces.last?.paint == paint {
                let end = pieces.count-1
                pieces[end].polygons.append(points)
            } else {
                pieces.append(Piece(paint:paint,polygons:[points]))
            }
        }
        return pieces
    }
    var body: some View {
        GeometryReader { g in
            let parts = layers(g.size.width)
            ZStack {
                Color.clear
                ForEach(parts.indices,id:\.self) { i in
                    Path { p in
                        for vertices in parts[i].polygons {
                            p.move(to:vertices[0])
                            for point in vertices.dropFirst() { p.addLine(to:point) }
                            p.closeSubpath()
                        }
                    }.fill(colors[parts[i].paint])
                }
            }.frame(width:g.size.width,height:g.size.width).clipped()
        }
    }
}
#endif
