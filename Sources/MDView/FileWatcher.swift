import Foundation

final class FileWatcher {
    private var source: DispatchSourceFileSystemObject?
    private var fileDescriptor: Int32 = -1
    private(set) var path: String
    private let onChange: () -> Void
    var onPathChanged: ((String) -> Void)?
    private var debounceWork: DispatchWorkItem?

    init(path: String, onChange: @escaping () -> Void) {
        self.path = path
        self.onChange = onChange
        startWatching()
    }

    deinit {
        stop()
    }

    func stop() {
        debounceWork?.cancel()
        debounceWork = nil
        source?.cancel()
        source = nil
        if fileDescriptor >= 0 {
            close(fileDescriptor)
            fileDescriptor = -1
        }
    }

    private func startWatching() {
        fileDescriptor = open(path, O_EVTONLY)
        guard fileDescriptor >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: [.write, .rename, .delete],
            queue: .main
        )

        source.setEventHandler { [weak self] in
            guard let self else { return }
            let flags = source.data
            if flags.contains(.rename) {
                self.handleRename()
                return
            }
            if flags.contains(.delete) {
                self.restartWatching()
                return
            }
            self.debounceWork?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.onChange()
            }
            self.debounceWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: work)
        }

        source.setCancelHandler { [weak self] in
            guard let self, self.fileDescriptor >= 0 else { return }
            close(self.fileDescriptor)
            self.fileDescriptor = -1
        }

        source.resume()
        self.source = source
    }

    private func handleRename() {
        // Resolve the new path from the still-open fd before closing it
        var pathBuffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        let oldPath = path
        if fileDescriptor >= 0, fcntl(fileDescriptor, F_GETPATH, &pathBuffer) != -1 {
            let newPath = String(cString: pathBuffer)
            if newPath != oldPath && FileManager.default.fileExists(atPath: newPath) {
                path = newPath
                onPathChanged?(newPath)
            }
        }
        // Restart watching at the (possibly updated) path
        restartWatching()
    }

    private func restartWatching() {
        stop()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, FileManager.default.fileExists(atPath: self.path) else { return }
            self.startWatching()
            self.onChange()
        }
    }
}
