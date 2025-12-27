// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibDistribution} from "./LibDistribution.sol";
import {LibPurchase} from "./LibPurchase.sol";
import {LibPlayerState} from "./LibPlayerState.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameUtils} from "../libraries/LibGameUtils.sol";
import {LibGameConstants} from "../libraries/LibGameConstants.sol";
import {LibPeriod} from "../libraries/LibPeriod.sol";
import {LibKeeperBounty} from "../libraries/LibKeeperBounty.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibErrors} from "./LibErrors.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title LibReinvest
 * @notice Reinvest logic library
 * @dev All business logic is in the Library, events are emitted within the library
 * @author Eren
 */
library LibReinvest {
    using SafeERC20 for IERC20;
    /**
     * @notice Reinvests player earnings
     */
    function reinvestEarnings() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address actor = msg.sender;
        uint64 nowTs = LibGameUtils.now64();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameUtils.requireRoundActive(r);

        // Period Logic - use unified helper
        uint16 pn = LibPeriod.handlePeriodTransitionAndEmit(s, nowTs);

        LibGameStructs.PlayerInfo storage playerInfo = s.players[actor];
        LibPlayerState.syncPlayerState(s, actor, rn, pn);

        LibGameUtils.requirePlayerActive(playerInfo, rn);

        LibDistribution.settleAndAccumulateEarnings(s, actor);
        // Give more semantic error when there are no earnings to reinvest
        if (playerInfo.accumulatedEarnings == 0)
            revert LibErrors.REINVEST_AMOUNT_MUST_BE_POSITIVE();

        (uint64 amount, uint256 totalCost, ) = LibGameUtils.calcReinvestShares(
            playerInfo.accumulatedEarnings,
            s.pricePerShare
        );
        if (amount == 0) revert LibErrors.REINVEST_AMOUNT_MUST_BE_POSITIVE();

        s.players[actor].accumulatedEarnings -= totalCost;
        if (s.rounds[rn].constructionPoolBalance < totalCost) {
            revert LibErrors.CONSTRUCTION_POOL_INSUFFICIENT();
        }
        s.rounds[rn].constructionPoolBalance -= totalCost;
        s.totalInterestDistributedGross += totalCost;

        // 1. Draw funds from GameVault to Diamond (Relay)
        IGameVault(s.gameVault).draw(s.paymentToken, address(this), totalCost);

        LibGameStructs.Reward memory reward = LibPurchase.processPurchase(
            s,
            actor,
            rn,
            pn,
            nowTs,
            totalCost,
            amount
        );

        // 2. Distribute from Diamond (Relay)
        // a. Transfer Operations Fee to OperationsVault
        if (s.operationsVault != address(0) && reward.operationsRewards > 0) {
            IERC20(s.paymentToken).safeTransfer(
                s.operationsVault,
                reward.operationsRewards
            );
        }

        // b. Transfer remaining funds back to GameVault (Reinvested components)
        uint256 reinvestedAmount = totalCost - reward.operationsRewards;
        if (reinvestedAmount > 0) {
            IERC20(s.paymentToken).safeTransfer(s.gameVault, reinvestedAmount);
        }

        emit IDiamondEvents.EarningsReinvested(actor, amount, rn, pn);
    }

    /**
     * @notice Batch processes auto-reinvest
     * @param users User address list
     */
    function processAutoReinvest(
        address[] calldata users
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address actor = msg.sender;
        if (users.length > LibGameConstants.MAX_AUTO_REINVEST_BATCH)
            revert LibErrors.E_BATCH_TOO_LARGE();

        uint64 nowTs = LibGameUtils.now64();
        uint16 rn = s.roundNumber;

        // Period Logic - use unified helper
        uint16 pn = LibPeriod.handlePeriodTransitionAndEmit(s, nowTs);

        uint256 successCount = 0;
        uint256 price = s.pricePerShare;

        for (uint256 i = 0; i < users.length; ) {
            if (processSingleAutoReinvest(s, users[i], rn, pn, nowTs, price)) {
                unchecked {
                    ++successCount;
                }
            }
            unchecked {
                ++i;
            }
        }

        handleBountyAndBumpRound(
            s,
            actor,
            successCount,
            nowTs
        );
    }

    /**
     * @notice Processes auto-reinvest for a single player
     * @param s AppStorage reference
     * @param player Player address
     * @param rn Round number
     * @param pn Period number
     * @param nowTs Current timestamp
     * @param price Price per share
     * @return success Whether processing was successful
     */
    function processSingleAutoReinvest(
        AppStorage storage s,
        address player,
        uint16 rn,
        uint16 pn,
        uint64 nowTs,
        uint256 price
    ) internal returns (bool) {
        if (player == address(0)) return false;

        LibGameStructs.PlayerInfo storage playerInfo = s.players[player];

        if (playerInfo.roundNumber != rn) {
            if (playerInfo.shares > 0) return false;
            LibPlayerState.resetPlayerRoundState(s, player, rn);
            if (playerInfo.periodNumber != pn)
                LibPlayerState.resetPlayerPeriodState(s, player, pn);
        } else {
            if (playerInfo.periodNumber != pn)
                LibPlayerState.resetPlayerPeriodState(s, player, pn);
        }

        if (playerInfo.shares == 0 || !playerInfo.isAutoReinvesting)
            return false;

        LibDistribution.settleAndAccumulateEarnings(s, player);
        if (playerInfo.accumulatedEarnings == 0) return false;

        (uint64 amount, uint256 used, uint256 leftoverGross) = LibGameUtils
            .calcReinvestShares(playerInfo.accumulatedEarnings, price);
        if (amount == 0) return false;

        if (s.rounds[rn].constructionPoolBalance < used) {
            revert LibErrors.CONSTRUCTION_POOL_INSUFFICIENT();
        }
        s.rounds[rn].constructionPoolBalance -= used;
        s.totalInterestDistributedGross += used;
        // settleAndAccumulateEarnings updates accumulatedEarnings to gross,
        // but here we need to set it to leftoverGross.
        s.players[player].accumulatedEarnings = leftoverGross;

        // 1. Draw funds from GameVault to Diamond (Relay)
        IGameVault(s.gameVault).draw(s.paymentToken, address(this), used);

        LibGameStructs.Reward memory reward = LibPurchase.processPurchase(
            s,
            player,
            rn,
            pn,
            nowTs,
            used,
            amount
        );

        // 2. Distribute from Diamond (Relay)
        // a. Transfer Operations Fee to OperationsVault
        if (s.operationsVault != address(0) && reward.operationsRewards > 0) {
            IERC20(s.paymentToken).safeTransfer(
                s.operationsVault,
                reward.operationsRewards
            );
        }

        // b. Transfer remaining funds back to GameVault (Reinvested components)
        uint256 reinvestedAmount = used - reward.operationsRewards;
        if (reinvestedAmount > 0) {
            IERC20(s.paymentToken).safeTransfer(s.gameVault, reinvestedAmount);
        }

        emit IDiamondEvents.EarningsReinvested(player, amount, rn, pn);
        return true;
    }

    /**
     * @notice Sets auto-reinvest status
     * @param isAutoReinvesting Whether auto-reinvest is enabled
     */
    function setAutoReinvest(
        bool isAutoReinvesting
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address actor = msg.sender;
        uint64 nowTs = LibGameUtils.now64();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameUtils.requireRoundActive(r);

        // Period Logic - use unified helper
        uint16 pn = LibPeriod.handlePeriodTransitionAndEmit(s, nowTs);

        LibPlayerState.syncPlayerState(s, actor, rn, pn);

        s.players[actor].isAutoReinvesting = isAutoReinvesting;
        emit IDiamondEvents.AutoReinvestSet(actor, isAutoReinvesting, rn);
    }

    /**
     * @notice Handles bounty and extends round time
     * @param s AppStorage reference
     * @param actor Executor address
     * @param successCount Number of successful processes
     * @param currentTime Current timestamp
     */
    function handleBountyAndBumpRound(
        AppStorage storage s,
        address actor,
        uint256 successCount,
        uint64 currentTime
    ) internal {
        uint256 bounty = s.processAutoReinvestBounty;
        if (successCount > 0) {
            bool success = LibKeeperBounty.payKeeperBounty(actor, bounty);
            if (success) {
                emit IDiamondEvents.AutoReinvestBountyPaid(
                    actor,
                    bounty,
                    successCount
                );
            } else {
                emit IDiamondEvents.AutoReinvestBountySkipped(
                    actor,
                    bounty == 0 ? 1 : 2,
                    successCount,
                    bounty
                );
            }

            uint16 rn = s.roundNumber;
            LibGameStructs.RoundInfo storage r = s.rounds[rn];
            LibGameUtils.requireRoundActive(r);

            // Extend End Time logic
            uint64 newEndTs = LibGameUtils.computeExtendedEndTime(
                r.endTime,
                currentTime,
                s.actionTimeExtension,
                s.maxCountdownDuration
            );
            r.endTime = newEndTs;
        } else {
            emit IDiamondEvents.AutoReinvestBountySkipped(actor, 0, 0, bounty);
        }
    }
}
