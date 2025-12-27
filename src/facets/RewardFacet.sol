// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibReward} from "../libraries/LibReward.sol";

/**
 * @title RewardFacet
 * @notice Reward distribution functionality
 * @dev Facet only validates parameters and routes calls, events are defined in GameEvents
 * @author Eren
 */
contract RewardFacet is Modifiers {
    /**
     * @notice Distribute round prize
     * @param roundNumber Round number
     */
    function distributeRoundPrize(
        uint16 roundNumber
    ) external nonReentrant whenNotPaused {
        LibReward.distributeRoundPrize(roundNumber);
    }

    /**
     * @notice Distribute period rewards
     * @param periodNumber Period number
     */
    function distributePeriodRewards(
        uint16 periodNumber
    ) external nonReentrant whenNotPaused {
        LibReward.distributePeriodRewards(periodNumber);
    }
}
