import JazzCore
import SwiftUI

/// SMuFL code points (Bravura font).
private enum Glyph {
    static let gClef = "\u{E050}"
    static let noteheadBlack = "\u{E0A4}"
    static let flat = "\u{E260}"
    static let sharp = "\u{E262}"
    static let flagUp = "\u{E240}"
    static let flagDown = "\u{E241}"
    static let time4 = "\u{E084}"
}

/// Diatonic step number: C4 = 28, so the bottom treble line (E4) is 30.
private func diatonicStep(_ note: Note) -> Int {
    let letters = ["C", "D", "E", "F", "G", "A", "B"]
    return note.octave * 7 + (letters.firstIndex(of: note.spelling.letter) ?? 0)
}

/// Vertical position of a step, in staff spaces (staff top line = 7, bottom line = 11).
private func staffY(_ step: Int) -> CGFloat { 11 - CGFloat(step - 30) / 2 }

/// Stems point up for notes below the middle line (B4 = step 34), down for notes on or above it.
private func stemUp(_ step: Int) -> Bool { step < 34 }

/// Standard stem length is 3.5 spaces; stems of notes far from the staff reach the middle line.
private func stemEndY(_ step: Int) -> CGFloat {
    let y = staffY(step)
    return stemUp(step) ? min(y - 3.5, 9) : max(y + 3.5, 9)
}

/// Draws the 16-eighth phrase as `systems` staff lines: 1 puts both measures on one line, 2 puts one
/// measure per line. Eighths are unbeamed, and each note has a label underneath. All geometry is in
/// units of one staff space, so it scales to any width.
struct StaffView: View {
    let notes: [Note]
    let labels: [String]
    let systems: Int
    var playingIndex: Int? = nil

    /// Top of the drawing and the label row, in staff spaces, so there is no dead space.
    private var extent: (top: CGFloat, labelY: CGFloat) {
        var top: CGFloat = 5  // clef
        var bottom: CGFloat = 12
        for step in notes.map(diatonicStep) {
            top = min(top, staffY(step) - 0.8, stemEndY(step))
            bottom = max(bottom, staffY(step) + 0.8, stemEndY(step) + 0.3)
        }
        return (top - 0.4, bottom + 1.8)
    }

    private var widthSpaces: CGFloat { systems == 1 ? 44 : 34 }
    private var lineSpaces: CGFloat { extent.labelY + 0.6 - extent.top }
    private let gapSpaces: CGFloat = 1

    var body: some View {
        let height = CGFloat(systems) * lineSpaces + CGFloat(systems - 1) * gapSpaces
        Canvas { context, size in
            draw(&context, size: size)
        }
        .aspectRatio(widthSpaces / height, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(
            "Notation: " + notes.map { $0.spelling.letter + spoken($0.spelling.accidental) }.joined(separator: ", "))
    }

    private func spoken(_ accidental: String) -> String {
        switch accidental {
        case "#": " sharp"
        case "b": " flat"
        default: ""
        }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        guard !notes.isEmpty else { return }
        let s = size.width / widthSpaces
        let extent = extent
        let measuresPerSystem = max(1, (notes.count + 7) / 8 / systems)
        let notesPerSystem = measuresPerSystem * 8
        let lastSystem = (notes.count - 1) / notesPerSystem

        for system in 0...lastSystem {
            var line = context
            line.translateBy(x: 0, y: (CGFloat(system) * (lineSpaces + gapSpaces) - extent.top) * s)

            func stroke(_ from: CGPoint, _ to: CGPoint, width: CGFloat, color: Color = .primary) {
                var path = Path()
                path.move(to: from)
                path.addLine(to: to)
                line.stroke(path, with: .color(color), lineWidth: width)
            }
            // Music glyphs are positioned by their baseline.
            func glyph(_ text: String, x: CGFloat, y: CGFloat, color: Color = .primary) {
                let resolved = line.resolve(
                    Text(text).font(.custom("Bravura", fixedSize: 4 * s)).foregroundStyle(color))
                let baseline = resolved.firstBaseline(in: CGSize(width: 100 * s, height: 100 * s))
                line.draw(resolved, at: CGPoint(x: x, y: y - baseline), anchor: .topLeading)
            }

            // Staff lines and clef; the time signature only on the first line.
            let lineWidth = 0.12 * s
            for i in 0...4 {
                let y = (7 + CGFloat(i)) * s
                stroke(CGPoint(x: 0, y: y), CGPoint(x: size.width, y: y), width: lineWidth)
            }
            glyph(Glyph.gClef, x: 0.4 * s, y: staffY(32) * s)
            if system == 0 {
                glyph(Glyph.time4, x: 3.5 * s, y: staffY(36) * s)
                glyph(Glyph.time4, x: 3.5 * s, y: staffY(32) * s)
            }

            // Measures. The first one starts right after the clef or time signature, with no barline.
            let left = (system == 0 ? 5.4 : 3.7) * s
            let measureWidth = (size.width - left - 0.3 * s) / CGFloat(measuresPerSystem)
            let headWidth = 1.18 * s
            let stemWidth = 0.12 * s
            let padStart = 1.4 * s  // room for an accidental before the first note
            let padEnd = 1.7 * s  // an up-flag on the last note extends right of the notehead
            let slot = (measureWidth - padStart - padEnd - headWidth) / 7

            for measure in 1...measuresPerSystem {
                let isLast = measure == measuresPerSystem && system == lastSystem
                let x = left + CGFloat(measure) * measureWidth
                stroke(CGPoint(x: x, y: 7 * s), CGPoint(x: x, y: 11 * s), width: isLast ? lineWidth * 2 : lineWidth)
            }

            let first = system * notesPerSystem
            for i in first..<min(notes.count, first + notesPerSystem) {
                let local = i - first
                let x = left + CGFloat(local / 8) * measureWidth + padStart + CGFloat(local % 8) * slot
                let step = diatonicStep(notes[i])
                let y = staffY(step) * s
                let color: Color = i == playingIndex ? .accentColor : .primary

                let ledgers =
                    step <= 28 ? Array(stride(from: 28, through: step, by: -2))
                    : step >= 40 ? Array(stride(from: 40, through: step, by: 2)) : []
                for ledger in ledgers {
                    let ledgerY = staffY(ledger) * s
                    stroke(
                        CGPoint(x: x - 0.4 * s, y: ledgerY), CGPoint(x: x + headWidth + 0.4 * s, y: ledgerY),
                        width: lineWidth)
                }

                switch notes[i].spelling.accidental {
                case "#": glyph(Glyph.sharp, x: x - 1.15 * s, y: y, color: color)
                case "b": glyph(Glyph.flat, x: x - 0.95 * s, y: y, color: color)
                default: break
                }
                glyph(Glyph.noteheadBlack, x: x, y: y, color: color)

                let up = stemUp(step)
                let stemX = up ? x + headWidth - stemWidth / 2 : x + stemWidth / 2
                let end = stemEndY(step) * s
                stroke(CGPoint(x: stemX, y: y), CGPoint(x: stemX, y: end), width: stemWidth, color: color)
                glyph(up ? Glyph.flagUp : Glyph.flagDown, x: stemX - stemWidth / 2, y: end, color: color)

                if i < labels.count {
                    let label = Text(labels[i]).font(.system(size: 1.5 * s))
                        .foregroundStyle(i == playingIndex ? Color.accentColor : .secondary)
                    line.draw(label, at: CGPoint(x: x + headWidth / 2, y: extent.labelY * s), anchor: .bottom)
                }
            }
        }
    }
}
