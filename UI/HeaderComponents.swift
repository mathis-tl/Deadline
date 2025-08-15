import SwiftUI

struct HeaderHero: View {
    var body: some View {
        Image("Deadline")
            .resizable()
            .renderingMode(.original)
            .scaledToFit()
            .frame(height: 32)          // 32–36 pt = safe
            .padding(.vertical, 4)      // confort visuel
    }
}

