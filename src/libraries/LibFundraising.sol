// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "./LibGameStructs.sol";
import {LibGameUtils} from "./LibGameUtils.sol";
import {LibPlayerState} from "./LibPlayerState.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibFundraising
 * @notice Library for fundraising logic
 * @dev Handles funding and refunding shares
 * @author Eren
 */
library LibFundraising {
    using SafeERC20 for IERC20;

    /**
     * @notice Funds shares for a player
     * @param amount The amount of shares to fund
     */
    function fundShares(uint64 amount) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address actor = msg.sender;
        if (amount == 0) revert LibErrors.FUNDS_ZERO();
        if (amount > s.maxSharesPerPurchase)
            revert LibErrors.FUNDS_CAP_EXCEEDED();

        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameUtils.requireRoundFunding(r);

        LibGameStructs.PlayerInfo storage playerInfo = s.players[actor];
        LibGameUtils.requirePlayerNotInOldRound(playerInfo, rn);

        if (playerInfo.roundNumber != rn) {
            LibPlayerState.resetPlayerRoundState(s, actor, rn);
        }

        uint256 totalCost = LibGameUtils.computeTotalCost(amount, s.pricePerShare);

        // Transfer logic: move funds from caller to GameVault
        IERC20(s.paymentToken).safeTransferFrom(
            actor,
            s.gameVault,
            totalCost
        );

        r.fundraisingPoolBalance += totalCost;
        r.totalShares += amount;

        if (playerInfo.shares == 0) {
            ++r.fundingUserCount;
        }

        s.totalSoldShares += amount;
        playerInfo.shares += amount;

        emit IDiamondEvents.SharesFunded(actor, amount, rn);
    }

    /**
     * @notice Refunds shares for a player
     * @param amount The amount of shares to refund
     */
    function refundShares(uint64 amount) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        address actor = msg.sender;
        if (amount == 0) revert LibErrors.FUNDS_ZERO();
        uint16 rn = s.roundNumber;
        LibGameStructs.RoundInfo storage r = s.rounds[rn];
        LibGameUtils.requireRoundFunding(r);

        LibGameStructs.PlayerInfo storage p = s.players[actor];
        LibGameUtils.requirePlayerInCurrentRound(p, rn);

        if (amount > p.shares) revert LibErrors.FUNDS_REFUND_EXCEEDS_SHARES();

        uint256 refundAmount = LibGameUtils.computeTotalCost(
            amount,
            s.pricePerShare
        );
        if (r.fundraisingPoolBalance < refundAmount)
            revert LibErrors.FUNDS_REFUND_POOL_INSUFFICIENT();

        r.fundraisingPoolBalance -= refundAmount;
        r.totalShares -= amount;

        if (p.shares - amount == 0 && p.shares > 0) {
            --r.fundingUserCount;
        }

        s.totalSoldShares -= amount;
        p.shares -= amount;

        IGameVault(s.gameVault).draw(s.paymentToken, actor, refundAmount);
        emit IDiamondEvents.SharesRefunded(actor, amount, rn);
    }
}
