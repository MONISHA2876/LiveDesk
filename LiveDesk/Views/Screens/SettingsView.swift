import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject private var wallpaperManager = WallpaperWindowManager.shared
    @ObservedObject private var library = VideoLibraryManager.shared
    
    @AppStorage("muteByDefault") private var muteByDefault: Bool = true
    @AppStorage("autoConvertToMOV") private var autoConvertToMOV: Bool = true
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Settings")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                    Text("Manage LiveDesk playback and storage preferences.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                // Playback Card
                VStack(alignment: .leading, spacing: 16) {
                    Text("Playback")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    Toggle(isOn: $muteByDefault) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mute wallpaper by default")
                                .foregroundStyle(.white)
                            Text("Keeps desktop videos silent until you unmute them.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    .onChange(of: muteByDefault) { _, newValue in
                        if wallpaperManager.isMuted != newValue {
                            wallpaperManager.toggleMute()
                        }
                    }
                    
                    Divider()
                        .overlay(Color.white.opacity(0.08))
                    
                    Toggle(isOn: $autoConvertToMOV) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Auto-convert MP4 to MOV on import")
                                .foregroundStyle(.white)
                            Text("Saves imported videos in QuickTime .mov format.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                }
                .padding(20)
                .background(Color(red: 0.09, green: 0.11, blue: 0.17))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // Storage Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Storage")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Library Location")
                                .foregroundStyle(.white)
                            Text(library.storageFolderURL.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            NSWorkspace.shared.open(library.storageFolderURL)
                        }) {
                            Label("Open Folder", systemImage: "folder")
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(20)
                .background(Color(red: 0.09, green: 0.11, blue: 0.17))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // About Card
                VStack(alignment: .leading, spacing: 6) {
                    Text("LiveDesk")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Version 1.0 • Live desktop wallpapers for macOS")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(red: 0.09, green: 0.11, blue: 0.17))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#Preview {
    SettingsView()
        .background(Color(red: 0.06, green: 0.07, blue: 0.12))
}
