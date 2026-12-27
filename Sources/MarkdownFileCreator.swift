import Foundation
import Darwin

enum MarkdownFileCreator {
    // Use one exclusive create operation per candidate, including on repeated
    // clicks. EEXIST covers files, directories and dangling symbolic links.
    static func create(in folder: URL) throws -> URL {
        guard folder.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        let values = try folder.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        guard values.isDirectory == true, values.isPackage != true else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        for index in 1...10000 {
            let name = (index == 1 ? "未命名" : "未命名 \(index)") + ".md"
            let url = folder.appendingPathComponent(name, isDirectory: false)
            let fd = url.withUnsafeFileSystemRepresentation { path -> Int32 in
                guard let path else { errno = EINVAL; return -1 }
                return Darwin.open(path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, mode_t(0o644))
            }
            if fd >= 0 {
                guard Darwin.close(fd) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
                return url
            }
            let code = errno
            if code != EEXIST { throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO) }
        }
        throw CocoaError(.fileWriteFileExists)
    }
}
