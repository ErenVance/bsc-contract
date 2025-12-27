// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibPlayerState} from "./LibPlayerState.sol";
import {LibDistribution} from "./LibDistribution.sol";
import {LibGameStructs} from "./LibGameStructs.sol";
import {LibGameUtils} from "./LibGameUtils.sol";
import {LibPeriod} from "./LibPeriod.sol";
import {LibRound} from "./LibRound.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibPurchase
 * @notice Core logic for purchasing shares
 * @dev All business logic is in the Library, events are emitted within the library
 * @author Eren
 */
library LibPurchase {
    using SafeERC20 for IERC20;
    using LibPeriod for LibGameStructs.PeriodInfo;

    /**
     * @notice Purchase shares
     * @param amount The amount of shares to purchase
     * @param newInviter The new inviter address
     */
    function purchaseShares(
        uint64 amount,
        address newInviter
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address player = msg.sender;
        // 1. Checks
        if (amount == 0) revert LibErrors.PURCHASE_ZERO();
        if (amount > s.maxSharesPerPurchase) revert LibErrors.PURCHASE_CAP();

        // 2. State Sync
        uint64 nowTs = LibGameUtils.now64();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo memory r = s.rounds[rn];
        LibGameUtils.requireRoundActive(r);

        // 3. Process Inviter Binding
        processInviterBinding(s, player, newInviter, rn);

        // Period Logic
        uint16 pn = LibPeriod.handlePeriodTransitionAndEmit(s, nowTs);

        LibGameUtils.requirePlayerNotInOldRound(s.players[player], rn);
        LibPlayerState.syncPlayerState(s, player, rn, pn);

        address currentInviter = s.inviters[player];

        // Compute Cost (Logic needs it for distribution)
        uint256 totalCost = LibGameUtils.computeTotalCost(
            amount,
            s.pricePerShare
        );

        // Transfer logic: move funds from caller to Diamond (for subsequent distribution)
        IERC20(s.paymentToken).safeTransferFrom(
            player,
            address(this),
            totalCost
        );

        // Referral Fee
        uint256 referralFee = 0;
        uint256 netCost = totalCost;
        if (currentInviter != address(0) && s.referralFeeBasisPoints > 0) {
            referralFee = LibGameUtils.mulBps(
                totalCost,
                s.referralFeeBasisPoints
            );
            netCost = totalCost - referralFee;
        }

        // 5. Pay Referral Fee (if any)
        if (referralFee > 0) {
            IERC20(s.paymentToken).safeTransfer(currentInviter, referralFee);
            emit IDiamondEvents.ReferralRewardPaid(
                currentInviter,
                player,
                referralFee,
                rn,
                pn
            );
        }

        // 6. Process Purchase Core Logic and Get Rewards
        LibGameStructs.Reward memory reward = processPurchase(
            s,
            player,
            rn,
            pn,
            nowTs,
            netCost,
            amount
        );

        // 7. Distribute Funds from Diamond
        address gameVault = s.gameVault;
        address operationsVault = s.operationsVault;

        // 7a. Operations Fee -> OperationsVault
        if (operationsVault != address(0) && reward.operationsRewards > 0) {
            IERC20(s.paymentToken).safeTransfer(
                operationsVault,
                reward.operationsRewards
            );
        }

        // 7b. Pool Funds -> GameVault
        // (Construction + GrandPrize + PeriodPool)
        uint256 vaultFunds = reward.constructionRewards +
            reward.grandPrizeRewards +
            reward.periodRewards;

        if (vaultFunds > 0) {
            IERC20(s.paymentToken).safeTransfer(gameVault, vaultFunds);
        }

        emit IDiamondEvents.SharesPurchased(player, amount, rn, pn);
    }

    /**
     * @notice Process inviter binding
     * @param s The AppStorage struct
     * @param player The player address
     * @param newInviter The new inviter address
     * @param rn The round number
     */
    function processInviterBinding(
        AppStorage storage s,
        address player,
        address newInviter,
        uint16 rn
    ) internal {
        if (
            s.inviters[player] == address(0) &&
            newInviter != address(0) &&
            newInviter != player
        ) {
            s.inviters[player] = newInviter;
            emit IDiamondEvents.InviterBound(player, newInviter, rn);
        }
    }

    /**
     * @notice Process core logic for purchase/reinvest (shared entry)
     * @dev Called by purchaseShares and reinvestEarnings
     * @param s The AppStorage struct
     * @param actor The actor address
     * @param rn The round number
     * @param pn The period number
     * @param nowTs The current timestamp
     * @param netCost The net cost (after referral fee deduction)
     * @param amount The amount of shares
     */
    function processPurchase(
        AppStorage storage s,
        address actor,
        uint16 rn,
        uint16 pn,
        uint64 nowTs,
        uint256 netCost,
        uint64 amount
    ) internal returns (LibGameStructs.Reward memory) {
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameStructs.PlayerInfo storage playerInfo = s.players[actor];

        // 1. Distribute Funds
        LibGameStructs.Reward memory reward = LibDistribution.distributeFunds(
            s,
            actor,
            rn,
            pn,
            r.totalShares,
            r.earningsPerShare,
            r.epsRemainder,
            netCost
        );

        // 2. Mint Shares
        mintSharesAndStats(s, actor, rn, amount);

        // 3. Update Rankings
        LibPeriod.updateRankings(
            s,
            pn,
            actor,
            playerInfo.roundPurchasedShares,
            playerInfo.periodPurchasedShares
        );

        // 4. Update Round State (reset counter, extend round, update participants)
        LibRound.resetEndCounterAndExtendRound(s, rn, actor, nowTs);

        return reward;
    }

    /**
     * @notice Mint shares and update stats
     * @param s The AppStorage struct
     * @param player The player address
     * @param rn The round number
     * @param amount The amount of shares
     */
    function mintSharesAndStats(
        AppStorage storage s,
        address player,
        uint16 rn,
        uint64 amount
    ) internal {
        unchecked {
            s.rounds[rn].totalShares += amount;
            s.players[player].shares += amount;
            s.players[player].roundPurchasedShares += amount;
            s.players[player].periodPurchasedShares += amount;
            s.totalSoldShares += amount;
        }
        emit IDiamondEvents.SharesMinted(player, rn, amount);
    }
}
