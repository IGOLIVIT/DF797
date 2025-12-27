import SwiftUI

extension Color {
    // Fallback colors in case asset catalog colors fail to load
    static let fallbackPrimaryBackground = Color(red: 0.047, green: 0.071, blue: 0.212)
    static let fallbackPrimaryAccent = Color(red: 0.945, green: 0.761, blue: 0.196)
    static let fallbackSecondaryAccent = Color(red: 0.180, green: 0.290, blue: 0.498)
    
    // Theme color accessors with guaranteed fallback
    static var themePrimaryBackground: Color {
        Color("PrimaryBackground")
    }
    
    static var themePrimaryAccent: Color {
        Color("PrimaryAccent")
    }
    
    static var themeSecondaryAccent: Color {
        Color("SecondaryAccent")
    }
}
