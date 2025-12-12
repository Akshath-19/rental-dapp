// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title Rental Agreement (Day 2) 
/// @notice Basic rental agreement: deposit must be paid first, then tenant pays monthly rent on schedule.
/// @dev Simplified — uses 30 days per month for scheduling. Withdraw transfers full contract balance to landlord.
contract RentalAgreement {
    address public landlord;
    address public tenant;

    uint256 public startDate;    // unix timestamp when lease starts
    uint256 public endDate;      // unix timestamp when lease ends
    uint256 public monthlyRent;  // rent per month in wei
    uint256 public deposit;      // required deposit in wei

    uint256 public lastPaid;     // timestamp of last rent payment
    uint256 public paidMonths;   // number of months rent paid so far (0 initially)
    bool public active;

    bool public depositPaid;

    // Events
    event AgreementCreated(address indexed landlord, address indexed tenant, uint256 startDate, uint256 endDate, uint256 monthlyRent, uint256 deposit);
    event DepositPaid(address indexed tenant, uint256 amount, uint256 when);
    event RentPaid(address indexed tenant, uint256 amount, uint256 when, uint256 paidMonthIndex);
    event Withdrawn(address indexed landlord, uint256 amount);
    event AgreementEnded(address indexed landlord, uint256 when);

    // Access control
    modifier onlyLandlord() {
        require(msg.sender == landlord, "not landlord");
        _;
    }

    modifier onlyTenant() {
        require(msg.sender == tenant, "not tenant");
        _;
    }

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
        monthlyRent = _monthlyRent;
        deposit = _deposit;

        active = true;
        depositPaid = false;
        paidMonths = 0;
        lastPaid = 0;

        emit AgreementCreated(landlord, tenant, startDate, endDate, monthlyRent, deposit);
    }

    /// @notice Tenant pays the deposit. Must match `deposit`.
    function payDeposit() external payable onlyTenant {
        require(active, "not active");
        require(!depositPaid, "deposit already paid");
        require(msg.value == deposit, "deposit amount incorrect");

        depositPaid = true;
        emit DepositPaid(msg.sender, msg.value, block.timestamp);
    }

    /// @notice Compute the next due timestamp (startDate + paidMonths * 30 days)
    function nextDueDate() public view returns (uint256) {
        // using 30 days as a month unit for simplicity
        return startDate + (paidMonths * 30 days);
    }

    /// @notice Tenant pays monthly rent. Requires deposit paid and correct rent amount.
    function payRent() external payable onlyTenant {
        require(active, "not active");
        require(depositPaid, "deposit not paid");
        require(block.timestamp >= startDate, "not started");
        require(block.timestamp <= endDate, "agreement ended");
        require(msg.value == monthlyRent, "incorrect rent amount");

        uint256 due = nextDueDate();
        // allow paying when on/after due; prevents paying future months early
        require(block.timestamp >= due, "too early for next rent payment");

        // record payment
        lastPaid = block.timestamp;
        emit RentPaid(msg.sender, msg.value, block.timestamp, paidMonths);

        // increment paid months after successful payment
        paidMonths += 1;
    }

    /// @notice Landlord withdraws full contract balance (rent+deposit).
    function withdraw() external onlyLandlord {
        uint256 bal = address(this).balance;
        require(bal > 0, "no balance");

        (bool sent, ) = payable(landlord).call{value: bal}("");
        require(sent, "transfer failed");

        emit Withdrawn(landlord, bal);
    }

    /// @notice End the agreement (landlord only). Does not auto-refund deposit in this simple version.
    function endAgreement() external onlyLandlord {
        active = false;
        emit AgreementEnded(landlord, block.timestamp);
    }
}
