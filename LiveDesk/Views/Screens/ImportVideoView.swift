import SwiftUI
import UniformTypeIdentifiers
import AVKit

struct ImportVideoView: View {
    @State private var selectedVideoURL: URL?
    @State private var player: AVPlayer?
    @State private var isImporterPresented = false
    @State private var isTargeted = false
    @State private var errorMessage: String?
    @State private var loopObserver: NSObjectProtocol?
    
    private let supportedTypes: [UTType] = [.mpeg4Movie, .quickTimeMovie]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            VStack(alignment: .leading, spacing: 6) {
                Text("Import a video")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                Text("Drag and drop an MP4 or MOV file, or browse from your Mac.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            // Main Drop Zone / Video Preview Area
            if let player = player, let url = selectedVideoURL {
                videoPreviewSection(player: player, url: url)
            } else {
                dropZoneSection
            }
            
            // Error banner if user drops an unsupported file
            if let errorMessage = errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.yellow.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            // Quick Info Cards (matches Figma side panel concept)
            HStack(spacing: 16) {
                infoCard(icon: "film", title: "Formats", value: "MP4, MOV")
                infoCard(icon: "display", title: "Recommended", value: "1080p or 4K")
                infoCard(icon: "arrow.triangle.2.circlepath", title: "Playback", value: "Seamless Loop")
            }
            
            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: supportedTypes,
            allowsMultipleSelection: false
        ){ result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                loadVideo(from: url)
            case .failure(let error):
                errorMessage = "Could not import file: \(error.localizedDescription)"
            }
        
        }
        .onDisappear {
            cleanupPlayer()
        }
    }
    
    // MARK: - Drop Zone
    private var dropZoneSection: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(isTargeted ? Color.blue.opacity(0.12) : Color(red: 0.09, green: 0.11, blue: 0.17))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            isTargeted ? Color.blue : Color.white.opacity(0.18),
                            style: StrokeStyle(lineWidth: 2, dash: [8, 6])
                        )
                )
            
            VStack(spacing: 14) {
                Image(systemName: isTargeted ? "arrow.down.circle.fill" : "film.stack")
                    .font(.system(size: 44))
                    .foregroundStyle(isTargeted ? .blue : .white.opacity(0.75))
                
                Text(isTargeted ? "Release to import video" : "Drop a video here")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                
                Text("Supports .mp4 and .mov files")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Button(action: { isImporterPresented = true }) {
                    Label("Browse Files", systemImage: "folder.badge.plus")
                        .padding(.horizontal, 10)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 4)
            }
        }
        .frame(height: 290)
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers: providers)
        }
    }
    
    // MARK: - Video Preview
    private func videoPreviewSection(player: AVPlayer, url: URL) -> some View {
        VStack(spacing: 16) {
            VideoPlayer(player: player)
                .frame(height: 290)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(url.lastPathComponent)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text("Ready to set as live wallpaper")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                
                Spacer()
                
                Button("Change Video") {
                    isImporterPresented = true
                }
                .buttonStyle(.bordered)
                
                Button(action: {
                    // Next piece: wire this to WallpaperWindowManager!
                    print("Set as wallpaper clicked for: \(url.path)")
                }) {
                    Label("Set as Wallpaper", systemImage: "sparkles")
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
            }
        }
    }
    
    // MARK: - Small Info Card
    private func infoCard(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
            }
            Spacer()
        }
        .padding(14)
        .background(Color(red: 0.09, green: 0.11, blue: 0.17))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Logic
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            
            DispatchQueue.main.async {
                let ext = url.pathExtension.lowercased()
                guard ext == "mp4" || ext == "mov" else {
                    errorMessage = "Unsupported file type (.\(ext)). Please choose an .mp4 or .mov video."
                    return
                }
                loadVideo(from: url)
            }
        }
        return true
    }
    
    private func loadVideo(from url: URL) {
        errorMessage = nil
        cleanupPlayer()
        
        let finalURL = VideoLibraryManager.shared.saveVideo(from: url) ?? url
        selectedVideoURL = finalURL
        
        let newPlayer = AVPlayer(url: finalURL)
        player = newPlayer
        newPlayer.play()
        
        loopObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: newPlayer.currentItem,
            queue: .main
        ) { _ in
            newPlayer.seek(to: .zero)
            newPlayer.play()
        }
    }

    private func cleanupPlayer() {
        player?.pause()
        if let observer = loopObserver {
            NotificationCenter.default.removeObserver(observer)
            loopObserver = nil
        }
    }
}

#Preview {
    ImportVideoView()
        .background(Color(red: 0.06, green: 0.07, blue: 0.12))
}
