import SwiftUI
import PhotosUI

struct EditorView: View {
    @EnvironmentObject var library: Library
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voice = Voice()
    @State var album: Album
    let saved: (Album) -> Void
    @State private var picks: [PhotosPickerItem] = []
    @State private var loading = false
    @State private var confirmDelete = false
    @State private var added: [Item] = []
    @State private var removed: [Item] = []
    @State private var done = false

    private var isNew: Bool { !library.albums.contains { $0.id == album.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section("שם האלבום") {
                    TextField("למשל: סבא וסבתא", text: $album.title)
                        .accessibilityIdentifier("albumTitle")
                }
                Section {
                    PhotosPicker(selection: $picks, maxSelectionCount: max(Library.maxPhotos - album.items.count, 1), matching: .images) {
                        Label(loading ? "טוענים…" : "להוסיף תמונות", systemImage: "photo.on.rectangle.angled")
                            .font(.headline)
                    }
                    .disabled(loading || album.items.count >= Library.maxPhotos)
                } footer: {
                    Text("בין \(Library.minPhotos) ל-\(Library.maxPhotos) תמונות. אפשר לכתוב שם לכל אחת ולהקליט אותו בקול.")
                }
                ForEach($album.items) { $item in
                    Section {
                        HStack(spacing: 12) {
                            Face(item: item).frame(width: 72)
                            TextField("מי זה?", text: $item.name)
                        }
                        HStack {
                            Button { voice.toggle(item) } label: {
                                Label(voice.recording == item.id ? "עוצרים" : "להקליט", systemImage: voice.recording == item.id ? "stop.circle.fill" : "mic.fill")
                            }
                            if Library.hasVoice(item) && voice.recording != item.id {
                                Button { voice.play(item) } label: { Label("להשמיע", systemImage: "play.fill") }
                            }
                            Spacer()
                            Button("הסרה", role: .destructive) {
                                removed.append(item)
                                album.items.removeAll { $0.id == item.id }
                            }
                        }
                        .buttonStyle(.borderless)
                    }
                }
                if !isNew {
                    Button("מחיקת האלבום", role: .destructive) { confirmDelete = true }
                }
            }
            .navigationTitle(isNew ? "אלבום חדש" : "עריכה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה") {
                        if album.title.trimmingCharacters(in: .whitespaces).isEmpty { album.title = "האלבום שלנו" }
                        removed.forEach(Library.deleteFiles)
                        library.save(album)
                        saved(album)
                        done = true
                        dismiss()
                    }
                    .disabled(album.items.count < Library.minPhotos)
                }
            }
            .alert("אין הרשאה למיקרופון", isPresented: $voice.denied) {
                Button("הגדרות") { UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) }
                Button("ביטול", role: .cancel) {}
            } message: { Text("כדי להקליט, מאשרים מיקרופון בהגדרות.") }
            .confirmationDialog("למחוק את האלבום? אי אפשר לשחזר.", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("מחיקה", role: .destructive) {
                    library.delete(album)
                    done = true
                    dismiss()
                }
            }
            .onChange(of: picks) { _, new in
                guard !new.isEmpty else { return }
                loading = true
                Task { @MainActor in
                    for pick in new where album.items.count < Library.maxPhotos {
                        let item = Item()
                        if let data = try? await pick.loadTransferable(type: Data.self), Library.store(photo: data, for: item) {
                            album.items.append(item)
                            added.append(item)
                        }
                    }
                    picks = []
                    loading = false
                }
            }
            // סגירה בלי שמירה: מוחקים את מה שנוסף עכשיו
            .onDisappear {
                voice.stop()
                if !done { added.forEach(Library.deleteFiles) }
            }
        }
    }
}
