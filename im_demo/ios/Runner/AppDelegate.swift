// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import Flutter
import Foundation
import MetricKit
import Network
import UIKit
import UserNotifications
import WebKit
import BuglyPro

@main
@objc class AppDelegate: FlutterAppDelegate {
    var isForeground = false
    private let hangDiagnosticsCollector = HangDiagnosticsCollector()
    // TODO: 填写 Bugly 专业版的 AppID / AppKey
    private let buglyProAppId: String = "bd65b1504b"
    private let buglyProAppKey: String = "093a83ea-4516-4040-a4ff-5979a60c2545"
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        setupBuglyPro()
        hangDiagnosticsCollector.start()
        // 注册空方法，防止dart调用时报错找不到方法
        let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
        let methodChannel = FlutterMethodChannel(name: "com.gomall.chat/channel",
                                                 binaryMessenger: controller.binaryMessenger)

        methodChannel.setMethodCallHandler{ (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
            if call.method == "pushMessage" {
                let ret = [String: String]()
               result(ret)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }

        let proxyChannel = FlutterMethodChannel(
            name: "proxy",
            binaryMessenger: controller.binaryMessenger
        )

        proxyChannel.setMethodCallHandler { [weak self] call, result in
            switch call.method {
            case "setProxy":
                self?.handleSetProxy(call: call, result: result)
            case "clearProxy":
                self?.handleClearProxy(result: result)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        
        registerAPNS()
        GeneratedPluginRegistrant.register(with: self)
        UNUserNotificationCenter.current().delegate = self
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    
    override func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        // Handle the notification tap event here
        
        let content = response.notification.request.content

            // 获取推送信息
            if let userInfo = content.userInfo as? [String: AnyObject] {
                // 获取SessionId 和 type
                if let sessionId = userInfo["sessionId"] as? String,
                let sessionType = userInfo["sessionType"] as? String{
                    print("userNotificationCenter sessionId: \(sessionId) sessionType : \(sessionType)")
                    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
                    let methodChannel = FlutterMethodChannel(name: "com.gomall.chat/channel",
                                                             binaryMessenger: controller.binaryMessenger)

                    //热启动，此时Flutter 页面已经存在，直接调用Flutter的接口
                    if isForeground {
                        // The app is in the foreground (hot start)
                        methodChannel.invokeMethod("pushMessage", arguments: [
                            "sessionId":sessionId,
                            "sessionType":sessionType
                        ],result: {ret in
                            print("methodChannel.invokeMethod \(String(describing: ret))")
                        })
                            
                        //冷启动，注册接口供Flutter 起来后调用
                        } else {
                            // The app was in the background or not running (cold start)
                            methodChannel.setMethodCallHandler{ (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
                                if call.method == "pushMessage" {
                                    let ret = [
                                        "sessionId":sessionId,
                                        "sessionType":sessionType
                                        ]
                                   result(ret)
                                } else {
                                    result(FlutterMethodNotImplemented)
                                }
                            }
                        }
                }
            }
        completionHandler()
    }
    
    override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let deviceTokenString = deviceToken.reduce("", {$0 + String(format: "%02X", $1)})
     
        //将deviceToken传到dart层
        let flutterData = FlutterStandardTypedData.init(bytes: deviceToken)
        let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
        let methodChannel = FlutterMethodChannel(name: "com.gomall.chat/channel",
                                                  binaryMessenger: controller.binaryMessenger)
        methodChannel.invokeMethod("updateAPNsToken", arguments: flutterData)
    }
    
    func registerAPNS(){
        if #available(iOS 10.0, *) {
            let center = UNUserNotificationCenter.current()
            center.delegate = self
            
            center.requestAuthorization(options: [.badge, .sound, .alert]) { grant, error in
                if grant == false {
                    print("please open push switch in setting")
                }
            }
        } else {
            let setting = UIUserNotificationSettings(types: [.badge, .sound, .alert], categories: nil)
            UIApplication.shared.registerUserNotificationSettings(setting)
        }
        UIApplication.shared.registerForRemoteNotifications()
        UIApplication.shared.applicationIconBadgeNumber = 0
    }
    
    override func applicationWillEnterForeground(_ application: UIApplication) {
        UIApplication.shared.applicationIconBadgeNumber = 0
        isForeground = true
    }
    
    
    override func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
//        NELog.infoLog("app delegate : ", desc: error.localizedDescription)
    }

    private func handleSetProxy(call: FlutterMethodCall, result: FlutterResult) {
        guard
            let args = call.arguments as? [String: Any],
            let host = args["host"] as? String,
            let port = args["port"] as? Int,
            let type = args["type"] as? String
        else {
            result(FlutterError(code: "invalid_args", message: "host/port/type 缺失", details: nil))
            return
        }

        let username = (args["username"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let password = (args["password"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)

        configureProxy(
            host: host,
            port: port,
            type: type,
            username: username,
            password: password,
            result: result
        )
    }

    private func configureProxy(
        host: String,
        port: Int,
        type: String,
        username: String?,
        password: String?,
        result: FlutterResult
    ) {
        guard #available(iOS 17.0, *) else {
            result(FlutterError(code: "unsupported", message: "需要 iOS 17+ 才能设置 WKWebView 代理", details: nil))
            return
        }

        guard let port16 = NWEndpoint.Port(rawValue: UInt16(port)) else {
            result(FlutterError(code: "invalid_port", message: "端口不合法", details: nil))
            return
        }

        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: port16)

        let proxy: ProxyConfiguration
        if type.lowercased() == "socks5" {
            proxy = ProxyConfiguration(socksv5Proxy: endpoint)
        } else {
            proxy = ProxyConfiguration(httpCONNECTProxy: endpoint, tlsOptions: nil)
        }

        if
            let user = username, !user.isEmpty,
            let pass = password, !pass.isEmpty
        {
            proxy.applyCredential(username: user, password: pass)
        }

        let dataStore = WKWebsiteDataStore.default()
        dataStore.proxyConfigurations = [proxy]

        result(true)
    }

    private func handleClearProxy(result: FlutterResult) {
        guard #available(iOS 17.0, *) else {
            result(FlutterError(code: "unsupported", message: "需要 iOS 17+ 才能清除 WKWebView 代理", details: nil))
            return
        }
        let dataStore = WKWebsiteDataStore.default()
        dataStore.proxyConfigurations = []
        result(true)
    }

    private func setupBuglyPro() {
        guard !buglyProAppId.isEmpty, !buglyProAppKey.isEmpty else { return }

        let config = BuglyConfig(appId: buglyProAppId, appKey: buglyProAppKey)
        config.deviceIdentifier = UIDevice.current.identifierForVendor?.uuidString ?? ""
        config.userIdentifier = "@ios_native_user"

        let modules: [String] = [BUGLY_MODULE_CRASH, RM_MODULE_LOOPER, RM_MODULE_MEMORY]
        Bugly.start(modules, config: config, completeHandler: nil)
    }
}

private final class HangDiagnosticsCollector: NSObject {
    private let queue = DispatchQueue(label: "com.gomall.chat.hang-diagnostics")

    func start() {
        guard #available(iOS 14.0, *) else {
            NSLog("[HangDiagnostics] MetricKit not available before iOS 14")
            return
        }
        MXMetricManager.shared.add(self)
        NSLog("[HangDiagnostics] subscriber registered")
    }

    @available(iOS 14.0, *)
    private func writePayload(_ payload: MXDiagnosticPayload, index: Int) {
        queue.async {
            guard let hangs = payload.hangDiagnostics, !hangs.isEmpty else {
                return
            }

            do {
                let data = try payload.jsonRepresentation()
                let dir = self.logsDirectory()
                try FileManager.default.createDirectory(
                    at: dir,
                    withIntermediateDirectories: true,
                    attributes: nil
                )

                let ts = ISO8601DateFormatter().string(from: Date())
                    .replacingOccurrences(of: ":", with: "-")
                let fileURL = dir.appendingPathComponent("hang_diagnostics_\(ts)_\(index).json")
                try data.write(to: fileURL, options: .atomic)
                NSLog("[HangDiagnostics] wrote payload to %@, hangCount=%ld", fileURL.path, hangs.count)
            } catch {
                NSLog("[HangDiagnostics] failed to persist payload: %@", String(describing: error))
            }
        }
    }

    private func logsDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("logs", isDirectory: true)
    }
}

@available(iOS 14.0, *)
extension HangDiagnosticsCollector: MXMetricManagerSubscriber {
    func didReceive(_ payloads: [MXMetricPayload]) {}

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        guard !payloads.isEmpty else {
            return
        }
        NSLog("[HangDiagnostics] received diagnostic payload count=%ld", payloads.count)
        for (index, payload) in payloads.enumerated() {
            writePayload(payload, index: index)
        }
    }
}
