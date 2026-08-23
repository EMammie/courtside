import SwiftUI
import CourtsideEngine

public struct CourtsideRootView: View {
    public init() {}

    public var body: some View {
        GameCardView(source: GameSimulator())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.primary.opacity(0.03))
    }
}

#Preview {
    CourtsideRootView()
}
