import SwiftUI
import AVFoundation
import AppKit

struct LibraryView: View {
    @ObservedObject private var library = VideoLibraryManager.shared
    
    private let columns = [
        GridItem(.adaptive(minimum: 220, maximum: 280), spacing: 20)
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Library")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                    Text("\(library.items.count) saved wallpaper\(library.items.count == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Button(action: {
                    NSWorkspace.shared.open(library.storageFolderURL)
                }) {
                    Label("Open Storage Folder", systemImage: "folder")
                }
                .buttonStyle(.bordered)
            }
            
            // Empty State or Grid
            if library.items.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text("No wallpapers yet")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                    Text("Go to Import Video to add your first MP4 or MOV wallpaper.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(library.items) { item in
                            WallpaperCardView(item: item) {
                                // Stop the wallpaper first if the user deletes the currently active video
                                if WallpaperWindowManager.shared.activeWallpaperURL == item.url {
                                    WallpaperWindowManager.shared.stopWallpaper()
                                }
                                library.deleteVideo(item)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear {
            library.loadWallpapers()
        }
    }
}

struct WallpaperCardView: View {
    let item: WallpaperItem
    let onDelete: () -> Void
    
    @ObservedObject private var wallpaperManager = WallpaperWindowManager.shared
    @State private var thumbnail: NSImage?
    
    private var isActive: Bool {
        wallpaperManager.activeWallpaperURL == item.url
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.black.opacity(0.4))
                
                if let thumbnail = thumbnail {
                    Image(nsImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 130)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    Image(systemName: "film")
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 130)
            .clipped()
            
            // Title & Actions
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(item.fileSize)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Button(action: {
                    if isActive {
                        wallpaperManager.stopWallpaper()
                    } else {
                        wallpaperManager.setWallpaper(url: item.url)
                    }
                }) {
                    Text(isActive ? "Stop" : "Set")
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                .buttonStyle(.borderedProminent)
                .tint(isActive ? .red : .blue)
                .controlSize(.small)
                
                Button(action: {
                    LockScreenManager.shared.prepareAndApplyAsLockScreen(
                        sourceURL: item.url,
                        onStatus: { status in
                            print(status)
                        },
                        completion: { result in
                            switch result {
                            case .success:
                                print("Lock Screen updated! Press Ctrl + Cmd + Q to preview.")
                            case .failure(let error):
                                print("Lock Screen error: \(error.localizedDescription)")
                            }
                        }
                    )
                }) {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Set as Lock Screen Video")
                
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundStyle(.red.opacity(0.85))
                }
                .buttonStyle(.plain)
                .help("Delete from Library")
            }
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.11, blue: 0.17))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .task(id: item.url) {
            await generateThumbnail()
        }
    }
    
    private func generateThumbnail() async {
        let asset = AVURLAsset(url: item.url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let time = CMTime(seconds: 1.0, preferredTimescale: 600)
        
        if let cgImage = try? await generator.image(at: time).image {
            thumbnail = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }
    }
}

#Preview {
    LibraryView()
        .background(Color(red: 0.06, green: 0.07, blue: 0.12))
}
