//
//  ptsLiveActivity.swift
//  pts
//
//  Created by dominick bartenope on 4/29/24.
//

import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents
import OneSignalFramework
import OneSignalLiveActivities

/* OCTO DEBUG */
typealias ChargingSessionActivityContentState = ChargeSessionActivityAttributes.ContentState

struct ChargeSessionActivityAttributes: OneSignalLiveActivityAttributes {
    struct ContentState: OneSignalLiveActivityContentState {
        let chargingSessionStatus: RawWidgetChargingSessionStatus
        let kwh: Double?
        let soc: Double?
        let lastUpdated: TimeInterval
        let estimatedSpend: WidgetMoney?
        var onesignal: OneSignalLiveActivities.OneSignalLiveActivityContentStateData?
        
        var decimalSOC: Double? {
            if let soc { soc / 100 } else { nil }
        }
        
        var displayKwh: Double? {
            guard let kwh else { return nil }
            return round(kwh * 100) / 100.0
        }
    }

    var onesignal: OneSignalLiveActivities.OneSignalLiveActivityAttributeData
    let sessionId: Int32
    let startTime: TimeInterval
    let chargePointPhysicalReference: String
    
    var startDate: Date {
        Date(timeIntervalSince1970: startTime)
    }
}

enum RawWidgetChargingSessionStatus: String, CaseIterable, Codable {
    case processingStartCommand = "PROCESSING_START_COMMAND"
    case waitingForCPOToProcessStartCommand = "WAITING_FOR_CPO_TO_PROCESS_START_COMMAND"
    case waitingForSessionToStart = "WAITING_FOR_SESSION_TO_START"
    case startCommandRejectedByBroker = "START_COMMAND_REJECTED_BY_BROKER"
    case startCommandRejectedByCPO = "START_COMMAND_REJECTED_BY_CPO"
    case potentialTimeout = "POTENTIAL_TIMEOUT"
    case sessionManuallyCreatedByEJN = "SESSION_MANUALLY_CREATED_BY_EJN"
    case sessionOngoing = "SESSION_ONGOING"
    case processingStopCommand = "PROCESSING_STOP_COMMAND"
    case waitingForCPOToProcessStopCommand = "WAITING_FOR_CPO_TO_PROCESS_STOP_COMMAND"
    case waitingForSessionToStop = "WAITING_FOR_SESSION_TO_STOP"
    case processingUnlockCommand = "PROCESSING_UNLOCK_COMMAND"
    case waitingForCPOToProcessUnlockCommand = "WAITING_FOR_CPO_TO_PROCESS_UNLOCK_COMMAND"
    case waitingForSessionToUnlock = "WAITING_FOR_SESSION_TO_UNLOCK"
    case stopCommandRejectedByBroker = "STOP_COMMAND_REJECTED_BY_BROKER"
    case stopCommandRejectedByCPO = "STOP_COMMAND_REJECTED_BY_CPO"
    case unlockCommandRejectedByBroker = "UNLOCK_COMMAND_REJECTED_BY_BROKER"
    case unlockCommandRejectedByCPO = "UNLOCK_COMMAND_REJECTED_BY_CPO"
    case sessionDismissed = "SESSION_DISMISSED"
    case sessionInvalidatedByEJN = "SESSION_INVALIDATED_BY_EJN"
    case sessionComplete = "SESSION_COMPLETED"
    case sessionInvalidatedByCPO = "SESSION_INVALIDATED_BY_CPO"
    case invalid = "INVALID"
}

struct WidgetMoney: Codable, Hashable {
    let value: Double
    let isoCode: String
}

struct ChargeSessionDebugWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ChargeSessionActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("⚡ Charge Session Debug")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Text(context.state.chargingSessionStatus.rawValue)
                        .font(.caption2)
                        .foregroundColor(.yellow)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                Divider().background(Color.white.opacity(0.3))
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Session ID: \(context.attributes.sessionId)")
                        Text("CPR: \(context.attributes.chargePointPhysicalReference)")
                        Text("Start: \(context.attributes.startDate.formatted(.dateTime.hour().minute().second()))")
                    }
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("kWh: \(context.state.displayKwh.map { String(format: "%.2f", $0) } ?? "—")")
                        Text("SOC: \(context.state.soc.map { String(format: "%.0f%%", $0) } ?? "—")")
                        if let spend = context.state.estimatedSpend {
                            Text("\(String(format: "%.2f", spend.value)) \(spend.isoCode)")
                        } else {
                            Text("Spend: —")
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
                }
            }
            .padding()
            .activityBackgroundTint(Color(red: 0.1, green: 0.1, blue: 0.2))
            .activitySystemActionForegroundColor(Color.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading) {
                        Text("Session")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text("#\(context.attributes.sessionId)")
                            .font(.headline)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing) {
                        Text("SOC")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text(context.state.soc.map { String(format: "%.0f%%", $0) } ?? "—")
                            .font(.headline)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.chargingSessionStatus.rawValue)
                        .font(.caption)
                        .foregroundColor(.yellow)
                }
            } compactLeading: {
                Text("⚡")
            } compactTrailing: {
                Text(context.state.soc.map { String(format: "%.0f%%", $0) } ?? "—")
                    .font(.caption2)
            } minimal: {
                Text("⚡")
            }
            .keylineTint(Color.yellow)
        }
    }
}
/* END OCTO DEBUG */

/* Using Push To Start */
struct ptsAttributes: OneSignalLiveActivityAttributes {
    public struct ContentState: OneSignalLiveActivityContentState{
        
        // Dynamic stateful properties about your activity go here!
        var emoji: String
        var onesignal: OneSignalLiveActivityContentStateData?
    }
    // Fixed non-changing properties about your activity go here!
    var name: String
    var onesignal: OneSignalLiveActivityAttributeData
}


struct ptsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ptsAttributes.self) { context in
            let isStale = context.isStale // This should flip to true after the stale date
            //We can then set up a ternary in the widget UI to change it based on the ActivityState
            if !isStale{
                VStack {
                    Text("\(context.attributes.name) \(context.state.emoji)")
                        .activityBackgroundTint(Color.cyan)
                        .activitySystemActionForegroundColor(Color.black)
                }
            }  else {
                VStack {
                    Text("Please open the app to continue to receive updates")
                }
            }
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "deeplink://liveactivity/pts"))
            .keylineTint(Color.red)
        }
    }
}

/* Manual Button Click Launch */
struct CountDownAttributes: OneSignalLiveActivityAttributes {
    public struct ContentState: OneSignalLiveActivityContentState{
        var dynamicData: String
        public var onesignal: OneSignalLiveActivityContentStateData?
    }
    var staticData: String
    var timer: ClosedRange<Date>
    var onesignal: OneSignalLiveActivityAttributeData
}

struct CountDownActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CountDownAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("\(context.attributes.staticData) \(context.state.dynamicData)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)
            Text(timerInterval: context.attributes.timer, countsDown: true)
                .multilineTextAlignment(.center)
                .frame(width: 40)
                .font(.caption2).foregroundColor(.black)
            
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.dynamicData)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.dynamicData)")
            } minimal: {
                Text(context.state.dynamicData)
            }
            .widgetURL(URL(string: "deeplink://liveactivity/countdown"))
            .keylineTint(Color.red)
        }
    }
}


struct RideShareAttributes: OneSignalLiveActivityAttributes {
    public struct ContentState: OneSignalLiveActivityContentState{
        
        // Dynamic stateful properties about your activity go here!
        var progress: Double = 0
        var onesignal: OneSignalLiveActivityContentStateData?
    }
    // Fixed non-changing properties about your activity go here!
    var driverName: String
    var arrivalTime: String
    var onesignal: OneSignalLiveActivityAttributeData
}

struct RideShareActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RideShareAttributes.self) { context in
            let isStale = context.isStale // This should flip to true after the stale date
            //We can then set up a condition check in the widget UI to change it based on the ActivityState
            VStack(alignment: .leading) {
                // Header: Logo and ETA
                HStack {
                    Text("drivr 🚐") // Simple text logo
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Text("ETA \(context.attributes.arrivalTime)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                }
                .padding(.top, 10)
                
                Spacer() // Push title down slightly
                
                // Main Title
                if !isStale {
                    Text("Your driver \(context.attributes.driverName) is on the way!")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.bottom, 15) // Add space before progress bar
                } else {
                    Text("Please Click Here To Refresh")
                }
                
                // Modern Progress Bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background track
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.gray.opacity(0.3))
                            .frame(height: 8)
                        
                        // Progress indicator
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [.blue, .cyan]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * context.state.progress, height: 8)
                        
                        // Car indicator
                        Image(systemName: "car.fill")
                            .foregroundColor(.white)
                            .offset(x: (geometry.size.width - 20) * context.state.progress)
                            .font(.system(size: 16))
                    }
                }
                .frame(height: 20)
                .padding(.horizontal)

                // Location markers
                HStack {
                    Text("🏢")
                    Spacer()
                    Text("🏠")
                    Spacer()
                    Text("✈️")
                }
                .font(.title3)
                .padding(.horizontal)
                .padding(.bottom, 3)

            }
            .padding(.horizontal)
            .activityBackgroundTint(Color.black) // Dark background like the image
            .activitySystemActionForegroundColor(Color.white) // Make system elements white
            
        } dynamicIsland: { context in
            // Calculate car position and display simplified progress for Dynamic Island
            let progressIndicator: String = {
                switch context.state.progress {
                case ..<0.25: return "🏢.."
                case 0.25..<0.5: return "🚗..🏠"
                case 0.5..<0.75: return "🏠..✈️"
                default: return "✈️ Arrived"
                }
            }()
            
            return DynamicIsland {
                // Expanded UI
                DynamicIslandExpandedRegion(.leading) {
                    Text("Driver")
                        .font(.caption)
                    Text(context.attributes.driverName)
                        .font(.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("ETA")
                        .font(.caption)
                    Text(context.attributes.arrivalTime)
                        .font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    // Using the calculated progressIndicator
                    Text(progressIndicator)
                        .font(.caption)
                    
                }
            } compactLeading: {
                // Compact Leading: Show Car
                Text("🚗")
            } compactTrailing: {
                // Compact Trailing: Show ETA
                Text(context.attributes.arrivalTime)
                    .font(.caption)
            } minimal: {
                // Minimal: Show Car
                Text("🚗")
            }
            .keylineTint(Color.blue) // Match progress bar color
        }
    }
}

