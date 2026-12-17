// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

contract FreelanceEscrow {
    enum JobStatus {
        Open,
        Active,
        Cancelled
    }

    enum PhaseStatus {
        Pending,
        Submitted,
        Disputed,
        Released,
        Resolved,
        Refunded
    }

    struct Job {
        address client;
        address freelancer;
        address arbiter;
        uint256 arbiterFee;
        uint256 disputeFee;
        uint256 reviewPeriod;
        bytes32 descriptionHash;
        uint256 currentPhase;
        JobStatus status;
    }

    struct Phase {
        uint256 amount;
        bytes32 deliveryHash;
        uint256 submittedAt;
        uint256 disputedAt;
        PhaseStatus status;
    }

    uint256 public constant MAX_PHASES = 20;

    uint256 public jobCount;
    mapping(uint256 => Job) public jobs;
    mapping(uint256 => Phase[]) public phases;
    mapping(address => uint256) public pendingWithdrawals;
}
