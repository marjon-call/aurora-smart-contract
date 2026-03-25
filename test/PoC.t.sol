// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

import "forge-std/Test.sol";

// ============ Minimal Interfaces ============

interface IEvmErc20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);

    // AdminControlled
    function admin() external view returns (address);
    function paused() external view returns (uint256);
    function adminPause(uint256 flags) external;
    function adminSstore(uint256 key, uint256 value) external;
    function adminSendEth(address payable destination, uint256 amount) external;
    function adminReceiveEth() external payable;
    function adminDelegatecall(address target, bytes memory data) external payable returns (bytes memory);

    // EvmErc20 specific
    function mint(address account, uint256 amount) external;
    function setMetadata(string memory name_, string memory symbol_, uint8 decimals_) external;

    // IExit
    function withdrawToNear(bytes memory recipient, uint256 amount) external;
    function withdrawToEthereum(address recipient, uint256 amount) external;
}

contract PoCTest is Test {
    // ============ Aurora Bridged Tokens (EvmErc20 instances) ============
    // All are direct deployments (no proxy pattern)

    IEvmErc20 constant USDC_E  = IEvmErc20(0xB12BFcA5A55806AaF64E99521918A4bf0fC40802);
    IEvmErc20 constant USDT_E  = IEvmErc20(0x4988a896b1227218e4A686fdE5EabdcAbd91571f);
    IEvmErc20 constant DAI     = IEvmErc20(0xe3520349F477A5F6EB06107066048508498A291b);
    IEvmErc20 constant WBTC    = IEvmErc20(0xF4eB217Ba2454613b15dBdea6e5f22276410e89e);

    // ============ Shared Admin ============
    address constant ADMIN = 0x4444588443C3a91288c5002483449Aba1054192b;

    // ============ Aurora Engine Precompiles ============
    // NOTE: These are handled by the Aurora Rust engine, NOT EVM bytecode.
    // They will be no-ops in fork tests — precompile logic is not captured by EVM state.
    address constant EXIT_TO_NEAR     = 0xE9217BC70B7ED1f598ddD3199e80b093fA71124F;
    address constant EXIT_TO_ETHEREUM = 0xb0bD02F6a392aF548bDf1CfAeE5dFa0EefcC8EaB;

    function setUp() public {
        vm.createSelectFork("https://mainnet.aurora.dev");
    }

    function test_PoC() public {
        // Write your exploit here
    }
}
