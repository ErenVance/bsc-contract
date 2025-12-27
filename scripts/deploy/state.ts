import fs from "node:fs";
import path from "node:path";
import hre from "hardhat";

export interface DeploymentState {
  network: string;
  steps: { [key: string]: boolean };
  data: { [key: string]: any };
}

export class DeploymentStateManager {
  private filePath: string;
  private state: DeploymentState;

  constructor() {
    const network = hre.network.name;
    this.filePath = path.join(process.cwd(), `deployment-state.${network}.json`);
    this.state = this.load();
  }

  private load(): DeploymentState {
    if (fs.existsSync(this.filePath)) {
      try {
        const raw = fs.readFileSync(this.filePath, "utf-8");
        return JSON.parse(raw);
      } catch (e) {
        console.warn("Failed to load state file, starting fresh.", e);
      }
    }
    return {
      network: hre.network.name,
      steps: {},
      data: {},
    };
  }

  public save() {
    fs.writeFileSync(this.filePath, JSON.stringify(this.state, null, 2));
  }

  public get<T>(key: string): T | undefined {
    return this.state.data[key];
  }

  public set(key: string, value: any) {
    this.state.data[key] = value;
    this.save();
  }

  public isStepCompleted(stepId: string): boolean {
    return !!this.state.steps[stepId];
  }

  public markStepCompleted(stepId: string) {
    this.state.steps[stepId] = true;
    this.save();
  }
}
