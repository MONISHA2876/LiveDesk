import SwiftUI
import UniformTypeIdentifiers
import AVKit

struct ImportVideoView: View {
    @ObservedObject private var previewManager = PreviewPlayerManager.shared
    @State private var isImporterPresented = false
    @State private var isTargeted = false
    @State private var errorMessage: String?
    
    // Loading state & live progress message
    @State private var isProcessing = false
    @State private var statusMessage = ""
    
    private let supportedTypes: [UTType] = [.mpeg4Movie, .quickTimeMovie]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            VStack(alignment: .leading, spacing: 6) {
                Text("Import a video")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                Text("Drag and drop an MP4 or MOV file to convert and sync it as your native macOS wallpaper & Lock Screen.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            // Main Area: Loading -> Preview -> Drop Zone
            if isProcessing {
                loadingSection
            } else if let player = previewManager.player, let url = previewManager.currentURL {
                videoPreviewSection(player: player, url: url)
            } else {
                dropZoneSection
            }
            
            // Error banner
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
            
            // Quick Info Cards
            HStack(spacing: 16) {
                infoCard(icon: "film", title: "Output Format", value: "HEVC .MOV")
                infoCard(icon: "lock.fill", title: "Lock Screen", value: "Native Aerial")
                infoCard(icon: "bolt.slash", title: "Background App", value: "Not Required")
            }
            
            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: supportedTypes,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                loadVideo(from: url)
            case .failure(let error):
                errorMessage = "Could not import file: \(error.localizedDescription)"
            }
        }
        .onDisappear {
            previewManager.stop()
        }
    }
    
    // MARK: - Loading Animation View
    private var loadingSection: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.09, green: 0.11, blue: 0.17))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.blue.opacity(0.4), lineWidth: 1.5)
                )
            
            VStack(spacing: 16) {
                ProgressView()
                    .controlSize(.large)
                    .scaleEffect(1.2)
                    .tint(.blue)
                
                Text(statusMessage.isEmpty ? "Preparing video..." : statusMessage)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .animation(.easeInOut(duration: 0.2), value: statusMessage)
                
                Text("Please keep this window open — converting & matching macOS Aerial format.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .frame(height: 290)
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
                    Text("Installed natively for Lock Screen & ready for Desktop")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                
                Spacer()
                
                Button("Change Video") {
                    isImporterPresented = true
                }
                .buttonStyle(.bordered)
                
                Button(action: {
                    previewManager.stop()
                    WallpaperWindowManager.shared.setWallpaper(url: url)
                }) {
                    Label("Set on Desktop", systemImage: "sparkles")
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
        previewManager.stop()
        isProcessing = true
        statusMessage = "Loading video into LiveDesk library..."
        
        // Step 1: Save to LiveDesk library first
        VideoLibraryManager.shared.saveAsMOV(from: url) { savedURL in
            guard let finalURL = savedURL else {
                isProcessing = false
                errorMessage = "Failed to load video into library."
                return
            }
            
            // Step 2: Convert to Apple Aerial spec, pad byte size, and swap onto Lock Screen
            LockScreenManager.shared.prepareAndApplyAsLockScreen(
                sourceURL: finalURL,
                onStatus: { message in
                    statusMessage = message
                },
                completion: { result in
                    isProcessing = false
                    switch result {
                    case .success(let readyURL):
                        previewManager.loadAndPlay(url: readyURL)
                    case .failure(let error):
                        errorMessage = error.localizedDescription
                        // Still show preview so user can use it on desktop
                        previewManager.loadAndPlay(url: finalURL)
                    }
                }
            )
        }
    }
}

#Preview {
    ImportVideoView()
        .background(Color(red: 0.06, green: 0.07, blue: 0.12))
}
