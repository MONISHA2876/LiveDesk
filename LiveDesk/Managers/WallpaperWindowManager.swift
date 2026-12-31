import Foundation
import AppKit
import AVFoundation
import Combine

final class WallpaperWindowManager: ObservableObject {
    static let shared = WallpaperWindowManager()
    
    @Published var activeWallpaperURL: URL?
    @Published var isPlaying: Bool = false
    @Published var isMuted: Bool = true
    @Published var isRelaxMode: Bool = false
    
    private var wallpaperWindows: [NSWindow] = []
    private var queuePlayer: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    
    private init() {
        // Re-align wallpaper if the user connects/disconnects a monitor or changes resolution
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }
    
    

    func setRelaxMode(_ enabled: Bool, fallbackImage: NSImage? = nil) {
        isRelaxMode = enabled
        
        if enabled {
            // Video pause karo aur static image (ya video ka first frame) dikhao
            queuePlayer?.pause()
            isPlaying = false
            
            if let image = fallbackImage {
                showStaticImageOnWindows(image)
            } else {
                // Agar koi custom photo nahi di, to windows hide kar do taaki Mac ka default static wallpaper dikhe
                for window in wallpaperWindows {
                    window.orderOut(nil)
                }
            }
        } else {
            // Wapas live video resume karo
            if let url = activeWallpaperURL {
                setWallpaper(url: url)
            }
        }
    }

    private func showStaticImageOnWindows(_ image: NSImage) {
        for window in wallpaperWindows {
            let imageView = NSImageView(frame: NSRect(origin: .zero, size: window.frame.size))
            imageView.image = image
            imageView.imageScaling = .scaleProportionallyUpOrDown
            imageView.autoresizingMask = [.width, .height]
            
            window.contentView = imageView
            window.orderBack(nil)
        }
    }
    
    /// Sets the given video URL as the live desktop background across all connected screens
    func setWallpaper(url: URL) {
        stopWallpaper()
        
        activeWallpaperURL = url
        
        let asset = AVAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = isMuted
        player.actionAtItemEnd = .none
        
        // AVPlayerLooper provides seamless, gapless looping
        let looper = AVPlayerLooper(player: player, templateItem: item)
        
        self.queuePlayer = player
        self.playerLooper = looper
        
        createWindows(for: player)
        
        player.play()
        isPlaying = true
    }
    
    /// Stops and removes the live wallpaper window(s)
    func stopWallpaper() {
        queuePlayer?.pause()
        queuePlayer?.removeAllItems()
        queuePlayer = nil
        playerLooper = nil
        
        for window in wallpaperWindows {
            window.orderOut(nil)
            window.close()
        }
        wallpaperWindows.removeAll()
        
        activeWallpaperURL = nil
        isPlaying = false
    }
    
    func togglePlayPause() {
        guard let player = queuePlayer else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }
    
    func toggleMute() {
        isMuted.toggle()
        queuePlayer?.isMuted = isMuted
    }
    
    // MARK: - Window Setup
    private func createWindows(for player: AVQueuePlayer) {
        for screen in NSScreen.screens {
            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            
            // Pin behind desktop icons
            let desktopLevel = Int(CGWindowLevelForKey(.desktopWindow))
            window.level = NSWindow.Level(rawValue: desktopLevel - 1)
            
            // Make click-through so desktop icons stay interactive
            window.ignoresMouseEvents = true
            window.isOpaque = true
            window.backgroundColor = .black
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            
            // Stay pinned across all Spaces and ignore Cmd+Tab / Exposé
            window.collectionBehavior = [
                .canJoinAllSpaces,
                .stationary,
                .ignoresCycle,
                .fullScreenAuxiliary
            ]
            
            // Attach AVPlayerLayer to the window's contentView
            let containerView = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
            containerView.wantsLayer = true
            
            let playerLayer = AVPlayerLayer(player: player)
            playerLayer.frame = containerView.bounds
            playerLayer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
            playerLayer.videoGravity = .resizeAspectFill
            
            containerView.layer?.addSublayer(playerLayer)
            window.contentView = containerView
            
            // Display the window behind other windows
            window.setFrame(screen.frame, display: true)
            window.orderBack(nil)
            
            wallpaperWindows.append(window)
        }
    }
    
    @objc private func screenParametersChanged() {
        guard let url = activeWallpaperURL else { return }
        setWallpaper(url: url)
    }
}
