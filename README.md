# Assignment 3: Fund Me

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 3 — Fund Me Contract

## Objective

Build a contract that accepts ETH contributions, records how much each address
contributed, and allows only the owner to withdraw the funds.

## Design

`A03FundMe` extends OpenZeppelin's `Ownable`, so the deployer-chosen owner is
the only address that can call `withdraw()`; anyone else's call reverts with
`OwnableUnauthorizedAccount`.

- `fund()` is `payable`: ETH sent with the call (`msg.value`) is added to
  `amountFunded[msg.sender]`, a public mapping, so anyone can read exactly how
  much each address has contributed. Contributing zero ETH reverts with a
  custom error instead of silently recording nothing.
- Each distinct funder is remembered once in an internal array. Repeat
  contributions accumulate in the mapping without adding duplicate entries.
- Plain ETH transfers (`receive()`) and calls with unknown calldata
  (`fallback()`) are routed into `fund()`, so ETH can never arrive
  unrecorded.
- `withdraw()` (owner only) sends the entire balance to the owner using a
  low-level `call` (the recommended way to send ETH, since it forwards all
  remaining gas and its success can be checked), then resets every
  contributor's recorded amount to zero and clears the funders list, so a new
  funding round starts clean. Withdrawing when the balance is zero reverts.
- `Funded` and `Withdrawn` events make every contribution and withdrawal
  visible to wallets and explorers.

State is reset *before* the ETH is sent (checks-effects-interactions), so even
if the owner's address were a contract that called back into `FundMe`, it would
find the records already cleared and the balance already accounted for.

## Files

- `src/A03FundMe.sol` — the contract.
- `test/A03FundMe.t.sol` — Foundry tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd ~/workspace/blockchain-assignments
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

- Funding records the amount against the funder's address and emits `Funded`.
- Repeat funding from one address accumulates (1 + 0.5 = 1.5 ETH) without
  duplicating the funder entry; two funders are recorded separately.
- A plain ETH transfer to the contract counts as a contribution.
- Funding with 0 ETH reverts.
- **A non-owner cannot withdraw** — the call reverts and the funds are
  untouched.
- The owner withdraws the full balance (2 + 3 = 5 ETH), the contract ends at
  zero, all contribution records reset to zero, and `Withdrawn` is emitted.
- Withdrawing with no funds reverts, and a new funding round after a
  withdrawal starts clean.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
