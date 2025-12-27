// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibReinvest} from "../libraries/LibReinvest.sol";

/**
 * @title ReinvestFacet
 * @notice Reinvestment functionality
 * @dev Facet only routes calls, all logic is in the Library
 * @author @Eren
 */
contract ReinvestFacet is Modifiers {
    /**
     * @notice Reinvest earnings
     */
    function reinvestEarnings() external nonReentrant whenNotPaused {
        LibReinvest.reinvestEarnings();
    }

    /**
     * @notice Auto reinvest (Keeper only)
     * @param users List of user addresses
     * @dev Retains onlyEOA restriction as this is a Keeper function
     */
    function processAutoReinvest(
        address[] calldata users
    ) external nonReentrant whenNotPaused onlyEOA {
        LibReinvest.processAutoReinvest(users);
    }

    /**
     * @notice Set auto reinvest status
     * @param isAutoReinvesting Whether to enable auto reinvesting
     */
    function setAutoReinvest(bool isAutoReinvesting) external nonReentrant whenNotPaused {
        LibReinvest.setAutoReinvest(isAutoReinvesting);
    }
}
