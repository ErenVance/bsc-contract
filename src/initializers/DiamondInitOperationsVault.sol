// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";
import {LibErrors} from "../libraries/LibErrors.sol";

/**
 * @title DiamondInitOperationsVault
 * @notice Initializer contract for setting the OperationsVault address
 * @dev Called during DiamondCut to initialize operationsVault in AppStorage
 *      Used for upgrading existing deployments that don't have operationsVault
 * @author Eren
 */
contract DiamondInitOperationsVault {
    /**
     * @notice Initialize the operationsVault address
     * @param _operationsVault The address of the OperationsVault contract
     */
    function init(address _operationsVault) external {
        if (_operationsVault == address(0)) revert LibErrors.INVALID_ADDRESS();

        AppStorage storage s = LibAppStorage.diamondStorage();
        s.operationsVault = _operationsVault;
    }
}
