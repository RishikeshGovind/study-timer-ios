//
//  BackgroundAudioService.swift
//  study-timer
//
//  Focus Study Timer – Background keep-alive is intentionally disabled
//  to stay compliant with App Store policies.
//

import Foundation

/// Compatibility shim for existing call sites.
///
/// We intentionally avoid silent-audio keep-alive behavior. Timer continuity is
/// handled through persisted target dates and state restoration, not background
/// audio hacks that can violate review policies.
final class BackgroundAudioService {
    static let shared = BackgroundAudioService()

    private init() {}

    /// No-op by design.
    func start() {}

    /// No-op by design.
    func stop() {}
}
