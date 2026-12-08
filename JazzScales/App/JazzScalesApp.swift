import JazzCore
import SwiftUI

@main
struct JazzScalesApp: App {
    private let data: ScaleData = {
        // The file is part of the app bundle, so failing to read it is a build error, not a user's.
        let url = Bundle.main.url(forResource: "scales", withExtension: "json")!
        return try! ScaleData.parse(Data(contentsOf: url))
    }()

    var body: some Scene {
        WindowGroup {
            IntroGate { ContentView(data: data) }
                #if DEBUG
                .task { await runDemo() }
                #endif
        }
    }
}
