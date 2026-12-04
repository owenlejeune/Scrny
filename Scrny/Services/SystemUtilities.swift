import Foundation
import AppKit
import UniformTypeIdentifiers

enum ClipboardService {
    static func copyString(_ value: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
    }
    
    static func copyPNGImage(_ pngData: Data) -> Bool {
        guard let image = NSImage(data: pngData) else { return false }
        let item = NSPasteboardItem()
        item.setData(pngData, forType: .png)
        if let tiffData = image.tiffRepresentation {
            item.setData(tiffData, forType: .tiff)
        }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }
}

enum FilePicker {
    static func chooseDirectory(initialURL: URL) -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = initialURL
        return panel.runModal() == .OK ? panel.url : nil
    }
    
    static func chooseExecutable(initialPath: String?) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        if let initialPath {
            panel.directoryURL = URL(fileURLWithPath: initialPath).deletingLastPathComponent()
        } else {
            panel.directoryURL = URL(fileURLWithPath: "/opt/homebrew/bin")
        }
        return panel.runModal() == .OK ? panel.url?.path : nil
    }
    
    static func chooseFiles(allowedExtensions: [String] = [], allowsMultiple: Bool = true) -> [URL] {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = allowsMultiple
        if !allowedExtensions.isEmpty {
            panel.allowedContentTypes = allowedExtensions.compactMap { UTType(filenameExtension: $0) }
        }
        return panel.runModal() == .OK ? panel.urls : []
    }
}

enum FileDropLoader {
    static func extractFileURLs(
        from providers: [NSItemProvider],
        completion: @escaping ([URL]) -> Void
    ) -> Bool {
        let matching = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        guard !matching.isEmpty else { return false }
        
        let group = DispatchGroup()
        let lock = NSLock()
        var urls: [URL] = []
        
        for provider in matching {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                } else if let url = item as? URL {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                }
            }
        }
        
        group.notify(queue: .main) {
            if !urls.isEmpty {
                completion(urls)
            }
        }
        return true
    }
}

enum OutputFileNaming {
    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter
    }()
    
    static func makeURL(directory: URL, deviceName: String, extension fileExtension: String) -> URL? {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            return nil
        }
        
        let sanitized = deviceName
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let baseName = sanitized.isEmpty ? "Device" : sanitized
        let timestamp = timestampFormatter.string(from: Date())
        return directory.appendingPathComponent("\(baseName)_\(timestamp).\(fileExtension)")
    }
}
