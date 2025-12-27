import { runDeployment } from "./runner";
import { step as step1 } from "./steps/01_deploy_tokens";
import { step as step2 } from "./steps/02_deploy_cut_facet";
import { step as step3 } from "./steps/03_deploy_diamond";
import { step as step4 } from "./steps/04_deploy_vaults";
import { step as step5 } from "./steps/05_deploy_facets";
import { step as step6 } from "./steps/06_deploy_init";
import { step as step7 } from "./steps/07_diamond_cut";
import { step as step8 } from "./steps/08_verify_check";

async function main() {
  await runDeployment([
    step1,
    step2,
    step3,
    step4,
    step5,
    step6,
    step7,
    step8,
  ]);
}

if (require.main === module) {
  main()
    .then(() => process.exit(0))
    .catch((error) => {
      console.error(error);
      process.exit(1);
    });
}
