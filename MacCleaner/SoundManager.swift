import AppKit

class SoundManager {
    static let shared = SoundManager()
    private var lastPlayTimes: [String: Date] = [:]
    private let throttleInterval: TimeInterval = 0.15 // 150ms throttle
    private var sounds: [String: NSSound] = [:]
    
    func playSound(_ name: String) {
        let now = Date()
        let lastPlay = lastPlayTimes[name] ?? .distantPast
        
        if now.timeIntervalSince(lastPlay) > throttleInterval {
            lastPlayTimes[name] = now
            
            if sounds[name] == nil {
                sounds[name] = NSSound(named: NSSound.Name(name))
            }
            
            if let sound = sounds[name] {
                if sound.isPlaying {
                    sound.stop() // Interrupt gracefully instead of duplicating
                }
                sound.play()
            }
        }
    }
}
