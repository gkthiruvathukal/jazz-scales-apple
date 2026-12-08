import CoreImage.CIFilterBuiltins
import SwiftUI

private let title = "Jazz Scales Practice ∀"
private let tagline = "See it. Hear it. In every key."
private let copyright = "© 2026 George K. Thiruvathukal"
private let repository = "https://github.com/gkthiruvathukal/jazz-scales-apple"
private let sponsorURL = "https://github.com/sponsors/gkthiruvathukal"
private let loyolaURL = "https://loyolauniversitychicago3.my.site.com/ascendportal/s/give?dsgt=CSFUND&appeal=26Y02"

/// Bump when the acknowledgment wording changes materially, so everyone is asked again.
private let termsVersion = 1

private let splashBackground = Color(red: 0x16 / 255, green: 0x18 / 255, blue: 0x1D / 255)  // the logo's own
private let splashGold = Color(red: 0xF2 / 255, green: 0xB5 / 255, blue: 0x3E / 255)

/// Splash, then (until accepted) the developer-preview acknowledgment, then `content`.
struct IntroGate<Content: View>: View {
    @ViewBuilder let content: Content
    @AppStorage("acceptedTerms") private var accepted = 0
    @State private var showingSplash = true

    var body: some View {
        if showingSplash {
            Splash()
                .onTapGesture { showingSplash = false }
                .task {
                    try? await Task.sleep(for: .milliseconds(2200))
                    showingSplash = false
                }
        } else if accepted < termsVersion {
            Terms { accepted = termsVersion }
        } else {
            content
        }
    }
}

private struct Logo: View {
    let size: CGFloat

    var body: some View {
        Image("Logo")
            .resizable()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
            .accessibilityLabel("Jazz Scales Practice logo: the chords Dm7, G7 and C major 7")
    }
}

private struct Splash: View {
    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Logo(size: 160).padding(.bottom, 12)
            Text(title).font(.title.bold()).foregroundStyle(splashGold)
            Text(tagline).foregroundStyle(.white.opacity(0.85))
            Text("DEVELOPER PREVIEW")
                .font(.caption.bold()).tracking(1.5)
                .foregroundStyle(splashBackground)
                .padding(.horizontal, 14).padding(.vertical, 5)
                .background(splashGold, in: Capsule())
                .padding(.top, 8)
            Spacer()
            Text("Created by George K. Thiruvathukal").font(.subheadline).foregroundStyle(.white.opacity(0.85))
            Text(copyright).font(.footnote).foregroundStyle(.white.opacity(0.6))
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(splashBackground)
        .contentShape(Rectangle())
    }
}

/// iOS apps don't quit themselves, so unlike Android there is no Quit button.
private struct Terms: View {
    let accept: () -> Void
    @State private var agreed = false

    private let points = [
        "This is an early, unfinished version made for testing. Expect bugs, including audio problems.",
        "You use it entirely at your own risk. It is provided \"as is\", without warranty of any kind.",
        "There is no guarantee of future support. It may change, stop working or be withdrawn at any time, without notice.",
        "It collects nothing and sends nothing: no accounts, no ads, no analytics, no network access. Your settings stay on this device.",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        Logo(size: 56)
                        VStack(alignment: .leading) {
                            Text("Developer preview").font(.title2)
                            Text(title).foregroundStyle(.secondary)
                        }
                    }
                    Text("Before you continue").font(.headline).padding(.top, 8)
                    ForEach(points, id: \.self) { point in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("•")
                            Text(point)
                        }
                    }
                    Text("\(copyright). Released under the MIT License.").font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Toggle("I understand, and I use this app at my own risk.", isOn: $agreed)
            Button(action: accept) {
                Text("Continue").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!agreed)
        }
        .padding(24)
    }
}

/// Credits and copyright, opened from the top bar.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Logo(size: 72)
                        Text(title).font(.title3.bold())
                        Text("Developer preview \(version)").font(.subheadline)
                    }
                    .frame(maxWidth: .infinity)
                }
                Section {
                    Text("Jazz Scales Practice is free for anyone: students, teachers and musicians at any institution, anywhere in the world. There is no cost, no account and no catch.")
                    Text("If this app helps your practice, please consider acknowledging the work when you share or reference it, and tell other musicians who might benefit.")
                    Text("We have no plans to monetize this project for profit. If you'd like to support its development and the research behind it, donations are warmly welcome.")
                }
                Section {
                    Text("Created by George K. Thiruvathukal")
                    Text(copyright).bold()
                    Text("Code released under the MIT License. Provided as is, with no warranty and no guarantee of future support.")
                        .font(.footnote)
                    Text("Bravura music font (SIL OFL 1.1); piano samples from the Splendid Grand Piano (public domain); other instruments from the FluidR3_GM soundfont (CC BY 3.0). Full credits are in NOTICE.md in the source repository.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Links") {
                    link("Source code", repository)
                    link("Releases", repository + "/releases")
                    link("Software & Systems Laboratory", "https://ssl.cs.luc.edu")
                }
                // Links out to Safari, unlocking nothing. See docs/PLAN.md about App Review.
                Section("Support this work") {
                    support("Sponsor on GitHub", sponsorURL)
                    support("Give to Loyola Computer Science", loyolaURL)
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Close") { dismiss() }
            }
        }
    }

    private func link(_ label: String, _ address: String) -> some View {
        Link(label, destination: URL(string: address)!)
    }

    /// A link with its QR code below, for someone else to scan from this screen.
    private func support(_ label: String, _ address: String) -> some View {
        VStack(spacing: 8) {
            link(label, address)
            if let code = qrCode(address) {
                Image(decorative: code, scale: 1)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 140, height: 140)
                    .padding(8)
                    .background(.white)  // scanners need a light border, in dark mode too
                    .accessibilityLabel("QR code: \(label)")
            }
        }
        .frame(maxWidth: .infinity)
        .buttonStyle(.borderless)
    }

    private func qrCode(_ text: String) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        guard let image = filter.outputImage else { return nil }
        return CIContext().createCGImage(image, from: image.extent)
    }
}
