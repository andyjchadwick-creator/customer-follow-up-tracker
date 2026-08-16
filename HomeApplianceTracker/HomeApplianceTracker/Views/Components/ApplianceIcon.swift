import SwiftUI
import UIKit

/// The appliance's photo when it has one, otherwise its category glyph on a
/// tinted rounded square.
struct ApplianceIcon: View {
    let appliance: Appliance
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let photoData = appliance.photoData, let image = UIImage(data: photoData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                appliance.category.tint.opacity(0.18)
                    .overlay {
                        Image(systemName: appliance.category.symbolName)
                            .font(.system(size: size * 0.44))
                            .foregroundStyle(appliance.category.tint)
                    }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 16) {
        ApplianceIcon(appliance: Appliance(name: "Furnace", category: .hvac))
        ApplianceIcon(appliance: Appliance(name: "Fridge", category: .refrigerator), size: 72)
    }
    .padding()
}
