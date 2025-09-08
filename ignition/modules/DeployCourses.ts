import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

const DeployCourses = buildModule("DeployCourses", (m) => {
  // 参数：PHT 代币地址（你的 Sepolia 地址），以及 1155 的 baseURI（可空）
  const pht = m.getParameter(
    "pht",
    "0x25d3c9805C9f77Bd80b7ec5571549b19bF9F2717" // ← 你的 PHT 地址（Sepolia）
  );
  const baseURI = m.getParameter<string>("baseURI", ""); // 例如 "ipfs://CID/{id}.json"

  // 1) 部署 ERC1155 通行证
  const pass = m.contract("CoursePass1155", [baseURI]);

  // 2) 部署业务合约（PHT + PASS 地址）
  const registry = m.contract("CourseRegistry1155", [pht, pass]);

  // 3) 赋权：让 registry 能 mint 通行证
  m.call(pass, "setMinter", [registry, true]);

  // 暴露部署产物
  return { pass, registry };
});

export default DeployCourses;
