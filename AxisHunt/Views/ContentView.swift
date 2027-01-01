import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var location: LocationManager
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            RadarView(tab: $tab)
                .tabItem { Label("Radar", systemImage: "dot.radiowaves.left.and.right") }.tag(0)
            ScanView()
                .tabItem { Label("Scan", systemImage: "viewfinder") }.tag(1)
            VaultView()
                .tabItem { Label("Vault", systemImage: "cube") }.tag(2)
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person") }.tag(3)
        }
        .tint(.white)
        .background(Design.background)
        .onAppear { location.request() }
    }
}
