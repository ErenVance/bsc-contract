// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameUtils} from "../libraries/LibGameUtils.sol";
import {LibGameConstants} from "../libraries/LibGameConstants.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";

/**
 * @title LibView
 * @notice View logic library
 * @dev All query logic is in the Library, Facet only does routing
 * @author Eren
 */
library LibView {
    // ==================== Basic Info Queries ====================
    /**
     * @notice Gets player info
     * @param player Player address
     * @return PlayerInfo Player info
     */
    function getPlayerInfo(
        address player
    ) internal view returns (LibGameStructs.PlayerInfo memory) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.players[player];
    }

    /**
     * @notice Gets inviter
     * @param player Player address
     * @return Inviter address
     */
    function getInviter(address player) internal view returns (address) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.inviters[player];
    }

    /**
     * @notice Gets round info
     * @param roundNumber Round number
     * @return RoundInfo Round info
     */
    function getRoundInfo(
        uint16 roundNumber
    ) internal view returns (LibGameStructs.RoundInfo memory) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.rounds[roundNumber];
    }

    /**
     * @notice Gets period info
     * @param periodNumber Period number
     * @return PeriodInfo Period info
     */
    function getPeriodInfo(
        uint16 periodNumber
    ) internal view returns (LibGameStructs.PeriodInfo memory) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.periods[periodNumber];
    }

    /**
     * @notice Gets global stats
     * @return totalSoldShares Total sold shares
     * @return totalInterestDistributed Total interest distributed
     * @return totalGrandPrizeRewards Total grand prize rewards
     * @return totalPeriodRewards Total period rewards
     * @return totalOperationsFunds Total operations funds
     * @return totalPeriodTopRewards Total period top rewards
     * @return totalRoundTopRewards Total round top rewards
     */
    function getGlobalStats()
        internal
        view
        returns (
            uint256 totalSoldShares,
            uint256 totalInterestDistributed,
            uint256 totalGrandPrizeRewards,
            uint256 totalPeriodRewards,
            uint256 totalOperationsFunds,
            uint256 totalPeriodTopRewards,
            uint256 totalRoundTopRewards
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return (
            s.totalSoldShares,
            s.totalInterestDistributedGross,
            s.totalGrandPrizeGross,
            s.totalPeriodRewardsGross,
            s.totalOperationsFundsGross,
            s.totalPeriodTopRewardsDistributedGross,
            s.totalRoundTopRewardsDistributedGross
        );
    }

    /**
     * @notice Gets pool balances
     * @return constructionPool Construction pool balance
     * @return grandPrizePool Grand prize pool balance
     * @return periodPool Period pool balance
     * @return operationsPool Operations pool balance
     */
    function getPoolBalances()
        internal
        view
        returns (
            uint256 constructionPool,
            uint256 grandPrizePool,
            uint256 periodPool,
            uint256 operationsPool
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint16 rn = s.roundNumber;
        uint16 pn = s.periodNumber;
        return (
            s.rounds[rn].constructionPoolBalance,
            s.rounds[rn].grandPrizePoolBalance,
            s.periods[pn].periodRewardsPoolBalance,
            IGameVault(s.operationsVault).getBalance(s.paymentToken)
        );
    }

    /**
     * @notice Gets key config
     * @return pricePerShare Price per share
     * @return developerFeeBasisPoints Developer fee basis points
     * @return roundDuration Round duration
     * @return periodDuration Period duration
     */
    function getKeyConfig()
        internal
        view
        returns (
            uint256 pricePerShare,
            uint16 developerFeeBasisPoints,
            uint64 roundDuration,
            uint64 periodDuration
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return (
            s.pricePerShare,
            s.developerFeeBasisPoints,
            s.minRoundDuration,
            LibGameConstants.SECONDS_PER_DAY
        );
    }

    // ==================== Preview Functions ====================

    /**
     * @notice Previews exit payout
     * @param player Player address
     * @return net Net payout
     * @return gross Gross payout
     * @return devFee Developer fee
     */
    function previewExitPayoutNet(
        address player
    ) internal view returns (uint256 net, uint256 gross, uint256 devFee) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PlayerInfo storage p = s.players[player];

        if (p.shares == 0 || p.roundNumber != s.roundNumber) {
            return (0, 0, 0);
        }

        LibGameStructs.RoundInfo storage r = s.rounds[p.roundNumber];
        uint256 earningsDelta = LibGameUtils.calculateUnsettledEarningsDelta(
            p,
            r.earningsPerShare
        );
        gross = p.accumulatedEarnings + earningsDelta;
        (devFee, net) = LibGameUtils.calcDevFee(
            gross,
            s.developerFeeBasisPoints
        );
    }

    /**
     * @notice Gets player current earnings
     * @param player Player address
     * @return earnings Player earnings
     */
    function getPlayerCurrentEarnings(
        address player
    ) internal view returns (uint256 earnings) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PlayerInfo memory p = s.players[player];

        LibGameStructs.RoundInfo memory r = s.rounds[p.roundNumber];
        uint256 earningsDelta = LibGameUtils.calculateUnsettledEarningsDelta(
            p,
            r.earningsPerShare
        );
        earnings = p.accumulatedEarnings + earningsDelta;
    }

    /**
     * @notice Previews reinvest payout
     * @param player Player address
     * @return shares Shares to reinvest
     * @return gross Gross payout
     * @return netAvailable Net available payout
     * @return leftoverNet Leftover net payout
     */
    function previewReinvestSharesNet(
        address player
    )
        internal
        view
        returns (
            uint64 shares,
            uint256 gross,
            uint256 netAvailable,
            uint256 leftoverNet
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PlayerInfo storage p = s.players[player];

        if (p.shares == 0 || p.roundNumber != s.roundNumber) {
            return (0, 0, 0, 0);
        }

        LibGameStructs.RoundInfo storage r = s.rounds[p.roundNumber];
        uint256 earningsDelta = LibGameUtils.calculateUnsettledEarningsDelta(
            p,
            r.earningsPerShare
        );
        gross = p.accumulatedEarnings + earningsDelta;

        uint256 used;
        uint256 leftover;
        (shares, used, leftover) = LibGameUtils.calcReinvestShares(
            gross,
            s.pricePerShare
        );
        netAvailable = used;
        leftoverNet = leftover;
    }

    /**
     * @notice Gets auto-reinvest threshold
     * @param player Player address
     * @return thresholdEPS Threshold EPS
     */
    function getAutoReinvestThreshold(
        address player
    ) internal view returns (uint256 thresholdEPS) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PlayerInfo storage p = s.players[player];

        if (p.shares == 0 || p.roundNumber != s.roundNumber) {
            return type(uint256).max;
        }

        LibGameStructs.RoundInfo storage r = s.rounds[p.roundNumber];
        uint256 earningsDelta = LibGameUtils.calculateUnsettledEarningsDelta(
            p,
            r.earningsPerShare
        );
        uint256 totalEarnings = p.accumulatedEarnings + earningsDelta;

        // Already has enough earnings to buy at least 1 share, return 0 (can reinvest immediately)
        if (totalEarnings >= s.pricePerShare) {
            return 0;
        }

        thresholdEPS = LibGameUtils.calculateAutoReinvestThreshold(
            uint256(p.shares),
            totalEarnings,
            p.earningsPerShare,
            s.pricePerShare
        );
    }

    /**
     * @notice Gets player snapshot
     * @param player Player address
     * @return shares Shares
     * @return settledEarnings Settled earnings
     * @return roundNumber Round number
     * @return earningsPerShare Earnings per share
     * @return isAutoReinvesting Is auto reinvesting
     */
    function getPlayerSnapshot(
        address player
    )
        internal
        view
        returns (
            uint64 shares,
            uint256 settledEarnings,
            uint16 roundNumber,
            uint256 earningsPerShare,
            bool isAutoReinvesting
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PlayerInfo storage p = s.players[player];

        if (p.shares == 0) {
            return (0, 0, 0, 0, p.isAutoReinvesting);
        }

        LibGameStructs.RoundInfo storage r = s.rounds[p.roundNumber];
        uint256 earningsDelta = LibGameUtils.calculateUnsettledEarningsDelta(
            p,
            r.earningsPerShare
        );

        return (
            p.shares,
            p.accumulatedEarnings + earningsDelta,
            p.roundNumber,
            p.earningsPerShare,
            p.isAutoReinvesting
        );
    }

    // ==================== Current State Queries ====================

    /**
     * @notice Gets current round info
     * @return r Current round info
     */
    function getCurrentRoundInfo()
        internal view returns (LibGameStructs.RoundInfo memory r) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.rounds[s.roundNumber];
    }

    /**
     * @notice Gets current round status
     * @return status Current round status
     */
    function getCurrentRoundStatus()
        internal view returns (LibGameStructs.RoundStatus status) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.rounds[s.roundNumber].status;
    }

    /**
     * @notice Gets current period info
     * @return p Current period info
     */
    function getCurrentPeriodInfo()
        internal view returns (LibGameStructs.PeriodInfo memory p) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        p = s.periods[s.periodNumber];
        if (!p.isPrizePaid) {
            uint256 total = p.periodRewardsPoolBalance;
            uint256 periodGroup = LibGameUtils.mulBps(
                total,
                s.periodTopSplitBasisPoints
            );
            uint256 roundGroup = total - periodGroup;

            uint256 periodTop1Prize = LibGameUtils.mulBps(
                periodGroup,
                s.periodTop1BasisPoints
            );
            p.periodTop1Gross = periodTop1Prize;
            uint256 periodTop2Prize = LibGameUtils.mulBps(
                periodGroup,
                s.periodTop2BasisPoints
            );
            p.periodTop2Gross = periodTop2Prize;
            uint256 periodRemainderPrize = periodGroup -
                periodTop1Prize -
                periodTop2Prize;
            p.periodRemainderGross = periodRemainderPrize;
            uint256 roundTop1Prize = LibGameUtils.mulBps(
                roundGroup,
                s.roundTop1BasisPoints
            );
            p.roundTop1Gross = roundTop1Prize;
            uint256 roundTop2Prize = LibGameUtils.mulBps(
                roundGroup,
                s.roundTop2BasisPoints
            );
            p.roundTop2Gross = roundTop2Prize;
            uint256 roundRemainderPrize = roundGroup -
                roundTop1Prize -
                roundTop2Prize;
            p.roundRemainderGross = roundRemainderPrize;
        }
    }

    /**
     * @notice Gets snapshot pool balances
     * @param roundNumber Round number
     * @param periodNumber Period number
     * @return constructionPool Construction pool balance
     * @return grandPrizePool Grand prize pool balance
     * @return periodPool Period pool balance
     * @return operationsPool Operations pool balance
     */
    function getSnapshotPoolBalances(
        uint16 roundNumber,
        uint16 periodNumber
    )
        internal
        view
        returns (
            uint256 constructionPool,
            uint256 grandPrizePool,
            uint256 periodPool,
            uint256 operationsPool
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return (
            s.rounds[roundNumber].constructionPoolBalance,
            s.rounds[roundNumber].grandPrizePoolBalance,
            s.periods[periodNumber].periodRewardsPoolBalance,
            // Snapshot view for ops balance: current implementation queries live balance
            // as we don't snapshot external vault balances. This is a compromise.
            IGameVault(s.operationsVault).getBalance(s.paymentToken)
        );
    }

    /**
     * @notice Gets fundraising progress
     * @return status Round status
     * @return currentShares Current shares
     * @return fundingUserCount Funding user count
     * @return maxSharesPerPurchase Max shares per purchase
     * @return fundraisingPoolBalance Fundraising pool balance
     */
    function getFundraisingProgress()
        internal
        view
        returns (
            LibGameStructs.RoundStatus status,
            uint64 currentShares,
            uint32 fundingUserCount,
            uint64 maxSharesPerPurchase,
            uint256 fundraisingPoolBalance
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.RoundInfo storage r = s.rounds[s.roundNumber];

        return (
            r.status,
            r.totalShares,
            r.fundingUserCount,
            s.maxSharesPerPurchase,
            r.fundraisingPoolBalance
        );
    }

    /**
     * @notice Gets fundraising config (with thresholds)
     * @return fundraisingUsersThreshold Fundraising users threshold
     * @return fundraisingAmountThreshold Fundraising amount threshold
     * @return maxSharesPerPurchase Max shares per purchase
     */
    function getFundraisingConfig()
        internal
        view
        returns (
            uint32 fundraisingUsersThreshold,
            uint256 fundraisingAmountThreshold,
            uint64 maxSharesPerPurchase
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return (
            s.fundraisingUsersThreshold,
            s.fundraisingAmountThreshold,
            s.maxSharesPerPurchase
        );
    }

    /**
     * @notice Gets round prize winners
     * @param roundNumber Round number
     * @return isPrizePaid Is prize paid
     * @return winners Winners
     * @return top1Prize Top 1 prize
     * @return othersPrize Others prize
     * @return startTime Start time
     * @return endTime End time
     */
    function getRoundPrizeWinners(
        uint16 roundNumber
    )
        internal
        view
        returns (
            bool isPrizePaid,
            address[10] memory winners,
            uint256 top1Prize,
            uint256 othersPrize,
            uint64 startTime,
            uint64 endTime
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.RoundInfo storage r = s.rounds[roundNumber];

        if (r.isPrizePaid) {
            return (
                true,
                r.lastActiveParticipants,
                r.roundGrandTop1Gross,
                r.roundGrandOthersGross,
                r.startTime,
                r.endTime
            );
        } else {
            uint256 grandPrizeRewards = r.grandPrizePoolBalance;
            top1Prize = LibGameUtils.mulBps(
                grandPrizeRewards,
                s.grandTop1BasisPoints
            );
            uint256 othersPrizeEach = LibGameUtils.mulBps(
                grandPrizeRewards,
                s.grandOthersSingleBasisPoints
            );
            othersPrize = othersPrizeEach;

            return (
                false,
                r.lastActiveParticipants,
                top1Prize,
                othersPrize,
                r.startTime,
                r.endTime
            );
        }
    }

    /**
     * @notice Gets period prize winners
     * @param periodNumber Period number
     * @return isPrizePaid Is prize paid
     * @return periodTopPlayers Period top players
     * @return roundTopPlayers Round top players
     * @return periodTop1Prize Period top 1 prize
     * @return periodTop2Prize Period top 2 prize
     * @return periodRemainderPrize Period remainder prize
     * @return roundTop1Prize Round top 1 prize
     * @return roundTop2Prize Round top 2 prize
     * @return roundRemainderPrize Round remainder prize
     * @return startTime Start time
     * @return endTime End time
     */
    function getPeriodPrizeWinners(
        uint16 periodNumber
    )
        internal
        view
        returns (
            bool isPrizePaid,
            LibGameStructs.TopPlayer[10] memory periodTopPlayers,
            LibGameStructs.TopPlayer[10] memory roundTopPlayers,
            uint256 periodTop1Prize,
            uint256 periodTop2Prize,
            uint256 periodRemainderPrize,
            uint256 roundTop1Prize,
            uint256 roundTop2Prize,
            uint256 roundRemainderPrize,
            uint64 startTime,
            uint64 endTime
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PeriodInfo storage p = s.periods[periodNumber];

        if (p.isPrizePaid) {
            return (
                true,
                p.periodTopPlayers,
                p.roundTopPlayers,
                p.periodTop1Gross,
                p.periodTop2Gross,
                p.periodRemainderGross,
                p.roundTop1Gross,
                p.roundTop2Gross,
                p.roundRemainderGross,
                p.startTime,
                p.endTime
            );
        } else {
            uint256 total = p.periodRewardsPoolBalance;
            uint256 periodGroup = LibGameUtils.mulBps(
                total,
                s.periodTopSplitBasisPoints
            );
            uint256 roundGroup = total - periodGroup;

            periodTop1Prize = LibGameUtils.mulBps(
                periodGroup,
                s.periodTop1BasisPoints
            );
            periodTop2Prize = LibGameUtils.mulBps(
                periodGroup,
                s.periodTop2BasisPoints
            );
            periodRemainderPrize =
                periodGroup -
                periodTop1Prize -
                periodTop2Prize;

            roundTop1Prize = LibGameUtils.mulBps(
                roundGroup,
                s.roundTop1BasisPoints
            );
            roundTop2Prize = LibGameUtils.mulBps(
                roundGroup,
                s.roundTop2BasisPoints
            );
            roundRemainderPrize = roundGroup - roundTop1Prize - roundTop2Prize;

            return (
                false,
                p.periodTopPlayers,
                p.roundTopPlayers,
                periodTop1Prize,
                periodTop2Prize,
                periodRemainderPrize,
                roundTop1Prize,
                roundTop2Prize,
                roundRemainderPrize,
                p.startTime,
                p.endTime
            );
        }
    }

    // ==================== Batch Queries ====================

    /**
     * @notice Gets player data batch
     * @param player Player address
     * @return currentEarnings Current earnings
     * @return playerShares Player shares
     * @return playerRoundNumber Player round number
     * @return exitPayoutNet Exit payout net
     * @return exitPayoutGross Exit payout gross
     * @return exitPayoutDevFee Exit payout dev fee
     * @return reinvestShares Reinvest shares
     * @return reinvestGross Reinvest gross
     * @return reinvestNetAvailable Reinvest net available
     * @return reinvestLeftover Reinvest leftover
     */
    function getPlayerDataBatch(
        address player
    )
        internal
        view
        returns (
            uint256 currentEarnings,
            uint64 playerShares,
            uint16 playerRoundNumber,
            uint256 exitPayoutNet,
            uint256 exitPayoutGross,
            uint256 exitPayoutDevFee,
            uint64 reinvestShares,
            uint256 reinvestGross,
            uint256 reinvestNetAvailable,
            uint256 reinvestLeftover
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PlayerInfo storage p = s.players[player];
        playerShares = p.shares;
        playerRoundNumber = p.roundNumber;

        (
            exitPayoutNet,
            exitPayoutGross,
            exitPayoutDevFee
        ) = previewExitPayoutNet(player);
        currentEarnings = exitPayoutGross;

        (
            reinvestShares,
            reinvestGross,
            reinvestNetAvailable,
            reinvestLeftover
        ) = previewReinvestSharesNet(player);
    }

    /**
     * @notice Gets game state batch
     * @return roundNumber Round number
     * @return periodNumber Period number
     * @return roundStatus Round status
     * @return totalSoldShares Total sold shares
     * @return totalInterestDistributed Total interest distributed
     * @return totalGrandPrizeRewards Total grand prize rewards
     * @return totalPeriodRewards Total period rewards
     * @return totalOperationsFunds Total operations funds
     * @return constructionPool Construction pool balance
     * @return grandPrizePool Grand prize pool balance
     * @return periodPool Period pool balance
     * @return operationsPool Operations pool balance
     */
    function getGameStateBatch()
        internal
        view
        returns (
            uint16 roundNumber,
            uint16 periodNumber,
            LibGameStructs.RoundStatus roundStatus,
            uint256 totalSoldShares,
            uint256 totalInterestDistributed,
            uint256 totalGrandPrizeRewards,
            uint256 totalPeriodRewards,
            uint256 totalOperationsFunds,
            uint256 constructionPool,
            uint256 grandPrizePool,
            uint256 periodPool,
            uint256 operationsPool
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        roundNumber = s.roundNumber;
        periodNumber = s.periodNumber;

        LibGameStructs.RoundInfo storage r = s.rounds[roundNumber];
        LibGameStructs.PeriodInfo storage p = s.periods[periodNumber];

        roundStatus = r.status;
        totalSoldShares = s.totalSoldShares;
        totalInterestDistributed = s.totalInterestDistributedGross;
        totalGrandPrizeRewards = s.totalGrandPrizeGross;
        totalPeriodRewards = s.totalPeriodRewardsGross;
        totalOperationsFunds = s.totalOperationsFundsGross;
        constructionPool = r.constructionPoolBalance;
        grandPrizePool = r.grandPrizePoolBalance;
        periodPool = p.periodRewardsPoolBalance;
        operationsPool = IGameVault(s.operationsVault).getBalance(
            s.paymentToken
        );
    }

    // ==================== Vault Solvency Query ====================

    /**
     * @notice Gets vault solvency
     * @dev Player funds total = fundraising pool + construction pool + grand prize pool + period rewards pool
     * @return gameVaultBalance GameVault actual balance
     * @return playerFundsTotal Player funds total
     * @return operationsVaultBalance OperationsVault balance
     * @return isSolvent Whether solvent (gameVaultBalance >= playerFundsTotal)
     */
    function getVaultSolvency()
        internal
        view
        returns (
            uint256 gameVaultBalance,
            uint256 playerFundsTotal,
            uint256 operationsVaultBalance,
            bool isSolvent
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        // Get GameVault actual balance
        if (s.gameVault != address(0)) {
            gameVaultBalance = IGameVault(s.gameVault).getBalance(
                s.paymentToken
            );
        }

        // Get OperationsVault actual balance
        if (s.operationsVault != address(0)) {
            operationsVaultBalance = IGameVault(s.operationsVault).getBalance(
                s.paymentToken
            );
        }

        // Calculate player funds total: fundraising pool + construction pool + grand prize pool + period rewards pool
        uint16 rn = s.roundNumber;
        uint16 pn = s.periodNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameStructs.PeriodInfo storage p = s.periods[pn];

        playerFundsTotal =
            r.fundraisingPoolBalance +
            r.constructionPoolBalance +
            r.grandPrizePoolBalance +
            p.periodRewardsPoolBalance;

        // Determine solvency
        isSolvent = gameVaultBalance >= playerFundsTotal;
    }

    // ==================== Admin State Queries ====================

    /**
     * @notice Gets current round number
     * @return roundNum Current round number
     */
    function currentRoundNumber() internal view returns (uint16 roundNum) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.roundNumber;
    }

    /**
     * @notice Gets current period number
     * @return periodNum Current period number
     */
    function currentPeriodNumber() internal view returns (uint16 periodNum) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.periodNumber;
    }

    /**
     * @notice Gets OperationsVault address
     * @return vault OperationsVault address, address(0) means not set
     */
    function operationsVault() internal view returns (address vault) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.operationsVault;
    }

    /**
     * @notice Gets token config
     * @return config Token config
     */
    function tokenConfig()
        internal
        view
        returns (LibGameStructs.TokenConfig memory config)
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return
            LibGameStructs.TokenConfig({
                paymentToken: s.paymentToken,
                memeToken: s.memeToken,
                gameVault: s.gameVault
            });
    }

    /**
     * @notice Gets Meme buyback config
     * @return config Buyback config
     */
    function memeBuybackConfig()
        internal
        view
        returns (LibGameStructs.MemeBuybackConfig memory config)
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return
            LibGameStructs.MemeBuybackConfig({
                memeBuybackPrice: s.memeBuybackPrice,
                memeBuybackLimit: s.memeBuybackLimit
            });
    }
}
