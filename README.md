# Cross Chain Rebase Token

This project is built on Foundry development framework, it inherits functionalities from "Openzeppelin's" ERC20 standard to build Rebase tokens, "Chainlink CCIP" standard to build "RebaseTokenPool.sol" for interaction with other chains and "Chainlink local" for running Chainlink services like CCIP in local development environments like Foundry.

## Overview 

**RebaseToken -**

This is an implementation of a ***Rebase Token*** , i.e a cryptocurrency engineered with an elastic supply (total supply expands or contracts) , means its total circulating supply algorithmically adjusts rather than remaining fixed. The primary purpose of a rebase mechanism is to either reflect changes in the token's underlying value or to distribute accrued rewards, such as interest, directly to token holders by modifying their balances. The interest rate of this token is set to ***5e10***, which represents a per-second linear rate of effective growth ≈ 0.000000005 tokens per token per second.

**Vault -**

With our RebaseToken contract established, the ***Vault*** contract will serve as the central hub for user interactions within our ecosystem. Essentially, the Vault acts as a secure repository for all deposited ETH, managing the minting and burning of RebaseTokens in direct relation to these ETH movements. Its primary responsibilities include:

1. Receiving ETH Deposits: Users will send Ether (ETH) to the Vault. 
2. Issuing RebaseTokens: In exchange for deposited ETH, the Vault will mint and distribute a corresponding amount of our custom RebaseToken to the user. (1 ETH → 1 RBT in this design)
3. Handling Redemptions: Users will be able to redeem their RebaseTokens through the Vault to reclaim their ETH. The Vault records no interest logic — it relies on the token contract to handle per-user interest.
4. Accruing Rewards: The Vault is designed to receive ETH rewards, which will later be distributed among token holders 

**Rebase Token Pool -**

This ***Rebase Token pool*** will enable the rebase token to leverage Chainlink's Cross-Chain Interoperability Protocol (CCIP) for seamless transfers between different blockchains, specifically utilizing the "Burn & Mint" mechanism. The primary objective is to allow users to send the custom rebase token from a source chain to a destination chain, ensuring its unique properties, like user-specific interest rates, are preserved. Chainlink CCIP is a powerful protocol designed to facilitate the secure and reliable transfer of both tokens and arbitrary messages across various blockchain networks. Here is how ***Burn & Mint*** Bridging mechanism works -

1. Sending Tokens: When tokens are transferred from a source chain, they are "burned" (destroyed) on that chain.
2. Receiving Tokens: An equivalent amount of tokens is then "minted" (created) on the destination chain.
3. Returning Tokens: The process reverses if the tokens are bridged back to the original chain – they are burned on the current chain and minted on the original chain.

## Functionality

**RebaseToken -**

**```constructor() ERC20("Rebase Token", "RBT") Ownable(msg.sender)```**

- Deploys the token, sets token name/symbol and sets the contract owner.

**```function grantMintAndBurnRole(address _account) external onlyOwner```**

- Gives _account the MINT_AND_BURN_ROLE so it can call mint and burn.

**```function setInterestRate(uint256 _newInterestRate) external onlyOwner```**

- Update the global s_interestRate.

**```function principalBalanceOf(address _user) external view returns (uint256)```**

- Return the principal token balance stored in ERC-20's ledger (i.e., tokens minted to the account, not including unminted accrued interest).

**```function mint(address _to, uint256 _amount, uint256 _userInterestRate) external onlyRole(MINT_AND_BURN_ROLE)```**

- Mint _amount of principal tokens to _to and set _to’s per-user interest rate.
- First calls _mintAccruedInterest(_to) to settle and mint any accrued interest for _to.
- Sets s_userInterestRate[_to] = _userInterestRate.
- Calls _mint(_to, _amount) to increase principal.

**```function burn(address _from, uint256 _amount) external onlyRole(MINT_AND_BURN_ROLE)```**

- Burn _amount of principal tokens from _from (used for redemptions).
- _mintAccruedInterest(_from) to mint and settle owed interest.
- _burn(_from, _amount) to remove principal.

**```function balanceOf(address _user) public view override returns (uint256)```**

- Returns the user’s current balance including accrued interest (principal + interest accrued since last update).

**```function transfer(address _recipient, uint256 _amount) public override returns (bool)```**

- Transfer tokens from msg.sender to _recipient, but first settle accrued interest for both accounts.

**```function transferFrom(address _sender, address _recipient, uint256 _amount) public override returns (bool)```**

- ERC-20 transferFrom with settling and the same special behaviors as transfer.

**Vault -**

**```constructor(IRebaseToken _rebaseToken)```**

- Deploy vault and set the RBT token address used for mint/burn.

**```function deposit() external payable```**

- Users deposit ETH and receive RBT at a 1:1 ratio (msg.value RBT minted).

**```function redeem(uint256 _amount) external```**

- User redeems RBT for ETH (reverse of deposit).

**Rebase Token Pool -**

**```constructor(IERC20 _token, address[] memory _allowlist, address _rmnProxy, address _router) TokenPool(...)```**

- Initialize the CCIP token pool with the token, decimal info and CCIP infrastructure addresses.

**```function lockOrBurn(Pool.LockOrBurnInV1 calldata lockOrBurnIn) external virtual override returns (Pool.LockOrBurnOutV1 memory lockOrBurnOut)```**

- Called when CCIP requests tokens to be locked or burned on the source chain as part of a cross-chain transfer.

**```function releaseOrMint(Pool.ReleaseOrMintInV1 calldata releaseOrMintIn) external returns (Pool.ReleaseOrMintOutV1 memory)```**

- Called on destination chain when CCIP completes: mint tokens to the receiver there.
