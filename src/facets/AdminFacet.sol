// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibAdmin} from "../libraries/LibAdmin.sol";

/**
 * @title AdminFacet
 * @notice Admin functionality
 * @dev Simplified timelock mechanism: only exchange rate config and timelock delay require schedule/execute
 * @author @Eren
 */
contract AdminFacet is Modifiers {
    // =========================================================================
    // Timelock Management
    // =========================================================================

    /**
     * @notice Schedule timelock delay change
     * @param newDelay New delay time in seconds
     */
    function scheduleTimelockDelayChange(
        uint64 newDelay
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.scheduleTimelockDelayChange(newDelay);
    }

    /**
     * @notice Execute timelock delay change
     * @param newDelay New delay time in seconds
     */
    function executeSetTimelockDelay(
        uint64 newDelay
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.executeSetTimelockDelay(newDelay);
    }

    /**
     * @notice Cancel scheduled action
     * @param actionHash Action hash
     */
    function cancelAdminAction(
        bytes32 actionHash
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.cancelAdminAction(actionHash);
    }

    // =========================================================================
    // Role Management (immediate effect)
    // =========================================================================

    /**
     * @notice Grant role
     * @param role Role identifier
     * @param account Account address
     */
    function grantRole(
        bytes32 role,
        address account
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.grantRole(role, account);
    }

    /**
     * @notice Revoke role
     * @param role Role identifier
     * @param account Account address
     */
    function revokeRole(
        bytes32 role,
        address account
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.revokeRole(role, account);
    }

    /**
     * @notice Check if account has role
     * @param role Role identifier
     * @param account Account address
     * @return hasRole_ Whether account has the role
     */
    function hasRole(
        bytes32 role,
        address account
    ) external view returns (bool hasRole_) {
        return LibAdmin.hasRole(role, account);
    }

    // =========================================================================
    // Developer Management (two-phase confirmation)
    // =========================================================================

    /**
     * @notice Propose developer change
     * @param newDeveloper New developer address
     */
    function proposeDeveloper(
        address newDeveloper
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.proposeDeveloper(newDeveloper);
    }

    /**
     * @notice Accept developer change
     * @dev Only pendingDeveloper can call, no admin permission required
     */
    function acceptDeveloper() external {
        LibAdmin.acceptDeveloper();
    }

    // =========================================================================
    // Fundraising Config (immediate effect)
    // =========================================================================

    /**
     * @notice Set fundraising configuration (immediate effect)
     * @param _fundraisingUsersThreshold New fundraising user threshold
     * @param _fundraisingAmountThreshold New fundraising amount threshold
     */
    function setFundraisingConfig(
        uint32 _fundraisingUsersThreshold,
        uint256 _fundraisingAmountThreshold
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setFundraisingConfig(
            _fundraisingUsersThreshold,
            _fundraisingAmountThreshold
        );
    }

    // =========================================================================
    // Round End Config (immediate effect)
    // =========================================================================

    /**
     * @notice Set round end configuration (immediate effect)
     * @param _minCallInterval New minimum call interval
     * @param _requiredCalls New required call count
     */
    function setRoundEndConfig(
        uint64 _minCallInterval,
        uint8 _requiredCalls
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setRoundEndConfig(_minCallInterval, _requiredCalls);
    }

    // =========================================================================
    // Time Config (immediate effect)
    // =========================================================================

    /**
     * @notice Set time configuration (immediate effect)
     * @param _actionTimeExtension New action time extension
     * @param _minRoundDuration New minimum round duration
     * @param _maxCountdownDuration New maximum countdown duration
     * @param _timeCycleDuration New time cycle duration
     */
    function setTimeConfig(
        uint64 _actionTimeExtension,
        uint64 _minRoundDuration,
        uint64 _maxCountdownDuration,
        uint64 _timeCycleDuration
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setTimeConfig(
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
     * @notice Set MemeToken address (immediate effect)
     * @param _token Meme token address
     */
    function setMemeToken(
        address _token
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setMemeToken(_token);
    }

    /**
     * @notice Set MemeToken configuration (address + buyback price, immediate effect)
     * @param _token Meme token address
     * @param _price Buyback price (basis points, 10000 = 1:1)
     */
    function setMemeTokenConfig(
        address _token,
        uint16 _price
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setMemeTokenConfig(_token, _price);
    }

    /**
     * @notice Set buyback configuration (immediate effect)
     * @param _price Buyback price (1e18 = 1:1, 1e12 = 1M:1)
     * @param _limit Buyback limit (0 means unlimited)
     */
    function setBuybackConfig(
        uint256 _price,
        uint256 _limit
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setBuybackConfig(_price, _limit);
    }

    // =========================================================================
    // Pause Management
    // =========================================================================

    /**
     * @notice Pause/resume game
     * @param _paused Whether to pause
     */
    function setPaused(
        bool _paused
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.setPaused(_paused);
    }

    // =========================================================================
    // Emergency Withdrawal
    // =========================================================================

    /**
     * @notice Emergency withdrawal - only available 90 days after game pause
     * @param token Token address
     * @param to Recipient address
     * @param amount Withdrawal amount
     */
    function emergencyWithdraw(
        address token,
        address to,
        uint256 amount
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) whenPaused {
        LibAdmin.emergencyWithdraw(token, to, amount);
    }

    // =========================================================================
    // Operations Vault Withdrawal
    // =========================================================================

    /**
     * @notice Withdraw funds from OperationsVault
     * @dev Owner withdraws from OperationsVault indirectly through Diamond
     * @param token Token address
     * @param to Recipient address
     * @param amount Withdrawal amount
     */
    function withdrawOperationsPool(
        address token,
        address to,
        uint256 amount
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) whenNotPaused {
        LibAdmin.withdrawOperationsPool(token, to, amount);
    }
}
