// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameConstants} from "../libraries/LibGameConstants.sol";

/**
 * @title LibPlayerState
 * @notice Player state management library
 * @dev Extracts common player state reset logic into a library to avoid duplication across multiple Facets
 *      Merged inviter binding and referral fee calculation logic from PlayerInfoLogic
 * @author Eren
 */
library LibPlayerState {
    /**
     * @notice Reset player's round state
     * @dev Called when a player enters a new round, clears all round-related state
     * @param s AppStorage reference
     * @param player Player address
     * @param rn New round number
     */
    function resetPlayerRoundState(
        AppStorage storage s,
        address player,
        uint16 rn
    ) internal {
        LibGameStructs.PlayerInfo storage p = s.players[player];
        p.shares = 0;
        p.roundPurchasedShares = 0;
        p.accumulatedEarnings = 0;
        p.earningsPerShare = 0;
        p.isAutoReinvesting = false;
        p.roundNumber = rn;
    }

    /**
     * @notice Reset player's period state
     * @dev Called when a player enters a new period, clears period-related state
     * @param s AppStorage reference
     * @param player Player address
     * @param pn New period number
     */
    function resetPlayerPeriodState(
        AppStorage storage s,
        address player,
        uint16 pn
    ) internal {
        LibGameStructs.PlayerInfo storage p = s.players[player];
        p.periodPurchasedShares = 0;
        p.periodNumber = pn;
    }

    /**
     * @notice Sync player's round and period state
     * @dev Check and update player's round and period state, reset if needed
     * @param s AppStorage reference
     * @param player Player address
     * @param currentRound Current round number
     * @param currentPeriod Current period number
     */
    function syncPlayerState(
        AppStorage storage s,
        address player,
        uint16 currentRound,
        uint16 currentPeriod
    ) internal {
        LibGameStructs.PlayerInfo storage playerInfo = s.players[player];

        if (playerInfo.roundNumber != currentRound) {
            resetPlayerRoundState(s, player, currentRound);
        }

        if (playerInfo.periodNumber != currentPeriod) {
            resetPlayerPeriodState(s, player, currentPeriod);
        }
    }

    // ============================================================
    // Inviter binding and referral fee logic (merged from PlayerInfoLogic)
    // ============================================================

    /**
     * @notice Process inviter binding relationship
     * @dev Only binds when all conditions are met:
     *     1. newInviter is not zero address
     *     2. newInviter is not the player themselves
     *     3. Player currently has no inviter
     * @param s AppStorage reference
     * @param player Player address
     * @param newInviter New inviter address
     * @return inviter Bound inviter address (if binding successful)
     * @return bound Whether binding was successful
     */
    function processInviterBinding(
        AppStorage storage s,
        address player,
        address newInviter
    ) internal returns (address inviter, bool bound) {
        // Check if binding conditions are met
        if (
            newInviter != address(0) &&
            newInviter != player &&
            s.inviters[player] == address(0)
        ) {
            // Bind inviter relationship
            s.inviters[player] = newInviter;
            return (newInviter, true);
        }
        return (address(0), false);
    }

    /**
     * @notice Process referral fee calculation
     * @dev Calculate referral fee and net cost based on inviter and fee ratio
     *      If there is no inviter or fee ratio is 0, referral fee is 0
     * @param inviter Inviter address
     * @param referralFeeBasisPoints Referral fee ratio (basis points, 10000 = 100%)
     * @param totalCost Total purchase cost
     * @return referralFee Referral fee amount
     * @return netCost Net cost (amount entering prize pool after deducting referral fee)
     */
    function processReferralFee(
        address inviter,
        uint16 referralFeeBasisPoints,
        uint256 totalCost
    ) internal pure returns (uint256 referralFee, uint256 netCost) {
        // If no inviter, referral fee is 0
        if (inviter == address(0)) {
            return (0, totalCost);
        }

        // If referral fee ratio is 0, referral fee is 0
        if (referralFeeBasisPoints == 0) {
            return (0, totalCost);
        }

        // Calculate referral fee amount
        referralFee =
            (totalCost * referralFeeBasisPoints) /
            LibGameConstants.BASIS_POINTS_DENOMINATOR;

        // Calculate net cost
        netCost = totalCost - referralFee;

        return (referralFee, netCost);
    }
}
