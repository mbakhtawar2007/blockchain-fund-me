// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {A03FundMe} from "../src/A03FundMe.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract A03FundMeTest is Test {
    A03FundMe internal fundMe;
    address internal owner = makeAddr("owner");
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    event Funded(address indexed funder, uint256 amount);
    event Withdrawn(address indexed owner, uint256 amount);

    function setUp() public {
        fundMe = new A03FundMe(owner);
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
        vm.deal(owner, 1 ether);
    }

    function test_FundRecordsContributionPerAddress() public {
        vm.expectEmit(true, false, false, true, address(fundMe));
        emit Funded(alice, 1 ether);
        vm.prank(alice);
        fundMe.fund{value: 1 ether}();

        assertEq(fundMe.amountFunded(alice), 1 ether);
        assertEq(address(fundMe).balance, 1 ether);
        assertEq(fundMe.fundersCount(), 1);
    }

    function test_RepeatFundingAccumulatesWithoutDuplicateFunder() public {
        vm.startPrank(alice);
        fundMe.fund{value: 1 ether}();
        fundMe.fund{value: 0.5 ether}();
        vm.stopPrank();

        assertEq(fundMe.amountFunded(alice), 1.5 ether);
        assertEq(fundMe.fundersCount(), 1);
    }

    function test_MultipleFundersRecordedSeparately() public {
        vm.prank(alice);
        fundMe.fund{value: 2 ether}();
        vm.prank(bob);
        fundMe.fund{value: 3 ether}();

        assertEq(fundMe.amountFunded(alice), 2 ether);
        assertEq(fundMe.amountFunded(bob), 3 ether);
        assertEq(address(fundMe).balance, 5 ether);
        assertEq(fundMe.fundersCount(), 2);
    }

    function test_PlainEthTransferCountsAsContribution() public {
        vm.prank(alice);
        (bool ok,) = address(fundMe).call{value: 1 ether}("");
        assertTrue(ok);
        assertEq(fundMe.amountFunded(alice), 1 ether);
    }

    function test_FundWithZeroEthReverts() public {
        vm.prank(alice);
        vm.expectRevert(A03FundMe.A03FundMe__ZeroContribution.selector);
        fundMe.fund{value: 0}();
    }

    function test_NonOwnerCannotWithdraw() public {
        vm.prank(alice);
        fundMe.fund{value: 1 ether}();

        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        fundMe.withdraw();

        // Funds are untouched after the failed attempt.
        assertEq(address(fundMe).balance, 1 ether);
    }

    function test_OwnerWithdrawsEverythingAndRecordsReset() public {
        vm.prank(alice);
        fundMe.fund{value: 2 ether}();
        vm.prank(bob);
        fundMe.fund{value: 3 ether}();

        uint256 ownerBefore = owner.balance;
        vm.expectEmit(true, false, false, true, address(fundMe));
        emit Withdrawn(owner, 5 ether);
        vm.prank(owner);
        fundMe.withdraw();

        assertEq(owner.balance, ownerBefore + 5 ether);
        assertEq(address(fundMe).balance, 0);
        assertEq(fundMe.amountFunded(alice), 0);
        assertEq(fundMe.amountFunded(bob), 0);
        assertEq(fundMe.fundersCount(), 0);
    }

    function test_WithdrawWithNoFundsReverts() public {
        vm.prank(owner);
        vm.expectRevert(A03FundMe.A03FundMe__NothingToWithdraw.selector);
        fundMe.withdraw();
    }

    function test_NewRoundAfterWithdrawStartsClean() public {
        vm.prank(alice);
        fundMe.fund{value: 1 ether}();
        vm.prank(owner);
        fundMe.withdraw();

        vm.prank(bob);
        fundMe.fund{value: 0.25 ether}();
        assertEq(fundMe.amountFunded(bob), 0.25 ether);
        assertEq(fundMe.amountFunded(alice), 0);
        assertEq(fundMe.fundersCount(), 1);
    }
}
