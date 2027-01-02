// Run against the built iOS bundle so missing Xcode resources fail the check too.
import AVFoundation
import ImageIO

@main
struct MediaChecks {
    static func checkImage(_ url: URL, minimum: CGSize, square: Bool = true) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            fatalError("Cannot decode \(url.path)")
        }
        precondition(CGFloat(image.width) >= minimum.width && CGFloat(image.height) >= minimum.height,
                     "Insufficient detail in \(url.path)")
        precondition(!square || image.width == image.height, "Unexpected aspect ratio for \(url.path)")
    }

    static func main() async throws {
        let app = URL(fileURLWithPath: CommandLine.arguments[1])
        let guide = CGSize(width:1200, height:1200)
        for id in library.map({ $0.id }) + StretchSession.media {
            let poster = id + ".png"
            checkImage(app.appendingPathComponent(poster), minimum:guide)
            checkImage(app.appendingPathComponent("Thumbnails/" + poster), minimum:CGSize(width:192, height:192))
            for suffix in ["", "Light"] {
                let name = id + suffix + ".mp4"
                let asset = AVURLAsset(url:app.appendingPathComponent(name))
                let tracks = try await asset.loadTracks(withMediaType:.video)
                let audio = try await asset.loadTracks(withMediaType:.audio)
                precondition(tracks.count == 1 && audio.isEmpty, "Expected one silent video in \(name)")
                let size = try await tracks[0].load(.naturalSize)
                precondition(size.width >= guide.width && size.width == size.height, "Low-resolution video in \(name)")
                let duration = try await asset.load(.duration)
                precondition(abs(duration.seconds - 3) < 0.01, "Unexpected loop duration in \(name)")
            }
        }
        checkImage(app.appendingPathComponent("award.png"), minimum:CGSize(width:612,height:612))
        checkImage(app.appendingPathComponent("plate.png"), minimum:CGSize(width:1179,height:1179))
        checkImage(app.appendingPathComponent("cover.png"), minimum:CGSize(width:1200,height:1200), square:false)
        print("Verified bundled artwork, thumbnails and both video themes for \(library.count) exercises and \(StretchSession.media.count) stretches")
    }
}
