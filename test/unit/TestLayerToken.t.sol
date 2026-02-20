// pragma solidity ^0.8.33;

// import {DeployLayerToken} from "../../script/DeployLayerToken.s.sol";
// import {Test} from "forge-std/Test.sol";
// import {LayerToken} from "../../src/LayerToken.sol";

// contract TestLayerToken is Test {
//     LayerToken public layerToken;
//     DeployLayerToken public deployer;

//     address bob = makeAddr("bob");
//     address alice = makeAddr("alice");

//     uint256 public constant ONE_ETH = 1 ether;
//     uint256 public constant ALLOWANCE_AMOUNT = 0.5 ether;
//     uint256 public constant TRANSFER_AMOUNT = 0.5 ether;

    
   
//    function setUp() public {
//        deployer = new DeployLayerToken();
//        layerToken = deployer.run();

//        vm.prank(msg.sender);
//        layerToken.transfer(bob, ONE_ETH);
//    }
    
//     function testBobBalance() public view  {
//         assertEq(layerToken.balanceOf(bob), ONE_ETH);
//     }

//     function testAllowanceWorks() public {


//         vm.prank(bob);
//         layerToken.approve(alice, ALLOWANCE_AMOUNT);

//         vm.prank(alice);
//         layerToken.transferFrom(bob, alice, TRANSFER_AMOUNT);

//         assertEq(layerToken.allowance(bob, alice), ALLOWANCE_AMOUNT - TRANSFER_AMOUNT);

//         assertEq(layerToken.balanceOf(bob), ONE_ETH - TRANSFER_AMOUNT);

//         assertEq(layerToken.balanceOf(alice), TRANSFER_AMOUNT);
//     }
// }


// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployLayerToken} from "../../script/DeployLayerToken.s.sol";
import {Test, console} from "forge-std/Test.sol";
import {LayerToken} from "../../src/LayerToken.sol";

contract LayerTokenTest is Test {
    LayerToken public token;
    DeployLayerToken public deployer;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");
    address charlie = makeAddr("charlie");

    uint256 constant INITIAL_SUPPLY = 1000 ether;

    uint256 constant ONE = 1 ether;
    uint256 constant HALF = 0.5 ether;

    function setUp() public {
        // Unit tests should deploy directly (avoid vm.startBroadcast scripts here)
        token = new LayerToken(INITIAL_SUPPLY);

        // Give Bob some tokens from the deployer (address(this))
        token.transfer(bob, ONE);
    }

    /*//////////////////////////////////////////////////////////////
                              BASICS
    //////////////////////////////////////////////////////////////*/

    function testInitialSupplyMintedToDeployer() public view {
        // Deployer = address(this) in tests
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
        assertEq(token.balanceOf(address(this)), INITIAL_SUPPLY - ONE);
        assertEq(token.balanceOf(bob), ONE);
    }

    function testMetadata() public view {
        assertEq(token.name(), "LayerToken");
        assertEq(token.symbol(), "LTK");
        assertEq(token.decimals(), 18);
    }

    /*//////////////////////////////////////////////////////////////
                              TRANSFERS
    //////////////////////////////////////////////////////////////*/

    function testTransferMovesBalance() public {
        vm.prank(bob);
        bool ok = token.transfer(alice, HALF);
        assertTrue(ok);

        assertEq(token.balanceOf(bob), ONE - HALF);
        assertEq(token.balanceOf(alice), HALF);
    }

    function testTransferEmitsTransferEvent() public {
        vm.expectEmit(true, true, false, true);
        emit Transfer(bob, alice, HALF);

        vm.prank(bob);
        token.transfer(alice, HALF);
    }

    function testTransferRevertsIfInsufficientBalance() public {
        // Bob only has 1 ether worth of tokens
        vm.prank(bob);
        vm.expectRevert(bytes("ERC20: transfer amount exceeds balance"));
        token.transfer(alice, ONE + 1);
    }

    function testTransferRevertsToZeroAddress() public {
        vm.prank(bob);
        vm.expectRevert(bytes("ERC20: transfer to the zero address"));
        token.transfer(address(0), HALF);
    }

    /*//////////////////////////////////////////////////////////////
                             ALLOWANCES
    //////////////////////////////////////////////////////////////*/

    function testApproveSetsAllowance() public {
        vm.prank(bob);
        bool ok = token.approve(alice, HALF);
        assertTrue(ok);

        assertEq(token.allowance(bob, alice), HALF);
    }

    function testApproveOverwritesAllowance() public {
        vm.startPrank(bob);
        token.approve(alice, HALF);
        token.approve(alice, ONE); // overwrite
        vm.stopPrank();

        assertEq(token.allowance(bob, alice), ONE);
    }

    function testTransferFromSpendsAllowanceAndMovesTokens() public {
        vm.prank(bob);
        token.approve(alice, HALF);

        vm.prank(alice);
        bool ok = token.transferFrom(bob, alice, HALF);
        assertTrue(ok);

        assertEq(token.allowance(bob, alice), 0);
        assertEq(token.balanceOf(bob), ONE - HALF);
        assertEq(token.balanceOf(alice), HALF);
    }

    function testTransferFromRevertsIfAllowanceTooLow() public {
        vm.prank(bob);
        token.approve(alice, HALF);

        vm.prank(alice);
        vm.expectRevert(bytes("ERC20: insufficient allowance"));
        token.transferFrom(bob, alice, HALF + 1);
    }

    function testTransferFromRevertsIfFromBalanceTooLow() public {
        // Give alice allowance larger than bob balance
        vm.prank(bob);
        token.approve(alice, ONE + 1);

        vm.prank(alice);
        vm.expectRevert(bytes("ERC20: transfer amount exceeds balance"));
        token.transferFrom(bob, alice, ONE + 1);
    }

    function testTransferFromWithMaxAllowanceDoesNotDecrease() public {
        vm.prank(bob);
        token.approve(alice, type(uint256).max);

        vm.prank(alice);
        token.transferFrom(bob, alice, HALF);

        assertEq(token.allowance(bob, alice), type(uint256).max);
        assertEq(token.balanceOf(bob), ONE - HALF);
        assertEq(token.balanceOf(alice), HALF);
    }

    /*//////////////////////////////////////////////////////////////
                         OTHER IMPORTANT TESTS
    //////////////////////////////////////////////////////////////*/

    function testTotalSupplyInvariantAfterTransfers() public {
        uint256 supplyBefore = token.totalSupply();

        vm.prank(bob);
        token.transfer(alice, HALF);

        vm.prank(address(this));
        token.transfer(charlie, 10 ether);

        assertEq(token.totalSupply(), supplyBefore);
    }

    function testBalancesSumUpAfterTransfers() public {
        // Simple conservation check across a small set of accounts
        uint256 supply = token.totalSupply();

        vm.prank(bob);
        token.transfer(alice, HALF);

        vm.prank(address(this));
        token.transfer(charlie, 2 ether);

        uint256 sum =
            token.balanceOf(address(this)) +
            token.balanceOf(bob) +
            token.balanceOf(alice) +
            token.balanceOf(charlie);

        // Everyone else is zero in this test, so sum should equal totalSupply
        assertEq(sum, supply);
    }

    /// @dev ERC20 Transfer event signature for expectEmit
    event Transfer(address indexed from, address indexed to, uint256 value);
}