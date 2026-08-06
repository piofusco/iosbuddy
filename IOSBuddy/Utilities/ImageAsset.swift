import SwiftUI

enum ImageAsset: String {
    case menuBarIcon = "MenuBarIcon"
    case refresh = "Refresh"
    case trash = "Trash"

    var image: Image {
        Image(rawValue)
    }
}
