import SwiftUI
#if canImport(FirebaseCore)
import FirebaseCore
#endif
#if canImport(FirebaseAppCheck)
import FirebaseAppCheck
#endif

#if canImport(FirebaseAppCheck) && canImport(FirebaseCore)
private final class SiteFlowAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
    func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        #if DEBUG
        return AppCheckDebugProvider(app: app)
        #else
        return AppAttestProvider(app: app)
        #endif
    }
}
#endif

@main
struct SiteFlowAIApp: App {
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var appNavState = AppNavigationState.shared
    @State private var selectedTab: MainAppTab = .projects
    
    init() {
        #if canImport(FirebaseCore)
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            #if canImport(FirebaseAppCheck)
            AppCheck.setAppCheckProviderFactory(SiteFlowAppCheckProviderFactory())
            #endif
            FirebaseApp.configure()
        }
        #endif
        SpeechRecognitionService.shared.requestAuthorization()
    }
    
    var body: some Scene {
        WindowGroup {
            let isDark = themeManager.isDark
            
            TabView(selection: $selectedTab) {
                ProjectsListView()
                    .tabItem {
                        Label("Projects", systemImage: "folder.fill")
                    }
                    .tag(MainAppTab.projects)
                
                SettingsView()
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                    .tag(MainAppTab.settings)
            }
            .tint(isDark ? Color.safetyAmberBright : Color.safetyAmber)
            .preferredColorScheme(themeManager.colorScheme)
        }
    }
}
