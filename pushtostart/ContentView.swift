import SwiftUI
import Combine
import WebKit
import ActivityKit
import OneSignalFramework
import OneSignalLiveActivities

struct ContentView: View {
    @ObservedObject var viewModel: LiveActivityViewModel
    @ObservedObject var urlVM: URLViewModel
    @ObservedObject var locationVM: LocationManager
    @State private var navigateToSecondScreen = false
    @State private var navigateToCustomURLScreen = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 40) {
                if let location = locationVM.userLocation {
                    Text("Lat: \(location.latitude)")
                    Text("Long: \(location.longitude)")
                } else {
                    Text("Location Not Available")
                }

                Button("Start Live Activity Token") {
                    viewModel.startLiveActivity()
                    OneSignal.User.addTag(key: "live_activity", value: "true")
                }

                Button("Call enter() Again (same token)") {
                    viewModel.callEnterAgain()
                }
                .disabled(viewModel.capturedToken == nil)

                if let token = viewModel.capturedToken {
                    Text("Token: \(token.prefix(16))...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(urlVM.url)
                    .padding()

                NavigationLink(destination: MySecondScreen(), isActive: $navigateToSecondScreen) {
                    EmptyView()
                }
                NavigationLink(destination: CustomUrlScreen(), isActive: $navigateToCustomURLScreen) {
                    EmptyView()
                }
            }
            .onChange(of: urlVM.url) { newValue in
                if newValue == "https://slash-magic-cloak.glitch.me" {
                    navigateToSecondScreen = true
                    OneSignal.InAppMessages.addTrigger("test", withValue: "true")
                } else if newValue == "https://google.com" {
                    navigateToCustomURLScreen = true
                    OneSignal.InAppMessages.addTrigger("show_again", withValue: "true")
                    OneSignal.InAppMessages.addTrigger("show_again", withValue: "false")
                    OneSignal.InAppMessages.addTrigger("show_again", withValue: "true")
                }
            }
        }
    }
}

struct MySecondScreen: View {
    var body: some View {
        Text("Opened from deeplink")
    }
}

struct CustomUrlScreen: View {
    var body: some View {
        Text("Opened from Custom URL Scheme")
    }
}

class URLViewModel: ObservableObject {
    @Published var url: String

    init() {
        url = "Support Demo"
    }

    func handleURL(_ url: String) {
        print("handling URL")
        self.url = url
    }
}

class LiveActivityViewModel: ObservableObject {
    var active: Bool = false
    @Published var capturedToken: String? = nil
    private let activityId = "button_launch"

    func startLiveActivity() {
        let future = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        let osAttributes = OneSignalLiveActivityAttributeData.create(activityId: activityId)
        let attributes = CountDownAttributes(
            staticData: "Launched from button click",
            timer: Date.now...future,
            onesignal: osAttributes
        )
        let contentState = CountDownAttributes.ContentState(dynamicData: "😀", onesignal: nil)

        do {
            let activity = try Activity<CountDownAttributes>.request(
                attributes: attributes,
                contentState: contentState,
                pushType: .token
            )

            // Capture initial static token immediately after request
            if let pushToken = activity.pushToken {
                let token = pushToken.map { String(format: "%02x", $0) }.joined()
                print("[PTU] Initial token captured: \(token)")
                self.capturedToken = token
            }

            // Listen for token rotations
            Task {
                for await pushToken in activity.pushTokenUpdates {
                    let token = pushToken.map { String(format: "%02x", $0) }.joined()
                    print("[PTU] Token updated: \(token)")
                    await MainActor.run {
                        self.capturedToken = token
                    }
                }
            }

            // State observer
            Task {
                for await state in activity.activityStateUpdates {
                    print("[LA] State update: \(state)")
                }
            }

            active = true
        } catch {
            print("[LA] Failed to start: \(error.localizedDescription)")
        }
    }

    func callEnterAgain() {
        guard let token = capturedToken else {
            print("[enter()] No token captured - start a live activity first")
            return
        }
        print("[enter()] Calling enter() again with same token: \(token)")
        OneSignal.LiveActivities.enter(activityId, withToken: token)
    }
}
