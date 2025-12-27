// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibPurchase} from "../libraries/LibPurchase.sol";

/**
 * @title PurchaseFacet
 * @notice Facet for purchasing shares
 * @dev Facet only routes calls, all logic is in the Library
 * @author @Eren
 */
contract PurchaseFacet is Modifiers {
    /**
     * @notice Purchase shares
     * @param amount The amount of shares to purchase
     * @param inviter The address of the inviter
     */
    function purchaseShares(
        uint64 amount,
        address inviter
    ) external nonReentrant whenNotPaused {
        LibPurchase.purchaseShares(amount, inviter);
    }
}
