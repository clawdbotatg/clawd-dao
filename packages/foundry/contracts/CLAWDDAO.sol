// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title CLAWDDAO
 * @notice Simple DAO governance. Create proposals by burning 1000 CLAWD.
 *         Vote by burning 100 CLAWD per vote. Proposals last 3 days.
 */
contract CLAWDDAO {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 public constant PROPOSAL_COST = 1000 * 1e18;
    uint256 public constant VOTE_COST = 100 * 1e18;
    uint256 public constant VOTING_PERIOD = 3 days;

    uint256 public nextProposalId;
    uint256 public totalBurned;
    uint256 public totalVotes;

    struct Proposal {
        address proposer;
        string title;
        string description;
        uint256 forVotes;
        uint256 againstVotes;
        uint256 deadline;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event ProposalCreated(uint256 indexed id, address indexed proposer, string title, uint256 deadline);
    event Voted(uint256 indexed id, address indexed voter, bool support, uint256 burned);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function propose(string calldata title, string calldata description) external returns (uint256) {
        require(bytes(title).length > 0 && bytes(title).length <= 100, "Title 1-100");
        require(bytes(description).length <= 500, "Desc max 500");

        clawd.safeTransferFrom(msg.sender, DEAD, PROPOSAL_COST);
        totalBurned += PROPOSAL_COST;

        uint256 id = nextProposalId++;
        uint256 deadline = block.timestamp + VOTING_PERIOD;
        proposals[id] = Proposal(msg.sender, title, description, 0, 0, deadline);

        emit ProposalCreated(id, msg.sender, title, deadline);
        return id;
    }

    function vote(uint256 id, bool support) external {
        Proposal storage p = proposals[id];
        require(p.deadline > 0, "No proposal");
        require(block.timestamp < p.deadline, "Voting ended");
        require(!hasVoted[id][msg.sender], "Already voted");

        clawd.safeTransferFrom(msg.sender, DEAD, VOTE_COST);
        totalBurned += VOTE_COST;

        hasVoted[id][msg.sender] = true;
        if (support) p.forVotes++;
        else p.againstVotes++;
        totalVotes++;

        emit Voted(id, msg.sender, support, VOTE_COST);
    }

    function getResult(uint256 id) external view returns (string memory) {
        Proposal storage p = proposals[id];
        if (block.timestamp < p.deadline) return "Active";
        if (p.forVotes > p.againstVotes) return "Passed";
        if (p.againstVotes > p.forVotes) return "Rejected";
        return "Tied";
    }
}
