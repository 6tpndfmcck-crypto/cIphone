import Foundation
import UniformTypeIdentifiers

enum SourceLanguage: String {
    case c
    case cpp

    init?(filename: String) {
        self.init(rawValue: (filename as NSString).pathExtension.lowercased())
    }

    var label: String { self == .cpp ? "C++17" : "C17" }
    var contentType: UTType { self == .cpp ? .cPlusPlusSource : .cSource }
}
