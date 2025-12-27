// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibFundraising} from "../libraries/LibFundraising.sol";

/**
 * @title FundraisingFacet
 * @author Eren
 * @notice Facet for fundraising operations
 * @dev Facet only routes calls, all logic is in the Library
 */
contract FundraisingFacet is Modifiers {
    /**
     * @notice Funds shares for the caller
     * @param amount The amount of shares to fund
     */
    function fundShares(uint64 amount) external nonReentrant whenNotPaused {
        LibFundraising.fundShares(amount);
    }

    /**
     * @notice Refunds shares for the caller
     * @param amount The amount of shares to refund
     */
    function refundShares(uint64 amount) external nonReentrant whenNotPaused {
        LibFundraising.refundShares(amount);
    }
}
