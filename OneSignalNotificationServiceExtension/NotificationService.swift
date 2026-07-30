import UserNotifications
import OneSignalExtension

class NotificationService: UNNotificationServiceExtension {
    var contentHandler: ((UNNotificationContent) -> Void)?
    var receivedRequest: UNNotificationRequest!
    var bestAttemptContent: UNMutableNotificationContent?

    // Note this extension only runs when `mutable_content` is set
    // Setting an attachment or action buttons automatically sets the property to true
    override func didReceive(_ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        self.receivedRequest = request
        print("Silent push test \(request)")
        self.contentHandler = contentHandler
        self.bestAttemptContent = (request.content.mutableCopy() as? UNMutableNotificationContent)
        
        if let bestAttemptContent = bestAttemptContent {

            if let customData = bestAttemptContent.userInfo["custom"] as? [String: Any],
               let additionalData = customData["a"] as? [String: Any] {

                if let jsonData = try? JSONSerialization.data(withJSONObject: additionalData, options: .prettyPrinted),
                   let jsonString = String(data: jsonData, encoding: .utf8) {
                    print("The additionalData dictionary in JSON format:\n\(jsonString)")
                } else {
                    print("Failed to convert additionalData to JSON format.")
                }
            }

            if let messageData = bestAttemptContent.userInfo["aps"] as? [String: Any],
               let apsData = messageData["alert"] as? [String: Any],
               let body = apsData["body"] as? String,
               let title = apsData["title"] as? String {
                print("The message contents is: \(body), message headings is: \(title)")
            } else {
                print("Unable to retrieve apsData")
            }

            OneSignalExtension.didReceiveNotificationExtensionRequest(self.receivedRequest,
                                                                      with: bestAttemptContent,
                                                                      withContentHandler: self.contentHandler)
        }    }

    override func serviceExtensionTimeWillExpire() {
        // Use this as an opportunity to deliver your "best attempt" at modified content, otherwise the original push payload will be used.
        if let contentHandler = contentHandler, let bestAttemptContent =  bestAttemptContent {
            OneSignalExtension.serviceExtensionTimeWillExpireRequest(self.receivedRequest, with: self.bestAttemptContent)
            contentHandler(bestAttemptContent)
        }
    }
}
