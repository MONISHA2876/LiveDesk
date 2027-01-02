import Foundation
import AVFoundation

final class LockScreenManager {
    static let shared = LockScreenManager()
    
    private var aerialFolder: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/com.apple.wallpaper/aerials/videos")
    }
    
    private init() {}
    
    private var ffmpegPath: String? {
        let candidates = ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"]
        return candidates.first { FileManager.default.fileExists(atPath: $0) }
    }
    
    private var ffprobePath: String? {
        let candidates = ["/opt/homebrew/bin/ffprobe", "/usr/local/bin/ffprobe"]
        return candidates.first { FileManager.default.fileExists(atPath: $0) }
    }
    
    private struct VideoSpec {
        var width: Int = 1920
        var height: Int = 1080
        var pixFmt: String = "yuv420p10le"
        var fps: String = "30"
    }
    
    /// Finds all downloaded Apple Aerial .mov files
    func findAllDecoyAerialVideos() -> [URL] {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: aerialFolder, includingPropertiesForKeys: nil) else {
            return []
        }
        return files.filter { $0.pathExtension.lowercased() == "mov" }
    }
    
    /// Full pipeline: Inspect backup -> Encode matching spec -> Pad byte size -> Permissions + Lock -> Refresh
    func prepareAndApplyAsLockScreen(
        sourceURL: URL,
        onStatus: @escaping (String) -> Void,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let updateStatus: (String) -> Void = { text in
            DispatchQueue.main.async { onStatus(text) }
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            let fm = FileManager.default
            
            // Step 1: Locate Aerial slots first so we can read Apple's exact spec
            updateStatus("Locating macOS Aerial wallpaper slots...")
            let targets = self.findAllDecoyAerialVideos()
            guard !targets.isEmpty else {
                DispatchQueue.main.async {
                    completion(.failure(NSError(
                        domain: "LiveDesk",
                        code: 404,
                        userInfo: [NSLocalizedDescriptionKey: "No downloaded Aerial .mov found in ~/Library/Application Support/com.apple.wallpaper/aerials/videos."]
                    )))
                }
                return
            }
            
            do {
                // Step 2: Ensure backups exist before reading specs or overwriting
                updateStatus("Inspecting original Apple Aerial video spec...")
                for target in targets {
                    let backupURL = target.appendingPathExtension("livedesk-backup")
                    if !fm.fileExists(atPath: backupURL.path) {
                        try fm.copyItem(at: target, to: backupURL)
                    }
                }
                
                // Step 3: Encode & swap each target matching its own original backup spec
                for target in targets {
                    let backupURL = target.appendingPathExtension("livedesk-backup")
                    let spec = self.readVideoSpec(from: backupURL)
                    
                    updateStatus("Encoding 10-bit HEVC (\(spec.width)x\(spec.height), \(spec.pixFmt))...")
                    
                    let tempMovURL = fm.temporaryDirectory
                        .appendingPathComponent("livedesk_aerial_\(target.deletingPathExtension().lastPathComponent).mov")
                    if fm.fileExists(atPath: tempMovURL.path) {
                        try? fm.removeItem(at: tempMovURL)
                    }
                    
                    let conversionSuccess: Bool
                    if let ffmpeg = self.ffmpegPath {
                        conversionSuccess = self.runFFmpegConversion(
                            ffmpeg: ffmpeg,
                            input: sourceURL,
                            output: tempMovURL,
                            spec: spec
                        )
                    } else {
                        conversionSuccess = self.runNativeHEVCConversion(input: sourceURL, output: tempMovURL)
                    }
                    
                    guard conversionSuccess, fm.fileExists(atPath: tempMovURL.path) else {
                        throw NSError(
                            domain: "LiveDesk",
                            code: 500,
                            userInfo: [NSLocalizedDescriptionKey: "Failed to encode video to matching HEVC .mov. Verify ffmpeg is installed via Homebrew."]
                        )
                    }
                    
                    // Match exact byte size from Apple's original backup
                    updateStatus("Matching Apple Aerial byte size & permissions...")
                    let origAttrs = try fm.attributesOfItem(atPath: backupURL.path)
                    let targetSize = (origAttrs[.size] as? Int64) ?? 0
                    if targetSize > 0 {
                        self.padFileToExactSize(fileURL: tempMovURL, targetSize: targetSize)
                    }
                    
                    // Unlock, replace, set chmod 600 to match backup, and re-lock
                    self.runCommand("/usr/bin/chflags", args: ["nouchg", target.path])
                    try fm.removeItem(at: target)
                    try fm.copyItem(at: tempMovURL, to: target)
                    try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: target.path)
                    self.runCommand("/usr/bin/chflags", args: ["uchg", target.path])
                    
                    try? fm.removeItem(at: tempMovURL)
                }
                
                // Step 4: Restart macOS wallpaper & asset daemons
                updateStatus("Refreshing macOS WallpaperAgent...")
                self.runCommand("/usr/bin/killall", args: ["WallpaperAgent"])
                self.runCommand("/usr/bin/killall", args: ["idleassetsd"])
                
                updateStatus("Done! Ready on Lock Screen & Desktop.")
                
                DispatchQueue.main.async {
                    completion(.success(sourceURL))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
    
    // MARK: - ffprobe Spec Reader
    private func readVideoSpec(from url: URL) -> VideoSpec {
        var spec = VideoSpec()
        guard let ffprobe = ffprobePath else { return spec }
        
        let task = Process()
        let pipe = Pipe()
        task.launchPath = ffprobe
        task.arguments = [
            "-v", "error",
            "-select_streams", "v:0",
            "-show_entries", "stream=pix_fmt,width,height,r_frame_rate",
            "-of", "default=noprint_wrappers=1",
            url.path
        ]
        task.standardOutput = pipe
        
        do {
            try task.run()
            task.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: data, encoding: .utf8) else { return spec }
            
            for line in output.split(separator: "\n") {
                let parts = line.split(separator: "=", maxSplits: 1)
                guard parts.count == 2 else { continue }
                let key = parts[0].trimmingCharacters(in: .whitespaces)
                let val = parts[1].trimmingCharacters(in: .whitespaces)
                
                switch key {
                case "width":
                    if let w = Int(val) { spec.width = w }
                case "height":
                    if let h = Int(val) { spec.height = h }
                case "pix_fmt":
                    if !val.isEmpty { spec.pixFmt = val }
                case "r_frame_rate":
                    if !val.isEmpty && val != "0/0" { spec.fps = val }
                default:
                    break
                }
            }
        } catch {
            return spec
        }
        
        return spec
    }
    
    // MARK: - Encoders
    private func runFFmpegConversion(ffmpeg: String, input: URL, output: URL, spec: VideoSpec) -> Bool {
        // Scale & crop cleanly to match Apple's exact Aerial dimensions
        let scaleFilter = "scale=\(spec.width):\(spec.height):force_original_aspect_ratio=increase,crop=\(spec.width):\(spec.height)"
        
        let args = [
            "-y",
            "-i", input.path,
            "-an", // Silent video (matches macOS Aerials)
            "-vf", scaleFilter,
            "-r", spec.fps,
            "-c:v", "libx265",
            "-preset", "fast",
            "-crf", "24",
            "-pix_fmt", spec.pixFmt, // Defaults to yuv420p10le or matches Apple's backup
            "-tag:v", "hvc1",
            "-x265-params", "no-open-gop=1:keyint=150:min-keyint=150:scenecut=0:colorprim=bt709:transfer=bt709:colormatrix=bt709",
            "-color_primaries", "bt709",
            "-color_trc", "bt709",
            "-colorspace", "bt709",
            "-movflags", "+faststart",
            output.path
        ]
        
        let task = Process()
        task.launchPath = ffmpeg
        task.arguments = args
        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus == 0
        } catch {
            return false
        }
    }
    
    private func runNativeHEVCConversion(input: URL, output: URL) -> Bool {
        let semaphore = DispatchSemaphore(value: 0)
        var success = false
        
        let asset = AVURLAsset(url: input)
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHEVC1920x1080) else {
            return false
        }
        session.outputURL = output
        session.outputFileType = .mov
        session.exportAsynchronously {
            success = (session.status == .completed)
            semaphore.signal()
        }
        semaphore.wait()
        return success
    }
    
    // MARK: - QuickTime 'free' Atom Byte Padding
    private func padFileToExactSize(fileURL: URL, targetSize: Int64) {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let currentSize = attrs[.size] as? Int64 else { return }
        
        let padBytes = targetSize - currentSize
        guard padBytes >= 8 else { return }
        
        guard let handle = try? FileHandle(forWritingTo: fileURL) else { return }
        defer { try? handle.close() }
        
        handle.seekToEndOfFile()
        
        var bigEndianSize = UInt32(padBytes).bigEndian
        var header = Data(bytes: &bigEndianSize, count: 4)
        header.append(contentsOf: Array("free".utf8))
        handle.write(header)
        
        var remaining = Int(padBytes - 8)
        let chunkSize = 64 * 1024
        let zeroChunk = Data(repeating: 0, count: chunkSize)
        
        while remaining > 0 {
            let toWrite = min(remaining, chunkSize)
            if toWrite == chunkSize {
                handle.write(zeroChunk)
            } else {
                handle.write(Data(repeating: 0, count: toWrite))
            }
            remaining -= toWrite
        }
    }
    
    private func runCommand(_ path: String, args: [String]) {
        let task = Process()
        task.launchPath = path
        task.arguments = args
        try? task.run()
        task.waitUntilExit()
    }
}
