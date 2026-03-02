// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {Raffle} from "../src/Rafflle.sol";
import {HelperConfig, CodeConstants} from "../script/HelperConfig.s.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

contract CreateSubscription is Script, CodeConstants {
    function createSubscriptionUsingConfig() public returns (uint256, address) {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint256 subscriptionId = createSubscription(vrfCoordinator);
        return (subscriptionId, vrfCoordinator);
    }

    function createSubscription(address vrfCoordinator) public returns (uint256) {
        console.log("Creating subscription on chain id: %s", block.chainid);
        vm.startBroadcast();
        uint256 subscriptionId = VRFCoordinatorV2_5Mock(vrfCoordinator).createSubscription();
        vm.stopBroadcast();
        console.log("Subscription created with id: %s", subscriptionId);
        console.log("Please update the suscription ID in your HelperConfig.s.sol file");
        return subscriptionId;
    }

    function run() public {
        createSubscriptionUsingConfig();
    }
}

contract FundSubscription is Script, CodeConstants {
    uint256 public constant FUND_AMOUNT = 3 ether; // 3LINK;

    function fundSubscriptionUsingConfig() public {
        //Get the vrfCoordinator address from the HelperConfig.s.sol file
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;

        //Get the subscription id from the HelperConfig.s.sol file
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        address linkToken = helperConfig.getConfig().link;
        fundSubscription(vrfCoordinator, subscriptionId, linkToken);
    }

    function fundSubscription(address vrfCoordinator, uint256 subscriptionId, address linkToken) public {
        console.log("Funding subscription on chain id: %s", block.chainid);
        console.log("Using vrfCoordinator: %s", vrfCoordinator);
        console.log("Using subscriptionId: %s", subscriptionId);
        console.log("Using linkToken: %s", linkToken);

        if(block.chainid == LOCAL_CHAIN_ID) {
            vm.startBroadcast();
            VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subscriptionId, FUND_AMOUNT);
            vm.stopBroadcast();
        }else{
            vm.startBroadcast();
            LinkToken(linkToken).transferAndCall(vrfCoordinator, FUND_AMOUNT, abi.encode(subscriptionId));
            vm.stopBroadcast();
        }
        console.log("Subscription funded with %s LINK", FUND_AMOUNT);
    }

    function run() public {
        fundSubscriptionUsingConfig();
    }
}


contract AddConsumer is Script {
    function addConsumerUsingConfig(address raffle) public {
        HelperConfig helperConfig = new HelperConfig();
        uint256 subId = helperConfig.getConfig().subscriptionId;
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        addConsumer(raffle, vrfCoordinator, subId);
    }

    function addConsumer(address contractToAddVrf, address vrfCoordinator, uint256 subscriptionId) public {
        console.log("Adding consumer on chain id: %s", block.chainid);
        console.log("Using vrfCoordinator: %s", vrfCoordinator);
        console.log("Using subscriptionId: %s", subscriptionId);
        console.log("Using contractToAddVrf: %s", contractToAddVrf);
        vm.startBroadcast();
        VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(subscriptionId, contractToAddVrf);
        vm.stopBroadcast();
        console.log("Consumer added to subscription");
    }
    
    function run() external {
        address raffle = DevOpsTools.get_most_recent_deployment("Raffle", block.chainid);

        HelperConfig helperConfig = new HelperConfig();
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;

        addConsumer(raffle, vrfCoordinator, subscriptionId);
    }
}

