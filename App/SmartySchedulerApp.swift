import SwiftUI
import SwiftData
import Combine
import UserNotifications
import UIKit

@main
struct SmartySchedulerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
        .modelContainer(for: [Card.self, AppSettings.self])
    }
}

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        NotificationCenter.default.post(name: .openTodayTab, object: nil)
        completionHandler()
    }
}

@MainActor
class AppState: ObservableObject {
    @Published var isOnboardingComplete: Bool = false
    @Published var selectedTab: MainTab = .today
    
    init() {
        NotificationCenter.default.addObserver(
            forName: .openTodayTab,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.selectedTab = .today
        }
    }
    
    func checkOnboardingStatus() {
        Task {
            do {
                if let _ = try PersistenceService.shared.loadSettings() {
                    isOnboardingComplete = true
                }
            } catch {
                isOnboardingComplete = false
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @StateObject private var cardsViewModel = CardsViewModel()
    
    var body: some View {
        Group {
            if appState.isOnboardingComplete {
                MainTabView()
                    .environmentObject(appState)
                    .environmentObject(cardsViewModel)
            } else {
                OnboardingView(isOnboardingComplete: $appState.isOnboardingComplete)
            }
        }
        .onAppear {
            PersistenceService.shared.setContext(modelContext)
            appState.checkOnboardingStatus()
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        TabView(selection: $appState.selectedTab) {
            TodayView()
                .tabItem {
                    Label("Today", systemImage: "house")
                }
                .tag(MainTab.today)
            
            CardsListView()
                .tabItem {
                    Label("All Cards", systemImage: "rectangle.stack")
                }
                .tag(MainTab.allCards)
            
            AnalyticsView()
                .tabItem {
                    Label("Analytics", systemImage: "chart.bar")
                }
                .tag(MainTab.stats)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .tag(MainTab.settings)
        }
    }
}

enum MainTab: Hashable {
    case today
    case allCards
    case stats
    case settings
}

extension Notification.Name {
    static let openTodayTab = Notification.Name("openTodayTab")
    static let cardsDidChange = Notification.Name("cardsDidChange")
    static let persistenceContextDidSet = Notification.Name("persistenceContextDidSet")
}


