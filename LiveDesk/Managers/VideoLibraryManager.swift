import Foundation
import SwiftUI
import Combine

struct WallpaperItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let url: URL
    let fileSize: String
}

final class VideoLibraryManager: ObservableObject {
    static let shared = VideoLibraryManager()
    
    @Published var items: [WallpaperItem] = []
    
    /// Dedicated folder: ~/Library/Application Support/LiveDesk/Wallpapers/
    let storageFolderURL: URL
    
    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        storageFolderURL = appSupport
            .appendingPathComponent("LiveDesk", isDirectory: true)
            .appendingPathComponent("Wallpapers", isDirectory: true)
        
        createFolderIfNeeded()
        loadWallpapers()
    }
    
    private func createFolderIfNeeded() {
        do {
            try FileManager.default.createDirectory(at: storageFolderURL, withIntermediateDirectories: true)
        } catch {
            print("Failed to create storage folder: \(error.localizedDescription)")
        }
    }
    
    /// Copies an imported video into the LiveDesk storage folder and refreshes the Library
    func saveVideo(from sourceURL: URL) -> URL? {
        createFolderIfNeeded()
        
        let accessing = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessing { sourceURL.stopAccessingSecurityScopedResource() }
        }
        
        let fileName = sourceURL.lastPathComponent
        var destinationURL = storageFolderURL.appendingPathComponent(fileName)
        
        // Avoid overwriting if a file with the same name already exists
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            let baseName = sourceURL.deletingPathExtension().lastPathComponent
            let ext = sourceURL.pathExtension
            let timestamp = Int(Date().timeIntervalSince1970)
            destinationURL = storageFolderURL.appendingPathComponent("\(baseName)_\(timestamp).\(ext)")
        }
        
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            DispatchQueue.main.async {
                self.loadWallpapers()
            }
            return destinationURL
        } catch {
            print("Failed to copy video to library: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Scans the storage folder and updates the published Library items
    func loadWallpapers() {
        do {
            let fileURLs = try FileManager.default.contentsOfDirectory(
                at: storageFolderURL,
                includingPropertiesForKeys: [.fileSizeKey],
                options: [.skipsHiddenFiles]
            )
            
            let videoURLs = fileURLs.filter { url in
                let ext = url.pathExtension.lowercased()
                return ext == "mp4" || ext == "mov"
            }
            
            self.items = videoURLs.map { url in
                let sizeBytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                let sizeString = ByteCountFormatter.string(fromByteCount: Int64(sizeBytes), countStyle: .file)
                return WallpaperItem(
                    name: url.deletingPathExtension().lastPathComponent,
                    url: url,
                    fileSize: sizeString
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        } catch {
            print("Failed to load wallpapers: \(error.localizedDescription)")
        }
    }
    
    /// Deletes a video from storage and refreshes the list
    func deleteVideo(_ item: WallpaperItem) {
        do {
            try FileManager.default.removeItem(at: item.url)
            loadWallpapers()
        } catch {
            print("Failed to delete video: \(error.localizedDescription)")
        }
    }
}
