import SwiftUI
import UIKit

public struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    @ObservedObject private var issueSettings = IssueSettingsStore.shared
    
    @State private var showingSupportEmailCopied: Bool = false
    
    private let supportEmail = "contactlaac1@gmail.com"
    
    public init() {}
    
    private var appVersionLabel: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "36"
        return "\(ver) (Build \(build))"
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    
                    // Header
                    Text("Settings")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .padding(.top, 4)
                    
                    // Hero Hybrid AI Card
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 40, height: 40)
                            Image(systemName: "bolt.shield.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(aiManager.isOnDeviceAvailable ? Color.verdeCorse : Color.safetyAmber)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Hybrid AI Engine")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(.white)
                            Text("Apple Foundation + Gemini 3.5 via Firebase")
                                .font(.system(size: 12))
                                .foregroundColor(Color.white.opacity(0.75))
                        }
                        
                        Spacer()
                        
                        Text(aiManager.isOnDeviceAvailable ? "NPU Ready" : "Cloud")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.white)
                            .foregroundColor(Color.primaryNavy)
                            .clipShape(Capsule())
                    }
                    .padding(16)
                    .nativeGlassTinted(color: Color.primaryNavy, cornerRadius: 16)
                    
                    // PREFERENCES
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PREFERENCES")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .tracking(0.6)
                            .padding(.leading, 4)
                        
                        HStack(spacing: 14) {
                            settingsIconBadge(themeManager.isDark ? "moon.stars" : "sun.max", isDark: isDark)
                            
                            Text("Appearance")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            
                            Spacer()
                            
                            Picker("Theme", selection: $themeManager.selectedTheme) {
                                Text(AppTheme.light.rawValue).tag(AppTheme.light)
                                Text(AppTheme.dark.rawValue).tag(AppTheme.dark)
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .frame(width: 120)
                            .onAppear {
                                if themeManager.selectedTheme == .system {
                                    themeManager.selectedTheme = themeManager.isDark ? .dark : .light
                                }
                            }
                        }
                        .padding(14)
                        .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                    }
                    
                    // SUPPORT
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SUPPORT")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .tracking(0.6)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            Button(action: { copySupportEmail() }) {
                                settingsNavRow(
                                    icon: "envelope",
                                    title: "Support & Feedback",
                                    isDark: isDark
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                    }
                    
                    // ABOUT
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ABOUT")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .tracking(0.6)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            HStack {
                                Text("Version")
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                Spacer()
                                Text(appVersionLabel)
                                    .font(.system(size: 14))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            }
                            .padding(14)
                            
                            Divider().padding(.leading, 14)
                            
                            HStack {
                                Text("Offline Mode")
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                Spacer()
                                Text("Dead-Zone Ready")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color.statusGreen)
                            }
                            .padding(14)
                        }
                        .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                    }
                    
                    Spacer(minLength: 110)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .navigationBarHidden(true)
            .background(Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea())
            .alert("Support Email Copied", isPresented: $showingSupportEmailCopied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("\(supportEmail) has been copied to your clipboard.")
            }
        }
    }
    
    private func copySupportEmail() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        UIPasteboard.general.string = supportEmail
        showingSupportEmailCopied = true
    }
    
    private func settingsIconBadge(_ systemName: String, isDark: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .fill(isDark ? Color.white.opacity(0.08) : Color(red: 0.93, green: 0.95, blue: 0.99))
                .frame(width: 36, height: 36)
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Color.statusBlue)
        }
    }
    
    private func settingsNavRow(icon: String, title: String, count: Int = 0, isDark: Bool) -> some View {
        HStack(spacing: 14) {
            settingsIconBadge(icon, isDark: isDark)
            
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
            
            Spacer()
            
            if count > 0 {
                Text("\(count)")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
            }
            
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.5))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - Sub-Screens
private struct AuditorDefaultsView: View {
    @AppStorage("default_company_name") private var defaultCompany: String = "Apex Engineering & Inspections"
    @AppStorage("default_auditor_name") private var defaultAuditor: String = "Lead Superintendent"
    @State private var defaultSignatureData: Data? = UserDefaults.standard.data(forKey: "default_auditor_sig")
    @State private var showingSignaturePad: Bool = false
    
    var body: some View {
        Form {
            Section(header: Text("Inspector Identity")) {
                TextField("Default Company", text: $defaultCompany)
                TextField("Default Inspector Name", text: $defaultAuditor)
            }
            
            Section(header: Text("Stored Signature")) {
                if let sig = defaultSignatureData, let uiSig = UIImage(data: sig) {
                    VStack(spacing: 10) {
                        Image(uiImage: uiSig)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 80)
                        Button("Clear Signature", role: .destructive) {
                            defaultSignatureData = nil
                            UserDefaults.standard.removeObject(forKey: "default_auditor_sig")
                        }
                    }
                } else {
                    Button("Record Stored Signature") {
                        showingSignaturePad = true
                    }
                    .foregroundColor(Color.safetyAmber)
                }
            }
        }
        .navigationTitle("Auditor Defaults")
        .navigationBarTitleDisplayMode(.inline)
        .dismissKeyboardSupport()
        .sheet(isPresented: $showingSignaturePad) {
            SignaturePadView(
                onSave: { sigData in
                    defaultSignatureData = sigData
                    UserDefaults.standard.set(sigData, forKey: "default_auditor_sig")
                    showingSignaturePad = false
                },
                onCancel: {
                    showingSignaturePad = false
                }
            )
        }
    }
}

private struct IssueFormDefaultsView: View {
    @ObservedObject private var settings = IssueSettingsStore.shared
    
    var body: some View {
        Form {
            Section(header: Text("Visible Fields")) {
                Toggle("Assignee", isOn: $settings.showAssignee)
                Toggle("Category", isOn: $settings.showCategory)
            }
            
            Section(header: Text("Default Values for New Issues")) {
                TextField("Default Title", text: $settings.defaultTitle)
                TextField("Default Assignee", text: $settings.defaultAssignee)
                TextField("Default Comments", text: $settings.defaultComments)
            }
        }
        .navigationTitle("Issue Form Fields")
        .navigationBarTitleDisplayMode(.inline)
        .dismissKeyboardSupport()
    }
}
