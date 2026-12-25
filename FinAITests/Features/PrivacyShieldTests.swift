//
//  PrivacyShieldTests.swift
//  FinAITests
//
//  Created by Tommy on 31.10.26.
//

import Foundation
import Testing
import UIKit
@testable import FinAI

@MainActor
@Suite(.serialized)
struct PrivacyShieldTests {
    @Test func appearanceUpdatesExistingAndReattachedPrivacyWindows() async throws {
        let scene = try await connectedScene()
        let controller = PrivacyShieldWindowController()
        controller.appearance = .dark
        controller.attach(to: scene)
        defer { controller.detach() }
        #expect(controller.window?.overrideUserInterfaceStyle == .dark)
        controller.appearance = .light
        #expect(controller.window?.overrideUserInterfaceStyle == .light)
        controller.detach()
        controller.attach(to: scene)
        #expect(controller.window?.overrideUserInterfaceStyle == .light)
        controller.appearance = .system
        #expect(controller.window?.overrideUserInterfaceStyle == .unspecified)
        #expect(controller.window?.isKeyWindow == false)
    }

    @Test func coversPresentedWindowsWithoutTakingKeyStatusUntilSceneBecomesActive() async throws {
        let scene = try await connectedScene()
        let keyWindow = scene.windows.first { $0.isKeyWindow }
        let controller = PrivacyShieldWindowController()
        controller.attach(to: scene)
        defer { controller.detach() }
        NotificationCenter.default.post(name: UIScene.didActivateNotification, object: scene)
        let window = try #require(controller.window)
        #expect(window.isHidden)
        #expect(window.isKeyWindow == false)
        NotificationCenter.default.post(name: UIScene.willDeactivateNotification, object: scene)
        #expect(window.isHidden == false)
        #expect(window.windowLevel > .alert)
        #expect(window.frame == scene.effectiveGeometry.coordinateSpace.bounds)
        #expect(window.isOpaque)
        #expect(window.isUserInteractionEnabled == false)
        #expect(window.isKeyWindow == false)
        #expect(scene.windows.first { $0.isKeyWindow } === keyWindow)
        NotificationCenter.default.post(name: UIScene.didEnterBackgroundNotification, object: scene)
        NotificationCenter.default.post(name: UIScene.willEnterForegroundNotification, object: scene)
        #expect(window.isHidden == false)
        NotificationCenter.default.post(name: UIScene.didActivateNotification, object: scene)
        #expect(window.isHidden)
    }

    @Test func unrelatedNotificationsAndDetachedScenesCannotRevealOrRetainAWindow() async throws {
        let scene = try await connectedScene()
        let controller = PrivacyShieldWindowController()
        controller.attach(to: scene)
        defer { controller.detach() }
        NotificationCenter.default.post(name: UIScene.didActivateNotification, object: scene)
        let window = try #require(controller.window)
        NotificationCenter.default.post(name: UIScene.willDeactivateNotification, object: NSObject())
        #expect(window.isHidden)
        NotificationCenter.default.post(name: UIScene.willDeactivateNotification, object: scene)
        #expect(window.isHidden == false)
        NotificationCenter.default.post(name: UIScene.didDisconnectNotification, object: scene)
        #expect(controller.window == nil)
        #expect(window.isHidden)
        NotificationCenter.default.post(name: UIScene.willDeactivateNotification, object: scene)
        #expect(controller.window == nil)
    }

    private func connectedScene() async throws -> UIWindowScene {
        // The test host can start the suite before UIKit connects its first scene.
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while ContinuousClock.now < deadline {
            if let scene = UIApplication.shared.connectedScenes.first(where: { $0 is UIWindowScene }) as? UIWindowScene {
                return scene
            }
            try await Task.sleep(for: .milliseconds(50))
        }
        return try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    }
}
