// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ILightClient} from "../../../contracts/core/02-client/ILightClient.sol";
import {QBFTClient} from "../../../contracts/clients/qbft/QBFTClient.sol";
import {Height} from "../../../contracts/proto/Client.sol";
import {GoogleProtobufAny as Any} from "../../../contracts/proto/GoogleProtobufAny.sol";
import {
    IbcLightclientsQbftV1ClientState as ClientState,
    IbcLightclientsQbftV1ConsensusState as ConsensusState
} from "../../../contracts/proto/QBFT.sol";

contract QBFTClientTest is Test {
    string internal constant CLIENT_ID = "qbft-0";
    // ConsensusState.timestamp is seconds since unix epoch
    uint64 internal constant CONSENSUS_TIMESTAMP_SECS = 1_700_000_000;

    QBFTClient client;

    function setUp() public {
        // use this contract as the IBC handler so that `initializeClient` can be called directly
        client = new QBFTClient(address(this));

        bytes[] memory validators = new bytes[](1);
        validators[0] = abi.encodePacked(address(0x1));
        bytes memory protoClientState = Any.encode(
            Any.Data({
                type_url: "/ibc.lightclients.qbft.v1.ClientState",
                value: ClientState.encode(
                    ClientState.Data({
                        chain_id: abi.encodePacked(uint256(1)),
                        ibc_store_address: abi.encodePacked(address(0x2)),
                        latest_height: Height.Data({revision_number: 0, revision_height: 100}),
                        trusting_period: 0,
                        max_clock_drift: 0
                    })
                )
            })
        );
        bytes memory protoConsensusState = Any.encode(
            Any.Data({
                type_url: "/ibc.lightclients.qbft.v1.ConsensusState",
                value: ConsensusState.encode(
                    ConsensusState.Data({
                        timestamp: CONSENSUS_TIMESTAMP_SECS,
                        root: abi.encodePacked(bytes32(uint256(1))),
                        validators: validators
                    })
                )
            })
        );
        client.initializeClient(CLIENT_ID, protoClientState, protoConsensusState);
    }

    function testGetLatestInfoTimestampIsNanoseconds() public view {
        (Height.Data memory latestHeight, uint64 latestTimestamp, ILightClient.ClientStatus status) =
            client.getLatestInfo(CLIENT_ID);
        assertEq(latestHeight.revision_number, 0);
        assertEq(latestHeight.revision_height, 100);
        assertEq(latestTimestamp, CONSENSUS_TIMESTAMP_SECS * 1e9);
        assertEq(uint8(status), uint8(ILightClient.ClientStatus.Active));
    }

    function testGetLatestInfoTimestampMatchesGetTimestampAtHeight() public view {
        (Height.Data memory latestHeight, uint64 latestTimestamp,) = client.getLatestInfo(CLIENT_ID);
        assertEq(latestTimestamp, client.getTimestampAtHeight(CLIENT_ID, latestHeight));
    }
}
