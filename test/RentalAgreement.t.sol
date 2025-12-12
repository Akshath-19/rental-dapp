// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/RentalAgreement.sol";

contract RentalAgreementDay2Test is Test {
    address landlord = address(0xABCD);
    address tenant = address(0xBEEF);
    uint256 initialBalance = 10 ether;

    function setUp() public {
        vm.deal(landlord, initialBalance);
        vm.deal(tenant, initialBalance);
    }

    function testCannotPayRentBeforeDeposit() public {
        // deploy
        vm.startPrank(landlord);
        uint256 startT = block.timestamp + 1 days;
        uint256 endT = startT + 90 days; // 3 months
        uint256 rent = 1 ether;
        uint256 dep = 2 ether;
        RentalAgreement r = new RentalAgreement(tenant, startT, endT, rent, dep);
        vm.stopPrank();

        // warp to active
        vm.warp(startT + 1);

        // tenant tries to pay rent without deposit -> expect revert
        vm.prank(tenant);
        vm.expectRevert("deposit not paid");
        r.payRent{value: rent}();
    }

    function testPayDepositThenPayRentAndWithdraw() public {
        // deploy
        vm.startPrank(landlord);
        uint256 startT = block.timestamp + 1 days;
        uint256 endT = startT + 90 days; // 3 months
        uint256 rent = 1 ether;
        uint256 dep = 2 ether;
        RentalAgreement r = new RentalAgreement(tenant, startT, endT, rent, dep);
        vm.stopPrank();

        // warp to active (first month's due)
        vm.warp(startT + 2);

        // tenant pays deposit
        vm.startPrank(tenant);
        r.payDeposit{value: dep}();
        vm.stopPrank();
        assertTrue(r.depositPaid(), "depositPaid should be true after paying deposit");

        // tenant pays first month's rent
        vm.startPrank(tenant);
        r.payRent{value: rent}();
        vm.stopPrank();

        assertEq(r.paidMonths(), 1, "paidMonths should increment");
        assertEq(address(r).balance, rent + dep, "contract balance should equal deposit + rent");

        // landlord withdraws everything
        uint256 before = landlord.balance;
        vm.startPrank(landlord);
        r.withdraw();
        vm.stopPrank();

        assertEq(address(r).balance, 0, "contract should be empty after withdraw");
        assertEq(landlord.balance, before + rent + dep, "landlord should have received funds");
    }

    function testCannotPayRentTooEarly() public {
        // deploy
        vm.startPrank(landlord);
        uint256 startT = block.timestamp + 1 days;
        uint256 endT = startT + 90 days;
        uint256 rent = 1 ether;
        uint256 dep = 2 ether;
        RentalAgreement r = new RentalAgreement(tenant, startT, endT, rent, dep);
        vm.stopPrank();

        // tenant pays deposit as soon as possible
        vm.warp(startT + 1);
        vm.prank(tenant);
        r.payDeposit{value: dep}();

        // tenant attempts to pay next month's rent too early (before due)
        // paidMonths == 0 -> nextDueDate == startT
        // now warp to startT - 1 (just before due) => too early
        vm.warp(startT - 1);
        vm.prank(tenant);
        vm.expectRevert("too early for next rent payment");
        r.payRent{value: rent}();
    }
}
