import SwiftUI

@main
struct CodePilotApp: App {
  @StateObject private var store = AppStore()

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environmentObject(store)
        .task {
          await store.bootstrap()
        }
    }
  }
}
