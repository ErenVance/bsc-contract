// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/**
 * @title LibGameStructs
 * @notice Core game data structure definitions
 * @dev Contains only struct definitions, no business logic; amounts use uint256, shares and counts use uint64 to save storage
 * @author Eren
 */
library LibGameStructs {
    /**
     * @notice Reward split result
     * @dev Encapsulates allocation across reward categories
     */
    struct Reward {
        uint256 constructionRewards;
        uint256 grandPrizeRewards;
        uint256 periodRewards;
        uint256 operationsRewards;
    }

    // [Modified] Updated Funding status comments
    enum RoundStatus {
        Funding, // 0: Fundraising (initial state for all rounds)
        Active, // 1: Active (in progress)
        Ended // 2: Ended (waiting for prize distribution/rollover)
    }

    /// ============================================================================
    /// Round info struct
    /// ============================================================================

    /**
     * @notice Round info
     * @dev
     */
    struct RoundInfo {
        RoundStatus status;
        bool isPrizePaid;
        uint16 roundNumber;
        uint64 startTime;
        uint64 endTime;
        uint64 totalShares;
        uint32 fundingUserCount;
        uint256 fundraisingPoolBalance;
        uint256 constructionPoolBalance;
        uint256 grandPrizePoolBalance;
        uint256 earningsPerShare;
        uint256 epsRemainder;
        uint256 roundGrandTop1Gross;
        uint256 roundGrandOthersGross;
        uint8 roundEndCallCount;
        uint64 lastRoundEndCallTimestamp;
        address[10] lastActiveParticipants;
    }

    /// ============================================================================
    /// Period info struct (aligned with game implementation)
    /// ============================================================================

    /**
     * @notice Period info
     * @dev Top rankings, two Top prize pools, and distribution statistics
     */
    struct PeriodInfo {
        bool isPrizePaid;
        uint16 periodNumber;
        uint64 startTime;
        uint64 endTime;
        uint256 periodRewardsPoolBalance;
        uint256 periodTop1Gross;
        uint256 periodTop2Gross;
        uint256 periodRemainderGross;
        uint256 roundTop1Gross;
        uint256 roundTop2Gross;
        uint256 roundRemainderGross;
        TopPlayer[10] roundTopPlayers;
        TopPlayer[10] periodTopPlayers;
    }

    /// ============================================================================
    /// Auxiliary structures
    /// ============================================================================

    /** @notice Leaderboard element: address + accumulated purchases */
    struct TopPlayer {
        address player;
        uint64 purchasedShares;
    }

    /// ============================================================================
    /// Player info structure - centralizes all per-player data
    /// ============================================================================

    /**
     * @notice Player info
     * @dev To reduce storage slot usage, fields are reordered by bit width:
     *      - First two uint256 (each occupies one slot)
     *      - Then 3 uint64 + 2 uint16 + 1 bool packed into the same slot
     */
    struct PlayerInfo {
        // EPS baseline at start of round (AT)
        uint256 earningsPerShare;
        // accumulated earnings in this round (AT)
        uint256 accumulatedEarnings;
        // current round number joined
        uint16 roundNumber;
        // current period number joined
        uint16 periodNumber;
        // total shares currently held
        uint64 shares;
        // accumulated purchases in this period
        uint64 periodPurchasedShares;
        // accumulated purchases in this round
        uint64 roundPurchasedShares;
        // whether auto-reinvest is enabled
        bool isAutoReinvesting;
    }
    struct CandyTapRoundInfo {
        uint64 blockNumber;
        uint64 count;
        address winner;
    }

    /// ============================================================================
    /// Configuration Structs - Configuration struct groupings
    /// ============================================================================

    /**
     * @notice Round end process config
     * @dev Parameters for progressRoundEnd process
     */
    struct RoundEndConfig {
        uint64 minCallInterval; // progressRoundEnd minimum call interval (seconds)
        uint8 requiredCalls; // progressRoundEnd required call count
    }

    /**
     * @notice Time-related config
     * @dev Time parameters for rounds and periods
     */
    struct TimeConfig {
        uint64 actionTimeExtension; // Time extension per action (seconds)
        uint64 minRoundDuration; // Minimum round duration (seconds)
        uint64 maxCountdownDuration; // Maximum countdown extension time (seconds)
        uint64 timeCycleDuration; // Time alignment cycle (seconds), used for "midnight" alignment, default 1 day = 86400 seconds, testnet can use 10 minutes = 600 seconds
    }

    /**
     * @notice Token address config
     * @dev Various token addresses used by the game
     */
    struct TokenConfig {
        address paymentToken; // Payment token (e.g., U)
        address memeToken; // Meme token
        address gameVault; // Game vault address
    }

    /**
     * @notice Meme token buyback config
     * @dev Buyback price and quantity limits
     */
    struct MemeBuybackConfig {
        uint256 memeBuybackPrice; // Buyback price (1e18 = 1:1, 1e12 = 1M:1 payment token)
        uint256 memeBuybackLimit; // Buyback quantity limit (meme token amount, 0 means unlimited)
    }

    /**
     * @notice Fee config
     * @dev Various fee ratios (basis points)
     */
    struct FeeConfig {
        uint16 developerFeeBasisPoints; // Developer fee ratio
        uint16 referralFeeBasisPoints; // Referrer fee ratio
    }

    /**
     * @notice Reward pool allocation config
     * @dev Revenue distribution ratios to various reward pools (basis points)
     */
    struct RewardPoolConfig {
        uint16 constructionPoolBasisPoints; // Construction pool ratio
        uint16 grandPrizesPoolBasisPoints; // Grand prize pool ratio
        uint16 periodPoolBasisPoints; // Period rewards pool ratio
        uint16 operationsPoolBasisPoints; // Operations pool ratio
    }

    /**
     * @notice Period reward split config
     * @dev Internal distribution ratios for period rewards (basis points)
     */
    struct PeriodRewardSplitConfig {
        uint16 periodTopSplitBasisPoints; // Period top rewards ratio of total period rewards
        uint16 periodTop1BasisPoints; // Period 1st place ratio of period top rewards
        uint16 periodTop2BasisPoints; // Period 2nd place ratio of period top rewards
    }

    /**
     * @notice Round reward split config
     * @dev Internal distribution ratios for round rewards (basis points)
     */
    struct RoundRewardSplitConfig {
        uint16 roundTopSplitBasisPoints; // Round top rewards ratio of total round rewards
        uint16 roundTop1BasisPoints; // Round 1st place ratio of round top rewards
        uint16 roundTop2BasisPoints; // Round 2nd place ratio of round top rewards
    }

    /**
     * @notice Grand prize split config
     * @dev Distribution ratios for grand prize pool (basis points)
     */
    struct GrandPrizeSplitConfig {
        uint16 grandTop1BasisPoints; // Grand prize 1st place ratio
        uint16 grandOthersSingleBasisPoints; // Grand prize others single ratio
    }

    /**
     * @notice Exit rollover config
     * @dev Handling of unclaimed earnings when player exits
     */
    struct ExitRolloverConfig {
        uint16 rolloverToGrandPrizeBasisPoints; // Ratio of unexited player earnings rolled over to grand prize pool
    }

    /**
     * @notice Keeper bounty config
     * @dev Reward amounts for various keeper operations
     */
    struct BountyConfig {
        uint256 processAutoReinvestBounty; // Process auto-reinvest bounty
        uint256 progressRoundEndBounty; // Progress round end bounty
        uint256 distributeRoundPrizeBounty; // Distribute round prize bounty
        uint256 distributePeriodRewardsBounty; // Distribute period rewards bounty
        uint256 activateRoundBounty; // Activate round bounty
        uint256 startNextRoundBounty; // Start next round bounty
    }

    /**
     * @notice Fundraising config
     * @dev Fundraising conditions required for round activation
     */
    struct FundraisingConfig {
        uint32 fundraisingUsersThreshold; // Minimum fundraising user count
        uint256 fundraisingAmountThreshold; // Minimum fundraising amount
    }

    /**
     * @notice Gameplay config
     * @dev Core game parameters
     */
    struct GameplayConfig {
        uint256 pricePerShare; // Price per share
        uint256 candyTapCost; // Candy Tap cost
        uint64 maxSharesPerPurchase; // Max shares per purchase
    }
}
