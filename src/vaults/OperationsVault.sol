// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {IGameVault} from "./interfaces/IGameVault.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

/**
 * @title OperationsVault
 * @notice Operations vault: stores operations fees for paying Keeper bounties and Meme buybacks
 * @dev Same functionality as GameVault, separated storage for fund transparency and future expansion
 *      Only CONTROLLER_ROLE (Diamond) can call draw
 * @author Eren
 */
contract OperationsVault is
    Initializable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable,
    UUPSUpgradeable,
    IGameVault
{
    using SafeERC20 for IERC20;

    // ============================================================
    //                      Custom Errors
    // ============================================================
    error ZERO_ADDRESS();
    error ZERO_AMOUNT();
    error INSUFFICIENT_BALANCE();
    error EMPTY_REQUESTS();

    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant UPGRADER_ROLE = keccak256("UPGRADER_ROLE");
    bytes32 public constant CONTROLLER_ROLE = keccak256("CONTROLLER_ROLE");

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    // ============================================================
    //                      Initialization
    // ============================================================

    function initialize(
        address defaultAdmin,
        address pauser,
        address upgrader,
        address controller
    ) external initializer {
        if (defaultAdmin == address(0)) revert ZERO_ADDRESS();
        if (controller == address(0)) revert ZERO_ADDRESS();

        __AccessControl_init();
        __Pausable_init();
        __ReentrancyGuard_init();
        __UUPSUpgradeable_init();

        _grantRole(DEFAULT_ADMIN_ROLE, defaultAdmin);
        _grantRole(PAUSER_ROLE, pauser);
        _grantRole(UPGRADER_ROLE, upgrader);
        _grantRole(CONTROLLER_ROLE, controller);
    }

    // ============================================================
    //                      Core Functions
    // ============================================================

    /**
     * @notice Withdraw tokens from the vault to a specified address
     * @dev Only CONTROLLER_ROLE can call. safeTransfer will automatically revert on insufficient balance.
     */
    function draw(
        address token,
        address to,
        uint256 amount
    ) external override onlyRole(CONTROLLER_ROLE) whenNotPaused nonReentrant {
        if (to == address(0)) revert ZERO_ADDRESS();
        if (amount == 0) revert ZERO_AMOUNT();

        emit IGameVault.Withdrawn(token, to, amount);
        IERC20(token).safeTransfer(to, amount);
    }

    /**
     * @notice Batch withdraw tokens from the vault
     * @dev Only CONTROLLER_ROLE can call, reduces gas costs of multiple external calls
     */
    function drawBatch(
        IGameVault.DrawRequest[] calldata requests
    ) external override onlyRole(CONTROLLER_ROLE) whenNotPaused nonReentrant {
        if (requests.length == 0) revert EMPTY_REQUESTS();

        for (uint256 i = 0; i < requests.length; i++) {
            IGameVault.DrawRequest calldata req = requests[i];
            if (req.to == address(0)) revert ZERO_ADDRESS();
            if (req.amount == 0) revert ZERO_AMOUNT();

            emit IGameVault.Withdrawn(req.token, req.to, req.amount);
            IERC20(req.token).safeTransfer(req.to, req.amount);
        }
    }

    // ============================================================
    //                      Admin Functions
    // ============================================================

    function pause() external onlyRole(PAUSER_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    function _authorizeUpgrade(
        address newImplementation
    ) internal override onlyRole(UPGRADER_ROLE) {}

    // ============================================================
    //                      View Functions
    // ============================================================

    function isController(
        address account
    ) external view override returns (bool) {
        return hasRole(CONTROLLER_ROLE, account);
    }

    /**
     * @notice Query the balance of a specified token in the vault
     */
    function getBalance(
        address token
    ) external view override returns (uint256) {
        return IERC20(token).balanceOf(address(this));
    }

    /**
     * @notice Batch query balances of multiple tokens in the vault
     */
    function getBalances(
        address[] calldata tokens
    ) external view override returns (uint256[] memory balances) {
        balances = new uint256[](tokens.length);
        for (uint256 i = 0; i < tokens.length; i++) {
            balances[i] = IERC20(tokens[i]).balanceOf(address(this));
        }
    }
}
