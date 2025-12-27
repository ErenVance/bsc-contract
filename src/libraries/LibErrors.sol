// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/**
 * @title LibErrors
 * @notice Game error definitions library
 * @author @Eren
 */
library LibErrors {
    // =========================================================================
    // Modifiers Errors
    // =========================================================================
    error NOT_PAUSED();
    error PAUSED();
    error REENTRANT_CALL();
    error NOT_EOA();
    error MISSING_ROLE(bytes32 role);

    // =========================================================================
    // LibActivityTracker Events
    // =========================================================================

    // =========================================================================
    // LibAdmin Errors
    // =========================================================================
    error DELAY_TOO_SHORT();
    error DELAY_TOO_LONG();
    error INVALID_ADDRESS();
    error INVALID_CONFIG();
    error EMERGENCY_WITHDRAWAL_TOO_EARLY();
    error NOT_PENDING_DEVELOPER();

    // =========================================================================
    // LibCandyTap Events
    // =========================================================================

    // =========================================================================
    // LibDistribution Events
    // =========================================================================

    // =========================================================================
    // LibGameUtils Events
    // =========================================================================
    error EPS_CANNOT_DECREASE();
    error INVALID_SHARES();
    error ROUND_NOT_FUNDING();
    error ROUND_NOT_FUNDING_MET();
    error ROUND_NOT_ACTIVE();
    error ROUND_NOT_TIMED_OUT();
    error ROUND_NOT_ENDED();
    error ROUND_PRIZE_PAID();
    error PERIOD_NOT_ENDED();
    error PERIOD_PRIZE_PAID();
    error PLAYER_NEED_TO_SETTLE();
    error PLAYER_NOT_IN_ROUND();

    // =========================================================================
    // LibExit Events
    // =========================================================================
    error PLAYER_DONT_NEED_TO_SETTLE();
    error CONSTRUCTION_POOL_INSUFFICIENT();

    // =========================================================================
    // LibFundraising Events
    // =========================================================================
    error FUNDS_ZERO();
    error FUNDS_CAP_EXCEEDED();
    error FUNDS_REFUND_EXCEEDS_SHARES();
    error FUNDS_REFUND_POOL_INSUFFICIENT();

    // =========================================================================
    // LibKeeperBounty Events
    // =========================================================================

    // =========================================================================
    // LibLifecycle Events
    // =========================================================================
    error TIME_CONFIG_NOT_SET();
    error CALL_TOO_FREQUENT();

    // =========================================================================
    // LibOperation Events
    // =========================================================================
    error ZERO_AMOUNT();
    error ZERO_RATE();
    error EXCEEDS_OPERATIONS_POOL();
    error EXCEEDS_OPERATIONS_VAULT();
    error EXCEEDS_BUYBACK_LIMIT();
    error MEME_TOKEN_NOT_SET();
    error OPERATIONS_VAULT_NOT_SET();

    // =========================================================================
    // LibPeriod Events
    // =========================================================================

    // =========================================================================
    // LibPlayerState Events
    // =========================================================================

    // =========================================================================
    // LibPurchase Events
    // =========================================================================
    error PURCHASE_ZERO();
    error PURCHASE_CAP();

    // =========================================================================
    // LibReinvest Events
    // =========================================================================
    error REINVEST_AMOUNT_MUST_BE_POSITIVE();
    error E_BATCH_TOO_LARGE();

    // =========================================================================
    // LibReward Events
    // =========================================================================

    // =========================================================================
    // LibRound Events
    // =========================================================================
    error GLO_CALL_TOO_FREQUENT();


    // =========================================================================
    // LibTimelock Events
    // =========================================================================
    error ACTION_NOT_SCHEDULED();
    error ACTION_NOT_READY();
    error ACTION_EXPIRED();
    error TIMELOCK_NOT_INITIALIZED();
    // =========================================================================
    // DiamondInit Errors
    // =========================================================================
    error INVALID_TOKEN_CONFIG();
    error INVALID_BASIS_POINTS();
    error POOL_ALLOCATION_INVALID();

    // =========================================================================
    // GameVault Errors
    // =========================================================================
    error ZERO_ADDRESS();
    error INSUFFICIENT_BALANCE();
    error EMPTY_REQUESTS();

    // =========================================================================
    // LibView Events
    // =========================================================================
}
