import SwiftUI

struct ContentView: View {
    @State private var wifiDead = false
    @State private var busy = false
    @State private var error: String?

    private let flagPath = "/var/mobile/Library/Preferences/com.you.wifikiller.flag"
    private let resultPath = "/var/mobile/Library/Preferences/com.you.wifikiller.result"

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.black, .purple],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack {
                Text("Wi-Fi Killer")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Circle()
                    .fill(wifiDead ? .red.opacity(0.25) : .green.opacity(0.25))
                    .frame(width: 180, height: 180)
                    .overlay {
                        Image(systemName: wifiDead ? "wifi.slash" : "wifi")
                            .font(.system(size: 70))
                            .foregroundStyle(wifiDead ? .red : .green)
                    }
                    .shadow(radius: 30)

                Button {
                    toggle()
                } label: {
                    Text(wifiDead ? "Вернуть Wi-Fi" : "Убить Wi-Fi")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(wifiDead ? .green : .red)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .disabled(busy)
                .padding(.horizontal, 40)

                if let error {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .onAppear {
            refresh()
        }
    }

    private func toggle() {
        busy = true
        error = nil
        let cmd = wifiDead ? "on" : "off"
        try? cmd.write(toFile: flagPath, atomically: true, encoding: .utf8)
        DispatchQueue.global().asyncAfter(deadline: .now() + 1.2) {
            DispatchQueue.main.async {
                busy = false
                refresh()
            }
        }
    }

    private func refresh() {
        if let s = try? String(contentsOfFile: resultPath, encoding: .utf8) {
            wifiDead = (s.trimmingCharacters(in: .whitespacesAndNewlines) == "dead")
        }
    }
}