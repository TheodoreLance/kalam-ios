import SwiftData
import SwiftUI

struct MainTabView: View {
    @Query private var words: [VocabWord]
    @Binding var showingQuickAdd: Bool
    @Binding var quickAddAutoRecord: Bool
    @Binding var deepLinkedWordID: UUID?

    @State private var selectedTab = 0
    @State private var presentedWord: VocabWord?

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

            DialoguesView()
                .tabItem {
                    Label("Dialogues", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(2)

            ProgressViewTab()
                .tabItem {
                    Label("Customize", systemImage: "slider.horizontal.3")
                }
                .tag(3)
        }
        .sheet(isPresented: $showingQuickAdd) {
            WordEditorSheet(wordToEdit: nil, autoStartRecording: quickAddAutoRecord)
        }
        .onChange(of: deepLinkedWordID) { _, newID in
            guard let newID else { return }
            if let match = words.first(where: { $0.id == newID }) {
                presentedWord = match
            }
            deepLinkedWordID = nil
        }
        .sheet(item: $presentedWord) { word in
            NavigationStack {
                WordDetailView(word: word)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { presentedWord = nil }
                        }
                    }
            }
        }
    }
}
