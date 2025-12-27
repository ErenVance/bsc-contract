// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibAccessControl
 * @notice Access control module - Independent Diamond Storage
 * @dev Based on OpenZeppelin AccessControl, uses independent storage slot
 * @author Eren
 */
library LibAccessControl {
    // ============================================================
    //                         STORAGE
    // ============================================================

    /// @dev Storage slot for access control state
    bytes32 internal constant STORAGE_SLOT =
        keccak256("diamond.standard.accesscontrol.storage");

    /// @dev Default admin role (consistent with OpenZeppelin)
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    struct AccessControlStorage {
        mapping(bytes32 => mapping(address => bool)) roles;
    }

    // ============================================================
    //                         EVENTS
    // ============================================================

    /// @dev Emitted when `account` is granted `role`.
    event RoleGranted(
        bytes32 indexed role,
        address indexed account,
        address indexed sender
    );

    /// @dev Emitted when `account` is revoked `role`.
    event RoleRevoked(
        bytes32 indexed role,
        address indexed account,
        address indexed sender
    );

    // ============================================================
    //                      STORAGE ACCESS
    // ============================================================

    function _storage() private pure returns (AccessControlStorage storage s) {
        bytes32 slot = STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /**
     * @dev Returns true if `account` has been granted `role`.
     */
    function hasRole(
        bytes32 role,
        address account
    ) internal view returns (bool) {
        return _storage().roles[role][account];
    }

    // ============================================================
    //                    VALIDATION FUNCTIONS
    // ============================================================

    /**
     * @dev Reverts if `msg.sender` doesn't have `role`.
     */
    function _checkRole(bytes32 role) internal view {
        if (!hasRole(role, msg.sender)) {
            revert LibErrors.MISSING_ROLE(role);
        }
    }

    /**
     * @dev Reverts if `account` doesn't have `role`.
     */
    function _checkRole(bytes32 role, address account) internal view {
        if (!hasRole(role, account)) {
            revert LibErrors.MISSING_ROLE(role);
        }
    }

    // ============================================================
    //                     STATE FUNCTIONS
    // ============================================================

    /**
     * @dev Grants `role` to `account`.
     *
     * Emits a {RoleGranted} event if the account did not already have the role.
     */
    function _grantRole(bytes32 role, address account) internal returns (bool) {
        AccessControlStorage storage s = _storage();
        if (!s.roles[role][account]) {
            s.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
            return true;
        }
        return false;
    }

    /**
     * @dev Revokes `role` from `account`.
     *
     * Emits a {RoleRevoked} event if the account had the role.
     */
    function _revokeRole(
        bytes32 role,
        address account
    ) internal returns (bool) {
        AccessControlStorage storage s = _storage();
        if (s.roles[role][account]) {
            s.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
            return true;
        }
        return false;
    }

    /**
     * @dev Sets role directly without emitting event (for initialization).
     */
    function _setRole(bytes32 role, address account, bool granted) internal {
        _storage().roles[role][account] = granted;
    }
}
