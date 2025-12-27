// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/**
 * @title IDiamondEvents
 * @notice Unified declaration library for game public events (interface-style, for import)
 * @author Eren
 */
interface IDiamondEvents {
    // =========================================================================
    // LibActivityTracker Events
    // =========================================================================

    // =========================================================================
    // LibAdmin Events
    // =========================================================================
    /// @notice Emergency withdrawal executed
    /// @param token Fundraising pool token
    /// @param to Withdrawal address
    /// @param amount Withdrawal amount
    event EmergencyWithdrawal(
        address indexed token,
        address indexed to,
        uint256 indexed amount
    );
    /// @notice Game paused
    /// @param account Pausing address
    event Paused(address indexed account);
    /// @notice Game unpaused
    /// @param account Unpausing address
    event Unpaused(address indexed account);
    /// @notice Role granted
    /// @param role Role identifier
    /// @param account Account address
    /// @param sender Grantor address
    event RoleGranted(
        bytes32 indexed role,
        address indexed account,
        address indexed sender
    );
    /// @notice Role revoked
    /// @param role Role identifier
    /// @param account Account address
    /// @param sender Revoker address
    event RoleRevoked(
        bytes32 indexed role,
        address indexed account,
        address indexed sender
    );
    /// @notice Developer change proposed
    /// @param proposer Proposer address
    /// @param pendingDeveloper Pending developer address
    event DeveloperProposed(
        address indexed proposer,
        address indexed pendingDeveloper
    );
    /// @notice Developer changed
    /// @param oldDeveloper Old developer address
    /// @param newDeveloper New developer address
    event DeveloperChanged(
        address indexed oldDeveloper,
        address indexed newDeveloper
    );
    /// @notice Fundraising configuration updated
    /// @param fundraisingUsersThreshold New fundraising users threshold
    /// @param fundraisingAmountThreshold New fundraising amount threshold
    event FundraisingConfigUpdated(
        uint32 indexed fundraisingUsersThreshold,
        uint256 fundraisingAmountThreshold
    );
    /// @notice Round end configuration updated
    /// @param minCallInterval New minimum call interval
    /// @param requiredCalls New required calls count
    event RoundEndConfigUpdated(
        uint64 indexed minCallInterval,
        uint8 indexed requiredCalls
    );
    /// @notice Time configuration updated
    /// @param actionTimeExtension New action time extension
    /// @param minRoundDuration New minimum round duration
    /// @param maxCountdownDuration New maximum countdown duration
    /// @param timeCycleDuration New time cycle duration
    event TimeConfigUpdated(
        uint64 actionTimeExtension,
        uint64 minRoundDuration,
        uint64 maxCountdownDuration,
        uint64 timeCycleDuration
    );
    /// @notice MemeToken configuration updated
    /// @param token New meme token address
    /// @param price New buyback price (1e18 = 1:1)
    event MemeTokenConfigUpdated(address indexed token, uint256 indexed price);

    /// @notice MemeToken address updated
    /// @param token New meme token address
    event MemeTokenUpdated(address indexed token);

    /// @notice Meme buyback configuration updated
    /// @param price Buyback price (1e18 = 1:1)
    /// @param limit Buyback quantity limit
    event BuybackConfigUpdated(uint256 indexed price, uint256 limit);

    /// @notice Meme buyback limit updated
    /// @param limit New buyback quantity limit
    event MemeBuybackLimitUpdated(uint256 limit);

    /// @notice Operations pool withdrawal
    /// @param token Token address
    /// @param to Recipient address
    /// @param amount Withdrawal amount
    event OperationsPoolWithdrawn(
        address indexed token,
        address indexed to,
        uint256 indexed amount
    );

    // =========================================================================
    // LibCandyTap Events
    // =========================================================================
    /// @notice Candy Tap
    /// @param player Player who performed Candy Tap
    /// @param roundNumber Current round number
    /// @param periodNumber Current period number
    event CandyTapped(
        address indexed player,
        uint16 roundNumber,
        uint16 periodNumber
    );
    /// @notice Candy Tap free box granted
    /// @param player Player who performed Candy Tap
    /// @param amount Number of free boxes from Candy Tap
    /// @param isTop1 Whether the player is Top 1
    /// @param roundNumber Current round number
    /// @param periodNumber Current period number
    event CandyTapFreeBoxGranted(
        address indexed player,
        uint64 indexed amount,
        bool indexed isTop1,
        uint16 roundNumber,
        uint16 periodNumber
    );

    // =========================================================================
    // LibDistribution Events
    // =========================================================================
    /// @notice Funds distributed
    /// @param actor Executor of the distribution
    /// @param roundNumber Round number for the distribution
    /// @param constructionRewards Construction rewards
    /// @param grandPrizeRewards Grand prize rewards
    /// @param periodRewards Period rewards
    /// @param operationsRewards Operations rewards
    event FundsDistributed(
        address indexed actor,
        uint16 indexed roundNumber,
        uint256 constructionRewards,
        uint256 grandPrizeRewards,
        uint256 periodRewards,
        uint256 operationsRewards
    );

    // =========================================================================
    // LibExit Events
    // =========================================================================
    /// @notice Game exited
    /// @param player Player who exited the game
    /// @param sharesAmount Number of shares exited
    /// @param rewards Rewards from exiting
    /// @param roundNumber Current round number
    event GameExited(
        address indexed player,
        uint64 indexed sharesAmount,
        uint256 rewards,
        uint16 roundNumber
    );
    /// @notice Unexited round settled
    /// @param player Player whose unexited round was settled
    /// @param sharesAmount Number of shares settled
    /// @param rewards Rewards from settlement
    /// @param penaltyRewards Penalty rewards from settlement
    event UnexitedRoundSettled(
        address indexed player,
        uint64 indexed sharesAmount,
        uint256 indexed rewards,
        uint256 penaltyRewards
    );

    // =========================================================================
    // LibFundraising Events
    // =========================================================================
    /// @notice Shares funded
    /// @param player Player who funded shares
    /// @param sharesAmount Number of shares funded
    /// @param roundNumber Current round number
    event SharesFunded(
        address indexed player,
        uint64 indexed sharesAmount,
        uint16 roundNumber
    );
    /// @notice Shares refunded
    /// @param player Player who received refund
    /// @param sharesAmount Number of shares refunded
    /// @param roundNumber Current round number
    event SharesRefunded(
        address indexed player,
        uint64 indexed sharesAmount,
        uint16 roundNumber
    );

    // =========================================================================
    // LibKeeperBounty Events
    // =========================================================================
    /// @notice Lifecycle bounty paid
    /// @param executor Executor who received the bounty
    /// @param action Action that triggered the bounty
    /// @param bounty Bounty amount
    event LifecycleBountyPaid(
        address indexed executor,
        bytes32 indexed action,
        uint256 bounty
    );
    /// @notice Lifecycle bounty skipped
    /// @param executor Executor who triggered the action
    /// @param action Action that was executed
    /// @param reason Reason for skipping the bounty
    event LifecycleBountySkipped(
        address indexed executor,
        bytes32 indexed action,
        uint8 reason
    );

    // =========================================================================
    // LibLifecycle Events
    // =========================================================================
    /// @notice Round ended
    /// @param roundNumber Round number that ended
    event RoundEnded(uint16 indexed roundNumber);
    /// @notice Round started
    /// @param roundNumber Round number that started
    event RoundStarted(uint16 indexed roundNumber);
    /// @notice Fundraising pool migrated
    /// @param roundNumber Round number for the migration
    /// @param amount Amount migrated
    event FundraisingPoolMigrated(
        uint16 indexed roundNumber,
        uint256 indexed amount
    );
    /// @notice Round activated
    /// @param roundNumber Round number that was activated
    /// @param startTime Start time of the activated round
    event RoundActivated(uint16 indexed roundNumber, uint64 indexed startTime);

    // =========================================================================
    // LibOperation Events
    // =========================================================================
    /**
     * @notice Emitted when Meme Token is swapped for Payment Token
     * @param actor The address initiating the swap
     * @param paymentTokenAmount The amount of Payment Token received
     * @param memeTokenAmount The amount of Meme Token swapped
     * @param recipient The recipient of the Payment Token
     */
    event MemeTokenBuyback(
        address indexed actor,
        uint256 indexed paymentTokenAmount,
        uint256 indexed memeTokenAmount,
        address recipient
    );

    // =========================================================================
    // LibPeriod Events
    // =========================================================================
    /// @notice Period ended
    /// @param periodNumber Period number that ended
    event PeriodEnded(uint16 indexed periodNumber);
    /// @notice Period started
    /// @param periodNumber Period number that started
    event PeriodStarted(uint16 indexed periodNumber);
    /// @notice Rankings updated
    /// @param actor Address that triggered the update
    /// @param periodNumber Period number for the update
    /// @param roundPurchasedShares Round purchased shares count
    /// @param periodPurchasedShares Period purchased shares count
    event RankingsUpdated(
        address indexed actor,
        uint16 indexed periodNumber,
        uint64 roundPurchasedShares,
        uint64 periodPurchasedShares
    );

    // =========================================================================
    // LibPlayerState Events
    // =========================================================================

    // =========================================================================
    // LibPurchase Events
    // =========================================================================
    /// @notice Shares minted
    /// @param actor Address that minted the shares
    /// @param roundNumber Round number for the minting
    /// @param amount Number of shares minted
    event SharesMinted(
        address indexed actor,
        uint16 indexed roundNumber,
        uint64 amount
    );
    /// @notice Shares purchased
    /// @param player Address that purchased the shares
    /// @param amount Number of shares purchased
    /// @param roundNumber Current round number
    /// @param periodNumber Current period number
    event SharesPurchased(
        address indexed player,
        uint64 amount,
        uint16 roundNumber,
        uint16 periodNumber
    );
    /// @notice Inviter bound
    /// @param player Address that bound an inviter
    /// @param inviter Inviter address that was bound
    /// @param roundNumber Current round number
    event InviterBound(
        address indexed player,
        address indexed inviter,
        uint16 roundNumber
    );
    /// @notice Referral reward paid
    /// @param inviter Inviter address receiving the reward
    /// @param player Player address who triggered the reward
    /// @param amount Reward amount
    /// @param roundNumber Current round number
    /// @param periodNumber Current period number
    event ReferralRewardPaid(
        address indexed inviter,
        address indexed player,
        uint256 amount,
        uint16 roundNumber,
        uint16 periodNumber
    );

    // =========================================================================
    // LibReinvest Events
    // =========================================================================
    /// @notice Auto reinvest setting configured
    /// @param player Address that configured auto reinvest
    /// @param isAutoReinvesting Auto reinvest enabled status
    /// @param roundNumber Current round number
    event AutoReinvestSet(
        address indexed player,
        bool isAutoReinvesting,
        uint16 roundNumber
    );
    /// @notice Earnings reinvested
    /// @param player Address that reinvested earnings
    /// @param sharesAmount Number of shares from reinvestment
    /// @param roundNumber Current round number
    /// @param periodNumber Current period number
    event EarningsReinvested(
        address indexed player,
        uint64 sharesAmount,
        uint16 roundNumber,
        uint16 periodNumber
    );
    /// @notice Auto reinvest bounty paid
    /// @param executor Executor who received the bounty
    /// @param bounty Bounty amount
    /// @param successCount Number of successful reinvestments
    event AutoReinvestBountyPaid(
        address indexed executor,
        uint256 bounty,
        uint256 successCount
    );
    /// @notice Auto reinvest bounty skipped
    /// @param executor Executor who triggered the action
    /// @param reason Reason for skipping the bounty
    /// @param successCount Number of successful reinvestments
    /// @param bounty Bounty amount that was skipped
    event AutoReinvestBountySkipped(
        address indexed executor,
        uint8 reason,
        uint256 successCount,
        uint256 bounty
    );

    // =========================================================================
    // LibReward Events
    // =========================================================================
    /// @notice Round grand prize distributed
    /// @param roundNumber Round number for the distribution
    /// @param recipient Recipient of the grand prize
    /// @param gross Gross amount distributed
    /// @param net Net amount after fees
    /// @param devFee Developer fee deducted
    event RoundGrandPrizeDistributed(
        uint16 indexed roundNumber,
        address indexed recipient,
        uint256 gross,
        uint256 net,
        uint256 devFee
    );
    /// @notice Period top rewards distributed
    /// @param periodNumber Period number for the distribution
    /// @param recipient Recipient of the top rewards
    /// @param gross Gross amount distributed
    /// @param net Net amount after fees
    /// @param devFee Developer fee deducted
    event PeriodTopRewardsDistributed(
        uint16 indexed periodNumber,
        address indexed recipient,
        uint256 gross,
        uint256 net,
        uint256 devFee
    );
    /// @notice Round top rewards distributed
    /// @param periodNumber Period number for the distribution
    /// @param recipient Recipient of the top rewards
    /// @param gross Gross amount distributed
    /// @param net Net amount after fees
    /// @param devFee Developer fee deducted
    event RoundTopRewardsDistributed(
        uint16 indexed periodNumber,
        address indexed recipient,
        uint256 gross,
        uint256 net,
        uint256 devFee
    );
    /// @notice Reward bounty paid
    /// @param executor Executor who received the bounty
    /// @param action Action that triggered the bounty
    /// @param bounty Bounty amount
    event RewardBountyPaid(
        address indexed executor,
        bytes32 indexed action,
        uint256 bounty
    );
    /// @notice Reward bounty skipped
    /// @param executor Executor who triggered the action
    /// @param action Action that was executed
    /// @param reason Reason for skipping the bounty
    event RewardBountySkipped(
        address indexed executor,
        bytes32 indexed action,
        uint8 reason
    );

    // =========================================================================
    // LibRound Events
    // =========================================================================

    // =========================================================================
    // LibTimelock Events
    // =========================================================================
    /// @notice Admin action scheduled
    /// @param actionHash Hash of the admin action
    /// @param executeAfter Timestamp after which the action can be executed
    event AdminActionScheduled(
        bytes32 indexed actionHash,
        uint256 indexed executeAfter
    );
    /// @notice Admin action executed
    /// @param actionHash Hash of the admin action
    event AdminActionExecuted(bytes32 indexed actionHash);
    /// @notice Admin action cancelled
    /// @param actionHash Hash of the admin action
    event AdminActionCancelled(bytes32 indexed actionHash);

    // =========================================================================
    // LibView Events
    // =========================================================================
}
