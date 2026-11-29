import SwiftUI

public struct CloudSyncView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var syncService = FirestoreSyncService.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    
    @State private var email: String = "superintendent@apexbuild.com"
    @State private var password: String = "••••••••••••"
    @State private var isSignedIn: Bool = true
    @State private var isSyncingNow: Bool = false
    @State private var syncSuccessMessage: String? = nil
    
    public init() {}
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // Cloud Hero Icon & Branding (Matches Screenshot 15)
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.statusBlue.opacity(0.12))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "icloud.fill")
                                .font(.system(size: 38))
                                .foregroundColor(Color.statusBlue)
                        }
                        
                        Text("SiteFlow Cloud Sync")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        
                        Text("Sync your projects, access them across devices, and keep your audit data securely backed up.")
                            .font(.system(size: 14))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .padding(.top, 24)
                    
                    // Cloud Status Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Cloud Status")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            Spacer()
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(Color.statusGreen)
                                    .frame(width: 8, height: 8)
                                Text("Online & Synced")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color.statusGreen)
                            }
                        }
                        
                        Divider()
                        
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Local Projects Cached")
                                    .font(.system(size: 12))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                Text("\(syncService.sessions.count) Projects")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Total Issues Recorded")
                                    .font(.system(size: 12))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                Text("\(totalIssuesCount) Issues")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            }
                        }
                        
                        // Sync Now Action Button
                        Button(action: triggerManualSync) {
                            HStack(spacing: 8) {
                                if isSyncingNow {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                        .font(.system(size: 14, weight: .bold))
                                }
                                Text(isSyncingNow ? "Syncing..." : "Sync Now")
                                    .font(.system(size: 14, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.primaryNavy)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .disabled(isSyncingNow)
                        
                        if let msg = syncSuccessMessage {
                            Text(msg)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.statusGreen)
                        }
                    }
                    .padding(16)
                    .background(Color.adaptiveCard(isDark: isDark))
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                    )
                    
                    // Account Details
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Account Identity")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        
                        HStack {
                            Image(systemName: "envelope.fill")
                                .foregroundColor(Color.safetyAmber)
                            Text(email)
                                .font(.system(size: 15))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            Spacer()
                            Text("Active")
                                .font(.system(size: 11, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.statusGreen.opacity(0.15))
                                .foregroundColor(Color.statusGreen)
                                .clipShape(Capsule())
                        }
                        .padding(12)
                        .background(Color(red: 0.96, green: 0.97, blue: 0.98))
                        .cornerRadius(10)
                    }
                    .padding(16)
                    .background(Color.adaptiveCard(isDark: isDark))
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                    )
                    
                    Spacer(minLength: 120)
                }
                .padding(16)
            }
            .navigationBarTitle("Cloud", displayMode: .inline)
            .background(Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea())
        }
    }
    
    private var totalIssuesCount: Int {
        syncService.sessions.reduce(0) { $0 + $1.defects.count }
    }
    
    private func triggerManualSync() {
        isSyncingNow = true
        syncSuccessMessage = nil
        Task {
            await syncService.syncToFirestore()
            await MainActor.run {
                isSyncingNow = false
                syncSuccessMessage = "✓ Cloud synchronization completed successfully."
            }
        }
    }
}
