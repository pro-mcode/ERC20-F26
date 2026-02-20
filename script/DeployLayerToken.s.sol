// SPDX-License-Identifier: MIT
pragma solidity ^0.8.33;

import {Script} from "forge-std/Script.sol";
import {LayerToken} from "../src/LayerToken.sol";

contract DeployLayerToken is Script {
    uint256 public constant INITIAL_SUPPLY = 1000 ether;
    
    function run() external returns (LayerToken) {
        vm.startBroadcast();
        LayerToken layerToken = new LayerToken(INITIAL_SUPPLY);
        vm.stopBroadcast();

        return layerToken;
    }
}