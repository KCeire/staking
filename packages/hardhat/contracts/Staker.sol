// SPDX-License-Identifier: MIT
pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading

import "hardhat/console.sol";
import "./ExampleExternalContract.sol";

contract Staker {
    ExampleExternalContract public exampleExternalContract;

    // Track individual balances with a mapping
    mapping(address => uint256) public balances;
    
    // Set threshold at 0.1 ether (easier for testing)
    uint256 public constant threshold = 0.1 ether;
    
    // Set deadline to 5 minutes after deployment (easier for testing)
    uint256 public deadline = block.timestamp + 72 hours;
    
    // Flag to allow withdrawals if threshold not met
    bool public openForWithdraw = false;

    // Event to emit when someone stakes (for frontend display)
    event Stake(address, uint256);

    constructor(address exampleExternalContractAddress) {
        exampleExternalContract = ExampleExternalContract(exampleExternalContractAddress);
    }

    // Modifier to check if ExampleExternalContract is not completed
    modifier notCompleted() {
        require(!exampleExternalContract.completed(), "Contract already completed");
        _;
    }

    // Collect funds in a payable `stake()` function and track individual `balances` with a mapping
    function stake() public payable notCompleted {
        require(block.timestamp < deadline, "Deadline has passed");
        require(msg.value > 0, "Must send some ETH to stake");
        
        // Update the sender's balance
        balances[msg.sender] += msg.value;
        
        // Emit the Stake event for the frontend
        emit Stake(msg.sender, msg.value);
    }

    // Execute function that can be called after deadline
    function execute() public notCompleted {
        require(block.timestamp >= deadline, "Deadline has not passed yet");
        
        if (address(this).balance >= threshold) {
            // If threshold is met, send funds to external contract
            exampleExternalContract.complete{value: address(this).balance}();
        } else {
            // If threshold not met, allow withdrawals
            openForWithdraw = true;
        }
    }

    // Allow users to withdraw their funds if threshold was not met
    function withdraw() public notCompleted {
        require(openForWithdraw, "Withdrawals not open yet");
        require(balances[msg.sender] > 0, "You have no balance to withdraw");
        
        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0; // Update balance before transfer (reentrancy protection)
        
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Transfer failed");
    }

    // View function that returns the time left before the deadline
    function timeLeft() public view returns (uint256) {
        if (block.timestamp >= deadline) {
            return 0;
        }
        return deadline - block.timestamp;
    }

    // Special function that receives eth and calls stake()
    receive() external payable {
        stake();
    }
}