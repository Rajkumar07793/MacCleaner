import AudioToolbox
import Foundation

class SoundManager {
    static let shared = SoundManager()
    private var lastPlayTimes: [String: Date] = [:]
    private var soundIDs: [String: SystemSoundID] = [:]
    
    func playSound(_ name: String) {
        let now = Date()
        let lastPlay = lastPlayTimes[name] ?? .distantPast
        
        // Slightly higher throttle for system sounds to prevent server overload
        if now.timeIntervalSince(lastPlay) > 0.2 { 
            lastPlayTimes[name] = now
            
            if soundIDs[name] == nil {
                let url = URL(fileURLWithPath: "/System/Library/Sounds/\(name).aiff")
                var soundID: SystemSoundID = 0
                let status = AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
                if status == kAudioServicesNoError {
                    soundIDs[name] = soundID
                }
            }
            
            if let soundID = soundIDs[name] {
                // AudioServicesPlaySystemSound is a lightweight, fire-and-forget C API
                // It routes through the system alert sound server rather than initializing
                // a heavy AVAudioEngine in the app's own process.
                AudioServicesPlaySystemSound(soundID)
            }
        }
    }
}
