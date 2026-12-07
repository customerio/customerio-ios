import SwiftUI

extension View {
    @ViewBuilder
    func onValueChange<Value: Equatable>(of value: Value, perform action: @escaping (Value) -> Void) -> some View {
        if #available(iOS 17.0, *) {
            onChange(of: value) { _, newValue in
                action(newValue)
            }
        } else {
            onChange(of: value, perform: action)
        }
    }

    // Adds a border around View for convenience during development. Be able to view the size easily.
    func debugSize() -> some View {
        border(Color.random, width: 1)
    }

    func hideKeyboard() { // this also makes all TextFields lose focus
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
