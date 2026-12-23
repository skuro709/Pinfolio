import SwiftUI
import UIKit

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
                .onAppear {
                    // 起動時は横画面。あとは端末の向きに合わせて回転できる
                    if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                        scene.requestGeometryUpdate(
                            .iOS(interfaceOrientations: .landscape))
                    }
                }
        }
    }
}
