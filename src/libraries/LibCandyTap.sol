// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibDistribution} from "./LibDistribution.sol";
import {LibPlayerState} from "./LibPlayerState.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameUtils} from "../libraries/LibGameUtils.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibCandyTap
 * @notice Core logic for Candy Tap feature
 * @dev All business logic is in the library, events are triggered internally
 * @author @Eren
 */
library LibCandyTap {
    using SafeERC20 for IERC20;

    /**
     * @notice Execute Candy Tap
     */
    function candyTap() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address caller = msg.sender;
        uint64 nowTs = LibGameUtils.now64();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameUtils.requireRoundActive(r);

        // Handle period transition
        // Candy Tap does not trigger period switch to avoid empty periods
        // But need to sync player state
        // Validate player state (must have settled previous round)
        LibGameStructs.PlayerInfo storage playerInfo = s.players[caller];
        LibGameUtils.requirePlayerNotInOldRound(playerInfo, rn);

        // If new round, reset player round state
        if (playerInfo.roundNumber != rn) {
            LibPlayerState.resetPlayerRoundState(s, caller, rn);
        }

        // Process fee
        processCandyTapFee(s, caller);

        // Process Candy Tap logic - use expanded fields
        settlePreviousBlockWinner(s, rn);

        ++s.candyTapCount;
        uint256 seed = uint256(
            keccak256(
                abi.encodePacked(
                    block.prevrandao,
                    block.timestamp,
                    caller,
                    s.candyTapCount
                )
            )
        );
        if (seed % s.candyTapCount == 0) {
            s.candyTapWinner = caller;
        }

        // Update round state (reset counter, extend time)
        // Note: CandyTap does not update lastActiveParticipants, only share purchases count towards leaderboard
        if (r.roundEndCallCount > 0) {
            r.roundEndCallCount = 0;
            r.lastRoundEndCallTimestamp = 0;
        }
        r.endTime = LibGameUtils.computeExtendedEndTime(
            r.endTime,
            nowTs,
            s.actionTimeExtension,
            s.maxCountdownDuration
        );

        emit IDiamondEvents.CandyTapped(caller, rn, s.periodNumber);
    }

    /**
     * @notice Process Candy Tap fee
     * @param s AppStorage reference
     * @param caller Caller address
     */
    function processCandyTapFee(
        AppStorage storage s,
        address caller
    ) internal {
        LibGameStructs.RoundInfo storage r = s.rounds[s.roundNumber];
        uint256 fee = s.candyTapCost;
        if (fee > 0) {
            IERC20(s.paymentToken).safeTransferFrom(
                caller,
                s.gameVault,
                fee
            );
            uint64 prevTotalShares = r.totalShares;
            if (prevTotalShares > 0) {
                (uint256 newEPS, uint256 newRem) = LibGameUtils
                    .applyEpsDistribution(
                        uint256(prevTotalShares),
                        fee,
                        r.earningsPerShare,
                        r.epsRemainder
                    );
                r.earningsPerShare = newEPS;
                r.epsRemainder = newRem;
                r.constructionPoolBalance += fee;
            } else {
                r.grandPrizePoolBalance += fee;
                s.totalGrandPrizeGross += fee;
            }
        }
    }

    /**
     * @notice Settle previous block winner
     * @param s AppStorage reference
     * @param rn Round number
     */
    function settlePreviousBlockWinner(
        AppStorage storage s,
        uint16 rn
    ) internal {
        if (s.candyTapBlockNumber < block.number) {
            if (s.candyTapWinner != address(0)) {
                LibGameStructs.RoundInfo storage r = s.rounds[rn];
                address top1 = r.lastActiveParticipants[0];
                // Top1 and Winner each receive 1 share, even if they are the same address
                grantCandyTapShareBatch(s, top1, s.candyTapWinner, rn);
            }
            s.candyTapBlockNumber = uint64(block.number);
            s.candyTapCount = 0;
            s.candyTapWinner = address(0);
        }
    }

    /**
     * @notice Grant single player 1 CandyTap reward share
     * @dev Mint 1 share after settling player earnings, emit CandyTapFreeBoxGranted event
     *      Important: must sync player state to current round first, then perform EPS and share operations
     * @param s AppStorage reference
     * @param player Player address
     * @param roundNum Round number
     * @param isTop1 Whether it is Top1 reward (true=Top1, false=Winner)
     */
    function grantCandyTapShare(
        AppStorage storage s,
        address player,
        uint16 roundNum,
        bool isTop1
    ) internal {
        // Skip zero address
        if (player == address(0)) return;

        LibGameStructs.PlayerInfo storage playerInfo = s.players[player];

        // Round validation: ensure player is in current round
        // If player is in old round and has shares, previous round not settled, should not award
        // If player is in old round but has no shares, can safely reset state
        if (playerInfo.roundNumber != roundNum) {
            if (playerInfo.shares > 0) {
                // Player in old round with unsettled shares, skip reward
                // Avoid cross-round data confusion
                return;
            }
            // Player has no shares, safely sync to current round
            LibPlayerState.resetPlayerRoundState(s, player, roundNum);
        }

        // Now player is in current round, can safely perform EPS operations
        if (playerInfo.shares > 0) {
            LibDistribution.settleAndAccumulateEarnings(s, player);
        } else {
            playerInfo.earningsPerShare = s.rounds[roundNum].earningsPerShare;
        }
        mintCandyShare(s, player, roundNum);
        emit IDiamondEvents.CandyTapFreeBoxGranted(player, 1, isTop1, roundNum, s.periodNumber);
    }

    /**
     * @notice Mint Candy share
     * @param appStorage AppStorage reference
     * @param player Player address
     * @param rn Round number
     */
    function mintCandyShare(
        AppStorage storage appStorage,
        address player,
        uint16 rn
    ) internal {
        ++appStorage.rounds[rn].totalShares;
        ++appStorage.players[player].shares;
    }

    /**
     * @notice Batch grant Candy Tap shares (1 share each for Top1 and Winner)
     * @dev Even if top1 == winner, 2 shares will be granted (grantCandyTapShare called once for each)
     * @param s AppStorage reference
     * @param top1 Top1 player address
     * @param winner Lottery winner address
     * @param roundNum Round number
     */
    function grantCandyTapShareBatch(
        AppStorage storage s,
        address top1,
        address winner,
        uint16 roundNum
    ) internal {
        grantCandyTapShare(s, top1, roundNum, true);
        grantCandyTapShare(s, winner, roundNum, false);
    }

    /**
     * @notice Settle and clean up pending CandyTap rewards
     * @dev Called at round end to ensure unreleased rewards are distributed before data cleanup
     *      Called by LibLifecycle.startNextRound()
     */
    function settlePendingRewards() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        // If there is a pending winner, distribute rewards first
        if (s.candyTapWinner != address(0)) {
            uint16 rn = s.roundNumber;
            LibGameStructs.RoundInfo storage r = s.rounds[rn];
            address top1 = r.lastActiveParticipants[0];

            // Distribute rewards (grantCandyTapShare already includes round validation)
            grantCandyTapShareBatch(s, top1, s.candyTapWinner, rn);
        }

        // Clear CandyTap data, prepare for new round
        s.candyTapWinner = address(0);
        s.candyTapCount = 0;
        s.candyTapBlockNumber = 0;
    }

    /**
     * @notice Get Candy Tap cost
     * @return candyTapCost Candy Tap cost
     */
    function getCandyTapCostWei() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.candyTapCost;
    }
}
