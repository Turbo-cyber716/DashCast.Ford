import XCTest
@testable import TDSCarKitCore

final class InstrumentVideoProfileTests: XCTestCase {
    func testMondeoHalfScreenIsTheDefaultTarget() {
        XCTAssertEqual(InstrumentVideoProfile.defaultTarget.width, 2016)
        XCTAssertEqual(InstrumentVideoProfile.defaultTarget.height, 756)
        XCTAssertEqual(InstrumentVideoProfile.defaultTarget.maximumFPS, 30)
        XCTAssertEqual(InstrumentVideoProfile.defaultTarget.bitrate, 8_000_000)
    }

    func testRecommendedBitrateScalesWithOutputResolution() {
        XCTAssertEqual(InstrumentVideoProfile.recommendedBitrate(width: 800, height: 480), 4_194_304)
        XCTAssertEqual(InstrumentVideoProfile.recommendedBitrate(width: 1280, height: 720), 6_000_000)
        XCTAssertEqual(InstrumentVideoProfile.recommendedBitrate(width: 2016, height: 756), 8_000_000)
        XCTAssertEqual(InstrumentVideoProfile.recommendedBitrate(width: 4032, height: 756), 10_000_000)
    }

    func testTargetNormalizesDimensionsAndClampsFrameRate() {
        let target = InstrumentVideoProfile.Target(width: 2017, height: 757, maximumFPS: 90)
        XCTAssertEqual(target.width, 2016)
        XCTAssertEqual(target.height, 756)
        XCTAssertEqual(target.maximumFPS, 60)
        XCTAssertEqual(target.bitrate, 8_000_000)
    }
}
