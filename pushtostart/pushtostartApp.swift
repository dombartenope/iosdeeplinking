import SwiftUI
import ActivityKit
import OneSignalFramework
import OneSignalLiveActivities
import OneSignalOutcomes
import OneSignalInAppMessages
import Mixpanel
import Foundation
import CoreLocation

import CallKit
import PushKit

import UserNotifications

/* OFFLINE LOGGING IMPORTS */
//This enables the below "LOGGING" code blocks to log to the device console (offline)
//import Darwin
//import os.log
/* END OFFLINE LOGGING IMPORTS */

@main
struct pushtostartApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var urlViewModel = URLViewModel()
    @StateObject private var liveActivityViewModel = LiveActivityViewModel()
    @StateObject private var locationViewModel = LocationManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: liveActivityViewModel, urlVM: urlViewModel, locationVM: locationViewModel)
                .onAppear {
                    appDelegate.setURLViewModel(urlViewModel) // Pass the instance to AppDelegate
                }
                .onOpenURL { url in
                    // Custom scheme links, e.g. a Live Activity tap (deeplink://liveactivity/...)
                    urlViewModel.handleURL(url.absoluteString)
                }
        }
    }
}

/* LOGGING EXTENSION */
//Enable this to log to the device console (offline)
// extension OSLog {
//     private static var subsystem = Bundle.main.bundleIdentifier!
//     static let test = OSLog(subsystem: subsystem, category: "Test")
// }
/* END LOGGING EXTENSION */

class AppDelegate: UIResponder, UIApplicationDelegate, OSNotificationClickListener, OSInAppMessageClickListener, OSInAppMessageLifecycleListener, PKPushRegistryDelegate, CXProviderDelegate, OSNotificationLifecycleListener{
    
    /*
     Troubleshooting Instructions:
     The code in the onClick(event: OSNotificationClickEvent) function logs the notification's raw payload,
     additional data, and specifically checks for the presence of the "images" key within the nested "custom.a" dictionary.
     This logging helps diagnose any issues related to Carousel push notifications and their image data.
     Remove or comment out this section after verification to clean up console output.
     */
    
    /* OPEN SETTINGS ON APP LAUNCH*/
    //    func openSettings() {
    //        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
    //        guard UIApplication.shared.canOpenURL(settingsURL) else { return }
    //        UIApplication.shared.open(settingsURL){success in
    //            print("Settings Opened: \(success)")
    //        }
    //    }
    /* END OPEN SETTINGS ON APP LAUNCH*/
    

    /* VOIP LOGIC */
    // Since iOS 13, every VoIP push must be reported to CallKit as an incoming call,
    // or iOS kills the app and eventually stops delivering VoIP pushes to it.
    let callController = CXCallController()
    private lazy var callProvider: CXProvider = {
        let config = CXProviderConfiguration()
        config.supportsVideo = false
        config.maximumCallsPerCallGroup = 1
        config.supportedHandleTypes = [.generic]
        let provider = CXProvider(configuration: config)
        provider.setDelegate(self, queue: nil)
        return provider
    }()

    func pushRegistry(_ registry: PKPushRegistry, didUpdate pushCredentials: PKPushCredentials, for type: PKPushType) {
        print("==================== VOIP ====================")
        let tokenData = pushCredentials.token
        let tokenString = tokenData.map { String(format: "%02x", $0) }.joined()
        print("VoIP Push Token: \(tokenString)")
    }
    
    func pushRegistry(_ registry: PKPushRegistry, didReceiveIncomingPushWith payload: PKPushPayload, for type: PKPushType, completion: @escaping () -> Void) {
        print("==================== VOIP RECEIVED ====================")
        print("VoIP payload: \(payload.dictionaryPayload)")
        guard type == .voIP else {
            completion()
            return
        }
        // Caller name comes from a "caller" key in the payload, if present
        let caller = payload.dictionaryPayload["caller"] as? String ?? "OneSignal Demo"
        let update = CXCallUpdate()
        update.remoteHandle = CXHandle(type: .generic, value: caller)
        update.localizedCallerName = caller
        update.hasVideo = false
        callProvider.reportNewIncomingCall(with: UUID(), update: update) { error in
            if let error {
                print("[CallKit] Failed to report incoming call: \(error.localizedDescription)")
            }
            completion()
        }
    }

    // CXProviderDelegate: this demo has no real audio, so answering just ends the call
    func providerDidReset(_ provider: CXProvider) {
        print("[CallKit] Provider reset")
    }

    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        print("[CallKit] Answered call \(action.callUUID)")
        action.fulfill()
        provider.reportCall(with: action.callUUID, endedAt: Date(), reason: .remoteEnded)
    }

    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        print("[CallKit] Ended call \(action.callUUID)")
        action.fulfill()
    }
    /* END VOIP LOGIC */
    
    
    private var urlVM: URLViewModel?
    private var lastExternalId: String?
    
    func setURLViewModel(_ urlViewModel: URLViewModel) {
        self.urlVM = urlViewModel
    }
    
    /* ONLY SHOW LANDSCAPE IAM */
    private func handleOrientationChange() {
        if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0 is UIWindowScene }) as? UIWindowScene {
            if windowScene.interfaceOrientation.isLandscape {
                print("OneSignalAppCode: current orientation is landscape")
                OneSignal.InAppMessages.addTrigger("correct_orientation", withValue: "true")
            } else {
                print("OneSignalAppCode: current orientation is portrait")
            }
        } else {
            print("OneSignalAppCode: Unable to determine window scene orientation")
        }
    }
    /* END ONLY SHOW LANDSCAPE IAM */

    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        //START Authorize OS Notification Carousel Category
        // Register carousel category SYNCHRONOUSLY before OneSignal initializes
        if #available(iOS 10.0, *) {
            let categoryIdentifier = "OSNotificationCarousel"
            let carouselNext = UNNotificationAction(identifier: "OSNotificationCarousel.next", title: ">>", options: [])
            let carouselPrevious = UNNotificationAction(identifier: "OSNotificationCarousel.previous", title: "<<", options: [])
            let carouselCategory = UNNotificationCategory(identifier: categoryIdentifier, actions: [carouselNext, carouselPrevious], intentIdentifiers: [], options: [])
            UNUserNotificationCenter.current().setNotificationCategories([carouselCategory])
            print("Registered OSNotificationCarousel category")
        }
        //END Authorize OS Notification Carousel Category

        self.handleOrientationChange()
        
        NotificationCenter.default.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.handleOrientationChange()
        }
        
        /* LOGGING REDIRECT */
        //Enable this to log to the device console (offline)
        //        if true {
        //            // if no terminal is attached to stderr
        //            let documentsUrl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        //            let logfileUrl = documentsUrl.appendingPathComponent("out.log")
        //            logfileUrl.withUnsafeFileSystemRepresentation { path in
        //                guard let path = path else {
        //                    return
        //                }
        //                print("redirect stderr and stderr to: \(String(cString: path))")
        //                let file = fopen(path, "a")
        //                assert(file != nil, String(cString: strerror(errno)))
        //                let fd = fileno(file)
        //                assert(fd >= 0, String(cString: strerror(errno)))
        //                let result1 = dup2(fd, STDERR_FILENO)
        //                assert(result1 >= 0, String(cString: strerror(errno)))
        //                let result2 = dup2(fd, STDOUT_FILENO)
        //                assert(result2 >= 0, String(cString: strerror(errno)))
        //
        //                os_log("* os_log: Test", log: OSLog.test, type: .debug)
        //                print("* print: Test")
        //                NSLog("* NSLog: Test")
        //            }
        //        }
        /* END LOGGING REDIRECT */
        
        /* LOGGING CALL */
        //Enable this to log to the device console (offline)
        //         os_log("os_log: Test", log: OSLog.test, type: .debug)
        //         print("print: Test")
        //         NSLog("NSLog: Test")
        /* END LOGGING CALL */
        
        
        /* VOIP LOGIC */
        
        let voipRegistry = PKPushRegistry(queue: DispatchQueue.main)
        voipRegistry.delegate = self
        voipRegistry.desiredPushTypes = [.voIP]
        
        /* END VOIP LOGIC*/
        
        /* MIXPANEL INTEGRATION -- DISABLED FOR PURPOSE OF DEMO
         Mixpanel.initialize(token: ConfigManager.mixpanelToken, trackAutomaticEvents: false)
         Mixpanel.mainInstance().track(event: "Signed Up", properties: [
         "Signup Type": "Referral",
         ])
         Mixpanel.mainInstance().identify(distinctId: "dominick@onesignal.com");
         Mixpanel.mainInstance().people.set(properties: [ "plan":"Premium", "$email":"dominick@onesignal.com", "User ID":"dom12345"])
         */
        
        //SDK SET UP
        OneSignal.Debug.setLogLevel(.LL_VERBOSE)
        //        OneSignal.setConsentRequired(true)
        //        OneSignal.setConsentGiven(false)
//        let appId = "c78671ca-6d42-4d5b-98c1-f0775e95d0f4"
        let appId = "d7af5f68-8658-444c-9c86-cdbdf220aab7"
        OneSignal.initialize(appId, withLaunchOptions: launchOptions)
        /* OPEN SETTINGS ON LAUNCH */
        //        openSettings()
        /* END OPEN SETTINGS ON LAUNCH */
        
        //HARD CODED PERMISSION PROMPT
        //        OneSignal.InAppMessages.addTrigger("prompt", withValue:"true")
        //IN APP MESSAGE PERMISSION (ONLY USE ↑ ONE ↓ AT A TIME)
        OneSignal.Notifications.requestPermission({ accepted in
            print("OneSignalAppCode \(accepted)")
        }, fallbackToSettings: true)
        
        OneSignal.Notifications.addClickListener(self)
        OneSignal.Notifications.addForegroundLifecycleListener(self)
        
        // Re-register carousel category AFTER OneSignal initializes to ensure it's not overwritten
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            UNUserNotificationCenter.current().getNotificationCategories { existingCategories in
                var categories = existingCategories
                let carouselNext = UNNotificationAction(identifier: "OSNotificationCarousel.next", title: "👉", options: [])
                let carouselPrevious = UNNotificationAction(identifier: "OSNotificationCarousel.previous", title: "👈", options: [])
                let carouselCategory = UNNotificationCategory(identifier: "OSNotificationCarousel", actions: [carouselNext, carouselPrevious], intentIdentifiers: [], options: [])
                categories.insert(carouselCategory)
                UNUserNotificationCenter.current().setNotificationCategories(categories)
                print("Re-registered OSNotificationCarousel category after OneSignal init. Total categories: \(categories.count)")
            }
        }
        
        
        /* USER LOGIC */
        
        OneSignal.login("ios_test")
//        OneSignal.updateUserJwt(externalId: "dom123", token: onesignalJWT)
        let tagList = OneSignal.User.getTags()
        print("OneSignalAppCode User Tags from getTags() called before addTag: \(tagList)")
        
        OneSignal.User.addTag(key: "mlb_test2", value: "true")
        OneSignal.InAppMessages.addTrigger("ios", withValue: "true")
//        Thread.sleep(forTimeInterval: 5)
//        OneSignal.logout()
        
        
        /* END USER LOGIC */

        /* Local Cache of data tags*/
        // Read the tag cache again 5s later without blocking the main thread
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            print("OneSignalAppCode User Tags from getTags() called 5s after addTag: \(OneSignal.User.getTags())")
        }
        
        /* LIVE ACTIVITY */
        // PUSH TO START LISTENER
        OneSignal.LiveActivities.setup(ptsAttributes.self)
        OneSignal.LiveActivities.setup(ChargeSessionActivityAttributes.self)
        OneSignal.LiveActivities.setup(RideShareAttributes.self)
        
        if #available(iOS 16.1, *) {
            observeLiveActivityPermissionChanges()
        }
        
        //LOCATION PERMISSIONS
        
        
        //IAM LOGIC
        
        OneSignal.InAppMessages.addClickListener(self)
        print("IAMTRIGGER")
        OneSignal.InAppMessages.addTrigger("test", withValue: "true")
        print("IAMTRIGGER")
        
        OneSignal.InAppMessages.addLifecycleListener(self)
        
        print("OneSignalAppCode User Tags from getTags() called before return: \(OneSignal.User.getTags())")
        
        
        
        
        return true
    }
    
    
    
    func onDidDisplay(event: OSInAppMessageDidDisplayEvent) {
        print("OSInAppMessageLifecycleListener: onDidDisplay Message: \(event.message.messageId)")
        displayStart = Date()
    }
    
    
    @available(iOS 16.1, *)
    private func observeLiveActivityPermissionChanges() {
        let authInfo = ActivityAuthorizationInfo()
        Task.detached(priority: .background) {
            for await enabled in authInfo.activityEnablementUpdates {
                if enabled {
                    print("User Clicked Allow")
                } else {
                    print("User Clicked Don't Allow")
                }
            }
        }
    }
    
    
    func onClick(event: OSInAppMessageClickEvent){
        let actionId = event.result.actionId
        if actionId == "https://google.com" {
            self.urlVM?.handleURL(actionId!)
        }
    }
    
    func onWillDisplay(event: OSNotificationWillDisplayEvent) {
        print("FOREGROUND HANDLER")
        //        print("Preventing Notification From Being Shown...")
        //        event.preventDefault()
    }
    
    func onClick(event: OSNotificationClickEvent) {
        // Debug troubleshooting section for Carousel push notification payload and images
        // This can be removed after verification
        
        print("--- OSNotificationClickEvent received ---")
        print("Notification Payload: \(String(describing: event.notification.rawPayload))")
        print("Additional Data: \(event.notification.additionalData ?? [:])")
        if let custom = event.notification.rawPayload as? [String: Any],
           let customObj = custom["custom"] as? [String: Any],
           let aObj = customObj["a"] as? [String: Any],
           let imagesStr = aObj["images"] as? String {
            print("[Carousel] Images key found! Value: \(imagesStr)")
            let imagesArray = imagesStr.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            print("[Carousel] Parsed images array: \(imagesArray)")
            if imagesArray.isEmpty {
                print("[Carousel] WARNING: Images array is empty!")
            }
        } else {
            print("[Carousel] WARNING: Images key missing or not found in expected place!")
        }
        
        
        if let launchURL = event.notification.launchURL {
            DispatchQueue.main.async {
                if let launchURLStr = launchURL as? String {
                    self.urlVM?.handleURL(launchURLStr)
                    print(launchURLStr)
                } else if let url = launchURL as? URL {
                    self.urlVM?.handleURL(url.absoluteString)
                    print(url.absoluteString)
                } else {
                    print("launchURL is neither String nor URL: \(launchURL)")
                }
            }
        }
        //let rawOSPayload: String? = event.notification.rawPayload
        guard let iOSAttachments = event.notification.rawPayload as NSDictionary? as? [String: Any] else {return}
        print(iOSAttachments)
        
        if let customScheme = event.notification.additionalData {
            if let stringValue = customScheme["url"] as? String {
                self.urlVM?.handleURL(stringValue) // Use the shared instance
            } else {
                print("The value is invalid")
            }
        }
        
    }
    
    /* LISTEN FOR IMPRESSION DURATION */
    private var displayStart: Date?
    
    
    func onDidDismiss(event: OSInAppMessageDidDismissEvent) {
        guard let start = displayStart else { return }
        let viewDuration = Date().timeIntervalSince(start)
        print("In-App WebView viewed for \(viewDuration) sec")
        displayStart = nil
        
    }
    
    /*CHECK EXISTING LOCATION */
    func locationPermissions() -> Void{}
        
}
