// MARK: - AudioMetadata.swift
// Copyright © 2026 avenged110.
// SPDX-License-Identifier: GPL-3.0-only
// Value type carrying metadata extracted from an audio file's headers: sample rate, codec,
// duration, channel count, bit depth, bitrate, and stream count. Provides formatted string
// accessors for display in the metadata bar and conforms to Hashable to serve as SwiftUI view
// identity for ruler transition animations.

import Foundation

/// Metadata extracted from an audio file's headers.
struct AudioMetadata: Sendable, Equatable, Hashable {
    let fileName: String
    let codec: String
    let sampleRate: Double
    let bitDepth: Int?
    let channelCount: Int
    let bitrate: Int?          // kbps
    let duration: TimeInterval
    let streamCount: Int

    /// The same stream with `duration` and `bitrate` replaced — for a file whose
    /// header turned out wrong once decoded.
    func with(duration: TimeInterval, bitrate: Int?) -> AudioMetadata {
        AudioMetadata(fileName: fileName, codec: codec, sampleRate: sampleRate,
                      bitDepth: bitDepth, channelCount: channelCount, bitrate: bitrate,
                      duration: duration, streamCount: streamCount)
    }

    /// The bitrate to show, in kbps, once the whole stream is decoded and its
    /// true average is known: `payloadBytes` of audio lasting `seconds`.
    ///
    /// Headers often have no rate (video containers), a nominal one (Vorbis), an
    /// estimate from the first frames (AAC), or one that counts cover art as
    /// audio (FLAC). The header's figure stays while it is about right, so a
    /// constant 320 does not turn into 321 over the priming and padding the
    /// decoder trims: 3 %, plus up to 0.2 s of trimmed audio.
    func correctedBitrate(payloadBytes: Int64, seconds: Double) -> Int? {
        guard payloadBytes > 0, seconds.isFinite, seconds > 0 else { return bitrate }
        let measured = Double(payloadBytes) * 8 / 1000 / seconds
        if let bitrate, abs(Double(bitrate) - measured) <= measured * (0.03 + 0.2 / seconds) + 1 {
            return bitrate
        }
        let kbps = measured.rounded().saturatingInt
        return kbps > 0 ? kbps : nil
    }

    /// Formatted duration string (e.g., "3:45" or "1:02:15"), in the time
    /// ruler's own format.
    var formattedDuration: String {
        RulerCalculator.timeFormatter(max(0, duration))
    }

    /// Formatted sample rate (e.g., "44100 Hz" or "96000 Hz"), or "N/A" while
    /// the header has none and the decoder has not reported it yet.
    var formattedSampleRate: String {
        sampleRate > 0 ? "\(sampleRate.saturatingInt) Hz" : "N/A"
    }

    /// Formatted bitrate (e.g., "320 kbps") or nil.
    var formattedBitrate: String? {
        guard let bitrate else { return nil }
        return "\(bitrate) kbps"
    }

    /// Formatted bit depth (e.g., "16-bit"), or nil for lossy codecs. (DTS says
    /// what depth it was encoded from, so it does have one.)
    var formattedBitDepth: String? {
        guard let bitDepth else { return nil }
        return "\(bitDepth)-bit"
    }

    /// Channel description (e.g., "stereo", "mono", "5.1").
    var channelDescription: String {
        switch channelCount {
        case 1: "mono"
        case 2: "stereo"
        case 6: "5.1"
        case 8: "7.1"
        default: "\(channelCount) ch"
        }
    }
}
