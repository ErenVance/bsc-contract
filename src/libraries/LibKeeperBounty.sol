// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibKeeperBounty
 * @notice Helper function library for Keeper bounty payments
 * @dev Provides functionality to pay keeper bounties from operationsPool
 * @author Eren
 */
library LibKeeperBounty {
    /**
     * @notice Pay Keeper bounty (internal common method)
     * @dev Bounty is paid from OperationsVault or operationsPool, only handles fund transfer logic
     *      When operationsVault is set, draw from OperationsVault
     *      When operationsVault is not set, fallback to legacy logic drawing from GameVault
     * @param actor Address to receive the bounty
     * @param bounty Bounty amount
     * @return success Whether payment was successful
     */
    function payKeeperBounty(
        address actor,
        uint256 bounty
    ) internal returns (bool success) {
        if (bounty == 0) {
            return false;
        }

        AppStorage storage s = LibAppStorage.diamondStorage();

        // New logic: must pay from OperationsVault
        // Check OperationsVault balance
        uint256 vaultBalance = IGameVault(s.operationsVault).getBalance(
            s.paymentToken
        );
        if (vaultBalance < bounty) {
            return false;
        }
        IGameVault(s.operationsVault).draw(s.paymentToken, actor, bounty);
        return true;
    }

    /**
     * @notice Pay lifecycle Keeper bounty and emit event
     * @param actor Address to receive the bounty
     * @param actionType Action type
     * @param bounty Bounty amount
     */
    function payLifecycleBounty(
        address actor,
        bytes32 actionType,
        uint256 bounty
    ) internal {
        bool success = payKeeperBounty(actor, bounty);
        if (success) {
            emit IDiamondEvents.LifecycleBountyPaid(actor, actionType, bounty);
        } else {
            emit IDiamondEvents.LifecycleBountySkipped(
                actor,
                actionType,
                bounty == 0 ? 0 : 1
            );
        }
    }
}
