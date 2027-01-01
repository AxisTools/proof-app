import SwiftUI

@main
struct AxisHuntApp: App {
    @StateObject private var store = Store()
    @StateObject private var location = LocationManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(location)
                .preferredColorScheme(.dark)
        }
    }
}
