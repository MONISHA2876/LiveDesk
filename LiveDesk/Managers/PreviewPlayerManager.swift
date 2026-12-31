import Foundation
import AVFoundation
import Combine

final class PreviewPlayerManager: ObservableObject {
    static let shared = PreviewPlayerManager()
    
    @Published var player: AVPlayer?
    @Published var currentURL: URL?
    
    private var loopObserver: NSObjectProtocol?
    
    private init() {}
    
    func loadAndPlay(url: URL) {
        stop()
        
        currentURL = url
        let newPlayer = AVPlayer(url: url)
        player = newPlayer
        
        // Use [weak newPlayer] so the observer never keeps the player alive in memory
        loopObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: newPlayer.currentItem,
            queue: .main
        ) { [weak newPlayer] _ in
            newPlayer?.seek(to: .zero)
            newPlayer?.play()
        }
        
        newPlayer.play()
    }
    
    func stop() {
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        currentURL = nil
        
        if let observer = loopObserver {
            NotificationCenter.default.removeObserver(observer)
            loopObserver = nil
        }
    }
}
