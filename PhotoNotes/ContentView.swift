import SwiftUI
import Photos

struct ContentView: View {
    @StateObject private var photoLibrary = PhotoLibraryManager()
    @State private var selectedPhoto: GroupedPhoto?
    @State private var showPhotoDetail = false
    
    var body: some View {
        NavigationView {
            ZStack {
                if photoLibrary.authorizationStatus == .authorized || photoLibrary.authorizationStatus == .limited {
                    if photoLibrary.groupedPhotos.isEmpty && !photoLibrary.isLoading {
                        VStack(spacing: 20) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            Text("No Photos")
                                .font(.headline)
                            Button("Refresh") {
                                photoLibrary.fetchPhotos()
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemBackground))
                    } else if photoLibrary.isLoading {
                        VStack {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("Loading...")
                                .foregroundColor(.gray)
                                .padding(.top)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemBackground))
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 20) {
                                ForEach(photoLibrary.groupedPhotos) { monthGroup in
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text(monthGroup.monthYearString)
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(.primary)
                                            .padding(.horizontal)
                                        
                                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                                            ForEach(monthGroup.photos) { photo in
                                                NavigationLink(destination: PhotoDetailView(groupedPhoto: photo, photoLibrary: photoLibrary)) {
                                                    ZStack(alignment: .topTrailing) {
                                                        Image(uiImage: photo.image)
                                                            .resizable()
                                                            .scaledToFill()
                                                            .frame(height: 100)
                                                            .clipped()
                                                            .cornerRadius(8)
                                                        
                                                        if photo.photoNote?.note.isEmpty == false {
                                                            Image(systemName: "note.text")
                                                                .font(.system(size: 12, weight: .bold))
                                                                .foregroundColor(.white)
                                                                .padding(6)
                                                                .background(Color.blue)
                                                                .clipShape(Circle())
                                                                .padding(4)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                        .padding(.horizontal)
                                    }
                                    .padding(.vertical, 8)
                                }
                            }
                            .padding(.vertical)
                        }
                    }
                } else {
                    PermissionView(photoLibrary: photoLibrary)
                }
            }
            .navigationTitle("PhotoNotes")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        photoLibrary.fetchPhotos()
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .onAppear {
            photoLibrary.checkAuthorization()
        }
    }
}

struct PermissionView: View {
    @ObservedObject var photoLibrary: PhotoLibraryManager
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("Photo Library Access Required")
                .font(.headline)
            
            Text("PhotoNotes needs access to your photo library to display and manage your photos.")
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)
            
            Button(action: {
                if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(settingsUrl)
                }
            }) {
                Text("Open Settings")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
        }
        .padding(30)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
