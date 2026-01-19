import SwiftUI
import Photos

struct PhotoDetailView: View {
    @Environment(\.presentationMode) var presentationMode
    let groupedPhoto: GroupedPhoto
    @ObservedObject var photoLibrary: PhotoLibraryManager
    
    @State private var noteText: String = ""
    @State private var isEditing = false
    @State private var showFullImage = false
    
    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Photo Display
                    ZStack {
                        Image(uiImage: groupedPhoto.image)
                            .resizable()
                            .scaledToFit()
                            .onTapGesture {
                                showFullImage = true
                            }
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Photo Information
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Capture Date")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                Text(formatDate(groupedPhoto.asset.creationDate ?? Date()))
                                    .font(.body)
                                    .fontWeight(.medium)
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Size")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                Text("\(groupedPhoto.asset.pixelWidth) × \(groupedPhoto.asset.pixelHeight)")
                                    .font(.body)
                                    .fontWeight(.medium)
                            }
                        }
                        
                        Divider()
                        
                        HStack {
                            Text("Duration")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text(String(format: "%.1f", groupedPhoto.asset.duration) + "s")
                                .font(.body)
                                .fontWeight(.medium)
                            
                            Spacer()
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Notes Area
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Notes")
                                .font(.headline)
                            
                            Spacer()
                            
                            if !isEditing {
                                Button(action: {
                                    isEditing = true
                                }) {
                                    Text("Edit")
                                        .font(.caption)
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        
                        if isEditing {
                            TextEditor(text: $noteText)
                                .frame(height: 200)
                                .padding(8)
                                .background(Color(.systemBackground))
                                .border(Color.blue, width: 1)
                                .cornerRadius(8)
                            
                            HStack(spacing: 12) {
                                Button(action: {
                                    isEditing = false
                                    saveNote()
                                }) {
                                    Text("Save")
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.blue)
                                        .foregroundColor(.white)
                                        .cornerRadius(8)
                                }
                                
                                Button(action: {
                                    isEditing = false
                                    noteText = groupedPhoto.photoNote?.note ?? ""
                                }) {
                                    Text("Cancel")
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color(.systemGray5))
                                        .foregroundColor(.primary)
                                        .cornerRadius(8)
                                }
                            }
                        } else {
                            if noteText.isEmpty {
                                Text("No Notes")
                                    .foregroundColor(.gray)
                                    .frame(height: 80)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                Text(noteText)
                                    .lineLimit(nil)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    
                    Spacer()
                        .frame(height: 20)
                }
                .padding()
            }
            
            if showFullImage {
                FullImageView(image: groupedPhoto.image, isPresented: $showFullImage)
            }
        }
        .navigationTitle("Photo Details")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            noteText = groupedPhoto.photoNote?.note ?? ""
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
    
    private func saveNote() {
        var note = groupedPhoto.photoNote ?? PhotoNote(photoIdentifier: groupedPhoto.id)
        note.note = noteText
        note.modifiedDate = Date()
        photoLibrary.savePhotoNote(note)
    }
}

struct FullImageView: View {
    let image: UIImage
    @Binding var isPresented: Bool
    @State private var scale: CGFloat = 1.0
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack {
                HStack {
                    Button(action: {
                        isPresented = false
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    .padding()
                    
                    Spacer()
                }
                
                Spacer()
                
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                scale = value
                            }
                    )
                
                Spacer()
            }
        }
    }
}

struct PhotoDetailView_Previews: PreviewProvider {
    static var previews: some View {
        let mockAsset = PHAsset()
        let mockImage = UIImage(systemName: "photo.fill") ?? UIImage()
        let mockPhoto = GroupedPhoto(asset: mockAsset, image: mockImage)
        
        NavigationView {
            PhotoDetailView(groupedPhoto: mockPhoto, photoLibrary: PhotoLibraryManager())
        }
    }
}
