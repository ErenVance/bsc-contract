// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibOperations} from "../libraries/LibOperations.sol";

/**
 * @title OperationsFacet
 * @notice Operations functionality for token swaps
 * @author @Eren
 */
contract OperationsFacet is Modifiers {
    /**
     * @notice Swap Meme Tokens for Payment Tokens
     * @param memeTokenAmount Amount of Meme Tokens to swap
     */
    function swapMemeTokenForPaymentToken(
        uint256 memeTokenAmount
    ) external nonReentrant whenNotPaused {
        LibOperations.swapMemeTokenForPaymentToken(memeTokenAmount);
    }
}
