import SwiftUI

public class AppNavigationState: ObservableObject {
    public static let shared = AppNavigationState()
    
    @Published public var isTabBarVisible: Bool = true
    
    private init() {}
}
