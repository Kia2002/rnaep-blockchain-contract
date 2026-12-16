import { expect } from "chai";
import { network } from "hardhat";

const { ethers } = await network.connect();

describe("Placeholder", function () {
  it("cuva vrednost i emituje dogadjaj", async function () {
    const contract = await ethers.deployContract("Placeholder");
    await expect(contract.setValue(42n)).to.emit(contract, "ValueChanged").withArgs(42n);
    expect(await contract.value()).to.equal(42n);
  });
});
