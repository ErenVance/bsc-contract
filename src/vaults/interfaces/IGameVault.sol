// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/**
 * @title IGameVault
 * @notice Escrow vault interface for game funds
 */
interface IGameVault {
    // ============================================================
    //                          Events
    // ============================================================

    /**
     * @notice Emitted when tokens are withdrawn from the vault
     */
    event Withdrawn(address indexed token, address indexed to, uint256 amount);

    /**
     * @notice Emitted when tokens are deposited to the vault
     */
    event Deposited(
        address indexed token,
        address indexed from,
        uint256 amount
    );

    // ============================================================
    //                          Structs
    // ============================================================

    /**
     * @notice Batch withdrawal request
     */
    struct DrawRequest {
        address token;
        address to;
        uint256 amount;
    }

    // ============================================================
    //                      Initialization
    // ============================================================

    /**
     * @notice Initialize the vault with admin roles
     * @param defaultAdmin The admin address
     * @param pauser The pauser address
     * @param upgrader The upgrader address
     * @param controller The controller address (Diamond contract)
     */
    function initialize(
        address defaultAdmin,
        address pauser,
        address upgrader,
        address controller
    ) external;

    // ============================================================
    //                      Core Functions
    // ============================================================

    /**
     * @notice Draw tokens from the vault to a recipient
     * @dev Only callable by CONTROLLER_ROLE
     */
    function draw(address token, address to, uint256 amount) external;

    /**
     * @notice Draw tokens from the vault to multiple recipients in batch
     * @dev Only callable by CONTROLLER_ROLE
     */
    function drawBatch(DrawRequest[] calldata requests) external;

    // ============================================================
    //                      View Functions
    // ============================================================

    /**
     * @notice Check if an address has the CONTROLLER_ROLE
     */
    function isController(address account) external view returns (bool);

    /**
     * @notice Get the balance of a specific token in the vault
     */
    function getBalance(address token) external view returns (uint256);

    /**
     * @notice Get the balances of multiple tokens in the vault
     */
    function getBalances(
        address[] calldata tokens
    ) external view returns (uint256[] memory);
}
