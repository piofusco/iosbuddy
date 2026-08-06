import SwiftUI

enum ImageAsset: String {
    case menuBarIcon = "MenuBarIcon"
    case refresh = "Refresh"
    case trash = "Trash"
    case history = "History"

    var image: Image {
        Image(rawValue)
    }
}
