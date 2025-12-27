// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameUtils} from "../libraries/LibGameUtils.sol";
import {LibRound} from "../libraries/LibRound.sol";
import {LibPeriod} from "../libraries/LibPeriod.sol";
import {LibCandyTap} from "../libraries/LibCandyTap.sol";
import {LibKeeperBounty} from "../libraries/LibKeeperBounty.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibErrors} from "../libraries/LibErrors.sol";

/**
 * @title LibLifecycle
 * @notice Lifecycle management
 * @dev All business logic is in the library, events are triggered internally
 * @author Eren
 */
library LibLifecycle {
    /**
     * @notice Activate round
     */
    function activateRound() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];

        // Validate round status
        if (r.status != LibGameStructs.RoundStatus.Funding)
            revert LibErrors.ROUND_NOT_FUNDING();

        // Activation conditions: users > threshold-1 OR amount > threshold-1 (either one is sufficient)
        bool usersMet = r.fundingUserCount >
            s.fundraisingUsersThreshold - 1;
        bool amountMet = r.fundraisingPoolBalance >
            s.fundraisingAmountThreshold - 1;
        if (!usersMet && !amountMet) revert LibErrors.ROUND_NOT_FUNDING_MET();

        if (s.timeCycleDuration == 0)
            revert LibErrors.TIME_CONFIG_NOT_SET();

        uint64 nowTs = uint64(block.timestamp);
        uint64 endTs = LibGameUtils.nextMidnightAfter(
            nowTs + s.minRoundDuration,
            s.timeCycleDuration
        );

        r.status = LibGameStructs.RoundStatus.Active;
        r.startTime = nowTs;
        r.endTime = endTs;

        // Migrate fundraising pool to grand prize pool
        uint256 poolAmt = r.fundraisingPoolBalance;
        if (poolAmt > 0) {
            r.fundraisingPoolBalance -= poolAmt;
            r.grandPrizePoolBalance += poolAmt;
            s.totalGrandPrizeGross += poolAmt;
        }
        emit IDiamondEvents.FundraisingPoolMigrated(rn, poolAmt);
        emit IDiamondEvents.RoundActivated(rn, nowTs);

        // Create new period
        uint16 pn = s.periodNumber;
        uint16 newPN = pn + 1;
        LibGameStructs.PeriodInfo memory p = s.periods[pn];
        LibGameStructs.PeriodInfo memory newP = LibPeriod.createPeriod(
            p,
            nowTs,
            true,
            s.timeCycleDuration
        );

        s.periods[newPN] = newP;
        s.periodNumber = newPN;

        // Pay Keeper bounty
        LibKeeperBounty.payLifecycleBounty(
            msg.sender,
            "ACTIVATE_ROUND",
            s.activateRoundBounty
        );
    }

    /**
     * @notice Progress round end
     */
    function progressRoundEnd() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        uint64 nowTs = LibGameUtils.now64();

        LibGameUtils.requireRoundTimedOut(r, nowTs);
        if (
            nowTs - r.lastRoundEndCallTimestamp <
            s.minCallInterval
        ) revert LibErrors.CALL_TOO_FREQUENT();

        ++r.roundEndCallCount;
        r.lastRoundEndCallTimestamp = nowTs;

        if (r.roundEndCallCount > s.requiredCalls - 1) {
            r.status = LibGameStructs.RoundStatus.Ended;
            r.endTime = nowTs;
            emit IDiamondEvents.RoundEnded(rn);

            uint16 pn = s.periodNumber;
            LibGameStructs.PeriodInfo storage p = s.periods[pn];
            if (p.periodNumber != pn) {
                p.periodNumber = pn;
            }
            if (nowTs < p.endTime) {
                p.endTime = nowTs;
            }
        }

        // Pay Keeper bounty
        LibKeeperBounty.payLifecycleBounty(
            msg.sender,
            "PROGRESS_END",
            s.progressRoundEndBounty
        );
    }

    /**
     * @notice Start next round
     */
    function startNextRound() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo memory r = s.rounds[rn];
        LibGameUtils.requireRoundEnded(r);

        LibGameStructs.RoundInfo memory newR = LibRound.createRound(s, r);

        // Settle and clean up pending CandyTap rewards
        // Must be called before clearing data to ensure unreleased rewards are distributed correctly
        LibCandyTap.settlePendingRewards();

        s.rounds[newR.roundNumber] = newR;
        s.roundNumber = newR.roundNumber;
        emit IDiamondEvents.RoundStarted(newR.roundNumber);

        // Pay Keeper bounty
        LibKeeperBounty.payLifecycleBounty(
            msg.sender,
            "START_NEXT_ROUND",
            s.startNextRoundBounty
        );
    }
}
