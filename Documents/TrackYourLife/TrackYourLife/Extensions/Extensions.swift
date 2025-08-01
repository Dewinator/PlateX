import Foundation

import SwiftUI

// MARK: - Array Extensions
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

// ADAPTIVE COLOR SYSTEM für TrackYourLife
// Diese Extension wird in allen Views verwendet


// MARK: - Adaptive Color Extension
extension View {
    // Adaptive Background Colors
    var adaptiveBackground: Color {
        Color.primary.colorInvert() as! Color  // SwiftUI's adaptive background
    }
    
    var adaptivePrimaryText: Color {
        Color.primary  // SwiftUI's adaptive text
    }
    
    var adaptiveSecondaryText: Color {
        Color.secondary  // SwiftUI's adaptive secondary text
    }
}

// MARK: - AdaptiveColors Structure hinzufügen (falls noch nicht vorhanden)
struct AdaptiveColors {
    let colorScheme: ColorScheme
    
    init(_ colorScheme: ColorScheme) {
        self.colorScheme = colorScheme
    }
    
    var background: Color {
        colorScheme == .dark ?
            Color.black :
            Color(red: 0.97, green: 0.98, blue: 0.99)
    }
    
    var primaryText: Color {
        colorScheme == .dark ?
            Color.white :
            Color(red: 0.2, green: 0.2, blue: 0.3)
    }
    
    var secondaryText: Color {
        colorScheme == .dark ?
            Color.white.opacity(0.7) :
            Color(red: 0.4, green: 0.4, blue: 0.5)
    }
    
    var cardBackground: Color {
        colorScheme == .dark ?
            Color.white.opacity(0.1) :
            Color.white
    }
    
    var borderColor: Color {
        colorScheme == .dark ?
            Color.white.opacity(0.3) :
            Color(red: 0.9, green: 0.9, blue: 0.92)
    }
    
    var shadowColor: Color {
        colorScheme == .dark ?
            Color.black.opacity(0.3) :
            Color.black.opacity(0.08)
    }
    
    // ADAPTIVE Cover Farben
    func coverColor(for originalColor: Color) -> Color {
        if colorScheme == .dark {
            return originalColor  // Dark Mode: Original-Farben
        } else {
            return originalColor.toPastelColor()  // Light Mode: Pastell
        }
    }
}

// MARK: - Pastell-Farb-Konverter (KORRIGIERT)
extension Color {
    func toPastelColor() -> Color {
        // Konvertiere jede Farbe zu ihrer Pastell-Version
        let uiColor = UIColor(self)
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        
        uiColor.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        
        // Pastell = niedrige Sättigung, hohe Helligkeit
        let pastelSaturation = min(saturation * 0.3, 0.5)  // Sehr niedrige Sättigung
        let pastelBrightness = max(brightness, 0.9)        // Hohe Helligkeit
        
        return Color(UIColor(hue: hue, saturation: pastelSaturation, brightness: pastelBrightness, alpha: alpha))
    }
}

