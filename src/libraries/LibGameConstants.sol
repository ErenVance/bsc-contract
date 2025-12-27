// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/**
 * @title LibGameConstants
 * @notice Base constants: time units, basis points denominator, fixed limits, etc. (do not change with environment)
 * @dev Pure compile-time constants for contracts and configuration reference
 * @author Eren
 */
library LibGameConstants {
    /// ========================================
    /// Time units
    /// ========================================
    /// @notice Seconds per minute
    uint64 public constant SECONDS_PER_MINUTE = 60;
    /// @notice Seconds per hour
    uint64 public constant SECONDS_PER_HOUR = SECONDS_PER_MINUTE * 60;
    /// @notice Seconds per day
    uint64 public constant SECONDS_PER_DAY = SECONDS_PER_HOUR * 24;

    /// ========================================
    /// Round end configuration (fixed)
    /// ========================================
    /// @notice Maximum end call count
    uint8 public constant MAX_CALL_COUNT = 3; // max calls
    /// @notice Last active participants queue length
    uint8 public constant MAX_LAST_ACTIVE_PARTICIPANTS = 10; // number of participants

    /// ========================================
    /// Basis points
    /// ========================================
    /// @notice Basis points denominator (100% = 10000)
    uint16 public constant BASIS_POINTS_DENOMINATOR = 10000; // 100%

    /// ========================================
    /// Common reasons (bytes32)
    /// ========================================
    /// @notice Roll to grand prize
    bytes32 public constant REASON_ROLL_TO_GRAND = bytes32("ROLL_TO_GRAND");
    /// @notice Grand prize distribution
    bytes32 public constant REASON_GRAND_DISTR = bytes32("GRAND_DISTR");
    /// @notice Period top
    bytes32 public constant REASON_PERIOD_TOP = bytes32("PERIOD_TOP");
    /// @notice Round top
    bytes32 public constant REASON_ROUND_TOP = bytes32("ROUND_TOP");
    /// @notice Operations bounty
    bytes32 public constant REASON_OPERATIONS_BOUNTY =
        bytes32("OPERATIONS_BOUNTY");
    /// @notice Lifecycle bounty
    bytes32 public constant REASON_LIFECYCLE_BOUNTY =
        bytes32("LIFECYCLE_BOUNTY");
    /// @notice Exit
    bytes32 public constant REASON_EXIT = bytes32("EXIT");
    /// @notice Reinvest exit
    bytes32 public constant REASON_REINVEST_EXIT = bytes32("REINVEST_EXIT");
    /// @notice Reinvest
    bytes32 public constant REASON_REINVEST = bytes32("REINVEST");
    /// @notice Settle unexited
    bytes32 public constant REASON_SETTLE_UNEXITED = bytes32("SETTLE_UNEXITED");

    /// ========================================
    /// Action types (bytes32) - for Keeper bounties
    /// ========================================
    /// @notice Activate round
    bytes32 public constant ACTION_ACTIVATE_ROUND = bytes32("ACTIVATE_ROUND");
    /// @notice Progress round end
    bytes32 public constant ACTION_PROGRESS_END = bytes32("PROGRESS_END");
    /// @notice Start next round
    bytes32 public constant ACTION_START_NEXT_ROUND =
        bytes32("START_NEXT_ROUND");
    /// @notice Round prize
    bytes32 public constant ACTION_ROUND_PRIZE = bytes32("ROUND_PRIZE");
    /// @notice Period prize
    bytes32 public constant ACTION_PERIOD_PRIZE = bytes32("PERIOD_PRIZE");

    /// ========================================
    /// Batch limits
    /// ========================================
    /// @notice Maximum number of users processAutoReinvest can handle at once
    /// @dev Limited to 10 to control gas costs and avoid block gas limit
    uint16 public constant MAX_AUTO_REINVEST_BATCH = 10;

    /// ========================================
    /// Relay fee limits
    /// ========================================
    /// @notice Gelato Relay maximum fee limit
    /// @dev Prevents users from mistakenly entering astronomical maxFee; 1 BNB is already a very high relay fee on BSC
    uint256 public constant MAX_RELAY_FEE = 1 ether; // 1 BNB
}
