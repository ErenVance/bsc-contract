// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibPausable
 * @notice Pausable module - Isolated Diamond Storage
 * @dev Based on OpenZeppelin PausableUpgradeable, uses isolated storage slot
 * @author Eren
 */
library LibPausable {
    // ============================================================
    //                         STORAGE
    // ============================================================

    /// @dev Storage slot for pausable state
    bytes32 internal constant STORAGE_SLOT =
        keccak256("diamond.standard.pausable.storage");

    struct PausableStorage {
        bool paused;
        uint64 pausedAt;
    }

    // ============================================================
    //                         EVENTS
    // ============================================================

    /// @dev Emitted when the pause is triggered by `account`.
    event Paused(address account);

    /// @dev Emitted when the pause is lifted by `account`.
    event Unpaused(address account);

    // ============================================================
    //                      STORAGE ACCESS
    // ============================================================

    function _storage() private pure returns (PausableStorage storage s) {
        bytes32 slot = STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /**
     * @dev Returns true if the contract is paused, and false otherwise.
     */
    function paused() internal view returns (bool) {
        return _storage().paused;
    }

    /**
     * @dev Returns the timestamp when the contract was paused.
     * @return timestamp 0 if not paused
     */
    function pausedAt() internal view returns (uint64) {
        return _storage().pausedAt;
    }

    // ============================================================
    //                    VALIDATION FUNCTIONS
    // ============================================================

    /**
     * @dev Reverts if the contract is paused.
     */
    function _requireNotPaused() internal view {
        if (paused()) {
            revert LibErrors.PAUSED();
        }
    }

    /**
     * @dev Reverts if the contract is not paused.
     */
    function _requirePaused() internal view {
        if (!paused()) {
            revert LibErrors.NOT_PAUSED();
        }
    }

    // ============================================================
    //                     STATE FUNCTIONS
    // ============================================================

    /**
     * @dev Triggers stopped state.
     *
     * Requirements:
     * - The contract must not be paused.
     */
    function _pause() internal {
        _requireNotPaused();
        PausableStorage storage s = _storage();
        s.paused = true;
        s.pausedAt = uint64(block.timestamp);
        emit Paused(msg.sender);
    }

    /**
     * @dev Returns to normal state.
     *
     * Requirements:
     * - The contract must be paused.
     */
    function _unpause() internal {
        _requirePaused();
        PausableStorage storage s = _storage();
        s.paused = false;
        s.pausedAt = 0;
        emit Unpaused(msg.sender);
    }
}
