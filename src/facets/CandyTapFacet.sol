// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibCandyTap} from "../libraries/LibCandyTap.sol";

/**
 * @title CandyTapFacet
 * @notice Candy Tap functionality
 * @author @Eren
 */
contract CandyTapFacet is Modifiers {
    /**
     * @notice Candy Tap
     */
    function candyTap() external nonReentrant whenNotPaused {
        LibCandyTap.candyTap();
    }

    /**
     * @notice Get Candy Tap cost
     * @return candyTapCost Candy Tap cost in wei
     */
    function getCandyTapCostWei() external view returns (uint256) {
        return LibCandyTap.getCandyTapCostWei();
    }
}
