import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct RelaxModeView: View {
    @ObservedObject private var wallpaperManager = WallpaperWindowManager.shared
    @State private var selectedImage: NSImage?
    @State private var selectedImageName: String?
    @State private var isPickerPresented = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            VStack(alignment: .leading, spacing: 6) {
                Text("Relax Mode")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                Text("Pause the live video and switch to a calm static image to save battery and reduce distractions.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            // Main Toggle Card
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(wallpaperManager.isRelaxMode ? "Relax Mode is Active" : "Relax Mode is Off")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(wallpaperManager.isRelaxMode ? "Live video paused. Showing static background." : "Live video is playing normally on desktop.")
                            .font(.caption)
                            .foregroundStyle(wallpaperManager.isRelaxMode ? .green : .secondary)
                    }
                    
                    Spacer()
                    
                    Toggle("", isOn: Binding(
                        get: { wallpaperManager.isRelaxMode },
                        set: { newValue in
                            wallpaperManager.setRelaxMode(newValue, fallbackImage: selectedImage)
                        }
                    ))
                    .toggleStyle(.switch)
                    .labelsHidden()
                }
                
                Divider()
                    .overlay(Color.white.opacity(0.08))
                
                // Static Photo Selection
                VStack(alignment: .leading, spacing: 12) {
                    Text("Background Photo (Optional)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.white)
                    
                    if let image = selectedImage {
                        ZStack(alignment: .topTrailing) {
                            Image(nsImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 180)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            
                            Button(action: {
                                selectedImage = nil
                                selectedImageName = nil
                                if wallpaperManager.isRelaxMode {
                                    wallpaperManager.setRelaxMode(true, fallbackImage: nil)
                                }
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.white, .black.opacity(0.6))
                                    .padding(8)
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        Text("No photo selected — Relax Mode will show your Mac's default static wallpaper.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Button(action: {
                        isPickerPresented = true
                    }) {
                        Label(selectedImage == nil ? "Choose Photo" : "Change Photo", systemImage: "photo")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(24)
            .background(Color(red: 0.09, green: 0.11, blue: 0.17))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .fileImporter(
            isPresented: $isPickerPresented,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            guard case .success(let urls) = result, let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            
            if let image = NSImage(contentsOf: url) {
                selectedImage = image
                selectedImageName = url.lastPathComponent
                if wallpaperManager.isRelaxMode {
                    wallpaperManager.setRelaxMode(true, fallbackImage: image)
                }
            }
        }
    }
}

#Preview {
    RelaxModeView()
        .background(Color(red: 0.06, green: 0.07, blue: 0.12))
}
