// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibGameConstants} from "./LibGameConstants.sol";
import {LibGameStructs} from "./LibGameStructs.sol";
import {AppStorage} from "../storage/AppStorage.sol";
import {LibErrors} from "./LibErrors.sol";
/**
 * @title LibGameUtils
 * @notice Utility library: pure functions for time, basis points, fees, reinvest, and EPS distribution.
 *         Ensures consistent rounding (floor) between preview and execution.
 *         Maintains consistent rounding (floor) with RoundLogic.
 * @author Eren
 */

library LibGameUtils {
    /// ==============================
    /// Time helpers
    /// ==============================
    /**
     * @notice Next "midnight" timestamp (next cycle start >= ts)
     * @param ts Timestamp
     * @param timeCycleDuration Time alignment cycle (in seconds), mainnet uses 1 day, testnet can use 10 minutes, etc.
     * @return nextMidnight Next "midnight" timestamp
     */
    function nextMidnightAfter(
        uint64 ts,
        uint64 timeCycleDuration
    ) internal pure returns (uint64 nextMidnight) {
        uint64 rem = ts % timeCycleDuration;
        nextMidnight = ts - rem + timeCycleDuration;
    }

    /**
     * @notice Most recent "midnight" timestamp (<= ts, start of current cycle)
     * @param ts Timestamp
     * @param timeCycleDuration Time alignment cycle (in seconds), mainnet uses 1 day, testnet can use 10 minutes, etc.
     * @return lastMidnight Most recent "midnight" timestamp
     */
    function lastMidnightBeforeOrAt(
        uint64 ts,
        uint64 timeCycleDuration
    ) internal pure returns (uint64 lastMidnight) {
        uint64 rem = ts % timeCycleDuration;
        lastMidnight = ts - rem;
    }

    /// ==============================
    /// Basis points helpers (floor rounding)
    /// ==============================
    /**
     * @notice x * bps / 10000 (floor rounding)
     * @param x Multiplicand
     * @param bps Basis points
     * @return mulBpsResult Multiplication/division result
     */
    function mulBps(
        uint256 x,
        uint256 bps
    ) internal pure returns (uint256 mulBpsResult) {
        mulBpsResult = (x * bps) / LibGameConstants.BASIS_POINTS_DENOMINATOR;
    }

    /**
     * @notice (x * num) / den (floor rounding)
     * @dev Semantic wrapper to avoid duplicate implementation; prefer mulBps when using basis points.
     * @param x Multiplicand
     * @param num Numerator
     * @param den Denominator
     * @return mulDivResult Multiplication/division result
     */
    function mulDiv(
        uint256 x,
        uint256 num,
        uint256 den
    ) internal pure returns (uint256 mulDivResult) {
        mulDivResult = (x * num) / den;
    }

    /// ==============================
    /// Developer fee helpers
    /// ==============================
    /**
     * @notice Calculates developer fee and net amount (both floor rounded)
     * @param gross Gross amount
     * @param devBps Developer basis points
     * @return devFee Developer fee
     * @return net Net amount (gross - devFee)
     */
    function calcDevFee(
        uint256 gross,
        uint256 devBps
    ) internal pure returns (uint256 devFee, uint256 net) {
        devFee = mulBps(gross, devBps);
        net = gross - devFee;
    }

    /// ==============================
    /// Reinvest helpers
    /// ==============================
    /**
     * @notice Calculates shares purchasable with accumulated earnings at pricePerShare (floor rounding)
     * @param gross Gross amount
     * @param pricePerShare Price per share
     * @return shares Purchasable shares (uint64, safe when not overflowing)
     * @return used Amount actually used for purchase
     * @return leftover Remainder after purchase
     */
    function calcReinvestShares(
        uint256 gross,
        uint256 pricePerShare
    ) internal pure returns (uint64 shares, uint256 used, uint256 leftover) {
        if (pricePerShare == 0) return (0, 0, gross);
        uint256 s = gross / pricePerShare;
        if (s > type(uint64).max) {
            // In extreme cases, cap at max uint64
            shares = type(uint64).max;
        } else {
            shares = uint64(s);
        }
        used = uint256(shares) * pricePerShare;
        leftover = gross - used;
    }

    /// ==============================
    /// Round timer helpers
    /// ==============================
    /**
     * @notice Extends end time within max countdown constraint (generic version)
     * @param endTime End time
     * @param currentTime Current time
     * @param actionTimeExtension Action time extension
     * @param maxCountdown Max countdown
     * @return extendedEndTime Extended end time
     */
    function computeExtendedEndTime(
        uint64 endTime,
        uint64 currentTime,
        uint64 actionTimeExtension,
        uint64 maxCountdown
    ) internal pure returns (uint64) {
        if (currentTime > endTime) {
            return currentTime + actionTimeExtension;
        }
        if (endTime - currentTime > maxCountdown) {
            return endTime;
        }
        // At this point endTime > currentTime, so we can use endTime directly
        uint64 extendedTime = endTime + actionTimeExtension;
        uint64 maxEndTime = currentTime + maxCountdown;
        return extendedTime < maxEndTime ? extendedTime : maxEndTime;
    }

    /**
     * @notice Computes updated last active participants queue
     * @param queue Current queue (length 10)
     * @param player Player address to add or update
     * @return queue Updated queue (latest player at front)
     */
    function computeUpdatedLastActiveParticipants(
        address[10] memory queue,
        address player
    ) internal pure returns (address[10] memory) {
        uint8 idx = 10;
        for (uint8 i = 0; i < 10; ) {
            if (queue[i] == player) {
                idx = i;
                break;
            }
            unchecked { ++i; }
        }
        // idx range: 0-10. When idx < 10 player is in list, moveCount = idx;
        // When idx == 10 player is not in list, moveCount = 9 (shift last 9 elements)
        uint8 moveCount = idx < 10 ? idx : 9;
        for (uint8 i = moveCount; i > 0; ) {
            queue[i] = queue[i - 1];
            unchecked { --i; }
        }
        queue[0] = player;
        return queue;
    }

    /// ==============================
    /// Player earnings helpers
    /// ==============================
    /**
     * @notice Calculates player's unsettled earnings delta since last settlement
     * @dev Return value needs to be added to accumulatedEarnings for total earnings
     * @param playerInfo Player info
     * @param earningsPerShare Latest earnings per share
     * @return earningsDelta Player's unsettled earnings delta
     */
    function calculateUnsettledEarningsDelta(
        LibGameStructs.PlayerInfo memory playerInfo,
        uint256 earningsPerShare
    ) internal pure returns (uint256 earningsDelta) {
        if (earningsPerShare < playerInfo.earningsPerShare) {
            revert LibErrors.EPS_CANNOT_DECREASE();
        }
        uint256 earningDiff = earningsPerShare - playerInfo.earningsPerShare;
        earningsDelta = earningDiff * uint256(playerInfo.shares);
    }

    /// ==============================
    /// EPS helpers
    /// ==============================
    /**
     * @notice EPS distribution step (consistent with RoundLogic.updateWithPurchase):
     *         When totalShares > 0, distributes addedRewards + currentRem per share, updates EPS and remainder.
     * @param totalShares Total shares
     * @param addedRewards Added rewards
     * @param currentEps Current EPS
     * @param currentRem Current remainder
     * @return newEps New EPS
     * @return newRem New remainder
     */
    function applyEpsDistribution(
        uint256 totalShares,
        uint256 addedRewards,
        uint256 currentEps,
        uint256 currentRem
    ) internal pure returns (uint256 newEps, uint256 newRem) {
        if (totalShares == 0) {
            return (currentEps, currentRem);
        }
        uint256 delta = addedRewards + currentRem;
        uint256 perShare = delta / totalShares;
        newEps = currentEps + perShare;
        newRem = delta - perShare * totalShares;
    }

    /**
     * @notice Calculates auto-reinvest threshold (EPS)
     * @dev Precondition: accumulatedEarnings < pricePerShare (caller must check)
     *      threshold = ceil((pricePerShare - accumulatedEarnings) / shares) + earningsPerShare
     * @param shares Shares
     * @param accumulatedEarnings Accumulated earnings
     * @param earningsPerShare Earnings per share
     * @param pricePerShare Price per share
     * @return threshold Auto-reinvest threshold
     */
    function calculateAutoReinvestThreshold(
        uint256 shares,
        uint256 accumulatedEarnings,
        uint256 earningsPerShare,
        uint256 pricePerShare
    ) internal pure returns (uint256) {
        if (shares == 0) {
            revert LibErrors.INVALID_SHARES();
        }
        // delta > 0 guaranteed by caller (accumulatedEarnings < pricePerShare)
        uint256 delta = pricePerShare - accumulatedEarnings;
        // ceil(delta / shares)
        uint256 baseThreshold = (delta + shares - 1) / shares;
        return baseThreshold + earningsPerShare;
    }

    /// ==============================
    /// Top Players helpers
    /// ==============================
    /**
     * @notice Bubbles up player to correct position in Top 10 leaderboard (pure function version)
     * @dev Bubbles up/inserts player in sorted Top10, returns updated array
     * @param topPlayers Current Top 10 array (memory)
     * @param player Player address
     * @param purchasedShares Shares purchased by player
     * @return updatedTopPlayers Updated Top 10 array
     */
    function bubbleUpTopPlayer(
        LibGameStructs.TopPlayer[10] memory topPlayers,
        address player,
        uint64 purchasedShares
    ) internal pure returns (LibGameStructs.TopPlayer[10] memory) {
        // Find player position (pos = 10 means not found)
        uint8 pos = 10;
        for (uint8 i = 0; i < 10; ) {
            if (topPlayers[i].player == player) {
                pos = i;
                break;
            }
            unchecked {
                ++i;
            }
        }
        if (pos < 10) {
            // Player already exists: update count and bubble up
            topPlayers[pos].purchasedShares = purchasedShares;
            while (
                pos > 0 &&
                topPlayers[pos].purchasedShares >
                topPlayers[pos - 1].purchasedShares
            ) {
                LibGameStructs.TopPlayer memory temp = topPlayers[pos];
                topPlayers[pos] = topPlayers[pos - 1];
                topPlayers[pos - 1] = temp;
                unchecked {
                    --pos;
                }
            }
        } else {
            // Player does not exist: insert at appropriate position and push out last
            for (pos = 0; pos < 10; ) {
                if (purchasedShares > topPlayers[pos].purchasedShares) {
                    for (uint256 j = 9; j > pos; ) {
                        topPlayers[j] = topPlayers[j - 1];
                        unchecked {
                            --j;
                        }
                    }
                    topPlayers[pos] = LibGameStructs.TopPlayer(
                        player,
                        purchasedShares
                    );
                    break;
                }
                unchecked {
                    ++pos;
                }
            }
        }
        return topPlayers;
    }

    /// ==============================
    /// Validation helpers
    /// ==============================

    /**
     * @notice Validates that round is in funding status
     * @param r Round info
     */
    function requireRoundFunding(
        LibGameStructs.RoundInfo memory r
    ) internal pure {
        if (r.status != LibGameStructs.RoundStatus.Funding)
            revert LibErrors.ROUND_NOT_FUNDING();
    }

    /**
     * @notice Validates that round meets funding conditions (user count and amount)
     * @param r Round info
     * @param s AppStorage reference
     */
    function requireRoundFundingMet(
        LibGameStructs.RoundInfo memory r,
        AppStorage storage s
    ) internal view {
        if (
            r.fundingUserCount <
            s.fundraisingUsersThreshold &&
            r.fundraisingPoolBalance <
            s.fundraisingAmountThreshold
        ) revert LibErrors.ROUND_NOT_FUNDING_MET();
    }

    /**
     * @notice Validates that round is in active status
     * @param r Round info
     */
    function requireRoundActive(
        LibGameStructs.RoundInfo memory r
    ) internal pure {
        if (r.status != LibGameStructs.RoundStatus.Active)
            revert LibErrors.ROUND_NOT_ACTIVE();
    }

    /**
     * @notice Validates that round has timed out (countdown ended)
     * @param r Round info
     * @param nowTs Current timestamp
     */
    function requireRoundTimedOut(
        LibGameStructs.RoundInfo memory r,
        uint64 nowTs
    ) internal pure {
        requireRoundActive(r);
        if (nowTs < r.endTime) revert LibErrors.ROUND_NOT_TIMED_OUT();
    }

    /**
     * @notice Validates that round has ended
     * @param r Round info
     */
    function requireRoundEnded(
        LibGameStructs.RoundInfo memory r
    ) internal pure {
        if (r.status != LibGameStructs.RoundStatus.Ended)
            revert LibErrors.ROUND_NOT_ENDED();
    }

    /**
     * @notice Validates that round prize has not been paid yet
     * @param r Round info
     */
    function requireRoundNoPrizePaid(
        LibGameStructs.RoundInfo memory r
    ) internal pure {
        requireRoundEnded(r);
        if (r.isPrizePaid) revert LibErrors.ROUND_PRIZE_PAID();
    }

    /**
     * @notice Validates that period has ended
     * @param p Period info
     * @param nowTs Current timestamp
     */
    function requirePeriodEnded(
        LibGameStructs.PeriodInfo memory p,
        uint64 nowTs
    ) internal pure {
        if (nowTs < p.endTime) revert LibErrors.PERIOD_NOT_ENDED();
    }

    /**
     * @notice Validates that period prize has not been paid yet
     * @param p Period info
     * @param nowTs Current timestamp
     */
    function requirePeriodNoPrizePaid(
        LibGameStructs.PeriodInfo memory p,
        uint64 nowTs
    ) internal pure {
        requirePeriodEnded(p, nowTs);
        if (p.isPrizePaid) revert LibErrors.PERIOD_PRIZE_PAID();
    }

    /**
     * @notice Validates that player is not in old round (or has settled), used during funding period
     * @param playerInfo Player info
     * @param rn Current round number
     */
    function requirePlayerNotInOldRound(
        LibGameStructs.PlayerInfo memory playerInfo,
        uint16 rn
    ) internal pure {
        if (playerInfo.roundNumber != rn && playerInfo.shares > 0)
            revert LibErrors.PLAYER_NEED_TO_SETTLE();
    }

    /**
     * @notice Validates that player must be in current round, used during refund period
     * @param playerInfo Player info
     * @param rn Current round number
     */
    function requirePlayerInCurrentRound(
        LibGameStructs.PlayerInfo memory playerInfo,
        uint16 rn
    ) internal pure {
        if (playerInfo.roundNumber != rn) revert LibErrors.PLAYER_NOT_IN_ROUND();
    }

    /**
     * @notice Validates that player is in current round and holds shares > 0
     * @param playerInfo Player info
     * @param rn Current round number
     */
    function requirePlayerActive(
        LibGameStructs.PlayerInfo memory playerInfo,
        uint16 rn
    ) internal pure {
        if (playerInfo.roundNumber != rn) revert LibErrors.PLAYER_NOT_IN_ROUND();
        if (playerInfo.shares == 0) revert LibErrors.PLAYER_NEED_TO_SETTLE();
    }

    /// ==============================
    /// Utility helpers
    /// ==============================

    /**
     * @notice Gets current timestamp
     * @return nowTs Current timestamp (uint64)
     */
    function now64() internal view returns (uint64 nowTs) {
        nowTs = uint64(block.timestamp);
    }

    /**
     * @notice Computes total cost for purchase or fundraising (shares * price)
     * @param amount Share quantity
     * @param pricePerShare Unit price
     * @return totalCost Total cost
     */
    function computeTotalCost(
        uint64 amount,
        uint256 pricePerShare
    ) internal pure returns (uint256 totalCost) {
        unchecked {
            totalCost = uint256(amount) * pricePerShare;
        }
    }
}
