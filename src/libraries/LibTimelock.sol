// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibErrors} from "./LibErrors.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibTimelock
 * @notice Timelock module - Isolated Diamond Storage
 * @dev Provides delayed execution protection for admin operations
 * @author Eren
 */
library LibTimelock {
    // ============================================================
    //                         STORAGE
    // ============================================================

    /// @dev Storage slot for timelock state
    bytes32 internal constant STORAGE_SLOT =
        keccak256("diamond.standard.timelock.storage");

    /// @dev Execution grace period
    uint256 internal constant GRACE_PERIOD = 7 days;

    struct TimelockStorage {
        uint64 delay;
        mapping(bytes32 => uint256) pendingActions;
    }

    // ============================================================
    //                      STORAGE ACCESS
    // ============================================================

    function _storage() private pure returns (TimelockStorage storage s) {
        bytes32 slot = STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /**
     * @dev Returns the timelock delay.
     */
    function delay() internal view returns (uint64) {
        return _storage().delay;
    }

    /**
     * @dev Returns true if the action is scheduled.
     */
    function isActionScheduled(
        bytes32 actionHash
    ) internal view returns (bool) {
        return _storage().pendingActions[actionHash] > 0;
    }

    /**
     * @dev Returns the execution time for an action.
     */
    function getActionExecuteAfter(
        bytes32 actionHash
    ) internal view returns (uint256) {
        return _storage().pendingActions[actionHash];
    }

    // ============================================================
    //                     STATE FUNCTIONS
    // ============================================================

    /**
     * @dev Sets the timelock delay (for initialization).
     */
    function _setDelay(uint64 newDelay) internal {
        _storage().delay = newDelay;
    }

    /**
     * @dev Schedules an action for execution.
     */
    function _scheduleAction(
        bytes32 actionHash
    ) internal returns (uint256 executeAfter) {
        TimelockStorage storage s = _storage();
        if (s.delay == 0) revert LibErrors.TIMELOCK_NOT_INITIALIZED();

        executeAfter = block.timestamp + s.delay;
        s.pendingActions[actionHash] = executeAfter;

        emit IDiamondEvents.AdminActionScheduled(actionHash, executeAfter);
    }

    /**
     * @dev Executes a scheduled action.
     */
    function _executeAction(bytes32 actionHash) internal {
        TimelockStorage storage s = _storage();
        uint256 executeAfter = s.pendingActions[actionHash];

        if (executeAfter == 0) revert LibErrors.ACTION_NOT_SCHEDULED();
        if (block.timestamp < executeAfter) revert LibErrors.ACTION_NOT_READY();
        if (block.timestamp > executeAfter + GRACE_PERIOD)
            revert LibErrors.ACTION_EXPIRED();

        delete s.pendingActions[actionHash];
        emit IDiamondEvents.AdminActionExecuted(actionHash);
    }

    /**
     * @dev Cancels a scheduled action.
     */
    function _cancelAction(bytes32 actionHash) internal {
        TimelockStorage storage s = _storage();
        if (s.pendingActions[actionHash] == 0) revert LibErrors.ACTION_NOT_SCHEDULED();

        delete s.pendingActions[actionHash];
        emit IDiamondEvents.AdminActionCancelled(actionHash);
    }
}
