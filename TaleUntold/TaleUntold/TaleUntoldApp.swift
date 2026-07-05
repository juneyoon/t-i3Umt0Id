import SwiftUI
import CoreData

@main
struct TaleUntoldApp: App {
    let persistenceController = PersistenceController.shared
    @State private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(appState: appState)
                .preferredColorScheme(appState.appTheme.colorScheme)
                .tint(appState.appTheme.palette.accent)
                .animation(.easeInOut(duration: 0.2), value: appState.appTheme)
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .onAppear {
                    appState.bootstrap()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .background:
                        appState.vault.didEnterBackground()
                    case .active:
                        appState.vault.willEnterForeground()
                    default:
                        break
                    }
                }
        }
    }
}
