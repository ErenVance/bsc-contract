// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";
import {LibGameStructs} from "../libraries/LibGameStructs.sol";
import {LibDiamond} from "../libraries/LibDiamond.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {LibAdmin} from "../libraries/LibAdmin.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibOwnership} from "../libraries/LibOwnership.sol";
import {LibTimelock} from "../libraries/LibTimelock.sol";
import {IERC165} from "../interfaces/IERC165.sol";
import {IDiamondCut} from "../interfaces/IDiamondCut.sol";
import {IDiamondLoupe} from "../interfaces/IDiamondLoupe.sol";
import {IERC173} from "../interfaces/IERC173.sol";

contract DiamondInit {
    // You can add parameters to this function in order to pass in
    // data to set your own state variables
    struct Args {
        // Token Configuration
        address paymentToken;
        address memeToken;
        address gameVault;
        address operationsVault;
        // Meme Buyback Configuration
        uint256 memeBuybackPrice; // 1e18 = 1:1, 1e12 = 1M:1
        uint256 memeBuybackLimit;
        // Fee Configuration
        uint16 developerFeeBasisPoints;
        uint16 referralFeeBasisPoints;
        // Reward Pool Configuration
        uint16 constructionPoolBasisPoints;
        uint16 grandPrizesPoolBasisPoints;
        uint16 periodPoolBasisPoints;
        uint16 operationsPoolBasisPoints;
        // Period Reward Split Configuration
        uint16 periodTopSplitBasisPoints;
        uint16 periodTop1BasisPoints;
        uint16 periodTop2BasisPoints;
        // Round Reward Split Configuration
        uint16 roundTopSplitBasisPoints;
        uint16 roundTop1BasisPoints;
        uint16 roundTop2BasisPoints;
        // Grand Prize Split Configuration
        uint16 grandTop1BasisPoints;
        uint16 grandOthersSingleBasisPoints;
        // Exit Rollover Configuration
        uint16 rolloverToGrandPrizeBasisPoints;
        // Bounty Configuration
        uint256 processAutoReinvestBounty;
        uint256 progressRoundEndBounty;
        uint256 distributeRoundPrizeBounty;
        uint256 distributePeriodRewardsBounty;
        uint256 activateRoundBounty;
        uint256 startNextRoundBounty;
        // Fundraising Configuration
        uint32 fundraisingUsersThreshold;
        uint256 fundraisingAmountThreshold;
        // Gameplay Configuration
        uint256 pricePerShare;
        uint256 candyTapCost;
        uint64 maxSharesPerPurchase;
        // Time Configuration
        uint64 actionTimeExtension;
        uint64 minRoundDuration;
        uint64 maxCountdownDuration;
        uint64 timeCycleDuration;
        // Round End Configuration
        uint64 roundEndMinCallInterval;
        uint8 roundEndRequiredCalls;
        // Timelock Configuration
        uint64 timelockDelay;
        // Access Control
        address defaultAdmin;
    }

    function init(Args calldata args) external {
        // adding ERC165 data
        LibDiamond.DiamondStorage storage ds = LibDiamond.diamondStorage();
        ds.supportedInterfaces[type(IERC165).interfaceId] = true;
        ds.supportedInterfaces[type(IDiamondCut).interfaceId] = true;
        ds.supportedInterfaces[type(IDiamondLoupe).interfaceId] = true;
        ds.supportedInterfaces[type(IERC173).interfaceId] = true;

        AppStorage storage s = LibAppStorage.diamondStorage();

        // 0. Basic state initialization
        // ReentrancyGuard: Solady-style, no initialization needed (default 0 != address())
        // LibPausable: defaults to false, no explicit initialization needed

        // Parameter validation
        // paymentToken, gameVault, operationsVault must be non-zero
        if (args.paymentToken == address(0)) revert LibErrors.INVALID_TOKEN_CONFIG();
        if (args.gameVault == address(0)) revert LibErrors.INVALID_TOKEN_CONFIG();
        if (args.operationsVault == address(0)) revert LibErrors.INVALID_TOKEN_CONFIG();
        // memeToken can be zero address (deferred configuration)
        if (args.defaultAdmin == address(0)) revert LibErrors.INVALID_ADDRESS();
        if (args.pricePerShare == 0) revert LibErrors.INVALID_CONFIG();

        // Validate fee configuration (basis points cannot exceed 10000)
        if (args.developerFeeBasisPoints > 10000) revert LibErrors.INVALID_BASIS_POINTS();
        if (args.referralFeeBasisPoints > 10000) revert LibErrors.INVALID_BASIS_POINTS();

        // Validate reward pool allocation sum == 10000
        uint16 totalPoolAllocation = args.constructionPoolBasisPoints +
            args.grandPrizesPoolBasisPoints +
            args.periodPoolBasisPoints +
            args.operationsPoolBasisPoints;
        if (totalPoolAllocation != 10000) revert LibErrors.POOL_ALLOCATION_INVALID();

        // 1. Token Configuration
        s.paymentToken = args.paymentToken;
        s.memeToken = args.memeToken;
        s.gameVault = args.gameVault;
        s.operationsVault = args.operationsVault;

        // 2. Meme Buyback Configuration
        s.memeBuybackPrice = args.memeBuybackPrice;
        s.memeBuybackLimit = args.memeBuybackLimit;

        // 3. Fee Configuration
        s.developerFeeBasisPoints = args.developerFeeBasisPoints;
        s.referralFeeBasisPoints = args.referralFeeBasisPoints;

        // 4. Reward Pool Configuration
        s.constructionPoolBasisPoints = args.constructionPoolBasisPoints;
        s.grandPrizesPoolBasisPoints = args.grandPrizesPoolBasisPoints;
        s.periodPoolBasisPoints = args.periodPoolBasisPoints;
        s.operationsPoolBasisPoints = args.operationsPoolBasisPoints;

        // 5. Period Reward Split Configuration
        s.periodTopSplitBasisPoints = args.periodTopSplitBasisPoints;
        s.periodTop1BasisPoints = args.periodTop1BasisPoints;
        s.periodTop2BasisPoints = args.periodTop2BasisPoints;

        // 6. Round Reward Split Configuration
        s.roundTopSplitBasisPoints = args.roundTopSplitBasisPoints;
        s.roundTop1BasisPoints = args.roundTop1BasisPoints;
        s.roundTop2BasisPoints = args.roundTop2BasisPoints;

        // 7. Grand Prize Split Configuration
        s.grandTop1BasisPoints = args.grandTop1BasisPoints;
        s.grandOthersSingleBasisPoints = args.grandOthersSingleBasisPoints;

        // 8. Exit Rollover Configuration
        s.rolloverToGrandPrizeBasisPoints = args.rolloverToGrandPrizeBasisPoints;

        // 9. Bounty Configuration
        s.processAutoReinvestBounty = args.processAutoReinvestBounty;
        s.progressRoundEndBounty = args.progressRoundEndBounty;
        s.distributeRoundPrizeBounty = args.distributeRoundPrizeBounty;
        s.distributePeriodRewardsBounty = args.distributePeriodRewardsBounty;
        s.activateRoundBounty = args.activateRoundBounty;
        s.startNextRoundBounty = args.startNextRoundBounty;

        // 10. Fundraising Configuration
        s.fundraisingUsersThreshold = args.fundraisingUsersThreshold;
        s.fundraisingAmountThreshold = args.fundraisingAmountThreshold;

        // 11. Gameplay Configuration
        s.pricePerShare = args.pricePerShare;
        s.candyTapCost = args.candyTapCost;
        s.maxSharesPerPurchase = args.maxSharesPerPurchase;

        // 12. Time Configuration
        s.actionTimeExtension = args.actionTimeExtension;
        s.minRoundDuration = args.minRoundDuration;
        s.maxCountdownDuration = args.maxCountdownDuration;
        if (args.timeCycleDuration == 0) revert LibErrors.INVALID_CONFIG();
        s.timeCycleDuration = args.timeCycleDuration;

        // 13. Round End Configuration
        s.minCallInterval = args.roundEndMinCallInterval;
        s.requiredCalls = args.roundEndRequiredCalls;

        // 14. Timelock Configuration
        if (args.timelockDelay < LibAdmin.MIN_TIMELOCK_DELAY)
            revert LibErrors.DELAY_TOO_SHORT();
        if (args.timelockDelay > LibAdmin.MAX_TIMELOCK_DELAY)
            revert LibErrors.DELAY_TOO_LONG();
        LibTimelock._setDelay(args.timelockDelay);

        // 15. State Initialization
        LibOwnership._setDeveloper(args.defaultAdmin);
        s.roundNumber = 1;
        s.periodNumber = 0;

        // Initialize Round 1
        s.rounds[1] = LibGameStructs.RoundInfo({
            status: LibGameStructs.RoundStatus.Funding,
            isPrizePaid: false,
            roundNumber: 1,
            startTime: 0,
            endTime: 0,
            totalShares: 0,
            fundingUserCount: 0,
            fundraisingPoolBalance: 0,
            constructionPoolBalance: 0,
            grandPrizePoolBalance: 0,
            earningsPerShare: 0,
            epsRemainder: 0,
            roundGrandTop1Gross: 0,
            roundGrandOthersGross: 0,
            roundEndCallCount: 0,
            lastRoundEndCallTimestamp: 0,
            lastActiveParticipants: [
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0),
                address(0)
            ]
        });

        // 3. Access Control Initialization
        // Grant DEFAULT_ADMIN_ROLE (0x00) to defaultAdmin
        LibAccessControl._setRole(LibAccessControl.DEFAULT_ADMIN_ROLE, args.defaultAdmin, true);
    }
}
