import CoreGraphics
import Foundation
import Testing
@testable import Sereia

struct CanvasTransformTests {
    private let view = CGSize(width: 800, height: 600)

    @Test func scaleStaysBetween10And1000Percent() {
        #expect(CanvasTransform.clamped(0.01) == 0.1)
        #expect(CanvasTransform.clamped(50) == 10)

        var transform = CanvasTransform()
        for _ in 0..<100 { transform = transform.scaled(by: 1.25, around: .zero) }
        #expect(transform.scale == 10)
        for _ in 0..<200 { transform = transform.scaled(by: 0.8, around: .zero) }
        #expect(transform.scale == 0.1)
    }

    @Test func zoomKeepsThePointUnderThePointerFixed() {
        let start = CanvasTransform(scale: 1, offset: CGPoint(x: 40, y: 30))
        let anchor = CGPoint(x: 300, y: 200)
        let zoomed = start.scaled(by: 2, around: anchor)

        // The diagram point under the anchor is the same before and after.
        let before = CGPoint(x: (anchor.x - start.offset.x) / start.scale, y: (anchor.y - start.offset.y) / start.scale)
        let after = CGPoint(x: (anchor.x - zoomed.offset.x) / zoomed.scale, y: (anchor.y - zoomed.offset.y) / zoomed.scale)
        #expect(abs(before.x - after.x) < 0.0001)
        #expect(abs(before.y - after.y) < 0.0001)
    }

    @Test func panMovesOnlyTheOffset() {
        let start = CanvasTransform(scale: 1.5, offset: CGPoint(x: 40, y: 30))
        let panned = start.panned(by: CGSize(width: 10, height: -5))
        #expect(panned.offset == CGPoint(x: 50, y: 25))
        #expect(panned.scale == 1.5)
    }

    @Test func fitCentersTheDiagramWithPadding() {
        let fit = CanvasTransform.fit(content: CGSize(width: 1000, height: 500), in: view)
        #expect(abs(fit.scale - (800 - 96) / 1000) < 0.0001)   // the width is the limit
        #expect(abs(fit.offset.x - (800 - 1000 * fit.scale) / 2) < 0.0001)
        #expect(abs(fit.offset.y - (600 - 500 * fit.scale) / 2) < 0.0001)
        #expect(fit.offset.x >= CanvasTransform.fitPadding - 0.001)
    }

    @Test func fitNeverEnlargesBeyond200Percent() {
        let fit = CanvasTransform.fit(content: CGSize(width: 50, height: 50), in: view)
        #expect(fit.scale == 2)
    }

    @Test func fitIsLimitedTo10Percent() {
        let fit = CanvasTransform.fit(content: CGSize(width: 100_000, height: 100_000), in: view)
        #expect(fit.scale == 0.1)
    }

    @Test func fitOfNothingIsUntouched() {
        #expect(CanvasTransform.fit(content: .zero, in: view).isUntouched)
    }

    @Test func actualSizeIs100PercentAndCentered() {
        let actual = CanvasTransform.actualSize(content: CGSize(width: 400, height: 200), in: view)
        #expect(actual.scale == 1)
        #expect(actual.offset == CGPoint(x: 200, y: 200))
    }

    @Test func percentIsRounded() {
        #expect(CanvasTransform(scale: 1.256, offset: .zero).percent == 126)
    }
}

@MainActor
struct DiagramCanvasStateTests {
    @Test func gridIsOnByDefault() {
        let diagram = MermaidDiagram(title: "Test", code: "flowchart TD\n  A-->B")
        #expect(diagram.showsGrid)
    }

    @Test func backgroundIsStoredPerDiagram() {
        let diagram = MermaidDiagram(title: "Test", code: "flowchart TD\n  A-->B", background: .sepia)
        #expect(diagram.canvasBackground == .sepia)
        diagram.canvasBackground = .solarized
        #expect(diagram.canvasBackgroundRaw == "solarized")
    }

    @Test func unknownStoredBackgroundFallsBackToLight() {
        let diagram = MermaidDiagram(title: "Test", code: "flowchart TD\n  A-->B")
        diagram.canvasBackgroundRaw = "nonsense"
        #expect(diagram.canvasBackground == .light)
    }

    @Test func savedViewRoundTrips() {
        let diagram = MermaidDiagram(title: "Test", code: "flowchart TD\n  A-->B")
        #expect(diagram.savedView.isUntouched)
        diagram.savedView = CanvasTransform(scale: 2.5, offset: CGPoint(x: -120, y: 48))
        #expect(diagram.zoom == 2.5)
        #expect(diagram.panX == -120)
        #expect(diagram.panY == 48)
        #expect(diagram.savedView == CanvasTransform(scale: 2.5, offset: CGPoint(x: -120, y: 48)))
    }
}

struct CanvasBackgroundTests {
    @Test func thereAreFourBackgrounds() {
        #expect(CanvasBackground.allCases == [.dark, .light, .solarized, .sepia])
    }

    @Test func eachBackgroundHasItsOwnArrowColor() {
        #expect(CanvasBackground.dark.arrowHex == 0xBDBDBD)       // light gray
        #expect(CanvasBackground.light.arrowHex == 0x4A4A4A)      // dark gray
        #expect(CanvasBackground.solarized.arrowHex == 0x859900)  // green
        #expect(CanvasBackground.sepia.arrowHex == 0x9C2F2F)      // red
    }

    @Test(arguments: CanvasBackground.allCases)
    func arrowsKeepAtLeast3To1Contrast(background: CanvasBackground) {
        #expect(background.contrastRatio >= 3)
    }

    @Test func rawValuesRoundTrip() {
        for background in CanvasBackground.allCases {
            #expect(CanvasBackground(rawValue: background.rawValue) == background)
        }
        #expect(CanvasBackground(rawValue: "nonsense") == nil)
    }

    @Test func darkAndSolarizedAreDarkBackgrounds() {
        #expect(CanvasBackground.dark.isDark)
        #expect(CanvasBackground.solarized.isDark)
        #expect(!CanvasBackground.light.isDark)
        #expect(!CanvasBackground.sepia.isDark)
    }

    @Test func cssColorsAreHex() {
        #expect(CanvasBackground.sepia.backgroundCSS == "#D8C3A0")
        #expect(CanvasBackground.sepia.arrowCSS == "#9C2F2F")
    }
}
