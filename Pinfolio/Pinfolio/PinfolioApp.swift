import SwiftUI

@main
struct PinfolioApp: App {
    @StateObject private var store = Store()
    @StateObject private var engine = FocusEngine()
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(engine)
                .environmentObject(settings)
                .preferredColorScheme(.light)
        }
    }
}
