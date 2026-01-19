import Foundation
import Photos
import SwiftUI

// Photo note data model
struct PhotoNote: Identifiable, Codable {
    let id: String
    let photoIdentifier: String
    var note: String = ""
    var createdDate: Date = Date()
    var modifiedDate: Date = Date()
    
    init(photoIdentifier: String, note: String = "") {
        self.id = UUID().uuidString
        self.photoIdentifier = photoIdentifier
        self.note = note
    }
}

// Photos grouped by date
struct GroupedPhoto: Identifiable {
    let id: String
    let asset: PHAsset
    let image: UIImage
    var photoNote: PhotoNote?
    
    init(asset: PHAsset, image: UIImage, photoNote: PhotoNote? = nil) {
        self.id = asset.localIdentifier
        self.asset = asset
        self.image = image
        self.photoNote = photoNote
    }
}

// Group by month
struct MonthGroup: Identifiable {
    let id: String
    let year: Int
    let month: Int
    var photos: [GroupedPhoto]
    
    var monthYearString: String {
        let components = DateComponents(year: year, month: month)
        let calendar = Calendar.current
        if let date = calendar.date(from: components) {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: date)
        }
        let months = ["January", "February", "March", "April", "May", "June",
                      "July", "August", "September", "October", "November", "December"]
        return months[month - 1] + " \(year)"
    }
}

// Photo library manager
class PhotoLibraryManager: NSObject, ObservableObject {
    @Published var groupedPhotos: [MonthGroup] = []
    @Published var isLoading = false
    @Published var authorizationStatus: PHAuthorizationStatus = .notDetermined
    
    private var photoNotes: [String: PhotoNote] = [:]
    private let fileManager = FileManager.default
    private var notesDirectory: URL?
    
    override init() {
        super.init()
        setupNotesDirectory()
        loadPhotoNotes()
        checkAuthorization()
    }
    
    // MARK: - File Management
    private func setupNotesDirectory() {
        let paths = fileManager.urls(for: .documentDirectory, in: .userDomainMask)
        let documentsDirectory = paths[0]
        notesDirectory = documentsDirectory.appendingPathComponent("PhotoNotes")
        
        try? fileManager.createDirectory(at: notesDirectory!, withIntermediateDirectories: true)
    }
    
    private func loadPhotoNotes() {
        guard let notesDir = notesDirectory else { return }
        
        do {
            let files = try fileManager.contentsOfDirectory(at: notesDir, includingPropertiesForKeys: nil)
            for file in files where file.pathExtension == "json" {
                if let data = try? Data(contentsOf: file),
                   let note = try? JSONDecoder().decode(PhotoNote.self, from: data) {
                    photoNotes[note.photoIdentifier] = note
                }
            }
        } catch {
            print("Error loading notes: \(error)")
        }
    }
    
    func savePhotoNote(_ note: PhotoNote) {
        guard let notesDir = notesDirectory else { return }
        
        photoNotes[note.photoIdentifier] = note
        
        let fileURL = notesDir.appendingPathComponent("\(note.photoIdentifier).json")
        if let encoded = try? JSONEncoder().encode(note) {
            try? encoded.write(to: fileURL)
        }
    }
    
    func getPhotoNote(for photoIdentifier: String) -> PhotoNote? {
        return photoNotes[photoIdentifier]
    }
    
    // MARK: - Permission Check
    func checkAuthorization() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        DispatchQueue.main.async {
            self.authorizationStatus = status
        }
        
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] status in
                DispatchQueue.main.async {
                    self?.authorizationStatus = status
                    if status == .authorized || status == .limited {
                        self?.fetchPhotos()
                    }
                }
            }
        } else if status == .authorized || status == .limited {
            fetchPhotos()
        }
    }
    
    // MARK: - Fetch and Group Photos
    func fetchPhotos() {
        DispatchQueue.global(qos: .userInitiated).async {
            let fetchOptions = PHFetchOptions()
            fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            let fetchResult = PHAsset.fetchAssets(with: .image, options: fetchOptions)
            
            var monthGroups: [String: MonthGroup] = [:]
            let imageManager = PHImageManager.default()
            let requestOptions = PHImageRequestOptions()
            requestOptions.isSynchronous = false
            requestOptions.resizeMode = .fast
            requestOptions.deliveryMode = .highQualityFormat
            
            let calendar = Calendar.current
            let dispatchGroup = DispatchGroup()
            
            fetchResult.enumerateObjects { asset, _, _ in
                dispatchGroup.enter()
                
                let components = calendar.dateComponents([.year, .month], from: asset.creationDate ?? Date())
                let year = components.year ?? Calendar.current.component(.year, from: Date())
                let month = components.month ?? Calendar.current.component(.month, from: Date())
                let key = "\(year)-\(month)"
                
                imageManager.requestImage(for: asset, targetSize: CGSize(width: 150, height: 150), contentMode: .aspectFill, options: requestOptions) { image, _ in
                    if let image = image {
                        let photoNote = self.getPhotoNote(for: asset.localIdentifier)
                        let groupedPhoto = GroupedPhoto(asset: asset, image: image, photoNote: photoNote)
                        
                        if monthGroups[key] == nil {
                            monthGroups[key] = MonthGroup(id: key, year: year, month: month, photos: [])
                        }
                        monthGroups[key]?.photos.append(groupedPhoto)
                    }
                    dispatchGroup.leave()
                }
            }
            
            dispatchGroup.notify(queue: .main) {
                self.groupedPhotos = monthGroups.values
                    .sorted { a, b in
                        if a.year != b.year {
                            return a.year > b.year
                        }
                        return a.month > b.month
                    }
                self.isLoading = false
            }
        }
    }
}
