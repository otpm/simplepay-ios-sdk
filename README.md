# SimplePay iOS SDK

The official iOS SDK for SimplePay - a modern payment processing platform.
This SDK enables seamless integration of SimplePay's payment services into your iOS application, providing a secure
and user-friendly payment experience. The SDK presents a complete, ready-made checkout; your app only starts it and
receives the result.

## Features

- Easy integration with minimal setup: add the package, initialize once, present the payment
- 3DS two-factor authentication, including bank app (out-of-band) challenges
- Various payment methods:
  - Bank Card (card payments)
  - Simple Wallet (saved cards, Simple App payment)
  - Qvik Transfer (through banking app, QR payment)
  - Apple Pay
- Simple account: email login with two-factor authentication, Google, Apple and Facebook login, registration,
  stay logged in
- SwiftUI and UIKit APIs
- Adaptive layouts, with landscape, iPad and foldable device support
- Full accessibility support including VoiceOver and Dynamic Type text scaling
- Dark mode, following the system appearance
- Hungarian and English user interface

## Architecture & Design

The SDK is built following industry best practices:

- **Shared core** - Payment logic (API, validation, polling, 3DS orchestration, Simple login and secure storage) comes
  from the SimplePay Kotlin Multiplatform SDK, which is also used by the Android SDK. This SDK adds the iOS UI,
  navigation and platform integration on top
- **SwiftUI** - Every screen is native SwiftUI, also when presented from a UIKit app
- **MVVM Pattern** - Observation-based view models for reactive UI and testable business logic
- **Swift Concurrency** - Built in the Swift 6 language mode with strict concurrency checking
- **Binary distribution** - Shipped as a signed XCFramework through Swift Package Manager

This architecture ensures the SDK is scalable, maintainable, and follows iOS development best practices.

## SDK Requirements

| Requirement             | Version         |
|:------------------------|:----------------|
| Minimum iOS version     | 18.0            |
| Xcode                   | 26.4 or later   |
| Swift Package Manager   | Swift tools 6.0 |

The SDK has no third-party dependencies that your app has to manage. The package depends on the SimplePay Kotlin
Multiplatform core ([simplepay-kmp-ios-sdk](https://github.com/otpm/simplepay-kmp-ios-sdk)), which brings the 3DS SDK
(`ThreeDS_SDK`); Swift Package Manager resolves both automatically.

Note: The SDK includes its own privacy manifest (`PrivacyInfo.xcprivacy`), so it is covered when you submit your app to
the App Store. The framework is signed by SimplePay Zrt. (Apple team `EULTY76QB8`), and Xcode shows this signature
when you add the package.

## Integration Guide

### 1. Add SDK Dependency

In Xcode, choose **File ▸ Add Package Dependencies…**, enter the repository URL and add the **SimplePaySDK** library
to your app target:

```
https://github.com/otpm/simplepay-ios-sdk
```

Or add it to your `Package.swift` (replace `<version>` with the latest release from the
[GitHub repository](https://github.com/otpm/simplepay-ios-sdk/releases)):

```swift
dependencies: [
    .package(url: "https://github.com/otpm/simplepay-ios-sdk", from: "<version>")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "SimplePaySDK", package: "simplepay-ios-sdk")
        ]
    )
]
```

### 2. Initialize the SDK

Initialize the SDK once, at app launch, with the target SimplePay environment:

```swift
import SimplePaySDK

@main
struct YourApp: App {
    init() {
        SimplePaySDK.initialize(environment: .production)
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

In a UIKit app, call it from `application(_:didFinishLaunchingWithOptions:)` in your `AppDelegate`.

Important: `SimplePayEnvironment` lets you select which SimplePay backend the SDK connects to. The SDK supports two
environments:

| Environment   | Use case                              |
|:--------------|:--------------------------------------|
| `.sandbox`    | Integration testing (no real charges) |
| `.production` | Live production payments              |

Optional parameters:

- `language:` sets the language of the payment screens (`.hungarian` or `.english`). By default the SDK uses the
  transaction's language, then the device language, then English.
- `logger:` receives the SDK's log lines through your own `SimplePaySDKLogger`. Card data is never logged.

### 3. Launch Payment Flow

Payments are started by your backend, not by the app. Create the payment with one of the
[server-side SDKs](https://portal.otpm.dev/hu/developer-tools/sdks/server-side-sdk/) or the [REST API](https://portal.otpm.dev/hu/developer-tools/api/overview/), and
pass two values from the start response to the app: the payment URL and the UUID hash. Your merchant secret key never
goes into the app.

The SDK always presents the payment full screen, closes it when the payment ends, and returns the result once.

Using SwiftUI:

```swift
import SimplePaySDK

struct CheckoutView: View {
    @State private var payment: SimplePayPayment?

    var body: some View {
        Button("Start Payment") {
            Task {
                // Ask your backend to start the payment
                let start = try await backend.startPayment(cart)
                payment = SimplePayPayment(
                    paymentUrl: start.paymentUrl,
                    paymentUuid: start.uuidHash
                )
            }
        }
        .simplePayPayment($payment) { result in
            handle(result)
        }
    }
}
```

Setting the binding starts the payment, and the SDK sets it back to `nil` when the payment ends.

Using UIKit:

```swift
import SimplePaySDK

final class CheckoutViewController: UIViewController {
    func startPayment(paymentUrl: String, uuidHash: String) {
        let payment = SimplePayPayment(paymentUrl: paymentUrl, paymentUuid: uuidHash)

        Task {
            let result = await SimplePaySDK.presentPayment(payment, from: self)
            handle(result)
        }
    }
}
```

A completion-handler variant, `presentPayment(_:from:onResult:)`, is also available.

### 4. Handle Payment Result

The SDK returns a `SimplePayPaymentResult`:

- **`.succeeded(transactionId:)`**: the payment was successful
- **`.cancelled(transactionId:)`**: the checkout was closed before a result was known
- **`.failed(SimplePayError)`**: the payment failed. `error.code` is a SimplePay error code from the table below

The transaction ID may be `nil` when the transaction itself could not be loaded.

```swift
func handle(_ result: SimplePayPaymentResult) {
    switch result {
    case .succeeded(let transactionId):
        // Payment successful
        print("Success! Transaction ID: \(transactionId)")
    case .cancelled(let transactionId):
        // Payment cancelled
        print("Cancelled, Transaction ID: \(transactionId ?? "-")")
    case .failed(let error):
        // Payment failed
        print("Failed with code: \(error.code), Transaction ID: \(error.transactionId ?? "-")")
    @unknown default:
        break
    }
}
```

Important: the result on the device is informational. Always confirm the final state of the payment on your backend,
through the IPN notification or a status query, before fulfilling the order.

### 5. Error Codes

| Code        |                Meaning                 |
|:------------|:--------------------------------------:|
| 5016        |  Timeout — payment session timed out   |
| 5017        |     Transaction cancelled by user      |
| 5026        | Transaction forbidden (possible fraud) |
| 5011        |      Invalid payment URL provided      |
| 5554 / 5555 |     Session initialization failure     |
| 1099        |         Internal server error          |
| 5000        |          Generic remote error          |
| 5813        |      Payment rejected by gateway       |
| 2030        |  Incorrect amount/Insufficient funds   |
| 2013        |      Insufficient funds on the card    |
| 2066        |          Card limit exceeded           |
| 5018        |    Transaction has already been paid   |
| 5710        |  Digital wallet payment token rejected |
| 2071        |      Card number rejected by bank      |
| 2072        |      Card expiry rejected by bank      |
| 2074        |   Card holder name rejected by bank    |
| 3012        |       3DS authentication failure       |
| 3501        |         3DS cancelled by user          |

The table lists the codes you are most likely to see. The SDK passes through other SimplePay error codes it receives
from the backend unchanged. The full list is in the [error codes](https://portal.otpm.dev/hu/developer-tools/api/error-codes/) reference.

### Optional: Simple app detection

After a successful payment, the SDK can suggest installing the Simple app when it is not on the device. To check this,
iOS requires your app to declare the `simple` URL scheme in its `Info.plist`:

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>simple</string>
</array>
```

Without this entry, payments work the same way, including paying in the Simple app. The SDK then only learns that
Simple is missing when opening it fails, so the suggestion appears only in that case.

### Optional: Apple Pay

Apple Pay appears on the digital wallet tab when your SimplePay account allows it and the device can pay with Apple Pay.
To turn it on:

1. Create a merchant identifier in your Apple Developer account and a Payment Processing Certificate from the CSR
   SimplePay provides.
2. Add the Apple Pay capability with this merchant identifier to your app target.
3. Pass the same merchant identifier when you initialize the SDK:

```swift
SimplePaySDK.initialize(
    environment: .production,
    applePay: SimplePayApplePay(merchantIdentifier: "merchant.com.example.shop")
)
```

Without `applePay`, the digital wallet tab tells the customer that Apple Pay is not available on their device.

## Support

For issues or questions, please contact the SimplePay support team or open an issue on the GitHub repository.

## Related Documentation

- [GitHub repository](https://github.com/otpm/simplepay-ios-sdk)
- [Server-side SDKs](https://portal.otpm.dev/hu/developer-tools/sdks/server-side-sdk/)
- [API reference](https://portal.otpm.dev/hu/developer-tools/api/overview/)
- [Error codes](https://portal.otpm.dev/hu/developer-tools/api/error-codes/)
- [Test card numbers](https://portal.otpm.dev/hu/developer-tools/testing/test-card-numbers/)

## License

The SDK is available under the [Apache-2.0](LICENSE) license.
