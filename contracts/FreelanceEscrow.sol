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

    uint256 public constant MAX_PHASES = 20;

    uint256 public jobCount;
}
