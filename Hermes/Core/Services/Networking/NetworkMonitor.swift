//
//  NetworkMonitor.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import Network
import os.log

// MARK: - Connection Type

/// The type of network connection available.
enum ConnectionType: String, Sendable {
    case wifi
    case cellular
    case wired
    case unknown
}

// MARK: - Network Monitor

/// Observable network connectivity monitor.
///
/// Wraps `NWPathMonitor` to provide realtime connectivity
/// status to the UI and service layers. Views can observe
/// `isConnected` to show offline banners, and services
/// can check connectivity before attempting requests.
///
/// Usage:
/// ```swift
/// @Environment(NetworkMonitor.self) var networkMonitor
///
/// if !networkMonitor.isConnected {
///     OfflineBannerView()
/// }
/// ```
///
/// - SeeAlso: `NetworkClient` for connectivity-aware request execution
/// - SeeAlso: Technical Architecture Document §6
@Observable @MainActor
final class NetworkMonitor {

    // MARK: Published State

    /// Whether the device has network connectivity.
    private(set) var isConnected: Bool = true
    /// The current connection type.
    private(set) var connectionType: ConnectionType = .unknown

    /// Callback fired when connectivity transitions from offline → online.
    ///
    /// Used by `SyncManager` to trigger offline action processing
    /// upon network restoration.
    var onReconnect: (() -> Void)?

    // MARK: Private

    private let monitor: NWPathMonitor
    private let monitorQueue = DispatchQueue(label: "theway.ink.Hermes.networkMonitor")

    // MARK: Initialization

    init() {
        self.monitor = NWPathMonitor()
        startMonitoring()
    }

    deinit {
        monitor.cancel()
    }

    // MARK: Monitoring

    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let wasConnected = self.isConnected
                self.isConnected = path.status == .satisfied
                self.connectionType = self.resolveConnectionType(path)

                if wasConnected != self.isConnected {
                    if self.isConnected {
                        Logger.network.info("Network connectivity restored (\(self.connectionType.rawValue))")
                        self.onReconnect?()
                    } else {
                        Logger.network.warning("Network connectivity lost")
                    }
                }
            }
        }
        monitor.start(queue: monitorQueue)
    }

    private func resolveConnectionType(_ path: NWPath) -> ConnectionType {
        if path.usesInterfaceType(.wifi) {
            return .wifi
        } else if path.usesInterfaceType(.cellular) {
            return .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            return .wired
        } else {
            return .unknown
        }
    }
}
