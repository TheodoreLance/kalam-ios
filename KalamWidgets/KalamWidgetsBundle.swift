import SwiftUI
import WidgetKit

@main
struct KalamWidgetsBundle: WidgetBundle {
    var body: some Widget {
        KalamWordWidget()
        if #available(iOS 18.0, *) {
            QuickAddControlWidget()
            RecordWordControlWidget()
        }
    }
}
