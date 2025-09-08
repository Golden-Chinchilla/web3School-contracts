// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20Like {
    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool);
}

interface ICoursePass1155 {
    function mint(
        address to,
        uint256 id,
        uint256 amount,
        bytes calldata data
    ) external;
    function balanceOf(
        address account,
        uint256 id
    ) external view returns (uint256);
}

/**
 * @title CourseRegistry1155
 * @notice 业务合约：建课 / 购买 / 改价。购买成功后给买家发放 ERC1155 通行证。
 *         付款代币为 Phantom (PHT) 的 ERC20；用户需先对本合约 approve PHT，再调用 purchase。
 */
contract CourseRegistry1155 {
    IERC20Like public immutable PHT; // Phantom (PHT) 代币（ERC20）
    ICoursePass1155 public immutable PASS; // 课程通行证（ERC1155）

    struct Course {
        address author; // 收款人（课程作者）
        uint256 price; // 价格（单位：PHT 的最小单位，通常 18 位）
        bool exists; // 是否存在
    }

    uint256 public nextId; // 自增 courseId（从1开始）
    mapping(uint256 => Course) public courses; // 课程表

    // -------- Events --------
    event CourseCreated(
        uint256 indexed id,
        address indexed author,
        uint256 price
    );
    event CoursePurchased(
        uint256 indexed id,
        address indexed buyer,
        uint256 price
    );
    event CoursePriceUpdated(
        uint256 indexed id,
        uint256 oldPrice,
        uint256 newPrice
    );

    // -------- Errors（省gas）--------
    error CourseNotExist();
    error AlreadyOwned();
    error NotAuthor();
    error InvalidPrice();

    /**
     * @param phtToken   你已部署的 PHT ERC20 地址（Sepolia：0x25d3...F2717）
     * @param pass1155   已部署的 CoursePass1155 地址
     */
    constructor(address phtToken, address pass1155) {
        require(phtToken != address(0) && pass1155 != address(0), "zero addr");
        PHT = IERC20Like(phtToken);
        PASS = ICoursePass1155(pass1155);
    }

    /// @notice 创建课程（任何人可创建）
    /// @param price 课程价格（PHT 最小单位）
    /// @return id 新课程ID
    function createCourse(uint256 price) external returns (uint256 id) {
        if (price == 0) revert InvalidPrice();
        id = ++nextId;
        courses[id] = Course({author: msg.sender, price: price, exists: true});
        emit CourseCreated(id, msg.sender, price);
    }

    /// @notice 购买课程（需先 PHT.approve(address(this), price)）
    function purchase(uint256 courseId) external {
        Course memory c = courses[courseId];
        if (!c.exists) revert CourseNotExist();

        // 已拥有（1155余额>0）则拒绝重复购买
        if (PASS.balanceOf(msg.sender, courseId) > 0) revert AlreadyOwned();

        // 支付：将 PHT 从买家转给作者（不做托管/提现，最简单）
        bool ok = PHT.transferFrom(msg.sender, c.author, c.price);
        require(ok, "PHT transferFrom failed");

        // 发放通行证：1 张即可代表拥有
        PASS.mint(msg.sender, courseId, 1, "");

        emit CoursePurchased(courseId, msg.sender, c.price);
    }

    /// @notice 作者改价
    function updatePrice(uint256 courseId, uint256 newPrice) external {
        if (newPrice == 0) revert InvalidPrice();
        Course storage c = courses[courseId];
        if (!c.exists) revert CourseNotExist();
        if (msg.sender != c.author) revert NotAuthor();

        uint256 old = c.price;
        c.price = newPrice;
        emit CoursePriceUpdated(courseId, old, newPrice);
    }

    /// @notice 判权辅助：拥有通行证即为已购
    function hasPurchased(
        address user,
        uint256 courseId
    ) external view returns (bool) {
        return PASS.balanceOf(user, courseId) > 0;
    }
}
