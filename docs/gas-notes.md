# Gas and storage notes

SequentialNFT keeps the smallest state set that still supports ownership, approvals, and mint caps. The notes below describe the main tradeoffs.

## Mint path
- mint() writes one owner slot, one balance slot, and increments two counters.
- The first mint for an address also writes a zero-to-nonzero balance slot, which costs more than later mints.
- mintBatch() amortises the function dispatch cost but still writes one owner slot per token.
- The batch limit of 10 keeps a single transaction below common block gas targets.

## Storage layout
- _nextTokenId and _totalMinted are separate counters because totalMinted() is a public API and _nextTokenId tracks the next ID.
- Token approvals use one mapping slot and are deleted on transfer.
- Operator approvals use a nested mapping and are not cleared by transfer.

## Custom errors
- Custom errors are cheaper than revert strings and keep the ABI small.
- Errors include the relevant address or token ID where it helps debugging.
- Owner-only checks revert with the caller address so failed admin calls are easy to trace.

## Limits
- maxSupply is immutable and set once at deployment.
- perAddressCap can be lowered or raised by the owner. Lowering it does not change existing balances.
- remainingFor(address) is a view helper only; it does not reserve tokens.

## Compile check
- solc --bin --abi contracts/SequentialNFT.sol
- python3 scripts/compile_abi.py
- Check build/SequentialNFT.abi after changes to public functions or events.

## Review trigger
- Recheck these notes if the batch limit or per-address cap changes.
