import SwiftData
import SwiftUI
import WidgetKit

@main
struct KalamApp: App {
    let modelContainer: ModelContainer
    @State private var audioManager = AudioManager()

    init() {
        let container = AppGroup.makeModelContainer()
        self.modelContainer = container
        SeedData.seedIfNeeded(in: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(audioManager)
                .tint(AppTheme.terracotta)
                .onAppear {
                    WidgetCenter.shared.reloadAllTimelines()
                }
        }
        .modelContainer(modelContainer)
    }
}
