import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

export default buildModule("PlaceholderModule", (m) => {
  const placeholder = m.contract("Placeholder");
  return { placeholder };
});
