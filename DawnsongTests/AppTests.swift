import StoreKitTest
import UIKit
import XCTest
@testable import Dawnsong

@MainActor
final class AppTests: XCTestCase {
    func testEveryBirdHasItsArtAndSong() {
        for s in Species.all {
            for name in ["idle", "sing", "idle-small", "sing-small", "sleep-small"] {
                XCTAssertNotNil(UIImage(named: "\(s.id)-\(name)"), "\(s.id)-\(name)")
            }
            XCTAssertNotNil(Bundle.main.url(forResource: "song-\(s.id)", withExtension: "m4a"), s.id)
        }
        for i in 0..<10 { XCTAssertNotNil(Bundle.main.url(forResource: "note\(i)", withExtension: "wav")) }
        XCTAssertNotNil(Bundle.main.url(forResource: "ambience", withExtension: "m4a"))
        XCTAssertNotNil(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    }

    func testFreeAndPaidContent() {
        let m = AppModel()
        guard !m.isUnlocked else { return XCTFail("tests must start without the unlock") }
        XCTAssertTrue(m.isAvailable(.habitat(2, 10)))
        XCTAssertFalse(m.isAvailable(.habitat(3, 0)))
        XCTAssertTrue(m.isAvailable(.daily(m.today)))
        XCTAssertFalse(m.isAvailable(.daily(m.today - 400)))
        XCTAssertFalse(m.isAvailable(m.makeEndless(.gentle)))
    }

    func testFlockIsStableAndLargeEnough() {
        let m = AppModel()
        for size in 5...10 {
            let a = m.flock(for: .habitat(1, 2), size: size)
            XCTAssertGreaterThanOrEqual(a.count, size)
            XCTAssertEqual(a, m.flock(for: .habitat(1, 2), size: size))
        }
    }
}

@MainActor
final class PurchaseTests: XCTestCase {
    func testBuyingUnlocksAndRefundLocks() async throws {
        let session = try SKTestSession(configurationFileNamed: "Dawnsong")
        session.disableDialogs = true
        session.clearTransactions()
        let store = Store()
        await store.start()
        XCTAssertNotNil(store.product)
        XCTAssertFalse(store.isUnlocked)
        await store.buy()
        XCTAssertTrue(store.isUnlocked)
        let bought = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: bought.identifier)
        for _ in 0..<20 where store.isUnlocked {
            try await Task.sleep(for: .milliseconds(200))
            await store.refresh()
        }
        XCTAssertFalse(store.isUnlocked)
        session.clearTransactions()
    }
}
