// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibView} from "../libraries/LibView.sol";
import {LibPausable} from "../libraries/LibPausable.sol";
import {LibOwnership} from "../libraries/LibOwnership.sol";
import {LibTimelock} from "../libraries/LibTimelock.sol";

/**
 * @title ViewFacet
 * @notice Query interface
 * @dev Facet only routes calls, all query logic is in LibView
 * @author @Eren
 */
contract ViewFacet is Modifiers {
    // ==================== Basic Info Queries ====================
    /**
     * @notice Get player information
     * @param player Player address
     * @return PlayerInfo
     */
    function getPlayerInfo(
        address player
    ) external view returns (LibGameStructs.PlayerInfo memory) {
        return LibView.getPlayerInfo(player);
    }

    /**
     * @notice Get inviter address
     * @param player Player address
     * @return Inviter address
     */
    function getInviter(address player) external view returns (address) {
        return LibView.getInviter(player);
    }
    /**
     * @notice Get round information
     * @param roundNumber Round number
     * @return RoundInfo
     */
    function getRoundInfo(
        uint16 roundNumber
    ) external view returns (LibGameStructs.RoundInfo memory) {
        return LibView.getRoundInfo(roundNumber);
    }
    /**
     * @notice Get period information
     * @param periodNumber Period number
     * @return PeriodInfo
     */
    function getPeriodInfo(
        uint16 periodNumber
    ) external view returns (LibGameStructs.PeriodInfo memory) {
        return LibView.getPeriodInfo(periodNumber);
    }
    /**
     * @notice Get global statistics
     * @return totalSoldShares
     * @return totalInterestDistributed
     * @return totalGrandPrizeRewards
     * @return totalPeriodRewards
     * @return totalOperationsFunds
     * @return totalPeriodTopRewards
     * @return totalRoundTopRewards
     */
    function getGlobalStats()
        external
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
        return LibView.getGlobalStats();
    }
    /**
     * @notice Get pool balances
     * @return constructionPool
     * @return grandPrizePool
     * @return periodPool
     * @return operationsPool
     */
    function getPoolBalances()
        external
        view
        returns (
            uint256 constructionPool,
            uint256 grandPrizePool,
            uint256 periodPool,
            uint256 operationsPool
        )
    {
        return LibView.getPoolBalances();
    }
    /**
     * @notice Get key configuration
     * @return pricePerShare
     * @return developerFeeBasisPoints
     * @return roundDuration
     * @return periodDuration
     */
    function getKeyConfig()
        external
        view
        returns (
            uint256 pricePerShare,
            uint16 developerFeeBasisPoints,
            uint64 roundDuration,
            uint64 periodDuration
        )
    {
        return LibView.getKeyConfig();
    }

    // ==================== Preview Functions ====================
    /**
     * @notice Preview exit payout
     * @param player Player address
     * @return net
     * @return gross
     * @return devFee
     */
    function previewExitPayoutNet(
        address player
    ) external view returns (uint256 net, uint256 gross, uint256 devFee) {
        return LibView.previewExitPayoutNet(player);
    }
    /**
     * @notice Get current earnings
     * @param player Player address
     * @return earnings
     */
    function getPlayerCurrentEarnings(
        address player
    ) external view returns (uint256 earnings) {
        return LibView.getPlayerCurrentEarnings(player);
    }
    /**
     * @notice Preview reinvest shares
     * @param player Player address
     * @return shares
     * @return gross
     * @return netAvailable
     * @return leftoverNet
     */
    function previewReinvestSharesNet(
        address player
    )
        external
        view
        returns (
            uint64 shares,
            uint256 gross,
            uint256 netAvailable,
            uint256 leftoverNet
        )
    {
        return LibView.previewReinvestSharesNet(player);
    }
    /**
     * @notice Get auto reinvest threshold
     * @param player Player address
     * @return thresholdEPS
     */
    function getAutoReinvestThreshold(
        address player
    ) external view returns (uint256 thresholdEPS) {
        return LibView.getAutoReinvestThreshold(player);
    }
    /**
     * @notice Get player snapshot
     * @param player Player address
     * @return shares
     * @return settledEarnings
     * @return roundNumber
     * @return earningsPerShare
     * @return isAutoReinvesting
     */
    function getPlayerSnapshot(
        address player
    )
        external
        view
        returns (
            uint64 shares,
            uint256 settledEarnings,
            uint16 roundNumber,
            uint256 earningsPerShare,
            bool isAutoReinvesting
        )
    {
        return LibView.getPlayerSnapshot(player);
    }

    // ==================== Current State Queries ====================
    /**
     * @notice Get current round information
     * @return r
     */
    function getCurrentRoundInfo()
        external
        view
        returns (LibGameStructs.RoundInfo memory r)
    {
        return LibView.getCurrentRoundInfo();
    }
    /**
     * @notice Get current round status
     * @return status
     */
    function getCurrentRoundStatus()
        external
        view
        returns (LibGameStructs.RoundStatus status)
    {
        return LibView.getCurrentRoundStatus();
    }
    /**
     * @notice Get current period information
     * @return p
     */
    function getCurrentPeriodInfo()
        external
        view
        returns (LibGameStructs.PeriodInfo memory p)
    {
        return LibView.getCurrentPeriodInfo();
    }
    /**
     * @notice Get snapshot pool balances
     * @param roundNumber Round number
     * @param periodNumber Period number
     * @return constructionPool
     * @return grandPrizePool
     * @return periodPool
     * @return operationsPool
     */
    function getSnapshotPoolBalances(
        uint16 roundNumber,
        uint16 periodNumber
    )
        external
        view
        returns (
            uint256 constructionPool,
            uint256 grandPrizePool,
            uint256 periodPool,
            uint256 operationsPool
        )
    {
        return LibView.getSnapshotPoolBalances(roundNumber, periodNumber);
    }
    /**
     * @notice Get fundraising configuration (including thresholds)
     * @return fundraisingUsersThreshold Fundraising user count threshold
     * @return fundraisingAmountThreshold Fundraising amount threshold
     * @return maxSharesPerPurchase Maximum shares per purchase
     */
    function getFundraisingConfig()
        external
        view
        returns (
            uint32 fundraisingUsersThreshold,
            uint256 fundraisingAmountThreshold,
            uint64 maxSharesPerPurchase
        )
    {
        return LibView.getFundraisingConfig();
    }

    /**
     * @notice Get fundraising progress
     * @return status
     * @return currentShares
     * @return fundingUserCount
     * @return maxSharesPerPurchase
     * @return fundraisingPoolBalance
     */
    function getFundraisingProgress()
        external
        view
        returns (
            LibGameStructs.RoundStatus status,
            uint64 currentShares,
            uint32 fundingUserCount,
            uint64 maxSharesPerPurchase,
            uint256 fundraisingPoolBalance
        )
    {
        return LibView.getFundraisingProgress();
    }
    /**
     * @notice Get round prize winners
     * @param roundNumber Round number
     * @return isPrizePaid
     * @return winners
     * @return top1Prize
     * @return othersPrize
     * @return startTime
     * @return endTime
     */
    function getRoundPrizeWinners(
        uint16 roundNumber
    )
        external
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
        return LibView.getRoundPrizeWinners(roundNumber);
    }
    /**
     * @notice Get period prize winners
     * @param periodNumber Period number
     * @return isPrizePaid
     * @return periodTopPlayers
     * @return roundTopPlayers
     * @return periodTop1Prize
     * @return periodTop2Prize
     * @return periodRemainderPrize
     * @return roundTop1Prize
     * @return roundTop2Prize
     * @return roundRemainderPrize
     * @return startTime
     * @return endTime
     */
    function getPeriodPrizeWinners(
        uint16 periodNumber
    )
        external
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
        return LibView.getPeriodPrizeWinners(periodNumber);
    }

    // ==================== Batch Queries ====================
    /**
     * @notice Get player data batch
     * @param player Player address
     * @return currentEarnings
     * @return playerShares
     * @return playerRoundNumber
     * @return exitPayoutNet
     * @return exitPayoutGross
     * @return exitPayoutDevFee
     * @return reinvestShares
     * @return reinvestGross
     * @return reinvestNetAvailable
     * @return reinvestLeftover
     */
    function getPlayerDataBatch(
        address player
    )
        external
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
        return LibView.getPlayerDataBatch(player);
    }
    /**
     * @notice Get game state batch
     * @return roundNumber
     * @return periodNumber
     * @return roundStatus
     * @return totalSoldShares
     * @return totalInterestDistributed
     * @return totalGrandPrizeRewards
     * @return totalPeriodRewards
     * @return totalOperationsFunds
     * @return constructionPool
     * @return grandPrizePool
     * @return periodPool
     * @return operationsPool
     */
    function getGameStateBatch()
        external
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
        return LibView.getGameStateBatch();
    }

    // ==================== Token Config Queries ====================

    /**
     * @notice Get token configuration
     * @return config Token configuration
     */
    function tokenConfig()
        external
        view
        returns (LibGameStructs.TokenConfig memory config)
    {
        return LibView.tokenConfig();
    }

    /**
     * @notice Get Meme buyback configuration
     * @return config Buyback configuration
     */
    function memeBuybackConfig()
        external
        view
        returns (LibGameStructs.MemeBuybackConfig memory config)
    {
        return LibView.memeBuybackConfig();
    }

    // ==================== Admin State Queries ====================

    /**
     * @notice Check if the game is paused
     * @return paused Whether the game is paused
     */
    function isPaused() external view returns (bool paused) {
        return LibPausable.paused();
    }

    /**
     * @notice Get current round number
     * @return roundNum Current round number
     */
    function currentRoundNumber() external view returns (uint16 roundNum) {
        return LibView.currentRoundNumber();
    }

    /**
     * @notice Get current period number
     * @return periodNum Current period number
     */
    function currentPeriodNumber() external view returns (uint16 periodNum) {
        return LibView.currentPeriodNumber();
    }

    /**
     * @notice Get timelock delay
     * @return delay Timelock delay in seconds
     */
    function timelockDelay() external view returns (uint64 delay) {
        return LibTimelock.delay();
    }

    /**
     * @notice Get paused timestamp
     * @dev Used to calculate emergency withdrawal availability (pausedAt + 90 days)
     * @return timestamp Paused timestamp, 0 means not paused
     */
    function pausedAt() external view returns (uint64 timestamp) {
        return LibPausable.pausedAt();
    }

    /**
     * @notice Get pending developer address
     * @return addr Pending address, address(0) means no pending confirmation
     */
    function pendingDeveloper() external view returns (address addr) {
        return LibOwnership.pendingDeveloper();
    }

    /**
     * @notice Get current developer address
     * @return addr Developer address
     */
    function developer() external view returns (address addr) {
        return LibOwnership.developer();
    }

    // ==================== Vault Solvency Queries ====================

    /**
     * @notice Get vault solvency
     * @dev Used to verify GameVault funds are only used for the game, operations funds are in separate OperationsVault
     * @return gameVaultBalance GameVault actual balance
     * @return playerFundsTotal Total player funds (fundraising pool + construction pool + grand prize pool + period reward pool)
     * @return operationsVaultBalance OperationsVault balance
     * @return isSolvent Whether the vault is solvent
     */
    function getVaultSolvency()
        external
        view
        returns (
            uint256 gameVaultBalance,
            uint256 playerFundsTotal,
            uint256 operationsVaultBalance,
            bool isSolvent
        )
    {
        return LibView.getVaultSolvency();
    }

    /**
     * @notice Get OperationsVault address
     * @return vault OperationsVault address, address(0) means not set
     */
    function operationsVault() external view returns (address vault) {
        return LibView.operationsVault();
    }
}
