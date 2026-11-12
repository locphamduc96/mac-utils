// MIT License
// Copyright (c) 2026 MacUtils

@testable import MacUtilsCore
import XCTest

final class WindowLayoutTests: XCTestCase {
    /// 1512×982 MacBook screen minus a 37 pt menu bar.
    private let laptop = CGRect(x: 0, y: 0, width: 1512, height: 945)
    private let window = CGRect(x: 100, y: 100, width: 800, height: 600)

    private func frame(_ action: WindowAction, in screen: CGRect) -> CGRect {
        WindowLayout.frame(for: action, window: window, screen: screen)!
    }

    func testAlmostMaximizeIsNinetyPercentCentered() {
        let frame = frame(.almostMaximize, in: laptop)
        XCTAssertEqual(frame, CGRect(x: 76, y: 47, width: 1361, height: 851))
        XCTAssertEqual(frame.midX, laptop.midX, accuracy: 1)
        XCTAssertEqual(frame.midY, laptop.midY, accuracy: 1)
    }

    func testAlmostMaximizeOnOffsetScreen() {
        let external = CGRect(x: 1512, y: -200, width: 2560, height: 1415)
        let frame = frame(.almostMaximize, in: external)
        XCTAssertTrue(external.contains(frame))
        XCTAssertEqual(frame.width, 2304)
        XCTAssertEqual(frame.height, 1274)
        XCTAssertEqual(frame.midX, external.midX, accuracy: 1)
        XCTAssertEqual(frame.midY, external.midY, accuracy: 1)
    }

    func testCenterTwoThirdsLandscapeKeepsFullHeight() {
        let frame = frame(.centerTwoThirds, in: laptop)
        XCTAssertEqual(frame.width, 1008)
        XCTAssertEqual(frame.height, laptop.height)
        XCTAssertEqual(frame.minY, laptop.minY)
        XCTAssertEqual(frame.minX, 252)
        XCTAssertEqual(frame.midX, laptop.midX, accuracy: 1)
    }

    func testCenterTwoThirdsPortraitSplitsHeight() {
        let portrait = CGRect(x: -1080, y: 0, width: 1080, height: 1895)
        let frame = frame(.centerTwoThirds, in: portrait)
        XCTAssertEqual(frame.width, portrait.width)
        XCTAssertEqual(frame.minX, portrait.minX)
        XCTAssertEqual(frame.height, 1895.0 / 3 * 2, accuracy: 0.001)
        XCTAssertEqual(frame.midY, portrait.midY, accuracy: 1)
    }

    func testScreenIndexPicksLargestOverlap() {
        let screens = [
            CGRect(x: 0, y: 0, width: 1512, height: 982),
            CGRect(x: 1512, y: 0, width: 2560, height: 1440)
        ]
        let mostlyOnSecond = CGRect(x: 1400, y: 100, width: 800, height: 600)
        XCTAssertEqual(WindowLayout.screenIndex(for: mostlyOnSecond, screenFrames: screens), 1)
        let mostlyOnFirst = CGRect(x: 1000, y: 100, width: 800, height: 600)
        XCTAssertEqual(WindowLayout.screenIndex(for: mostlyOnFirst, screenFrames: screens), 0)
        let offScreen = CGRect(x: 9000, y: 9000, width: 10, height: 10)
        XCTAssertNil(WindowLayout.screenIndex(for: offScreen, screenFrames: screens))
    }

    func testFlipRoundTripsBetweenAppKitAndAccessibility() {
        let appKit = CGRect(x: 76, y: 47, width: 1361, height: 851)
        let accessibility = WindowLayout.flipped(appKit, primaryScreenMaxY: 982)
        XCTAssertEqual(accessibility, CGRect(x: 76, y: 84, width: 1361, height: 851))
        XCTAssertEqual(WindowLayout.flipped(accessibility, primaryScreenMaxY: 982), appKit)
    }

    func testHalvesAndCornersTileTheScreenWithoutGaps() {
        let odd = CGRect(x: 0, y: 0, width: 1511, height: 945)
        let left = frame(.leftHalf, in: odd)
        let right = frame(.rightHalf, in: odd)
        XCTAssertEqual(left.maxX, right.minX)
        XCTAssertEqual(left.width + right.width, odd.width)
        XCTAssertEqual(frame(.topHalf, in: odd).minY, frame(.bottomHalf, in: odd).maxY)
        let corners: [WindowAction] = [.topLeft, .topRight, .bottomLeft, .bottomRight]
        let area = corners.map { frame($0, in: odd) }.reduce(0) { $0 + $1.width * $1.height }
        XCTAssertEqual(area, odd.width * odd.height)
        XCTAssertEqual(frame(.topLeft, in: odd).maxY, odd.maxY)
        XCTAssertEqual(frame(.bottomRight, in: odd).minY, odd.minY)
    }

    func testThirdsGoLeftToRightOnLandscapeAndTopToBottomOnPortrait() {
        XCTAssertEqual(frame(.firstThird, in: laptop), CGRect(x: 0, y: 0, width: 504, height: 945))
        XCTAssertEqual(frame(.centerThird, in: laptop), CGRect(x: 504, y: 0, width: 504, height: 945))
        XCTAssertEqual(frame(.lastTwoThirds, in: laptop), CGRect(x: 504, y: 0, width: 1008, height: 945))
        let portrait = CGRect(x: 0, y: 0, width: 1080, height: 1800)
        XCTAssertEqual(frame(.firstThird, in: portrait), CGRect(x: 0, y: 1200, width: 1080, height: 600))
        XCTAssertEqual(frame(.lastThird, in: portrait), CGRect(x: 0, y: 0, width: 1080, height: 600))
        XCTAssertEqual(frame(.firstTwoThirds, in: portrait), CGRect(x: 0, y: 600, width: 1080, height: 1200))
    }

    func testSizeActionsKeepTheWindowWhereItMakesSense() {
        XCTAssertEqual(frame(.maximize, in: laptop), laptop)
        XCTAssertEqual(frame(.maximizeHeight, in: laptop), CGRect(x: 100, y: 0, width: 800, height: 945))
        XCTAssertEqual(frame(.center, in: laptop), CGRect(x: 356, y: 173, width: 800, height: 600))
        XCTAssertEqual(frame(.centerHalf, in: laptop), CGRect(x: 378, y: 0, width: 756, height: 945))
        XCTAssertEqual(frame(.larger, in: laptop), CGRect(x: 70, y: 70, width: 860, height: 660))
        XCTAssertEqual(frame(.smaller, in: laptop), CGRect(x: 130, y: 130, width: 740, height: 540))
        let huge = CGRect(x: -50, y: -50, width: 3000, height: 2000)
        XCTAssertEqual(WindowLayout.frame(for: .larger, window: huge, screen: laptop), laptop)
        let tiny = CGRect(x: 0, y: 0, width: 210, height: 160)
        XCTAssertEqual(WindowLayout.frame(for: .smaller, window: tiny, screen: laptop)?.size, WindowLayout.minimumSize)
        XCTAssertNil(WindowLayout.frame(for: .restore, window: window, screen: laptop))
    }

    func testMovingToAnotherScreenKeepsRelativeFrame() {
        let external = CGRect(x: 1512, y: 0, width: 3024, height: 1890)
        let left = frame(.leftHalf, in: laptop)
        XCTAssertEqual(WindowLayout.moved(left, from: laptop, to: external), CGRect(x: 1512, y: 0, width: 1512, height: 1890))
        let back = WindowLayout.moved(window, from: external, to: laptop)
        XCTAssertTrue(laptop.contains(back))
    }

    func testRepeatableActions() {
        XCTAssertTrue(WindowAction.leftHalf.restoresOnRepeat)
        XCTAssertFalse(WindowAction.larger.restoresOnRepeat)
        XCTAssertTrue(WindowLayout.isClose(CGRect(x: 0, y: 0, width: 100, height: 100), CGRect(x: 1, y: 0, width: 98, height: 101)))
        XCTAssertFalse(WindowLayout.isClose(CGRect(x: 0, y: 0, width: 100, height: 100), CGRect(x: 5, y: 0, width: 100, height: 100)))
    }
}
