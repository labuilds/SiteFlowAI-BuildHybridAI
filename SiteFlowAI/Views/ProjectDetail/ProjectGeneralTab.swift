import SwiftUI
import UIKit

public struct ProjectGeneralTab: View {
    @Binding public var session: InspectionSession
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    
    // Photo & Signature Sheets
    @State private var showingImagePicker: Bool = false
    @State private var showingSignaturePad: Bool = false
    @State private var showingSourceActionSheet: Bool = false
    @State private var imagePickerSource: UIImagePickerController.SourceType = .photoLibrary
    
    public init(session: Binding<InspectionSession>) {
        self._session = session
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                
                // 1. Project Information Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Project")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    // Name
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Name")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        HStack {
                            Image(systemName: "building.2.fill")
                                .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                            TextField("Project Name", text: $session.title)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        }
                        .padding(12)
                        .background(Color.adaptiveInputBackground(isDark: isDark))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                        )
                    }
                    
                    // Cover Photo
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Images")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        if let imgData = session.coverImageData, let uiImg = UIImage(data: imgData) {
                            ZStack(alignment: .topTrailing) {
                                Image(uiImage: uiImg)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 160)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                                    )
                                
                                Button(action: {
                                    session.coverImageData = nil
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 22))
                                        .foregroundColor(.white)
                                        .background(Circle().fill(Color.black.opacity(0.6)))
                                }
                                .padding(10)
                            }
                        } else {
                            Button(action: {
                                showingSourceActionSheet = true
                            }) {
                                VStack(spacing: 8) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 24))
                                        .foregroundColor(Color.safetyAmber)
                                    Text("Add Photo")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Color.safetyAmber)
                                }
                                .frame(width: 120, height: 100)
                                .background(Color.adaptiveInputBackground(isDark: isDark))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(
                                            Color.safetyAmber.opacity(0.8),
                                            style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])
                                        )
                                )
                            }
                            .confirmationDialog("Select Cover Photo", isPresented: $showingSourceActionSheet, titleVisibility: .visible) {
                                Button("Take Photo (Camera)") {
                                    imagePickerSource = .camera
                                    showingImagePicker = true
                                }
                                Button("Choose from Photo Library") {
                                    imagePickerSource = .photoLibrary
                                    showingImagePicker = true
                                }
                                Button("Cancel", role: .cancel) {}
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color.adaptiveCard(isDark: isDark))
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
                
                // 2. Date & Time Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Date & Time")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    HStack(spacing: 12) {
                        // Date Picker
                        HStack {
                            Image(systemName: "calendar")
                                .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                            DatePicker("", selection: $session.auditDate, displayedComponents: .date)
                                .labelsHidden()
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(Color.adaptiveInputBackground(isDark: isDark))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                        )
                        
                        // Time Picker
                        HStack {
                            Image(systemName: "clock")
                                .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                            DatePicker("", selection: $session.auditDate, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(Color.adaptiveInputBackground(isDark: isDark))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                        )
                    }
                }
                .padding(16)
                .background(Color.adaptiveCard(isDark: isDark))
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
                
                // 3. Location Card
                VStack(alignment: .leading, spacing: 8) {
                    Text("Location")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    HStack {
                        Image(systemName: "mappin.and.ellipse")
                            .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                        TextField("Project or Site Location", text: $session.siteLocation)
                            .font(.system(size: 15))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    }
                    .padding(12)
                    .background(Color.adaptiveInputBackground(isDark: isDark))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                    )
                }
                .padding(16)
                .background(Color.adaptiveCard(isDark: isDark))
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
                
                // 4. Details / Notes Card (0/1000)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Details")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    VStack(alignment: .trailing, spacing: 6) {
                        TextEditor(text: $session.detailsNotes)
                            .frame(minHeight: 80)
                            .scrollContentBackground(.hidden)
                            .background(Color.clear)
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        
                        Text("\(session.detailsNotes.count)/1000")
                            .font(.system(size: 11))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    }
                    .padding(12)
                    .background(Color.adaptiveInputBackground(isDark: isDark))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                    )
                }
                .padding(16)
                .background(Color.adaptiveCard(isDark: isDark))
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
                
                // 5. Summary & Signature Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Summary")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    // Auditor Company
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Auditor Company")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        HStack {
                            Image(systemName: "building.columns.fill")
                                .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                            TextField("e.g. Apex Engineering & Inspections", text: $session.auditorCompany)
                                .font(.system(size: 15))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        }
                        .padding(12)
                        .background(Color.adaptiveInputBackground(isDark: isDark))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                        )
                    }
                    
                    // Auditor Name
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Auditor Name")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        HStack {
                            Image(systemName: "person.fill")
                                .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                            TextField("Auditor Name", text: $session.auditorName)
                                .font(.system(size: 15))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        }
                        .padding(12)
                        .background(Color.adaptiveInputBackground(isDark: isDark))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                        )
                    }
                    
                    // Signature Block
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Signature")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        if let sigData = session.auditorSignatureData, let uiSig = UIImage(data: sigData) {
                            ZStack(alignment: .topTrailing) {
                                Image(uiImage: uiSig)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 90)
                                    .padding(8)
                                    .background(isDark ? Color.white.opacity(0.06) : Color.white)
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                                    )
                                
                                Button(action: {
                                    session.auditorSignatureData = nil
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 18))
                                        .foregroundColor(Color.statusRed)
                                }
                                .padding(8)
                            }
                        } else {
                            Button(action: {
                                showingSignaturePad = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "signature")
                                        .font(.system(size: 20))
                                        .foregroundColor(Color.safetyAmber)
                                    Text("Add Signature")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(Color.safetyAmber)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 70)
                                .background(Color.adaptiveInputBackground(isDark: isDark))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(
                                            Color.safetyAmber.opacity(0.8),
                                            style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])
                                        )
                                )
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color.adaptiveCard(isDark: isDark))
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
                
                Spacer(minLength: 80)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .dismissKeyboardSupport()
        .sheet(isPresented: $showingImagePicker) {
            ImagePicker(sourceType: imagePickerSource) { img in
                if let compressed = img.jpegData(compressionQuality: 0.8) {
                    session.coverImageData = compressed
                }
            }
        }
        .sheet(isPresented: $showingSignaturePad) {
            SignaturePadView(
                onSave: { sigData in
                    session.auditorSignatureData = sigData
                    showingSignaturePad = false
                },
                onCancel: {
                    showingSignaturePad = false
                }
            )
        }
    }
}
