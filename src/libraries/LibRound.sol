// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibGameStructs} from "./LibGameStructs.sol";
import {LibGameUtils} from "./LibGameUtils.sol";
import {AppStorage} from "../storage/AppStorage.sol";
import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibRound
 * @notice Pure logic for single round (Round): performs calculations on passed memory structures, can also assist with storage updates
 * @dev All functions are internal
 * @author Eren
 */
library LibRound {
    /**
     * @notice Calculate and update new round end time
     * @dev Assists with storage updates
     * @param currentEndTime Current end time
     * @param s AppStorage reference
     * @param roundNumber Round number
     * @param nowTs Current timestamp
     * @param actionTimeExtension Action time extension
     * @param maxCountdownDuration Maximum countdown duration
     */
    function extendEndTime(
        uint64 currentEndTime,
        AppStorage storage s,
        uint16 roundNumber,
        uint64 nowTs,
        uint64 actionTimeExtension,
        uint64 maxCountdownDuration
    ) internal {
        uint64 newEndTs = LibGameUtils.computeExtendedEndTime(
            currentEndTime,
            nowTs,
            actionTimeExtension,
            maxCountdownDuration
        );
        s.rounds[roundNumber].endTime = newEndTs;
    }

    /**
     * @notice Update participants list
     * @dev Assists with storage updates
     * @param currentParticipants Current participants list
     * @param s AppStorage reference
     * @param roundNumber Round number
     * @param actor Actor address
     */
    function updateLastActiveParticipants(
        address[10] memory currentParticipants,
        AppStorage storage s,
        uint16 roundNumber,
        address actor
    ) internal {
        address[10] memory newParticipants = LibGameUtils
            .computeUpdatedLastActiveParticipants(currentParticipants, actor);
        s.rounds[roundNumber].lastActiveParticipants = newParticipants;
    }

    /**
     * @notice Create next round based on current roundInfo
     * @dev [Refactored] Only returns memory structure, initializes new round state
     * @param s AppStorage reference
     * @param roundInfo Current round info
     * @return nextRound Newly created round info
     */
    function createRound(
        AppStorage storage s,
        LibGameStructs.RoundInfo memory roundInfo
    ) internal returns (LibGameStructs.RoundInfo memory) {
        // [Modified] Initial status is Funding, time is 0
        // [Modified] Put nextRoundInitialGrandPrizePool into fundraisingPoolBalance
        uint256 initialFundraising = s.nextRoundInitialGrandPrizePool;
        s.nextRoundInitialGrandPrizePool = 0;

        LibGameStructs.RoundInfo memory nextRound = LibGameStructs.RoundInfo({
            status: LibGameStructs.RoundStatus.Funding,
            isPrizePaid: false,
            roundNumber: roundInfo.roundNumber + 1,
            startTime: 0,
            endTime: 0,
            totalShares: 0,
            fundingUserCount: 0,
            fundraisingPoolBalance: initialFundraising,
            constructionPoolBalance: 0,
            grandPrizePoolBalance: 0,
            earningsPerShare: 0,
            epsRemainder: 0,
            roundGrandTop1Gross: 0,
            roundGrandOthersGross: 0,
            roundEndCallCount: 0,
            lastRoundEndCallTimestamp: 0,
            lastActiveParticipants: [
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0)
            ]
        });

        return nextRound;
    }

    /**
     * @notice Check if round needs to reset end counter
     * @param roundInfo Round info
     * @return needsReset Returns true if reset is needed
     */
    function shouldResetEndCounter(
        LibGameStructs.RoundInfo memory roundInfo
    ) internal pure returns (bool) {
        return roundInfo.roundEndCallCount > 0;
    }

    /**
     * @notice Increment round end counter and update timestamp (minimum interval 1 minute)
     * @dev (Unchanged)
     * @param currentCallCount Current call count
     * @param lastCallTimestamp Last call timestamp
     * @param currentTimestamp Current timestamp
     * @return newCallCount New call count
     * @return newLastTimestamp New last call timestamp
     */
    function updateRoundEndCounter(
        uint8 currentCallCount,
        uint64 lastCallTimestamp,
        uint64 currentTimestamp
    ) internal pure returns (uint8 newCallCount, uint64 newLastTimestamp) {
        if (currentTimestamp - lastCallTimestamp < 1 minutes)
            revert LibErrors.GLO_CALL_TOO_FREQUENT();
        newCallCount = currentCallCount + 1;
        newLastTimestamp = currentTimestamp;
    }

    /**
     * @notice Reset round end counter and extend round time, update participants
     * @dev Called during purchase, reinvest, CandyTap and other operations
     * @param s AppStorage reference
     * @param rn Round number
     * @param actor Actor address
     * @param nowTs Current timestamp
     */
    function resetEndCounterAndExtendRound(
        AppStorage storage s,
        uint16 rn,
        address actor,
        uint64 nowTs
    ) internal {
        LibGameStructs.RoundInfo storage r = s.rounds[rn];

        // 1. Reset round end counter
        if (r.roundEndCallCount > 0) {
            r.roundEndCallCount = 0;
            r.lastRoundEndCallTimestamp = 0;
        }

        // 2. Extend round time
        r.endTime = LibGameUtils.computeExtendedEndTime(
            r.endTime,
            nowTs,
            s.actionTimeExtension,
            s.maxCountdownDuration
        );

        // 3. Update participants list
        r.lastActiveParticipants = LibGameUtils
            .computeUpdatedLastActiveParticipants(
                r.lastActiveParticipants,
                actor
            );
    }
}
