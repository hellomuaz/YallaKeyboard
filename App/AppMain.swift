import SwiftUI
import UIKit

@main
struct YallaKeyboardApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var testText = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Keyboard enable karne ka tareeqa")) {
                    Text("1. iPhone Settings kholen")
                    Text("2. General > Keyboard > Keyboards")
                    Text("3. Add New Keyboard > Yalla Keyboard")
                    Text("4. Keyboard ke naam par tap karke Allow Full Access OFF hi rehne dein, zaroorat nahi")
                    Text("5. Kisi bhi text box mein globe key dabake Yalla Keyboard chunen")
                }

                Section(header: Text("Settings kholen")) {
                    Button("iPhone Settings kholen") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section(header: Text("Yahan keyboard test karen")) {
                    TextField("Yahan tap karen", text: $testText)
                }
            }
            .navigationTitle("Yalla Keyboard")
        }
        .navigationViewStyle(.stack)
    }
}
