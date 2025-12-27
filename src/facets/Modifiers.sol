// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibPausable} from "../libraries/LibPausable.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";

/**
 * @title Modifiers
 * @notice Base contract for all Facets, providing common modifiers
 * @dev All Facets access storage through LibAppStorage.diamondStorage()
 * @author @Eren (ReentrancyGuard based on Solady by Vectorized)
 */
contract Modifiers {
    // ============================================================
    //                      CUSTOM ERRORS
    // ============================================================

    /// @dev Unauthorized reentrant call.
    error Reentrancy();

    // ============================================================
    //                         STORAGE
    // ============================================================

    /// @dev Equivalent to: `uint72(bytes9(keccak256("_REENTRANCY_GUARD_SLOT")))`.
    uint256 private constant _REENTRANCY_GUARD_SLOT = 0x929eee149b4bd21268;

    // ============================================================
    //                        MODIFIERS
    // ============================================================

    modifier whenNotPaused() {
        LibPausable._requireNotPaused();
        _;
    }

    modifier whenPaused() {
        LibPausable._requirePaused();
        _;
    }

    /// @dev Guards a function from reentrancy (Solady style).
    modifier nonReentrant() {
        /// @solidity memory-safe-assembly
        assembly {
            if eq(sload(_REENTRANCY_GUARD_SLOT), address()) {
                mstore(0x00, 0xab143c06) // `Reentrancy()`.
                revert(0x1c, 0x04)
            }
            sstore(_REENTRANCY_GUARD_SLOT, address())
        }
        _;
        /// @solidity memory-safe-assembly
        assembly {
            sstore(_REENTRANCY_GUARD_SLOT, codesize())
        }
    }

    modifier onlyEOA() {
        // solhint-disable-next-line avoid-tx-origin
        if (msg.sender != tx.origin) revert LibErrors.NOT_EOA();
        _;
    }

    modifier onlyRole(bytes32 role) {
        LibAccessControl._checkRole(role);
        _;
    }
}
