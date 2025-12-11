// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/RentalAgreement.sol";

contract RentalAgreementTest is Test {
    address landlord = address(0xABCD);
    address tenant = address(0xBEEF);

    function setUp() public {
        vm.deal(landlord, 10 ether);
        vm.deal(tenant, 10 ether);
    }

    function testCreateAndPayRent() public {
        vm.startPrank(landlord);
        uint256 startT = block.timestamp + 1 days;
        uint256 endT = startT + 30 days;
        uint256 rent = 1 ether;
        uint256 dep = 2 ether;

        RentalAgreement r = new RentalAgreement(tenant, startT, endT, rent, dep);
        vm.stopPrank();

        vm.warp(startT + 1);

        vm.startPrank(tenant);
        (bool ok, ) = address(r).call{value: 1 ether}(abi.encodeWithSignature("payRent()"));
        require(ok, "pay failed");
        vm.stopPrank();

        vm.startPrank(landlord);
        r.withdraw();
        vm.stopPrank();
    }
}
