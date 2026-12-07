//
//  AppLockViewModelTests.swift
//  Stream Deck IOSTests
//

import XCTest
import LocalAuthentication
@testable import Stream_Deck_IOS

@MainActor
final class AppLockViewModelTests: XCTestCase {
    func testSuccessfulAuthenticationUnlocksAndCallsOnUnlock() async {
        let authenticator = MockBiometricAuthenticator()
        authenticator.nextResult = .success(())

        var unlockCount = 0
        var lockCount = 0
        let viewModel = AppLockViewModel(
            authenticator: authenticator,
            onUnlock: { unlockCount += 1 },
            onLock: { lockCount += 1 }
        )

        XCTAssertEqual(viewModel.state, .locked)
        XCTAssertFalse(viewModel.isUnlocked)

        await viewModel.authenticate()

        XCTAssertEqual(viewModel.state, .unlocked)
        XCTAssertTrue(viewModel.isUnlocked)
        XCTAssertEqual(unlockCount, 1)
        XCTAssertEqual(lockCount, 0)
    }

    func testUnavailableAuthenticationDoesNotBypassLock() async {
        let authenticator = MockBiometricAuthenticator()
        authenticator.nextResult = .failure(.unavailable("Sem código configurado."))

        var unlockCount = 0
        let viewModel = AppLockViewModel(
            authenticator: authenticator,
            onUnlock: { unlockCount += 1 },
            onLock: {}
        )

        await viewModel.authenticate()

        XCTAssertFalse(viewModel.isUnlocked)
        XCTAssertEqual(viewModel.state, .failed(message: "Sem código configurado."))
        XCTAssertEqual(unlockCount, 0)
    }

    func testCancelledAuthenticationShowsCancelledMessage() async {
        let authenticator = MockBiometricAuthenticator()
        authenticator.nextResult = .failure(.cancelled)

        let viewModel = AppLockViewModel(
            authenticator: authenticator,
            onUnlock: {},
            onLock: {}
        )

        await viewModel.authenticate()

        XCTAssertEqual(viewModel.state, .failed(message: "Autenticação cancelada."))
    }

    func testConcurrentAuthenticateCallsAreIgnored() async {
        let authenticator = MockBiometricAuthenticator()
        authenticator.suspendAuthentication = true

        let viewModel = AppLockViewModel(
            authenticator: authenticator,
            onUnlock: {},
            onLock: {}
        )

        let first = Task { await viewModel.authenticate() }
        var firstAttempts = 0
        while (!authenticator.isSuspended || viewModel.state != .authenticating) && firstAttempts < 50 {
            firstAttempts += 1
            await Task.yield()
        }
        XCTAssertEqual(viewModel.state, .authenticating)

        await viewModel.authenticate()
        XCTAssertEqual(authenticator.callCount, 1)

        authenticator.completeSuspended(with: .success(()))
        await first.value
        XCTAssertEqual(viewModel.state, .unlocked)
    }

    func testLockWhileAuthenticatingIgnoresLateSuccess() async {
        let authenticator = MockBiometricAuthenticator()
        authenticator.suspendAuthentication = true

        var unlockCount = 0
        var lockCount = 0
        let viewModel = AppLockViewModel(
            authenticator: authenticator,
            onUnlock: { unlockCount += 1 },
            onLock: { lockCount += 1 }
        )

        let authTask = Task { await viewModel.authenticate() }
        var authAttempts = 0
        while (!authenticator.isSuspended || viewModel.state != .authenticating) && authAttempts < 50 {
            authAttempts += 1
            await Task.yield()
        }

        viewModel.lock()
        XCTAssertEqual(viewModel.state, .locked)
        XCTAssertEqual(lockCount, 1)

        authenticator.completeSuspended(with: .success(()))
        await authTask.value

        XCTAssertEqual(viewModel.state, .locked)
        XCTAssertEqual(unlockCount, 0)
    }

    func testLocalAuthenticationAuthenticatorUsesDeviceOwnerAuthenticationPolicy() async {
        let context = MockLAContext()
        context.canEvaluateResult = false
        context.canEvaluateError = NSError(domain: LAError.errorDomain, code: LAError.passcodeNotSet.rawValue)

        let authenticator = LocalAuthenticationAuthenticator(contextFactory: { context })
        let result = await authenticator.authenticate(reason: "Test")

        XCTAssertEqual(context.evaluatedPolicies, [.deviceOwnerAuthentication])
        if case .failure(.unavailable) = result {
            // esperado
        } else {
            XCTFail("Expected .failure(.unavailable), got \(result)")
        }
    }
}
