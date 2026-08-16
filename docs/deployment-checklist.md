# Deployment checklist

Use this list before deploying SequentialNFT to a public network.

## Before deploy
- Decide the collection name and symbol. They are public and permanent.
- Set maxSupply to the hard collection cap. It cannot be changed later.
- Set perAddressCap to the initial wallet limit. The owner can update it later.
- Confirm the owner address is a multisig or a controlled deployer.
- Run solc --bin --abi contracts/SequentialNFT.sol locally.

## Deploy
- Deploy with constructor arguments in this order: name, symbol, maxSupply, perAddressCap.
- Record the deployed address and the transaction hash.
- Verify the source on the block explorer using the same compiler version.
- Confirm totalMinted() returns 0 after deployment.

## After deploy
- Mint one token from a test account and confirm the ID is 1.
- Confirm a second mint from the same account returns ID 2.
- Try a batch mint above the per-address cap and confirm AddressCapReached.
- Transfer a token and confirm the old approval is cleared.
- Transfer ownership only after the new owner confirms control.

## Ops notes
- Lowering perAddressCap affects future mints only.
- Keep build artifacts out of source control unless the release process requires them.
- Review gas-notes.md before changing mint limits or batch size.
