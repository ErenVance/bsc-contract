// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibDistribution} from "./LibDistribution.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibGameUtils} from "../libraries/LibGameUtils.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibErrors} from "./LibErrors.sol";
import {LibOwnership} from "./LibOwnership.sol";

/**
 * @title LibExit
 * @notice Core logic for game exit functionality
 * @dev All business logic is in the Library, events are emitted within the library
 * @author Eren
 */
library LibExit {
    /**
     * @notice Exits game
     */
    function exitGame() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address player = msg.sender;
        uint64 currentTime = LibGameUtils.now64();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameUtils.requireRoundActive(r);

        LibGameStructs.PlayerInfo storage p = s.players[player];
        LibGameUtils.requirePlayerActive(p, rn);

        LibDistribution.settleAndAccumulateEarnings(s, player);

        uint256 totalEarnings = p.accumulatedEarnings;
        if (totalEarnings > 0) {
            uint16 bp = s.developerFeeBasisPoints;
            (uint256 devFee, uint256 net) = LibGameUtils.calcDevFee(
                totalEarnings,
                bp
            );

            // Cache token addresses to save SLOAD
            address gameVault = s.gameVault;
            address paymentToken = s.paymentToken;

            if (net > 0) {
                IGameVault(gameVault).draw(paymentToken, player, net);
            }
            if (devFee > 0) {
                address developer = LibOwnership.developer();
                IGameVault(gameVault).draw(paymentToken, developer, devFee);
            }
            s.totalInterestDistributedGross += totalEarnings;
        }

        uint64 exitedShares = p.shares;
        s.rounds[rn].totalShares -= exitedShares;
        if (totalEarnings > 0) {
            if (s.rounds[rn].constructionPoolBalance < totalEarnings) {
                revert LibErrors.CONSTRUCTION_POOL_INSUFFICIENT();
            }
            s.rounds[rn].constructionPoolBalance -= totalEarnings;
        }
        p.shares -= exitedShares;
        p.accumulatedEarnings = 0;
        p.earningsPerShare = 0;
        p.isAutoReinvesting = false;

        // Extend end time
        uint64 newEndTs = LibGameUtils.computeExtendedEndTime(
            r.endTime,
            currentTime,
            s.actionTimeExtension,
            s.maxCountdownDuration
        );
        r.endTime = newEndTs;

        emit IDiamondEvents.GameExited(player, exitedShares, totalEarnings, rn);
    }

    /**
     * @notice Settles unexited shares
     */
    function settleUnexitedShares() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address player = msg.sender;
        LibGameStructs.PlayerInfo storage p = s.players[player];
        LibGameStructs.RoundInfo memory r = s.rounds[p.roundNumber];
        LibGameUtils.requireRoundEnded(r);

        if (p.shares == 0) revert LibErrors.PLAYER_DONT_NEED_TO_SETTLE();

        LibDistribution.settleAndAccumulateEarnings(
            s,
            player
        );

        (
            uint256 playerRewards,
            uint256 penaltyRewards
        ) = _distributeUnexitedRewards(s, player, p.accumulatedEarnings, p.roundNumber);

        uint64 exitedShares = p.shares;
        if (exitedShares > 0) {
            s.rounds[p.roundNumber].totalShares -= exitedShares;
        }

        p.shares = 0;
        p.accumulatedEarnings = 0;
        p.earningsPerShare = 0;
        p.isAutoReinvesting = false;

        emit IDiamondEvents.UnexitedRoundSettled(
            player,
            exitedShares,
            playerRewards,
            penaltyRewards
        );
    }

    /**
     * @notice Distributes unexited rewards
     * @param s AppStorage reference
     * @param player Player address
     * @param totalEarnings Total earnings
     * @param roundNumber Round number
     * @return playerRewards Player rewards
     * @return penaltyRewards Penalty rewards
     */
    function _distributeUnexitedRewards(
        AppStorage storage s,
        address player,
        uint256 totalEarnings,
        uint16 roundNumber
    ) private returns (uint256 playerRewards, uint256 penaltyRewards) {
        if (totalEarnings == 0) return (0, 0);

        uint256 gross = totalEarnings;
        uint16 rolloverBps = s.rolloverToGrandPrizeBasisPoints;
        uint256 penaltyGross = LibGameUtils.mulBps(gross, rolloverBps);
        uint256 playerBase = gross - penaltyGross;

        uint256 bp = s.developerFeeBasisPoints;
        (uint256 devFee, uint256 netPlayer) = LibGameUtils.calcDevFee(
            playerBase,
            bp
        );

        playerRewards = netPlayer;
        penaltyRewards = penaltyGross;

        // Cache token addresses to save SLOAD
        address gameVault = s.gameVault;
        address paymentToken = s.paymentToken;

        if (netPlayer > 0) {
            IGameVault(gameVault).draw(paymentToken, player, netPlayer);
        }
        if (devFee > 0) {
            address developer = LibOwnership.developer();
            IGameVault(gameVault).draw(paymentToken, developer, devFee);
        }

        if (s.rounds[roundNumber].constructionPoolBalance < gross) {
            revert LibErrors.CONSTRUCTION_POOL_INSUFFICIENT();
        }
        s.rounds[roundNumber].constructionPoolBalance -= gross;
        if (penaltyGross > 0) {
            s.nextRoundInitialGrandPrizePool += penaltyGross;
        }

        if (playerBase > 0) {
            s.totalInterestDistributedGross += playerBase;
        }
    }
}
