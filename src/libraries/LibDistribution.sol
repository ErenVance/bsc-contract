// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameUtils} from "../libraries/LibGameUtils.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title LibDistribution
 * @notice Library for fund distribution and share minting logic
 * @dev Events are triggered internally in the library; Facets only make calls
 * @author @Eren
 */
library LibDistribution {
    using SafeERC20 for IERC20;
    /**
     * @notice Distribute funds to reward pools
     * @dev First purchase (prevTotalShares=0) goes entirely to grand prize pool; subsequent purchases are distributed proportionally
     * @param s AppStorage reference
     * @param actor Actor address
     * @param rn Round number
     * @param pn Period number
     * @param prevTotalShares Total shares before distribution
     * @param prevEarningsPerShare Earnings per share before distribution
     * @param prevEpsRemainder EPS remainder before distribution
     * @param totalCost Total amount to distribute
     */
    function distributeFunds(
        AppStorage storage s,
        address actor,
        uint16 rn,
        uint16 pn,
        uint64 prevTotalShares,
        uint256 prevEarningsPerShare,
        uint256 prevEpsRemainder,
        uint256 totalCost
    ) internal returns (LibGameStructs.Reward memory) {
        // First purchase: all goes to grand prize pool (no existing players to distribute construction rewards)
        if (prevTotalShares == 0) {
            return _distributeToGrandPrizeOnly(s, actor, rn, totalCost);
        }

        // Normal distribution: distribute proportionally to each pool
        return
            _distributeToAllPools(
                s,
                actor,
                rn,
                pn,
                prevTotalShares,
                prevEarningsPerShare,
                prevEpsRemainder,
                totalCost
            );
    }

    /**
     * @notice Distribution logic for first purchase: all goes to grand prize pool
     * @dev When there are no existing shares in the round, construction rewards cannot be distributed to existing players, so all goes to grand prize pool
     *      Important: must sync player's EPS to prevent inheriting historical EPS earnings on subsequent purchases
     * @param s AppStorage reference
     * @param actor Actor address
     * @param rn Round number
     * @param amount Amount to distribute
     */
    function _distributeToGrandPrizeOnly(
        AppStorage storage s,
        address actor,
        uint16 rn,
        uint256 amount
    ) private returns (LibGameStructs.Reward memory) {
        s.rounds[rn].grandPrizePoolBalance += amount;
        s.totalGrandPrizeGross += amount;

        s.players[actor].earningsPerShare = s.rounds[rn].earningsPerShare;

        emit IDiamondEvents.FundsDistributed(actor, rn, 0, amount, 0, 0);

        return
            LibGameStructs.Reward({
                constructionRewards: 0,
                grandPrizeRewards: amount,
                periodRewards: 0,
                operationsRewards: 0
            });
    }

    /**
     * @notice Normal distribution: distribute proportionally to reward pools and update EPS
     * @dev Update pool balances, global statistics, and EPS according to configured ratios, then settle actor's earnings
     * @param s AppStorage reference
     * @param actor Actor address
     * @param rn Round number
     * @param pn Period number (0 means not in a period)
     * @param prevTotalShares Total shares before distribution
     * @param prevEarningsPerShare Earnings per share before distribution
     * @param prevEpsRemainder EPS remainder before distribution
     * @param totalCost Total amount to distribute
     */
    function _distributeToAllPools(
        AppStorage storage s,
        address actor,
        uint16 rn,
        uint16 pn,
        uint64 prevTotalShares,
        uint256 prevEarningsPerShare,
        uint256 prevEpsRemainder,
        uint256 totalCost
    ) private returns (LibGameStructs.Reward memory) {
        LibGameStructs.Reward memory reward = calculateRewards(s, totalCost);

        // Update round pool balances
        LibGameStructs.RoundInfo storage round = s.rounds[rn];
        round.constructionPoolBalance += reward.constructionRewards;
        round.grandPrizePoolBalance += reward.grandPrizeRewards;

        // Update period pool (pn=0 means purchase outside of period)
        if (pn != 0) {
            s.periods[pn].periodRewardsPoolBalance += reward.periodRewards;
        }

        // Handle operations fee: prefer direct transfer to OperationsVault, otherwise fallback to legacy logic
        // REMOVED: Fallback logic for operationsPoolBalance
        // If operationsVault is 0 (though checked in init), logic assumes funds are handled by caller or stay in Diamond.

        // Update global statistics
        s.totalOperationsFundsGross += reward.operationsRewards;
        s.totalGrandPrizeGross += reward.grandPrizeRewards;
        s.totalPeriodRewardsGross += reward.periodRewards;

        emit IDiamondEvents.FundsDistributed(
            actor,
            rn,
            reward.constructionRewards,
            reward.grandPrizeRewards,
            reward.periodRewards,
            reward.operationsRewards
        );

        // Update EPS (earnings per share)
        (uint256 newEps, uint256 newRem) = LibGameUtils.applyEpsDistribution(
            uint256(prevTotalShares),
            reward.constructionRewards,
            prevEarningsPerShare,
            prevEpsRemainder
        );

        // Safety check: EPS must be monotonically increasing (prevent calculation errors from reducing earnings)
        if (newEps < prevEarningsPerShare) {
            revert LibErrors.EPS_CANNOT_DECREASE();
        }

        round.earningsPerShare = newEps;
        round.epsRemainder = newRem;

        settleAndAccumulateEarnings(s, actor);

        return reward;
    }

    /**
     * @notice Settle and accumulate player earnings
     * @param s AppStorage reference
     * @param player Player address
     */
    function settleAndAccumulateEarnings(
        AppStorage storage s,
        address player
    ) internal {
        LibGameStructs.PlayerInfo storage info = s.players[player];
        uint16 roundNum = info.roundNumber;
        uint256 roundEarningsPerShare = s.rounds[roundNum].earningsPerShare;

        uint256 earningsDelta = LibGameUtils.calculateUnsettledEarningsDelta(
            info,
            roundEarningsPerShare
        );

        info.accumulatedEarnings += earningsDelta;
        info.earningsPerShare = roundEarningsPerShare;
    }

    /**
     * @notice Calculate allocation amounts for each reward pool based on configuration
     * @param s AppStorage reference
     * @param totalAmount Total amount to distribute
     * @return reward Allocation result for each pool
     */
    function calculateRewards(
        AppStorage storage s,
        uint256 totalAmount
    ) internal view returns (LibGameStructs.Reward memory reward) {
        // Cache basis points to save SLOAD
        uint16 constructionBps = s.constructionPoolBasisPoints;
        uint16 grandPrizeBps = s.grandPrizesPoolBasisPoints;
        uint16 periodBps = s.periodPoolBasisPoints;
        uint16 operationsBps = s.operationsPoolBasisPoints;

        reward = LibGameStructs.Reward({
            constructionRewards: LibGameUtils.mulBps(
                totalAmount,
                constructionBps
            ),
            grandPrizeRewards: LibGameUtils.mulBps(totalAmount, grandPrizeBps),
            periodRewards: LibGameUtils.mulBps(totalAmount, periodBps),
            operationsRewards: LibGameUtils.mulBps(totalAmount, operationsBps)
        });
    }
}
