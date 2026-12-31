import SwiftUI
import AppKit

struct HomeView: View {
    @ObservedObject private var wallpaperManager = WallpaperWindowManager.shared
    @ObservedObject private var library = VideoLibraryManager.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Dashboard")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                    Text("Control your active live desktop wallpaper.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                // Active Wallpaper Card
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(wallpaperManager.activeWallpaperURL != nil ? Color.green.opacity(0.18) : Color.white.opacity(0.08))
                                .frame(width: 44, height: 44)
                            Image(systemName: wallpaperManager.activeWallpaperURL != nil ? "sparkles.tv.fill" : "desktopcomputer")
                                .font(.title3)
                                .foregroundStyle(wallpaperManager.activeWallpaperURL != nil ? .green : .secondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 3) {
                            Text(wallpaperManager.activeWallpaperURL?.lastPathComponent ?? "No Active Wallpaper")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            
                            Text(wallpaperManager.activeWallpaperURL != nil ? (wallpaperManager.isPlaying ? "Playing on Desktop" : "Paused") : "Pick a video from Library or Import Video to start.")
                                .font(.caption)
                                .foregroundStyle(wallpaperManager.activeWallpaperURL != nil ? .green : .secondary)
                        }
                        
                        Spacer()
                    }
                    
                    if wallpaperManager.activeWallpaperURL != nil {
                        Divider()
                            .overlay(Color.white.opacity(0.08))
                        
                        HStack(spacing: 12) {
                            Button(action: {
                                wallpaperManager.togglePlayPause()
                            }) {
                                Label(
                                    wallpaperManager.isPlaying ? "Pause" : "Play",
                                    systemImage: wallpaperManager.isPlaying ? "pause.fill" : "play.fill"
                                )
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                            
                            Button(action: {
                                wallpaperManager.toggleMute()
                            }) {
                                Label(
                                    wallpaperManager.isMuted ? "Unmute" : "Mute",
                                    systemImage: wallpaperManager.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
                                )
                            }
                            .buttonStyle(.bordered)
                            
                            Spacer()
                            
                            Button(role: .destructive, action: {
                                wallpaperManager.stopWallpaper()
                            }) {
                                Label("Stop", systemImage: "stop.fill")
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)
                        }
                    }
                }
                .padding(20)
                .background(Color(red: 0.09, green: 0.11, blue: 0.17))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
                
                // Quick Stats Row
                HStack(spacing: 16) {
                    statCard(
                        icon: "photo.on.rectangle.angled",
                        title: "Saved Videos",
                        value: "\(library.items.count)"
                    )
                    statCard(
                        icon: "display",
                        title: "Displays",
                        value: "\(NSScreen.screens.count)"
                    )
                    statCard(
                        icon: wallpaperManager.isMuted ? "speaker.slash" : "speaker.wave.2",
                        title: "Audio",
                        value: wallpaperManager.isMuted ? "Muted" : "On"
                    )
                }
            }
            .padding(32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear {
            library.loadWallpapers()
        }
    }
    
    private func statCard(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
            }
            Spacer()
        }
        .padding(16)
        .background(Color(red: 0.09, green: 0.11, blue: 0.17))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    HomeView()
        .background(Color(red: 0.06, green: 0.07, blue: 0.12))
}
