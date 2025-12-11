// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.19;

contract RentalAgreement  {
    address public landlord;
    address public tenant;
    uint256 public startDate;
    uint256 public endDate;
    uint256 public monthlyRent;
      uint256 public deposit;
      uint256 public lastPaid;
    bool public active;
        constructor(
    address _tenant,
    uint256 _startDate,
    uint256 _endDate,
    uint256 _monthlyRent,
    uint256 _deposit
) {
    require(_tenant != address(0), "invalid tenant");
    require(_startDate < _endDate, "start must be before end");
    require(_monthlyRent > 0, "rent>0");

    landlord = msg.sender;
    tenant = _tenant;
    startDate = _startDate;
    endDate = _endDate;

    // <-- assign inputs to state variables
    monthlyRent = _monthlyRent;
    deposit = _deposit;

    active = true;

    emit AgreementCreated(landlord, tenant, startDate, endDate, monthlyRent, deposit);
}
          event AgreementCreated(address indexed landlord, address indexed tenant, uint256 startDate, uint256 endDate, uint256 monthlyRent, uint256 deposit);
              event RentPaid(address indexed tenant, uint256 amount, uint256 when);
              event Withdrawn(address indexed landlord, uint256 amount);

              modifier onlyLandlord() {
        require(msg.sender == landlord, "not landlord");
        _;
              }

             
    modifier onlyTenant() {
        require(msg.sender == tenant, "not tenant");
        _;
    }

    function payRent() external payable onlyTenant {
        require(active, "not active");
        require(block.timestamp >= startDate, "not started");
        require(block.timestamp <= endDate, "agreement ended");
        require(msg.value > 0, "no value");

        lastPaid = block.timestamp;
        emit RentPaid(msg.sender, msg.value, block.timestamp);
    }

        function withdraw() external onlyLandlord {
        uint256 bal = address(this).balance;
        require(bal > 0, "no balance");

        (bool sent, ) = payable(landlord).call{value: bal}("");
        require(sent, "transfer failed");

        emit Withdrawn(landlord, bal);
    }

    function endAgreement() external onlyLandlord {
        active = false;
    }
}  
