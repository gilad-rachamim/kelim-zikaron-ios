import SwiftUI

enum Look {
    static let pink = Color(red: 0.80, green: 0.09, blue: 0.45)
    static let cream = Color(red: 0.99, green: 0.96, blue: 0.93)
    static let ink = Color(red: 0.17, green: 0.10, blue: 0.15)
}

@main
struct ZikaronApp: App {
    @StateObject private var library = Library()
    @AppStorage("seenGuide") private var seenGuide = false

    var body: some Scene {
        WindowGroup {
            HomeView()
                .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
                    GuideView { seenGuide = true }.rtlAlbum()
                }
                .environmentObject(library)
                .rtlAlbum()
        }
    }
}

extension View {
    /// עברית מימין לשמאל, ונייר אלבום בהיר תמיד
    func rtlAlbum() -> some View {
        environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "he_IL"))
            .preferredColorScheme(.light)
            .tint(Look.pink)
    }
}
