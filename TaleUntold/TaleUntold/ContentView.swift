import SwiftUI
import CoreData

struct ContentView: View {
    @Bindable var appState: AppState

    var body: some View {
        Group {
            if !appState.hasCompletedOnboarding {
                OnboardingView(appState: appState)
            } else if appState.vault.isBiometricLockEnabled && !appState.vault.isUnlocked {
                LockScreenView(vault: appState.vault)
            } else {
                MainTabView(appState: appState)
            }
        }
        .background(appState.appTheme.palette.background.ignoresSafeArea())
        .foregroundStyle(appState.appTheme.palette.text)
    }
}

struct MainTabView: View {
    @Bindable var appState: AppState

    var body: some View {
        TabView(selection: $appState.currentTab) {
            Tab(AppTab.home.title, systemImage: "house", value: .home) {
                HomeView(appState: appState)
            }

            Tab(AppTab.moments.title, systemImage: "clock", value: .moments) {
                MomentsView(theme: appState.appTheme, appState: appState)
            }

            Tab(AppTab.discover.title, systemImage: "magnifyingglass", value: .discover) {
                DiscoverView(appState: appState)
            }

            Tab(AppTab.legacy.title, systemImage: "book", value: .legacy) {
                LegacyView(appState: appState)
            }

            Tab(AppTab.vault.title, systemImage: "lock.shield", value: .vault) {
                VaultView(appState: appState)
            }
        }
    }
}
