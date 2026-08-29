# sequential-nft-counter

Sequential NFT Counter is a self-contained ERC721-style contract for collections that need predictable token IDs and a simple per-wallet mint cap. It targets solc 0.8.20 and later and has no external imports.

## What it does
- Mints token IDs in order starting at 1 through mint().
- Exposes totalMinted() and remainingFor(address) for supply checks.
- Applies a per-address cap to both single and batch mints.
- Uses custom errors for zero addresses, supply exhaustion, cap exhaustion, and bad approvals.
- Keeps owner-only control for the per-address cap and contract ownership.

## Edge cases
- A batch mint is limited to 10 tokens per call.
- Lowering the cap does not affect existing balances; it only blocks future mints above the new cap.
- Transfers clear the token approval for the moved token.
- ownerOf reverts for unknown IDs instead of returning the zero address.

## Usage
```solidity
SequentialNFT collection = new SequentialNFT('Env Audit Pass', 'EAP', 1000, 3);
uint256 first = collection.mint();
uint256 second = collection.mint();
uint256 total = collection.totalMinted();
```

Compile the contract standalone:
```
solc --bin --abi contracts/SequentialNFT.sol
```

Or generate ABI files:
```
python3 scripts/compile_abi.py
```

## Caveats
This is a compact reference contract, not a full ERC721 implementation. It does not include metadata, enumerable extensions, or receiver hooks. Review the deployment checklist before using it with real assets.

## Tests
There is no test framework dependency. The CI job compiles every .sol file with solc. Locally, run python3 scripts/compile_abi.py to check syntax and produce ABI output.
