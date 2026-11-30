import AppIntents
import SwiftUI
import WidgetKit

/// iOS 18+ Control Center & Lock Screen corner buttons for 1-tap Quick Add & Voice Recording.
@available(iOS 18.0, *)
struct QuickAddControlWidget: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.kalam.control.quickadd") {
            ControlWidgetButton(action: QuickAddWordIntent()) {
                Label("Add Arabic Word", systemImage: "plus.bubble.fill")
            }
        }
        .displayName("Kalam Quick Add")
        .description("Log a new Egyptian Arabic word in one tap.")
    }
}

@available(iOS 18.0, *)
struct RecordWordControlWidget: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.kalam.control.record") {
            ControlWidgetButton(action: RecordWordIntent()) {
                Label("Record Arabic", systemImage: "mic.fill")
            }
        }
        .displayName("Kalam Voice Record")
        .description("Open Kalam and start recording a pronunciation immediately.")
    }
}
