import hre from "hardhat";
import { DeploymentStateManager } from "./state";

export interface DeploymentStep {
  id: string;
  run: (state: DeploymentStateManager) => Promise<void>;
  name: string;
}

export async function runDeployment(steps: DeploymentStep[]) {
  const state = new DeploymentStateManager();
  console.log(`\n🚀 Starting Deployment on ${hre.network.name}`);
  console.log(`State file: deployment-state.${hre.network.name}.json\n`);

  for (const step of steps) {
    if (state.isStepCompleted(step.id)) {
      console.log(`⏭️  Skipping step: ${step.name} (already completed)`);
      continue;
    }

    console.log(`\n▶️  Running step: ${step.name}...`);
    try {
      await step.run(state);
      state.markStepCompleted(step.id);
      console.log(`✅ Step completed: ${step.name}`);
    } catch (error) {
      console.error(`\n❌ Failed at step: ${step.name}`);
      console.error(error);
      process.exit(1);
    }
  }

  console.log("\n🎉 Deployment Finished Successfully!");
}
