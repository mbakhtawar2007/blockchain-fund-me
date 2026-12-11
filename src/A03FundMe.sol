// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Assignment 3 — Fund Me
/// @notice Accepts ETH contributions, records how much each address has
///         contributed, and lets only the owner withdraw the full balance.
///         After a withdrawal every contributor's recorded amount is reset
///         to zero, so a new funding round starts clean.
contract A03FundMe is Ownable {
    error A03FundMe__ZeroContribution();
    error A03FundMe__NothingToWithdraw();
    error A03FundMe__WithdrawFailed();

    /// @notice How much ETH each address has contributed in the current round.
    mapping(address => uint256) public amountFunded;

    /// @dev Every address that has funded in the current round (each once),
    ///      so their recorded amounts can be reset on withdrawal.
    address[] private s_funders;

    event Funded(address indexed funder, uint256 amount);
    event Withdrawn(address indexed owner, uint256 amount);

    /// @param initialOwner The only address allowed to withdraw.
    constructor(address initialOwner) Ownable(initialOwner) {}

    /// @notice Contribute ETH. The amount is recorded against `msg.sender`.
    function fund() public payable {
        if (msg.value == 0) revert A03FundMe__ZeroContribution();
        if (amountFunded[msg.sender] == 0) {
            s_funders.push(msg.sender);
        }
        amountFunded[msg.sender] += msg.value;
        emit Funded(msg.sender, msg.value);
    }

    /// @notice Plain ETH transfers to the contract count as contributions.
    receive() external payable {
        fund();
    }

    /// @notice Calls with unknown calldata also count as contributions.
    fallback() external payable {
        fund();
    }

    /// @notice Withdraw the entire contract balance to the owner and reset
    ///         every contributor's recorded amount to zero.
    /// @dev Only the owner can call this (OpenZeppelin `onlyOwner`).
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        if (balance == 0) revert A03FundMe__NothingToWithdraw();

        for (uint256 i = 0; i < s_funders.length; i++) {
            amountFunded[s_funders[i]] = 0;
        }
        delete s_funders;

        (bool success,) = payable(owner()).call{value: balance}("");
        if (!success) revert A03FundMe__WithdrawFailed();
        emit Withdrawn(owner(), balance);
    }

    /// @notice Number of distinct funders in the current round.
    function fundersCount() external view returns (uint256) {
        return s_funders.length;
    }
}
