import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            WordVaultView()
                .tabItem {
                    Label("Vault", systemImage: "books.vertical.fill")
                }
                .tag(0)

            FlashcardDeckView()
                .tabItem {
                    Label("Practice", systemImage: "rectangle.portrait.on.rectangle.portrait.angled.fill")
                }
                .tag(1)

            ProgressViewTab()
                .tabItem {
                    Label("Progress", systemImage: "chart.bar.fill")
                }
                .tag(2)
        }
    }
}
