// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IGameVault} from "../vaults/interfaces/IGameVault.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibOperations
 * @notice Library for operations logic (swaps)
 * @dev Handles swapping meme tokens for payment tokens
 * @author Eren
 */
library LibOperations {
    using SafeERC20 for IERC20;

    /**
     * @notice Swaps Meme Token for Payment Token
     * @dev When operationsVault is set, draws from OperationsVault.
     *      When operationsVault is not set, falls back to legacy logic drawing from GameVault.
     * @param memeTokenAmount The amount of Meme Token to swap
     */
    function swapMemeTokenForPaymentToken(uint256 memeTokenAmount) internal {
        if (memeTokenAmount == 0) revert LibErrors.ZERO_AMOUNT();

        AppStorage storage s = LibAppStorage.diamondStorage();

        address paymentToken = s.paymentToken;
        address memeToken = s.memeToken;
        if (memeToken == address(0)) revert LibErrors.MEME_TOKEN_NOT_SET();

        uint256 price = s.memeBuybackPrice;
        if (price == 0) revert LibErrors.ZERO_RATE();

        // Check buyback limit if set
        uint256 limit = s.memeBuybackLimit;
        if (limit > 0 && memeTokenAmount > limit) {
            revert LibErrors.EXCEEDS_BUYBACK_LIMIT();
        }

        // Decrease buyback limit after successful check
        if (limit > 0) {
            s.memeBuybackLimit = limit - memeTokenAmount;
        }

        // Calculate payment token amount: memeAmount * price / 1e18
        // price = 1e18 means 1:1, price = 1e12 means 1M:1
        uint256 paymentTokenAmount = (memeTokenAmount * price) / 1e18;

        // Transfer Meme Token from user to OperationsVault
        IERC20(memeToken).safeTransferFrom(
            msg.sender,
            s.operationsVault,
            memeTokenAmount
        );

        // New logic: must pay from OperationsVault
        // Check OperationsVault balance
        uint256 vaultBalance = IGameVault(s.operationsVault).getBalance(
            paymentToken
        );
        if (paymentTokenAmount > vaultBalance)
            revert LibErrors.EXCEEDS_OPERATIONS_VAULT();

        // Transfer Payment Token from OperationsVault to User
        IGameVault(s.operationsVault).draw(
            paymentToken,
            msg.sender,
            paymentTokenAmount
        );

        emit IDiamondEvents.MemeTokenBuyback(
            msg.sender,
            paymentTokenAmount,
            memeTokenAmount,
            msg.sender
        );
    }
}
