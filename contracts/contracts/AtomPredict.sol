// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
// AtomPredict — USDC prediction market
contract AtomPredict {
    address public owner;
    struct Market {
        string question; uint256 deadline;
        uint256 yesPool; uint256 noPool;
        bool resolved; bool result;
    }
    Market[] public markets;
    mapping(uint256 => mapping(address => mapping(bool => uint256))) public bets;
    mapping(uint256 => mapping(address => bool)) public hasClaimed;
    event MarketCreated(uint256 indexed id, string question, uint256 deadline);
    event BetPlaced(uint256 indexed id, address bettor, bool side, uint256 amount);
    event Resolved(uint256 indexed id, bool result);
    event Claimed(uint256 indexed id, address user, uint256 payout);
    constructor() { owner = msg.sender; }
    modifier onlyOwner() { require(msg.sender == owner, "Not owner"); _; }
    function createMarket(string calldata question, uint256 duration) external onlyOwner returns (uint256) {
        markets.push(Market(question, block.timestamp + duration, 0, 0, false, false));
        emit MarketCreated(markets.length - 1, question, block.timestamp + duration);
        return markets.length - 1;
    }
    function bet(uint256 id, bool side) external payable {
        require(block.timestamp < markets[id].deadline, "Market closed");
        require(msg.value > 0, "Zero bet");
        bets[id][msg.sender][side] += msg.value;
        if (side) markets[id].yesPool += msg.value;
        else      markets[id].noPool  += msg.value;
        emit BetPlaced(id, msg.sender, side, msg.value);
    }
    function resolve(uint256 id, bool result) external onlyOwner {
        require(block.timestamp >= markets[id].deadline, "Not ended");
        require(!markets[id].resolved, "Already resolved");
        markets[id].resolved = true;
        markets[id].result   = result;
        emit Resolved(id, result);
    }
    function claimWinnings(uint256 id) external {
        Market storage m = markets[id];
        require(m.resolved, "Not resolved");
        require(!hasClaimed[id][msg.sender], "Already claimed");
        uint256 userBet = bets[id][msg.sender][m.result];
        require(userBet > 0, "No winning bet");
        hasClaimed[id][msg.sender] = true;
        uint256 winPool  = m.result ? m.yesPool : m.noPool;
        uint256 losePool = m.result ? m.noPool  : m.yesPool;
        uint256 payout = userBet + (userBet * losePool / winPool);
        payable(msg.sender).transfer(payout);
        emit Claimed(id, msg.sender, payout);
    }
    function marketCount() external view returns (uint256) { return markets.length; }
}