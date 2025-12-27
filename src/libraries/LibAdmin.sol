// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";
import {LibTimelock} from "./LibTimelock.sol";
import {LibErrors} from "./LibErrors.sol";
import {LibPausable} from "./LibPausable.sol";
import {LibAccessControl} from "./LibAccessControl.sol";
import {LibOwnership} from "./LibOwnership.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibAdmin
 * @notice Admin logic library
 * @author @Eren
 */
library LibAdmin {
    /// @notice Minimum timelock delay
    uint64 internal constant MIN_TIMELOCK_DELAY = 1 hours;
    /// @notice Maximum timelock delay
    uint64 internal constant MAX_TIMELOCK_DELAY = 30 days;

    // =========================================================================
    // Timelock Delay Management (still requires timelock)
    // =========================================================================

    /**
     * @notice Schedules timelock delay change
     * @param newDelay New delay duration
     */
    function scheduleTimelockDelayChange(uint64 newDelay) internal {
        if (newDelay < MIN_TIMELOCK_DELAY) revert LibErrors.DELAY_TOO_SHORT();
        if (newDelay > MAX_TIMELOCK_DELAY) revert LibErrors.DELAY_TOO_LONG();
        bytes32 actionHash = keccak256(
            abi.encode("setTimelockDelay", newDelay)
        );
        LibTimelock._scheduleAction(actionHash);
    }

    /**
     * @notice Executes timelock delay change
     * @param newDelay New delay duration
     */
    function executeSetTimelockDelay(uint64 newDelay) internal {
        bytes32 actionHash = keccak256(
            abi.encode("setTimelockDelay", newDelay)
        );
        LibTimelock._executeAction(actionHash);
        LibTimelock._setDelay(newDelay);
    }

    /**
     * @notice Cancels admin action
     * @param actionHash Action hash
     */
    function cancelAdminAction(bytes32 actionHash) internal {
        LibTimelock._cancelAction(actionHash);
    }

    // =========================================================================
    // Role Management (immediate effect) - delegates to LibAccessControl
    // =========================================================================

    /**
     * @notice Grants role
     * @param role Role
     * @param account Account address
     */
    function grantRole(bytes32 role, address account) internal {
        if (account == address(0)) revert LibErrors.INVALID_ADDRESS();
        LibAccessControl._grantRole(role, account);
    }

    /**
     * @notice Revokes role
     * @param role Role
     * @param account Account address
     */
    function revokeRole(bytes32 role, address account) internal {
        LibAccessControl._revokeRole(role, account);
    }

    /**
     * @notice Checks if account has role
     * @param role Role
     * @param account Account address
     * @return hasRole_ Whether account has role
     */
    function hasRole(
        bytes32 role,
        address account
    ) internal view returns (bool hasRole_) {
        return LibAccessControl.hasRole(role, account);
    }

    // =========================================================================
    // Developer Management (two-step confirmation) - delegates to LibOwnership
    // =========================================================================

    /**
     * @notice Proposes developer change
     * @param newDeveloper New developer address
     */
    function proposeDeveloper(address newDeveloper) internal {
        LibOwnership._proposeDeveloper(newDeveloper);
    }

    /**
     * @notice Accepts developer change
     * @dev Only pendingDeveloper can call
     */
    function acceptDeveloper() internal {
        LibOwnership._acceptDeveloper();
    }

    // =========================================================================
    // Fundraising Config (immediate effect)
    // =========================================================================

    /**
     * @notice Sets fundraising config (immediate effect)
     * @param _fundraisingUsersThreshold Fundraising users threshold
     * @param _fundraisingAmountThreshold Fundraising amount threshold
     */
    function setFundraisingConfig(
        uint32 _fundraisingUsersThreshold,
        uint256 _fundraisingAmountThreshold
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.fundraisingUsersThreshold = _fundraisingUsersThreshold;
        s.fundraisingAmountThreshold = _fundraisingAmountThreshold;
        emit IDiamondEvents.FundraisingConfigUpdated(
            _fundraisingUsersThreshold,
            _fundraisingAmountThreshold
        );
    }

    // =========================================================================
    // Round End Config (immediate effect)
    // =========================================================================

    /**
     * @notice Sets round end config (immediate effect)
     * @param _minCallInterval Minimum call interval
     * @param _requiredCalls Required calls count
     */
    function setRoundEndConfig(
        uint64 _minCallInterval,
        uint8 _requiredCalls
    ) internal {
        if (_requiredCalls == 0) revert LibErrors.INVALID_CONFIG();
        if (_minCallInterval == 0) revert LibErrors.INVALID_CONFIG();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.minCallInterval = _minCallInterval;
        s.requiredCalls = _requiredCalls;
        emit IDiamondEvents.RoundEndConfigUpdated(
            _minCallInterval,
            _requiredCalls
        );
    }

    // =========================================================================
    // Time Config (immediate effect)
    // =========================================================================

    /**
     * @notice Sets time config (immediate effect)
     * @param _actionTimeExtension Action time extension
     * @param _minRoundDuration Minimum round duration
     * @param _maxCountdownDuration Maximum countdown duration
     * @param _timeCycleDuration Time cycle duration
     */
    function setTimeConfig(
        uint64 _actionTimeExtension,
        uint64 _minRoundDuration,
        uint64 _maxCountdownDuration,
        uint64 _timeCycleDuration
    ) internal {
        if (_actionTimeExtension == 0) revert LibErrors.INVALID_CONFIG();
        if (_minRoundDuration == 0) revert LibErrors.INVALID_CONFIG();
        if (_maxCountdownDuration == 0) revert LibErrors.INVALID_CONFIG();
        if (_timeCycleDuration == 0) revert LibErrors.INVALID_CONFIG();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.actionTimeExtension = _actionTimeExtension;
        s.minRoundDuration = _minRoundDuration;
        s.maxCountdownDuration = _maxCountdownDuration;
        s.timeCycleDuration = _timeCycleDuration;
        emit IDiamondEvents.TimeConfigUpdated(
            _actionTimeExtension,
            _minRoundDuration,
            _maxCountdownDuration,
            _timeCycleDuration
        );
    }

    // =========================================================================
    // Token Config (immediate effect)
    // =========================================================================

    /**
     * @notice Sets MemeToken address (immediate effect)
     * @param _token Meme token address
     */
    function setMemeToken(address _token) internal {
        if (_token == address(0)) revert LibErrors.INVALID_ADDRESS();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.memeToken = _token;
        emit IDiamondEvents.MemeTokenUpdated(_token);
    }

    /**
     * @notice Sets MemeToken config (address + buyback price, immediate effect)
     * @param _token Meme token address
     * @param _price Buyback price (basis points, 10000 = 1:1)
     */
    function setMemeTokenConfig(address _token, uint256 _price) internal {
        if (_token == address(0)) revert LibErrors.INVALID_ADDRESS();
        if (_price == 0) revert LibErrors.INVALID_CONFIG();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.memeToken = _token;
        s.memeBuybackPrice = _price;
        emit IDiamondEvents.MemeTokenConfigUpdated(_token, _price);
    }

    /**
     * @notice Sets buyback config (immediate effect)
     * @param _price Buyback price (1e18 = 1:1, 1e12 = 1M:1)
     * @param _limit Buyback quantity limit (0 means unlimited)
     */
    function setBuybackConfig(uint256 _price, uint256 _limit) internal {
        if (_price == 0) revert LibErrors.INVALID_CONFIG();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.memeBuybackPrice = _price;
        s.memeBuybackLimit = _limit;
        emit IDiamondEvents.BuybackConfigUpdated(_price, _limit);
    }

    // =========================================================================
    // Pause Management - delegates to LibPausable
    // =========================================================================

    /**
     * @notice Pauses/unpauses contract
     * @param _paused Whether to pause
     * @dev Records pausedAt when pausing, clears when unpausing
     */
    function setPaused(bool _paused) internal {
        if (_paused) {
            LibPausable._pause();
        } else {
            LibPausable._unpause();
        }
    }

    // =========================================================================
    // Emergency Withdrawal
    // =========================================================================

    /**
     * @notice Emergency withdrawal
     * @param token Token address
     * @param to Recipient address
     * @param amount Amount
     * @dev Based on pausedAt, calculates 90-day waiting period
     */
    function emergencyWithdraw(
        address token,
        address to,
        uint256 amount
    ) internal {
        // Must be paused for at least 90 days
        uint64 _pausedAt = LibPausable.pausedAt();
        if (_pausedAt == 0 || block.timestamp < _pausedAt + 90 days) {
            revert LibErrors.EMERGENCY_WITHDRAWAL_TOO_EARLY();
        }
        if (to == address(0)) revert LibErrors.INVALID_ADDRESS();
        if (amount == 0) revert LibErrors.ZERO_AMOUNT();

        AppStorage storage s = LibAppStorage.diamondStorage();
        IGameVault(s.gameVault).draw(token, to, amount);
        emit IDiamondEvents.EmergencyWithdrawal(token, to, amount);
    }

    // =========================================================================
    // Operations Vault Withdrawal
    // =========================================================================

    /**
     * @notice Withdraws funds from OperationsVault
     * @param token Token address
     * @param to Recipient address
     * @param amount Amount
     * @dev Owner withdraws from OperationsVault indirectly through Diamond
     */
    function withdrawOperationsPool(
        address token,
        address to,
        uint256 amount
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        if (s.operationsVault == address(0))
            revert LibErrors.OPERATIONS_VAULT_NOT_SET();
        if (to == address(0)) revert LibErrors.INVALID_ADDRESS();
        if (amount == 0) revert LibErrors.ZERO_AMOUNT();

        IGameVault(s.operationsVault).draw(token, to, amount);
        emit IDiamondEvents.OperationsPoolWithdrawn(token, to, amount);
    }
}
