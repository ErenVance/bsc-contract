// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Modifiers} from "./Modifiers.sol";
import {LibExit} from "../libraries/LibExit.sol";

/**
 * @title ExitFacet
 * @notice Exit game functionality
 * @dev Facet only routes calls, all logic is in the Library
 * @author Eren
 */
contract ExitFacet is Modifiers {
    /**
     * @notice Exit game
     */
    function exitGame() external nonReentrant whenNotPaused {
        LibExit.exitGame();
    }

    /**
     * @notice Settle unexited shares
     */
    function settleUnexitedShares() external nonReentrant whenNotPaused {
        LibExit.settleUnexitedShares();
    }
}
