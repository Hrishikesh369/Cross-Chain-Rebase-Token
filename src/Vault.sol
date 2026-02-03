//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IRebaseToken} from "./interfaces/IRebaseToken.sol"; // use interface as a type to work with function signatures

/**
 * @title - Vault contract
 * @author - Hrishikesh Mohite
 * @notice - the Vault acts as a secure repository for all deposited ETH, managing the minting and burning of
 * RebaseTokens in direct relation to these ETH movements.
 * This contract will serve as the central hub for user interactions within our ecosystem. Its primary responsibilities include:
 * 1. Receiving ETH Deposits: Users will send Ether (ETH) to the Vault.
 * 2. Issuing RebaseTokens: In exchange for deposited ETH, the Vault will mint and distribute a corresponding
 *    amount of our custom RebaseToken to the user.
 * 3. Handling Redemptions: Users will be able to redeem their RebaseTokens through the Vault to reclaim their ETH.
 * 4. Accruing Rewards: The Vault is designed to receive ETH rewards, which will later be distributed among token holders.
 */

contract Vault {
    error Vault__TransferFailed();

    IRebaseToken private immutable i_rebaseToken;

    event Deposit(address indexed user, uint256 amount); //indexed allows to sort in the logs, in this case see all events emitted by a specific user
    event Redeem(address indexed user, uint256 amount);

    constructor(IRebaseToken _rebaseToken) {
        i_rebaseToken = _rebaseToken;
    }

    /**
     * @notice - users can deposit ETH into Vault and mint RebaseTokens in return (1 ETH == 1 Rebasetoken)
     */
    function deposit() external payable {
        uint256 interestRate = i_rebaseToken.getInterestRate();
        i_rebaseToken.mint(msg.sender, msg.value, interestRate);
        emit Deposit(msg.sender, msg.value);
    }

    /**
     * @notice - users can redeem their Rebasetokens for ETH
     * @param _amount - the amount of Rebasetokens to redeem
     */
    function redeem(uint256 _amount) external {
        if (_amount == type(uint256).max) {
            _amount = i_rebaseToken.balanceOf(msg.sender); // to mitigate Dust
        }
        i_rebaseToken.burn(msg.sender, _amount);
        (bool success,) = payable(msg.sender).call{value: _amount}("");
        if (!success) {
            revert Vault__TransferFailed();
        }
        emit Redeem(msg.sender, _amount);
    }

    /**
     * @notice - gets RebaseToken contract address
     */
    function getRebaseTokenAddress() external view returns (address) {
        return address(i_rebaseToken);
    }

    receive() external payable {}
}
