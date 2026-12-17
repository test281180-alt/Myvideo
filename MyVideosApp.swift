import SwiftUI
import AVKit

@main
struct MyVideosApp: App {
    init() {
        // Play sound even if the iPad is muted for notifications
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }
    var body: some Scene {
        WindowGroup { LibraryView() }
    }
}

struct LibraryView: View {
    @State private var videos: [URL] = []
    @Environment(\.scenePhase) private var scenePhase

    private let columns = [GridItem(.adaptive(minimum: 300), spacing: 20)]

    var body: some View {
        NavigationStack {
            ScrollView {
                if videos.isEmpty {
                    Text("Ask a grown-up to add videos.")
                        .font(.title)
                        .padding(60)
                }
                LazyVGrid(columns: columns, spacing: 28) {
                    ForEach(videos, id: \.self) { url in
                        NavigationLink(value: url) { VideoCard(url: url) }
                            .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("My Videos")
            .navigationDestination(for: URL.self) { PlayerView(url: $0) }
        }
        .onAppear(perform: load)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { load() }
        }
    }

    // Finds videos in the app's own folder, including subfolders
    private func load() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let files = FileManager.default.enumerator(at: docs, includingPropertiesForKeys: nil)?
            .allObjects as? [URL] ?? []
        videos = files
            .filter { ["mp4", "m4v", "mov"].contains($0.pathExtension.lowercased()) }
            .sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }
}

struct VideoCard: View {
    let url: URL
    @State private var thumbnail: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Color.gray.opacity(0.2)
                .aspectRatio(16 / 9, contentMode: .fit)
                .overlay {
                    if let thumbnail {
                        Image(uiImage: thumbnail).resizable().scaledToFill()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18))
            Text(url.deletingPathExtension().lastPathComponent)
                .font(.title3.weight(.semibold))
                .lineLimit(2)
        }
        .task {
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 640, height: 360)
            let time = CMTime(seconds: 5, preferredTimescale: 600)
            if let result = try? await generator.image(at: time) {
                thumbnail = UIImage(cgImage: result.image)
            }
        }
    }
}

struct PlayerView: View {
    let url: URL
    @State private var player = AVPlayer()

    var body: some View {
        VideoPlayer(player: player)
            .ignoresSafeArea(edges: .bottom)
            .onAppear {
                player.replaceCurrentItem(with: AVPlayerItem(url: url))
                player.play()
            }
            .onDisappear { player.pause() }
    }
}
