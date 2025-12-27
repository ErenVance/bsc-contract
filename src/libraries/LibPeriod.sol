// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibGameStructs} from "./LibGameStructs.sol";
import {LibGameUtils} from "./LibGameUtils.sol";
import {AppStorage} from "../storage/AppStorage.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibPeriod
 * @notice Pure function library: create/end periods, maintain Top rankings
 * @author Eren
 */
library LibPeriod {
    /**
     * @notice Handles period transition
     * @param periodInfo Current period info
     * @param currentTime Current timestamp
     * @param timeCycleDuration Time alignment cycle (in seconds)
     * @dev If period has expired, creates a new period and updates storage
     * @return newPeriodInfo New period info (if new period created)
     * @return isNewPeriod Whether a new period was created
     */
    function handlePeriodTransition(
        LibGameStructs.PeriodInfo memory periodInfo,
        uint64 currentTime,
        uint64 timeCycleDuration
    )
        internal
        pure
        returns (LibGameStructs.PeriodInfo memory, bool isNewPeriod)
    {
        if (isPeriodExpired(periodInfo, currentTime)) {
            LibGameStructs.PeriodInfo memory newPeriodInfo = createPeriod(
                periodInfo,
                currentTime,
                false,
                timeCycleDuration
            );
            return (newPeriodInfo, true);
        }
        return (periodInfo, false);
    }

    /**
     * @notice Handles period transition and updates storage, emits event if new period
     * @dev Unified entry point for period transition to avoid duplicate code
     * @param s AppStorage reference
     * @param nowTs Current timestamp
     * @return pn Current/new period number
     */
    function handlePeriodTransitionAndEmit(
        AppStorage storage s,
        uint64 nowTs
    ) internal returns (uint16 pn) {
        pn = s.periodNumber;
        LibGameStructs.PeriodInfo memory p = s.periods[pn];
        (LibGameStructs.PeriodInfo memory newP, bool isNewPeriod) = handlePeriodTransition(
            p,
            nowTs,
            s.timeCycleDuration
        );
        if (isNewPeriod) {
            pn = newP.periodNumber;
            s.periods[pn] = newP;
            s.periodNumber = pn;
            emit IDiamondEvents.PeriodStarted(pn);
        }
    }

    /**
     * @notice Updates rankings (delegates to storage)
     * @dev Consolidates round and period ranking update calls, and emits events
     * @param s AppStorage reference
     * @param periodNumber Period number
     * @param player Player address
     * @param roundShares Round purchased shares
     * @param periodShares Period purchased shares
     */
    function updateRankings(
        AppStorage storage s,
        uint16 periodNumber,
        address player,
        uint64 roundShares,
        uint64 periodShares
    ) internal {
        // Only update rankings within valid period
        if (periodNumber != 0) {
            // Update round rankings
            bubbleUpTopPlayer(
                s.periods[periodNumber].roundTopPlayers,
                player,
                roundShares
            );
            // Update period rankings
            bubbleUpTopPlayer(
                s.periods[periodNumber].periodTopPlayers,
                player,
                periodShares
            );
            // Emit ranking update event
            emit IDiamondEvents.RankingsUpdated(
                player,
                periodNumber,
                roundShares,
                periodShares
            );
        }
    }

    /**
     * @notice Checks if period has expired
     * @param periodInfo Period info
     * @param currentTime Current timestamp
     * @return isPeriodExpired Returns true if period has expired
     */
    function isPeriodExpired(
        LibGameStructs.PeriodInfo memory periodInfo,
        uint64 currentTime
    ) internal pure returns (bool) {
        return periodInfo.endTime < currentTime;
    }

    /**
     * @notice Creates next period
     * @dev Inherits roundTopPlayers, resets periodTopPlayers
     * @param periodInfo Current period info
     * @param actualStartTime Actual start time
     * @param isNewRound Whether this is a new round
     * @param timeCycleDuration Time alignment cycle (in seconds)
     * @return newPeriodInfo New period info
     */
    function createPeriod(
        LibGameStructs.PeriodInfo memory periodInfo,
        uint64 actualStartTime,
        bool isNewRound,
        uint64 timeCycleDuration
    ) internal pure returns (LibGameStructs.PeriodInfo memory) {
        // Memory arrays are automatically initialized to zero values, no explicit loop needed
        LibGameStructs.TopPlayer[10] memory roundTop;
        if (!isNewRound) {
            roundTop = periodInfo.roundTopPlayers;
        }

        // periodTop is automatically initialized to zero values
        LibGameStructs.TopPlayer[10] memory periodTop;

        LibGameStructs.PeriodInfo memory nextPeriod = LibGameStructs
            .PeriodInfo({
                isPrizePaid: false,
                periodNumber: periodInfo.periodNumber + 1,
                startTime: actualStartTime,
                endTime: LibGameUtils.nextMidnightAfter(
                    actualStartTime,
                    timeCycleDuration
                ),
                periodRewardsPoolBalance: 0,
                periodTop1Gross: 0,
                periodTop2Gross: 0,
                periodRemainderGross: 0,
                roundTop1Gross: 0,
                roundTop2Gross: 0,
                roundRemainderGross: 0,
                roundTopPlayers: roundTop,
                periodTopPlayers: periodTop
            });

        return nextPeriod;
    }

    /**
     * @notice Checks if new period needs to be activated
     * @dev Pure logic version: checks if period has expired, returns new period info if so
     * @param periodInfo Current period info
     * @param currentTime Current timestamp
     * @param timeCycleDuration Time alignment cycle (in seconds)
     * @return needsUpdate Whether period needs to be updated
     * @return newPeriodInfo New period info (if update needed)
     */
    function checkAndPrepareNextPeriod(
        LibGameStructs.PeriodInfo memory periodInfo,
        uint64 currentTime,
        uint64 timeCycleDuration
    )
        internal
        pure
        returns (
            bool needsUpdate,
            LibGameStructs.PeriodInfo memory newPeriodInfo
        )
    {
        if (isPeriodExpired(periodInfo, currentTime)) {
            newPeriodInfo = createPeriod(
                periodInfo,
                currentTime,
                false,
                timeCycleDuration
            );
            return (true, newPeriodInfo);
        }
        return (false, periodInfo);
    }

    /**
     * @notice Bubbles up player to correct position in Top 10 leaderboard (storage version)
     * @dev Optimized version: operates directly on storage, only modifies necessary positions, avoids full copy
     * @param topPlayers Top 10 array reference in storage
     * @param player Player address
     * @param purchasedShares Shares purchased by player
     */
    function bubbleUpTopPlayer(
        LibGameStructs.TopPlayer[10] storage topPlayers,
        address player,
        uint64 purchasedShares
    ) internal {
        // 1. Find player position in storage (pos = 10 means not found)
        uint8 pos = 10;
        for (uint8 i = 0; i < 10; ) {
            if (topPlayers[i].player == player) {
                pos = i;
                break;
            }
            unchecked { ++i; }
        }

        if (pos < 10) {
            // 2a. Player already exists: update count and bubble up
            topPlayers[pos].purchasedShares = purchasedShares;

            // Bubble up: only write to storage when swap is needed
            while (pos > 0) {
                LibGameStructs.TopPlayer memory prev = topPlayers[pos - 1];
                if (purchasedShares < prev.purchasedShares + 1) break;

                // Swap: move prev to pos, move current player to pos-1
                topPlayers[pos] = prev;
                topPlayers[pos - 1] = LibGameStructs.TopPlayer(player, purchasedShares);
                unchecked { --pos; }
            }
        } else {
            // 2b. Player does not exist: find insert position and shift elements
            uint8 insertPos = 10;
            for (uint8 i = 0; i < 10; ) {
                if (purchasedShares > topPlayers[i].purchasedShares) {
                    insertPos = i;
                    break;
                }
                unchecked { ++i; }
            }

            // Only operate when player can enter Top10
            if (insertPos < 10) {
                // Shift elements from end to insert position
                for (uint8 j = 9; j > insertPos; ) {
                    topPlayers[j] = topPlayers[j - 1];
                    unchecked { --j; }
                }
                // Insert new player
                topPlayers[insertPos] = LibGameStructs.TopPlayer(player, purchasedShares);
            }
        }
    }
}
