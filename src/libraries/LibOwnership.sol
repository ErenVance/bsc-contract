// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibErrors} from "./LibErrors.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibOwnership
 * @notice Ownership module - Independent Diamond Storage
 * @dev Based on OpenZeppelin Ownable2Step, uses two-step confirmation
 * @author Eren
 */
library LibOwnership {
    // ============================================================
    //                         STORAGE
    // ============================================================

    /// @dev Storage slot for ownership state
    bytes32 internal constant STORAGE_SLOT =
        keccak256("diamond.standard.ownership.storage");

    struct OwnershipStorage {
        address developer;
        address pendingDeveloper;
    }

    // ============================================================
    //                         EVENTS
    // ============================================================

    /// @dev Emitted when developer transfer is initiated.
    event DeveloperProposed(
        address indexed previousDeveloper,
        address indexed newDeveloper
    );

    /// @dev Emitted when developer transfer is completed.
    event DeveloperChanged(
        address indexed previousDeveloper,
        address indexed newDeveloper
    );

    // ============================================================
    //                      STORAGE ACCESS
    // ============================================================

    function _storage() private pure returns (OwnershipStorage storage s) {
        bytes32 slot = STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /**
     * @dev Returns the address of the current developer.
     */
    function developer() internal view returns (address) {
        return _storage().developer;
    }

    /**
     * @dev Returns the address of the pending developer.
     */
    function pendingDeveloper() internal view returns (address) {
        return _storage().pendingDeveloper;
    }

    // ============================================================
    //                     STATE FUNCTIONS
    // ============================================================

    /**
     * @dev Sets the developer directly (for initialization).
     */
    function _setDeveloper(address newDeveloper) internal {
        _storage().developer = newDeveloper;
    }

    /**
     * @dev Starts the developer transfer process.
     *
     * Requirements:
     * - `newDeveloper` cannot be the zero address.
     */
    function _proposeDeveloper(address newDeveloper) internal {
        if (newDeveloper == address(0)) {
            revert LibErrors.INVALID_ADDRESS();
        }
        OwnershipStorage storage s = _storage();
        emit IDiamondEvents.DeveloperProposed(s.developer, newDeveloper);
        s.pendingDeveloper = newDeveloper;
    }

    /**
     * @dev Completes the developer transfer process.
     *
     * Requirements:
     * - The caller must be the pending developer.
     */
    function _acceptDeveloper() internal {
        OwnershipStorage storage s = _storage();
        if (msg.sender != s.pendingDeveloper) {
            revert LibErrors.NOT_PENDING_DEVELOPER();
        }
        address oldDeveloper = s.developer;
        s.developer = msg.sender;
        s.pendingDeveloper = address(0);
        emit IDiamondEvents.DeveloperChanged(oldDeveloper, msg.sender);
    }
}
