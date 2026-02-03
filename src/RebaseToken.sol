//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {AccessControl} from "lib/openzeppelin-contracts/contracts/access/AccessControl.sol";

/**
 * @title - Rebase Token
 * @author - Hrishikesh Mohite
 * @notice - This is a cross chain rebase token that incentivises users to deposit into a vault and gain interest in rewards
 * @notice - The interest rate in the smart contract can only decrease
 * @notice - Each user will have their own interest rate i.e the global interest rate at the time of depositing
 */
contract RebaseToken is ERC20, Ownable, AccessControl {
    error RebaseToken__InterestRateCanOnlyDecrease(uint256 oldInterestRate, uint256 newInterestRate);

    uint256 private constant PRECISION_FACTOR = 1e18;
    bytes32 private constant MINT_AND_BURN_ROLE = keccak256("MINT_AND_BURN_ROLE");
    uint256 private s_interestRate = 5e10; //0.000000005 tokens added/sec
    mapping(address user => uint256 interestRate) private s_userInterestRate;
    mapping(address user => uint256 timeStamp) private s_userLastUpdatedTimeStamp;

    event InterestRateSet(uint256 indexed newInterestRate);

    constructor() ERC20("Rebase Token", "RBT") Ownable(msg.sender) {}

    function grantMintAndBurnRole(address _account) external onlyOwner {
        _grantRole(MINT_AND_BURN_ROLE, _account);
    }

    /**
     * @notice - set new interest rate
     * @param _newInterestRate - set new interest rate in the contract
     * @dev - the interest rate can only decrease
     */
    function setInterestRate(uint256 _newInterestRate) external onlyOwner {
        if (_newInterestRate >= s_interestRate) {
            revert RebaseToken__InterestRateCanOnlyDecrease(s_interestRate, _newInterestRate);
        }
        s_interestRate = _newInterestRate;
        emit InterestRateSet(_newInterestRate);
    }

    /**
     * @notice - get the principal balance of the user i.e the number of tokens that have currently been minted to the user (not including interest)
     * @param _user - user to get the principle balanceOf
     * @return - the principle balance
     */
    function principalBalanceOf(address _user) external view returns (uint256) {
        return super.balanceOf(_user);
    }

    /**
     * @notice - mint tokens to user when they deposit in the vault
     * @param _to - the user to mint token to
     * @param _amount - the amount of tokens to mint
     */
    function mint(address _to, uint256 _amount, uint256 _userInterestRate) external onlyRole(MINT_AND_BURN_ROLE) {
        _mintAccruedInterest(_to); //Before new interest rate is set, mint and send Accrued amount to user.
        s_userInterestRate[_to] = _userInterestRate;
        _mint(_to, _amount);
    }

    /**
     * @notice - burn the user token when they withdraw from vault
     * @param _from - user to burn tokens from
     * @param _amount - amount of tokens to burn
     */
    function burn(address _from, uint256 _amount) external onlyRole(MINT_AND_BURN_ROLE) {
        _mintAccruedInterest(_from);
        _burn(_from, _amount);
    }

    /**
     * @notice - calculate balance for the user including any interest that has accumulated since last update i.e (principle balance) + interest accrued.
     * @param _user - user to calculate balance of
     * @return - balance of the user including the interest that has accumulated
     */
    function balanceOf(address _user) public view override returns (uint256) {
        //  (Principle amount (1 + (user interest rate * time elasped))
        return super.balanceOf(_user) * _calculateUserAccumulatedInterestSinceLastUpdate(_user) / PRECISION_FACTOR;
    }

    /**
     * @notice - transfer tokens from one user to another
     * @param _recipient - user to transfer the token to
     * @param _amount - amount of token to transfer
     * @return - true if the transfer was successful
     */
    function transfer(address _recipient, uint256 _amount) public override returns (bool) {
        _mintAccruedInterest(msg.sender);
        _mintAccruedInterest(_recipient);
        if (_amount == type(uint256).max) {
            _amount = balanceOf(msg.sender);
        }
        if (balanceOf(_recipient) == 0) {
            s_userInterestRate[_recipient] = s_userInterestRate[msg.sender];
        }
        return super.transfer(_recipient, _amount);
    }

    /**
     * @notice - Transfer tokens from one user to another
     * @param _sender - user to transfer tokens from
     * @param _recipient - user to transfer tokens to
     * @param _amount - the amount to transfer
     * @return - true if transfer is successful
     */
    function transferFrom(address _sender, address _recipient, uint256 _amount) public override returns (bool) {
        _mintAccruedInterest(_sender);
        _mintAccruedInterest(_recipient);
        if (_amount == type(uint256).max) {
            _amount = balanceOf(_sender);
        }
        if (balanceOf(_recipient) == 0) {
            s_userInterestRate[_recipient] = s_userInterestRate[_sender];
        }
        return super.transferFrom(_sender, _recipient, _amount);
    }

    function _calculateUserAccumulatedInterestSinceLastUpdate(address _user)
        internal
        view
        returns (uint256 linearInterest)
    {
        // 1 + (user interest rate * time elasped)
        uint256 timeElapsed = block.timestamp - s_userLastUpdatedTimeStamp[_user];
        linearInterest = PRECISION_FACTOR + (s_userInterestRate[_user] * timeElapsed);
    }

    /**
     * @notice - Mint the accrued interest to the user since they last interacted with the protocol i.e burn, mint, transfer
     * @param _user - the user to mint the accrued interest to
     */
    function _mintAccruedInterest(address _user) internal {
        uint256 previousPrincipleBalance = super.balanceOf(_user);
        uint256 currentBalanceOf = balanceOf(_user);
        uint256 balanceIncrease = currentBalanceOf - previousPrincipleBalance;
        s_userLastUpdatedTimeStamp[_user] = block.timestamp;
        _mint(_user, balanceIncrease);
    }

    /**
     * @notice - get current interest rate of the contract
     */
    function getInterestRate() external view returns (uint256) {
        return s_interestRate;
    }

    /**
     * @notice - get the interest rate
     * @param _user - address to get the interest for
     * @return - the interest rate
     */
    function getUserInterestRate(address _user) external view returns (uint256) {
        return s_userInterestRate[_user];
    }
}
