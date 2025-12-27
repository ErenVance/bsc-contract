// SPDX-License-Identifier: MIT
// AppStorage.sol
pragma solidity ^0.8.27;

import {LibGameStructs} from "../libraries/LibGameStructs.sol";

struct AppStorage {
    // ============================================================
    // NOTE: The following fields have been migrated to separate Diamond Storage:
    // - LibAccessControl (roles)
    // - LibPausable (_paused, pausedAt)
    // - LibOwnership (developer, pendingDeveloper)
    // - LibTimelock (timelockDelay, pendingAdminActions)
    // - Modifiers.nonReentrant (Solady-style inline assembly)
    // ============================================================
    // 1. Configuration: Tokens & Vaults
    // ============================================================
    address paymentToken;
    address memeToken;
    address gameVault;
    address operationsVault;
    // ============================================================
    // 3. Configuration: Fees & Limits
    // ============================================================
    uint16 developerFeeBasisPoints;
    uint16 referralFeeBasisPoints;
    // Meme Buyback
    uint256 memeBuybackPrice; // Buyback price (1e18 = 1:1, 1e12 = 1M:1)
    uint256 memeBuybackLimit;
    // ============================================================
    // 4. Configuration: Gameplay
    // ============================================================
    uint256 pricePerShare;
    uint256 candyTapCost;
    uint64 maxSharesPerPurchase;
    // Fundraising
    uint32 fundraisingUsersThreshold;
    uint256 fundraisingAmountThreshold;
    // ============================================================
    // 5. Configuration: Time & Round Control
    // ============================================================
    uint64 timeCycleDuration;
    uint64 minRoundDuration;
    uint64 maxCountdownDuration;
    uint64 actionTimeExtension;
    // Round End
    uint64 minCallInterval;
    uint8 requiredCalls;
    // ============================================================
    // 6. Configuration: Pools & Distribution
    // ============================================================
    // Pool Allocations (Inflows)
    uint16 constructionPoolBasisPoints;
    uint16 grandPrizesPoolBasisPoints;
    uint16 periodPoolBasisPoints;
    uint16 operationsPoolBasisPoints;
    // Period Reward Split
    uint16 periodTopSplitBasisPoints;
    uint16 periodTop1BasisPoints;
    uint16 periodTop2BasisPoints;
    // Round Reward Split
    uint16 roundTopSplitBasisPoints;
    uint16 roundTop1BasisPoints;
    uint16 roundTop2BasisPoints;
    // Grand Prize Split
    uint16 grandTop1BasisPoints;
    uint16 grandOthersSingleBasisPoints;
    // Rollover
    uint16 rolloverToGrandPrizeBasisPoints;
    // ============================================================
    // 7. Configuration: Bounties
    // ============================================================
    uint256 processAutoReinvestBounty;
    uint256 progressRoundEndBounty;
    uint256 distributeRoundPrizeBounty;
    uint256 distributePeriodRewardsBounty;
    uint256 activateRoundBounty;
    uint256 startNextRoundBounty;
    // ============================================================
    // 8. Game State (Dynamic)
    // ============================================================
    uint16 roundNumber;
    uint16 periodNumber;
    uint256 nextRoundInitialGrandPrizePool;
    // Global Stats
    uint256 totalSoldShares;
    uint256 totalInterestDistributedGross;
    uint256 totalGrandPrizeGross;
    uint256 totalPeriodRewardsGross;
    uint256 totalOperationsFundsGross;
    uint256 totalPeriodTopRewardsDistributedGross;
    uint256 totalRoundTopRewardsDistributedGross;
    // Candy Tap State
    uint64 candyTapBlockNumber;
    uint64 candyTapCount;
    address candyTapWinner;
    // ============================================================
    // 9. Mappings
    // ============================================================
    mapping(address => LibGameStructs.PlayerInfo) players;
    mapping(uint16 => LibGameStructs.RoundInfo) rounds;
    mapping(uint16 => LibGameStructs.PeriodInfo) periods;
    mapping(address => address) inviters;
}

/**
 * @title LibAppStorage
 * @notice Diamond Storage library
 * @dev Uses standard Diamond Storage pattern, locating storage slots based on keccak256 hash
 * @author Eren
 */
library LibAppStorage {
    /**
     * @notice Get Diamond Storage
     * @dev Uses standard Diamond Storage pattern
     * @return ds Diamond storage
     */
    function diamondStorage() internal pure returns (AppStorage storage ds) {
        bytes32 slot = keccak256("diamond.standard.app.storage");
        // solhint-disable-next-line no-inline-assembly
        assembly {
            ds.slot := slot
        }
    }
}
