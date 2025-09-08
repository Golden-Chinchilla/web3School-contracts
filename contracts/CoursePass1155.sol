// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC1155} from "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

interface ICoursePass1155 {
    function mint(
        address to,
        uint256 id,
        uint256 amount,
        bytes calldata data
    ) external;
}

/**
 * @title CoursePass1155
 * @notice 每门课程对应一个 tokenId；拥有该 token 即拥有课程观看权限。
 *         仅被授权的 minter（通常是业务合约）可以铸造。
 */
contract CoursePass1155 is ERC1155, Ownable, ICoursePass1155 {
    mapping(address => bool) public isMinter;

    /**
     * @param baseURI 形如 "" 或 "ipfs://CID/{id}.json"；不需要元数据可传空字符串
     */
    constructor(string memory baseURI) ERC1155(baseURI) Ownable(msg.sender) {}

    function setMinter(address minter, bool allowed) external onlyOwner {
        isMinter[minter] = allowed;
    }

    /// @dev 只有被授权的 minter（业务合约）能铸造
    function mint(
        address to,
        uint256 id,
        uint256 amount,
        bytes calldata data
    ) external override {
        require(isMinter[msg.sender], "CoursePass1155: not minter");
        _mint(to, id, amount, data);
    }
}
