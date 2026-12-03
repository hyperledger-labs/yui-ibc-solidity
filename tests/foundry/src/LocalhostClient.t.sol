// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;

import "./helpers/IBCTestHelper.t.sol";
import {IBCMockApp} from "../../../contracts/apps/mock/IBCMockApp.sol";
import {IBCMockLib} from "../../../contracts/apps/mock/IBCMockLib.sol";
import {ILightClient} from "../../../contracts/core/02-client/ILightClient.sol";
import {IIBCChannelErrors} from "../../../contracts/core/04-channel/IIBCChannelErrors.sol";
import {LocalhostClient, LocalhostClientLib} from "../../../contracts/clients/09-localhost/LocalhostClient.sol";
import {LocalhostHelper} from "../../../contracts/clients/09-localhost/LocalhostHelper.sol";

contract LocalhostClientTest is IBCTestHelper {
    using LocalhostHelper for TestableIBCHandler;

    string internal constant MOCK_APP_PORT = "mockapp";
    string internal constant MOCK_APP_VERSION = "mockapp-1";

    TestableIBCHandler ibcHandler;
    IBCMockApp mockApp;
    LocalhostClient client;

    function setUp() public {
        ibcHandler = defaultIBCHandler();
        mockApp = new IBCMockApp(ibcHandler);
        ibcHandler.bindPort(MOCK_APP_PORT, mockApp);
        ibcHandler.registerLocalhostClient();
        ibcHandler.createLocalhostClient();
        client = ibcHandler.getLocalhostClient();
    }

    function testGetLatestInfoTimestampIsNanoseconds() public {
        vm.warp(1_700_000_000);
        (Height.Data memory latestHeight, uint64 latestTimestamp, ILightClient.ClientStatus status) =
            client.getLatestInfo(LocalhostClientLib.CLIENT_ID);
        assertEq(latestTimestamp, uint64(block.timestamp) * 1e9);
        assertEq(latestTimestamp, client.getTimestampAtHeight(LocalhostClientLib.CLIENT_ID, latestHeight));
        assertEq(uint8(status), uint8(ILightClient.ClientStatus.Active));
    }

    function testSendPacketPastTimeoutTimestamp() public {
        vm.warp(1_700_000_000);
        string memory channelId = createMockAppChannel();
        uint64 nowNanos = uint64(block.timestamp) * 1e9;

        // a timeout timestamp that has already passed must be rejected
        vm.expectRevert(
            abi.encodeWithSelector(
                IIBCChannelErrors.IBCChannelPastPacketTimeoutTimestamp.selector, nowNanos - 1, nowNanos
            )
        );
        mockApp.sendPacket(IBCMockLib.MOCK_PACKET_DATA, MOCK_APP_PORT, channelId, H(0), nowNanos - 1);

        // a timeout timestamp equal to the latest timestamp must also be rejected
        vm.expectRevert(
            abi.encodeWithSelector(IIBCChannelErrors.IBCChannelPastPacketTimeoutTimestamp.selector, nowNanos, nowNanos)
        );
        mockApp.sendPacket(IBCMockLib.MOCK_PACKET_DATA, MOCK_APP_PORT, channelId, H(0), nowNanos);

        // a future timeout timestamp must be accepted
        mockApp.sendPacket(IBCMockLib.MOCK_PACKET_DATA, MOCK_APP_PORT, channelId, H(0), nowNanos + 1);
    }

    function createMockAppChannel() internal returns (string memory) {
        (string memory connectionId0, string memory connectionId1) = ibcHandler.createLocalhostConnection();
        (string memory channelId0,) = ibcHandler.createLocalhostChannel(
            LocalhostHelper.MsgCreateChannel({
                connectionId0: connectionId0,
                connectionId1: connectionId1,
                portId0: MOCK_APP_PORT,
                portId1: MOCK_APP_PORT,
                ordering: Channel.Order.ORDER_UNORDERED,
                version: MOCK_APP_VERSION
            })
        );
        return channelId0;
    }
}
