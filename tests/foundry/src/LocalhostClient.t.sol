// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;

import "./helpers/IBCTestHelper.t.sol";
import {ILightClient} from "../../../contracts/core/02-client/ILightClient.sol";
import {LocalhostClient, LocalhostClientLib} from "../../../contracts/clients/09-localhost/LocalhostClient.sol";
import {LocalhostHelper} from "../../../contracts/clients/09-localhost/LocalhostHelper.sol";

contract LocalhostClientTest is IBCTestHelper {
    using LocalhostHelper for TestableIBCHandler;

    TestableIBCHandler ibcHandler;
    LocalhostClient client;

    function setUp() public {
        ibcHandler = defaultIBCHandler();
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
}
