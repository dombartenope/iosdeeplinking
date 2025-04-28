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
                Button("Start Live Activity Token"){
                    viewModel.startLiveActivity()
                    OneSignal.User.addTag(key:"live_activity", value:"true")
                }
                Text(urlVM.url)
                    .padding()
                NavigationLink(destination: MySecondScreen(), isActive: $navigateToSecondScreen) {
                    EmptyView() // This creates a hidden link
                }
                
                
                NavigationLink(destination: CustomUrlScreen(), isActive: $navigateToCustomURLScreen) {
                    EmptyView() // This creates a hidden link
                }
            }.onChange(of: urlVM.url) { newValue in
                
                if newValue == "https://slash-magic-cloak.glitch.me" {
                    navigateToSecondScreen = true // Trigger navigation when URL is updated from Universal Link
                    OneSignal.InAppMessages.addTrigger("test", withValue: "true")
                } else if newValue == "customscheme://test" {
                    navigateToCustomURLScreen = true // Trigger navigation when URL is updated from Custom URL Scheme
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
    
    //    init() {
    //        OneSignal.LiveActivities.setup(ptsAttributes.self)
    //    }
    
    var active: Bool = false
    
    
    func startLiveActivity() {
        let future = Calendar.current.date(byAdding: .minute, value: (Int(15) ), to: Date())!
        let osAttributes = OneSignalLiveActivityAttributeData.create(activityId: "button_launch")
        let attributes = CountDownAttributes(staticData: "Launched from button click", timer: Date.now...future, onesignal: osAttributes)
            let contentState = CountDownAttributes.ContentState(dynamicData:"😀", onesignal: nil)
            do {
                let activity = try Activity<CountDownAttributes>.request(
                    attributes: attributes,
                    contentState: contentState,
                    pushType: .token)
                Task {
                    for await state in activity.activityStateUpdates {
                        print("LA state update: \(state)")
                        //If you wanted to do something based on the state, you would use this:
                    }
                }
            } catch {
                print(error.localizedDescription)
            }
        }
    
}
