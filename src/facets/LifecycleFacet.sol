// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibLifecycle} from "../libraries/LibLifecycle.sol";

/**
 * @title LifecycleFacet
 * @notice Game lifecycle management - public methods callable by anyone
 * @dev Facet only routes calls, all logic is in the Library
 * @author Eren
 */
contract LifecycleFacet is Modifiers {
    /**
     * @notice Activate round (callable by anyone)
     * @dev Anyone can call this method to activate the round after fundraising reaches threshold
     */
    function activateRound() external nonReentrant whenNotPaused {
        LibLifecycle.activateRound();
    }

    /**
     * @notice Progress round end (callable by anyone)
     * @dev After round times out, this method needs to be called multiple times to fully end the round
     */
    function progressRoundEnd() external nonReentrant whenNotPaused {
        LibLifecycle.progressRoundEnd();
    }

    /**
     * @notice Start next round (callable by anyone)
     * @dev Anyone can call this method to start a new round after the current round ends
     */
    function startNextRound() external nonReentrant whenNotPaused {
        LibLifecycle.startNextRound();
    }
}
