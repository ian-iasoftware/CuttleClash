// MultipeerManager.swift
// CuttleClash — Multipeer Connectivity for local multiplayer

import MultipeerConnectivity
import Observation
import SwiftUI

@Observable
@MainActor
final class MultipeerManager: NSObject, @unchecked Sendable {
    static let serviceType = "cuttle-clash"

    enum ConnectionState: Equatable {
        case idle
        case hosting
        case browsing
        case connecting
        case connected(peerName: String)
        case disconnected
        case error(String)
    }

    var state: ConnectionState = .idle
    var discoveredPeers: [MCPeerID] = []
    var connectedPeerName: String?

    var onMessageReceived: ((MultiplayerMessage) -> Void)?
    var onConnected: (() -> Void)?
    var onDisconnected: (() -> Void)?

    private var peerID: MCPeerID!
    private var session: MCSession!
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var browserVC: MCBrowserViewController?

    var isHost = false

    override init() {
        super.init()
        let displayName = UIDevice.current.name
        peerID = MCPeerID(displayName: displayName)
        session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
    }

    // MARK: - Host (Advertise)
    func startHosting() {
        isHost = true
        state = .hosting
        advertiser = MCNearbyServiceAdvertiser(
            peer: peerID,
            discoveryInfo: ["game": "CuttleClash"],
            serviceType: Self.serviceType
        )
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()
    }

    // MARK: - Join (Browse)
    func startBrowsing() {
        isHost = false
        state = .browsing
        discoveredPeers = []
        browser = MCNearbyServiceBrowser(peer: peerID, serviceType: Self.serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
    }

    func showBrowserUI() {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }

        let vc = MCBrowserViewController(serviceType: Self.serviceType, session: session)
        vc.delegate = self
        self.browserVC = vc
        rootVC.present(vc, animated: true)
    }

    func invitePeer(_ peer: MCPeerID) {
        state = .connecting
        browser?.invitePeer(peer, to: session, withContext: nil, timeout: 30)
    }

    // MARK: - Send
    func send(_ message: MultiplayerMessage) {
        guard let data = message.data, !session.connectedPeers.isEmpty else { return }
        do {
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            print("Multipeer send error: \(error)")
        }
    }

    // MARK: - Cleanup
    func disconnect() {
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
        session.disconnect()
        state = .idle
        discoveredPeers = []
        connectedPeerName = nil
    }

    func determinePlayerIndex() -> PlayerIndex {
        isHost ? .player1 : .player2
    }
}

// MARK: - MCSessionDelegate
extension MultipeerManager: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.state = .connected(peerName: peerID.displayName)
                self.connectedPeerName = peerID.displayName
                self.advertiser?.stopAdvertisingPeer()
                self.browser?.stopBrowsingForPeers()
                self.onConnected?()
            case .notConnected:
                self.state = .disconnected
                self.connectedPeerName = nil
                self.onDisconnected?()
            case .connecting:
                self.state = .connecting
            @unknown default:
                break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let message = MultiplayerMessage.from(data) else { return }
        Task { @MainActor in
            self.onMessageReceived?(message)
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: (any Error)?) {}
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension MultipeerManager: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Auto-accept invitations
        Task { @MainActor in
            invitationHandler(true, self.session)
        }
    }
}

// MARK: - MCNearbyServiceBrowserDelegate
extension MultipeerManager: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        Task { @MainActor in
            if !self.discoveredPeers.contains(peerID) {
                self.discoveredPeers.append(peerID)
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in
            self.discoveredPeers.removeAll { $0 == peerID }
        }
    }
}

// MARK: - MCBrowserViewControllerDelegate
extension MultipeerManager: MCBrowserViewControllerDelegate {
    nonisolated func browserViewControllerDidFinish(_ browserViewController: MCBrowserViewController) {
        Task { @MainActor in
            browserViewController.dismiss(animated: true)
            self.browserVC = nil
        }
    }

    nonisolated func browserViewControllerWasCancelled(_ browserViewController: MCBrowserViewController) {
        Task { @MainActor in
            browserViewController.dismiss(animated: true)
            self.browserVC = nil
            self.state = .idle
        }
    }
}
