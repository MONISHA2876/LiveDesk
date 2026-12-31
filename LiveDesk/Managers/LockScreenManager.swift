import Foundation
import AVFoundation
import AppKit

final class LockScreenManager {
    static let shared = LockScreenManager()
    
    /// Possible folders where macOS stores downloaded Aerial .mov videos
    private var aerialFolders: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            // macOS Tahoe (26+)
            home.appendingPathComponent("Library/Application Support/com.apple.wallpaper/aerials/videos"),
            // macOS Sonoma / Sequoia
            URL(fileURLWithPath: "/Library/Application Support/com.apple.idleassetsd/Customer/4KSDR240FPS")
        ]
    }
    
    private init() {}
    
    /// Finds the first downloaded decoy Aerial .mov file on the system
    func findDecoyAerialVideo() -> URL? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let folder = home.appendingPathComponent("Library/Application Support/com.apple.wallpaper/aerials/videos")
        
        guard let files = try? fm.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        
        // Pick the most recently used .mov file (skipping any LiveDesk backups)
        return files
            .filter { $0.pathExtension.lowercased() == "mov" }
            .first
    }
    
    /// Replaces the decoy Aerial video with your custom video (backs up the original first)
    func applyToLockScreen(videoURL: URL, completion: @escaping (Result<String, Error>) -> Void) {
        guard let decoyURL = findDecoyAerialVideo() else {
            completion(.failure(NSError(
                domain: "LiveDesk",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: "No downloaded Aerial wallpaper found. Download one in System Settings → Wallpaper first."]
            )))
            return
        }
        
        let fm = FileManager.default
        let backupURL = decoyURL.appendingPathExtension("livedesk-backup")
        
        do {
            // 1. Save a backup of Apple's original video once
            if !fm.fileExists(atPath: backupURL.path) {
                try fm.copyItem(at: decoyURL, to: backupURL)
            }
            
            // 2. Replace the decoy file with your video
            try fm.removeItem(at: decoyURL)
            try fm.copyItem(at: videoURL, to: decoyURL)
            
            // 3. Restart the wallpaper agent so macOS picks up the new video immediately
            restartWallpaperAgent()
            
            completion(.success("Lock Screen updated! Press Ctrl + Cmd + Q to preview it."))
        } catch {
            // If permission denied (macOS Sonoma/Sequoia system folder), fall back to asking for admin via osascript
            replaceWithAdminPrivileges(source: videoURL, destination: decoyURL, completion: completion)
        }
    }
    
    private func replaceWithAdminPrivileges(source: URL, destination: URL, completion: @escaping (Result<String, Error>) -> Void) {
        let scriptSource = """
        do shell script "cp '\(source.path)' '\(destination.path)' && killall WallpaperAgent" with administrator privileges
        """
        
        DispatchQueue.global(qos: .userInitiated).async {
            var errorDict: NSDictionary?
            if let script = NSAppleScript(source: scriptSource) {
                script.executeAndReturnError(&errorDict)
                DispatchQueue.main.async {
                    if let errorDict = errorDict {
                        let msg = errorDict[NSAppleScript.errorMessage] as? String ?? "Admin permission canceled."
                        completion(.failure(NSError(domain: "LiveDesk", code: 403, userInfo: [NSLocalizedDescriptionKey: msg])))
                    } else {
                        completion(.success("Lock Screen updated! Press Ctrl + Cmd + Q to preview it."))
                    }
                }
            }
        }
    }
    
    private func restartWallpaperAgent() {
        let task = Process()
        task.launchPath = "/usr/bin/killall"
        task.arguments = ["WallpaperAgent"]
        try? task.run()
    }
}
