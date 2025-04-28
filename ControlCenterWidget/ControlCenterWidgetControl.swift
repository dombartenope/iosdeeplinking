//
//  ControlCenterWidgetControl.swift
//  ControlCenterWidget
//
//  Created by dominick bartenope on 4/23/25.
//

import AppIntents
import SwiftUI
import WidgetKit

struct ControlCenterWidgetControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.dom.support.ControlCenterWidget"
        ){
            ControlWidgetButton(action: SendNotificationIntent()) {
                Text("Send Notification")
                Image(systemName: ControlManager.shared.isSent
                        ? "paperplane.fill"
                        : "bell.fill"
                    )
                    .tint(.blue)            }
        }
        .pushHandler(RefreshPushHandler.self)
        .displayName("Push Notification")
        .description("Send a push notification")
    }
}


struct RefreshPushHandler: ControlPushHandler {
    func pushTokensDidChange(controls: [ControlInfo]) {
        ControlCenter.shared.reloadControls(ofKind: "com.dom.support.ControlCenterWidget")
        print("PUSH TOKEN DID CHANGE: \(controls)")
    }
}


struct SendNotificationIntent : AppIntent {
    static var title: LocalizedStringResource = "Send Notification"
    
    init(){
        //Manual Reload of Controls
        //ControlCenter.shared.reloadControls(ofKind: "com.dom.support.ControlCenterWidget")
    }
    
    func perform() async throws -> some IntentResult {
        ControlManager.shared.sendOneSignalNotification()
        ControlManager.shared.isSent.toggle()
        return .result()
    }
    
}
