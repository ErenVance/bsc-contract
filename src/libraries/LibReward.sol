// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "./LibGameStructs.sol";
import {LibGameUtils} from "./LibGameUtils.sol";
import {LibGameConstants} from "./LibGameConstants.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {LibKeeperBounty} from "./LibKeeperBounty.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibOwnership} from "./LibOwnership.sol";

/**
 * @title LibReward
 * @notice Library for reward distribution logic
 * @dev Handles distribution of round and period prizes
 * @author Eren
 */
library LibReward {
    /**
     * @notice Distributes the grand prize for a round
     * @param roundNumber The round number to distribute the prize for
     */
    function distributeRoundPrize(uint16 roundNumber) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.RoundInfo storage r = s.rounds[roundNumber];
        LibGameUtils.requireRoundNoPrizePaid(r);

        uint256 grandPrizeRewards = r.grandPrizePoolBalance;
        // Cache config values to save SLOAD
        uint16 grandTop1Bps = s.grandTop1BasisPoints;
        uint16 grandOthersBps = s.grandOthersSingleBasisPoints;

        uint256 top1Prize = LibGameUtils.mulBps(grandPrizeRewards, grandTop1Bps);
        uint256 othersPrizeEach = LibGameUtils.mulBps(grandPrizeRewards, grandOthersBps);

        // Handle Dust
        uint256 allocated = top1Prize + (othersPrizeEach * 9);
        if (grandPrizeRewards > allocated) {
            s.nextRoundInitialGrandPrizePool += (grandPrizeRewards - allocated);
        }

        // Distribute to recipients
        (
            uint256 totalDevFee,
            uint256 zeroAddressPrize
        ) = _distributeToRecipients(
                s,
                roundNumber,
                r.lastActiveParticipants,
                top1Prize,
                othersPrizeEach
            );

        if (zeroAddressPrize > 0) {
            s.nextRoundInitialGrandPrizePool += zeroAddressPrize;
        }

        if (grandPrizeRewards > 0) {
            r.grandPrizePoolBalance -= grandPrizeRewards;
        }

        // Cache token addresses to save SLOAD
        if (totalDevFee > 0) {
            address gameVault = s.gameVault;
            address paymentToken = s.paymentToken;
            address developer = LibOwnership.developer();
            IGameVault(gameVault).draw(paymentToken, developer, totalDevFee);
        }

        r.isPrizePaid = true;
        r.roundGrandTop1Gross = top1Prize;
        r.roundGrandOthersGross = othersPrizeEach;

        _payRoundPrizeBounty(s);
    }

    /**
     * @notice Distributes period and round rewards
     * @param periodNumber The period number to distribute rewards for
     */
    function distributePeriodRewards(uint16 periodNumber) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        LibGameStructs.PeriodInfo storage p = s.periods[periodNumber];
        LibGameUtils.requirePeriodNoPrizePaid(p, LibGameUtils.now64());

        uint256 total = p.periodRewardsPoolBalance;
        (
            uint256 periodGroup,
            uint256 roundGroup,
            uint256[6] memory rewards
        ) = _computePeriodRewardsSplits(s, total);

        // Snapshot
        p.periodTop1Gross = rewards[0];
        p.periodTop2Gross = rewards[1];
        p.periodRemainderGross = rewards[2];
        p.roundTop1Gross = rewards[3];
        p.roundTop2Gross = rewards[4];
        p.roundRemainderGross = rewards[5];

        address[6] memory recipients = [
            p.periodTopPlayers[0].player,
            p.periodTopPlayers[1].player,
            p.periodTopPlayers[2].player,
            p.roundTopPlayers[0].player,
            p.roundTopPlayers[1].player,
            p.roundTopPlayers[2].player
        ];

        uint256 totalDevFee = 0;
        uint256 zeroAddressPrize = 0;

        for (uint256 i = 0; i < 6; ) {
            uint256 amount = rewards[i];
            address recipient = recipients[i];
            bool isPeriod = i < 3;

            (uint256 fee, uint256 zeroPrize) = _distributePeriodRewardSingle(
                s,
                periodNumber,
                recipient,
                amount,
                isPeriod
            );
            totalDevFee += fee;
            zeroAddressPrize += zeroPrize;
            unchecked { ++i; }
        }

        if (zeroAddressPrize > 0) {
            s.nextRoundInitialGrandPrizePool += zeroAddressPrize;
        }

        if (total > 0) {
            p.periodRewardsPoolBalance -= total;
        }

        // Cache token addresses to save SLOAD
        if (totalDevFee > 0) {
            address gameVault = s.gameVault;
            address paymentToken = s.paymentToken;
            address developer = LibOwnership.developer();
            IGameVault(gameVault).draw(paymentToken, developer, totalDevFee);
        }

        if (periodGroup > 0)
            s.totalPeriodTopRewardsDistributedGross += periodGroup;
        if (roundGroup > 0)
            s.totalRoundTopRewardsDistributedGross += roundGroup;

        p.isPrizePaid = true;

        _payPeriodRewardsBounty(s);
    }

    /**
     * @notice Computes the split of period rewards
     * @param s The AppStorage struct
     * @param total The total amount to distribute
     * @return periodGroup The amount for period top players
     * @return roundGroup The amount for round top players
     * @return rewards The individual reward amounts
     */
    function _computePeriodRewardsSplits(
        AppStorage storage s,
        uint256 total
    )
        private
        view
        returns (
            uint256 periodGroup,
            uint256 roundGroup,
            uint256[6] memory rewards
        )
    {
        // Cache basis points to save SLOAD
        uint16 periodTopSplitBps = s.periodTopSplitBasisPoints;
        uint16 periodTop1Bps = s.periodTop1BasisPoints;
        uint16 periodTop2Bps = s.periodTop2BasisPoints;
        uint16 roundTop1Bps = s.roundTop1BasisPoints;
        uint16 roundTop2Bps = s.roundTop2BasisPoints;

        periodGroup = LibGameUtils.mulBps(total, periodTopSplitBps);
        roundGroup = total - periodGroup;

        uint256 periodTop1 = LibGameUtils.mulBps(periodGroup, periodTop1Bps);
        uint256 periodTop2 = LibGameUtils.mulBps(periodGroup, periodTop2Bps);
        uint256 periodRem = periodGroup - periodTop1 - periodTop2;

        uint256 roundTop1 = LibGameUtils.mulBps(roundGroup, roundTop1Bps);
        uint256 roundTop2 = LibGameUtils.mulBps(roundGroup, roundTop2Bps);
        uint256 roundRem = roundGroup - roundTop1 - roundTop2;

        rewards = [
            periodTop1,
            periodTop2,
            periodRem,
            roundTop1,
            roundTop2,
            roundRem
        ];
    }

    /**
     * @notice Pays the bounty for distributing period rewards
     * @param s The AppStorage struct
     */
    function _payPeriodRewardsBounty(AppStorage storage s) private {
        uint256 bounty = s.distributePeriodRewardsBounty;
        bool success = LibKeeperBounty.payKeeperBounty(msg.sender, bounty);
        if (success) {
            emit IDiamondEvents.RewardBountyPaid(
                msg.sender,
                LibGameConstants.ACTION_PERIOD_PRIZE,
                bounty
            );
        } else {
            emit IDiamondEvents.RewardBountySkipped(
                msg.sender,
                LibGameConstants.ACTION_PERIOD_PRIZE,
                bounty == 0 ? 0 : 1
            );
        }
    }

    /**
     * @notice Distributes prizes to a list of recipients
     * @param s The AppStorage struct
     * @param roundNumber The round number
     * @param recipients The list of recipients
     * @param top1Prize The prize for the top 1 player
     * @param othersPrizeEach The prize for other players
     * @return totalDevFee The total developer fee
     * @return zeroAddressPrize The total prize for zero addresses
     */
    function _distributeToRecipients(
        AppStorage storage s,
        uint16 roundNumber,
        address[10] memory recipients,
        uint256 top1Prize,
        uint256 othersPrizeEach
    ) private returns (uint256 totalDevFee, uint256 zeroAddressPrize) {
        // Use uint8 to decrement from 9 to 0, avoiding int8 overhead
        for (uint8 i = 10; i > 0; ) {
            unchecked { --i; }
            uint256 gross = i == 0 ? top1Prize : othersPrizeEach;
            if (gross == 0) continue;

            address recipient = recipients[i];
            if (recipient == address(0)) {
                zeroAddressPrize += gross;
                emit IDiamondEvents.RoundGrandPrizeDistributed(
                    roundNumber,
                    recipient,
                    gross,
                    0,
                    0
                );
            } else {
                uint256 devFee = _distributeSinglePrize(
                    s,
                    roundNumber,
                    recipient,
                    gross
                );
                totalDevFee += devFee;
            }
        }
    }

    /**
     * @notice Distributes a single prize to a recipient
     * @param s The AppStorage struct
     * @param roundNumber The round number
     * @param recipient The recipient address
     * @param gross The gross prize amount
     * @return devFee The developer fee amount
     */
    function _distributeSinglePrize(
        AppStorage storage s,
        uint16 roundNumber,
        address recipient,
        uint256 gross
    ) private returns (uint256 devFee) {
        uint256 net;
        (devFee, net) = LibGameUtils.calcDevFee(
            gross,
            s.developerFeeBasisPoints
        );
        if (net > 0) {
            IGameVault(s.gameVault).draw(
                s.paymentToken,
                recipient,
                net
            );
        }
        emit IDiamondEvents.RoundGrandPrizeDistributed(
            roundNumber,
            recipient,
            gross,
            net,
            devFee
        );
    }

    /**
     * @notice Pays the bounty for distributing round prize
     * @param s The AppStorage struct
     */
    function _payRoundPrizeBounty(AppStorage storage s) private {
        uint256 bounty = s.distributeRoundPrizeBounty;
        bool success = LibKeeperBounty.payKeeperBounty(msg.sender, bounty);
        if (success) {
            emit IDiamondEvents.RewardBountyPaid(
                msg.sender,
                LibGameConstants.ACTION_ROUND_PRIZE,
                bounty
            );
        } else {
            emit IDiamondEvents.RewardBountySkipped(
                msg.sender,
                LibGameConstants.ACTION_ROUND_PRIZE,
                bounty == 0 ? 0 : 1
            );
        }
    }

    /**
     * @notice Distributes a single period reward
     * @param s The AppStorage struct
     * @param periodNumber The period number
     * @param recipient The recipient address
     * @param amount The reward amount
     * @param isPeriod Whether it is a period reward (true) or round reward (false)
     * @return devFee The developer fee
     * @return zeroAddressPrize The zero address prize amount
     */
    function _distributePeriodRewardSingle(
        AppStorage storage s,
        uint16 periodNumber,
        address recipient,
        uint256 amount,
        bool isPeriod
    ) private returns (uint256 devFee, uint256 zeroAddressPrize) {
        if (amount == 0) return (0, 0);

        if (recipient == address(0)) {
            zeroAddressPrize = amount;
            if (isPeriod)
                emit IDiamondEvents.PeriodTopRewardsDistributed(
                    periodNumber,
                    recipient,
                    amount,
                    0,
                    0
                );
            else
                emit IDiamondEvents.RoundTopRewardsDistributed(
                    periodNumber,
                    recipient,
                    amount,
                    0,
                    0
                );
        } else {
            uint256 net;
            (devFee, net) = LibGameUtils.calcDevFee(
                amount,
                s.developerFeeBasisPoints
            );
            if (net > 0)
                IGameVault(s.gameVault).draw(
                    s.paymentToken,
                    recipient,
                    net
                );

            if (isPeriod)
                emit IDiamondEvents.PeriodTopRewardsDistributed(
                    periodNumber,
                    recipient,
                    amount,
                    net,
                    devFee
                );
            else
                emit IDiamondEvents.RoundTopRewardsDistributed(
                    periodNumber,
                    recipient,
                    amount,
                    net,
                    devFee
                );
        }
    }
}
