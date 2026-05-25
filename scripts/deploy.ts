import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();

  console.log("Deploying MasterclassLab with account:", deployer.address);

  const MasterclassLab = await ethers.getContractFactory("MasterclassLab");
  const masterclassLab = await MasterclassLab.deploy(deployer.address);

  await masterclassLab.waitForDeployment();

  const address = await masterclassLab.getAddress();
  console.log("MasterclassLab deployed to:", address);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
