/**
 * Diamond Deployment Configuration Type Definitions
 */

export interface DiamondDeployConfig {
	// Token Configuration
	paymentToken: string;
	memeToken: string;
	gameVault: string;
	operationsVault: string;

	// Pre-deployed Token Addresses (optional, for using existing tokens)
	gameToken?: string;

	// Meme Buyback Configuration
	memeBuybackPrice: bigint;
	memeBuybackLimit: bigint;

	// Fee Configuration
	developerFeeBasisPoints: number;
	referralFeeBasisPoints: number;

	// Reward Pool Configuration
	constructionPoolBasisPoints: number;
	grandPrizesPoolBasisPoints: number;
	periodPoolBasisPoints: number;
	operationsPoolBasisPoints: number;

	// Period Reward Split Configuration
	periodTopSplitBasisPoints: number;
	periodTop1BasisPoints: number;
	periodTop2BasisPoints: number;

	// Round Reward Split Configuration
	roundTopSplitBasisPoints: number;
	roundTop1BasisPoints: number;
	roundTop2BasisPoints: number;

	// Grand Prize Split Configuration
	grandTop1BasisPoints: number;
	grandOthersSingleBasisPoints: number;

	// Exit Rollover Configuration
	rolloverToGrandPrizeBasisPoints: number;

	// Bounty Configuration
	processAutoReinvestBounty: bigint;
	progressRoundEndBounty: bigint;
	distributeRoundPrizeBounty: bigint;
	distributePeriodRewardsBounty: bigint;
	activateRoundBounty: bigint;
	startNextRoundBounty: bigint;

	// Fundraising Configuration
	fundraisingUsersThreshold: number;
	fundraisingAmountThreshold: bigint;

	// Gameplay Configuration
	pricePerShare: bigint;
	candyTapCost: bigint;
	maxSharesPerPurchase: number;

	// Time Configuration
	actionTimeExtension: number;
	minRoundDuration: number;
	maxCountdownDuration: number;
	timeCycleDuration: number;

	// Round End Configuration
	roundEndMinCallInterval: number;
	roundEndRequiredCalls: number;

	// Timelock Configuration
	timelockDelay: number;

	// Access Control
	defaultAdmin: string;
}

/**
 * Deployment Result Type
 */
export interface DeploymentResult {
	diamond: string;
	gameVault: string;
	operationsVault: string;
	facets: Record<string, string>;
	tokens?: {
		gameToken: string;
		memeToken: string;
		faucet: string;
	};
}
