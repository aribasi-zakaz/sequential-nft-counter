// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Sequential NFT Counter
/// @notice ERC721-style collection with sequential token IDs and per-address mint caps.
/// @dev Self-contained for solc 0.8.20 and later. No external imports.
contract SequentialNFT {
    string public name;
    string public symbol;
    uint256 public immutable maxSupply;
    uint256 public perAddressCap;
    address public owner;

    uint256 private _nextTokenId = 1;
    uint256 private _totalMinted;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed tokenOwner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed tokenOwner, address indexed operator, bool approved);
    event Minted(address indexed to, uint256 indexed tokenId, uint256 newTotal);
    event BatchMinted(address indexed to, uint256 indexed firstTokenId, uint256 quantity, uint256 newTotal);
    event PerAddressCapUpdated(uint256 previousCap, uint256 newCap);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error EmptyName();
    error EmptySymbol();
    error ZeroAddress();
    error MaxSupplyZero();
    error AddressCapZero();
    error MaxSupplyReached(uint256 maxSupply);
    error AddressCapReached(address account, uint256 cap);
    error QuantityZero();
    error QuantityTooLarge(uint256 quantity, uint256 limit);
    error TokenDoesNotExist(uint256 tokenId);
    error NotTokenOwnerOrApproved(address caller, uint256 tokenId);
    error NotOwner(address caller);
    error SelfApproval();
    error WrongFrom(address from, address actualOwner);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor(string memory name_, string memory symbol_, uint256 maxSupply_, uint256 perAddressCap_) {
        if (bytes(name_).length == 0) revert EmptyName();
        if (bytes(symbol_).length == 0) revert EmptySymbol();
        if (maxSupply_ == 0) revert MaxSupplyZero();
        if (perAddressCap_ == 0) revert AddressCapZero();

        name = name_;
        symbol = symbol_;
        maxSupply = maxSupply_;
        perAddressCap = perAddressCap_;
        owner = msg.sender;

        emit OwnershipTransferred(address(0), msg.sender);
    }

    /// @notice Mints the next sequential token ID to the caller.
    /// @return tokenId The newly minted token ID.
    function mint() external returns (uint256 tokenId) {
        _enforceMintLimits(msg.sender, 1);
        tokenId = _nextTokenId;
        _nextTokenId = tokenId + 1;
        _totalMinted += 1;
        _balances[msg.sender] += 1;
        _owners[tokenId] = msg.sender;

        emit Transfer(address(0), msg.sender, tokenId);
        emit Minted(msg.sender, tokenId, _totalMinted);
    }

    /// @notice Mints a contiguous batch to the caller.
    /// @param quantity Number of tokens to mint, capped at 10 per call.
    /// @return firstTokenId The first token ID in the batch.
    function mintBatch(uint256 quantity) external returns (uint256 firstTokenId) {
        if (quantity == 0) revert QuantityZero();
        if (quantity > 10) revert QuantityTooLarge(quantity, 10);

        _enforceMintLimits(msg.sender, quantity);

        firstTokenId = _nextTokenId;
        _nextTokenId += quantity;
        _totalMinted += quantity;
        _balances[msg.sender] += quantity;

        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = firstTokenId + i;
            _owners[tokenId] = msg.sender;
            emit Transfer(address(0), msg.sender, tokenId);
        }

        emit BatchMinted(msg.sender, firstTokenId, quantity, _totalMinted);
    }

    /// @notice Returns the number of tokens minted so far.
    function totalMinted() external view returns (uint256) {
        return _totalMinted;
    }

    /// @notice Returns the maximum number of tokens that can ever be minted.
    function remainingSupply() external view returns (uint256) {
        return maxSupply - _totalMinted;
    }

    /// @notice Returns how many more tokens an account can mint under the current caps.
    function remainingFor(address account) external view returns (uint256) {
        uint256 balance = _balances[account];
        uint256 byAddressCap = balance >= perAddressCap ? 0 : perAddressCap - balance;
        uint256 bySupply = maxSupply - _totalMinted;
        return byAddressCap < bySupply ? byAddressCap : bySupply;
    }

    /// @notice Returns the balance of an account.
    function balanceOf(address account) external view returns (uint256) {
        if (account == address(0)) revert ZeroAddress();
        return _balances[account];
    }

    /// @notice Returns the owner of a token.
    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        if (tokenOwner == address(0)) revert TokenDoesNotExist(tokenId);
        return tokenOwner;
    }

    /// @notice Approves an address for a single token.
    function approve(address approved, uint256 tokenId) external {
        address tokenOwner = ownerOf(tokenId);
        if (approved == tokenOwner) revert SelfApproval();
        if (msg.sender != tokenOwner && !isApprovedForAll(tokenOwner, msg.sender)) {
            revert NotTokenOwnerOrApproved(msg.sender, tokenId);
        }

        _tokenApprovals[tokenId] = approved;
        emit Approval(tokenOwner, approved, tokenId);
    }

    /// @notice Returns the approved address for a token.
    function getApproved(uint256 tokenId) external view returns (address) {
        ownerOf(tokenId);
        return _tokenApprovals[tokenId];
    }

    /// @notice Sets or clears an operator for all caller-owned tokens.
    function setApprovalForAll(address operator, bool approved) external {
        if (operator == msg.sender) revert SelfApproval();
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    /// @notice Returns whether an operator is approved for all tokens of an owner.
    function isApprovedForAll(address tokenOwner, address operator) public view returns (bool) {
        return _operatorApprovals[tokenOwner][operator];
    }

    /// @notice Transfers a token from one address to another.
    function transferFrom(address from, address to, uint256 tokenId) public {
        if (to == address(0)) revert ZeroAddress();

        address tokenOwner = ownerOf(tokenId);
        if (tokenOwner != from) revert WrongFrom(from, tokenOwner);
        if (
            msg.sender != tokenOwner &&
            msg.sender != _tokenApprovals[tokenId] &&
            !isApprovedForAll(tokenOwner, msg.sender)
        ) {
            revert NotTokenOwnerOrApproved(msg.sender, tokenId);
        }

        _transfer(from, to, tokenId);
    }

    /// @notice Updates the per-address mint cap. Existing balances are not changed.
    function setPerAddressCap(uint256 newCap) external onlyOwner {
        if (newCap == 0) revert AddressCapZero();
        uint256 previousCap = perAddressCap;
        perAddressCap = newCap;
        emit PerAddressCapUpdated(previousCap, newCap);
    }

    /// @notice Transfers contract ownership.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previousOwner = owner;
        owner = newOwner;
        emit OwnershipTransferred(previousOwner, newOwner);
    }

    /// @notice Returns whether a token ID has been minted.
    function exists(uint256 tokenId) external view returns (bool) {
        return _owners[tokenId] != address(0);
    }

    function _enforceMintLimits(address account, uint256 quantity) private view {
        if (_totalMinted + quantity > maxSupply) revert MaxSupplyReached(maxSupply);
        if (_balances[account] + quantity > perAddressCap) {
            revert AddressCapReached(account, perAddressCap);
        }
    }

    function _transfer(address from, address to, uint256 tokenId) private {
        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }
}
