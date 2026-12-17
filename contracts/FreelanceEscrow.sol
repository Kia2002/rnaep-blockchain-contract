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

    event JobOpened(
        uint256 jobId,
        address indexed client,
        address indexed freelancer,
        address indexed arbiter,
        uint256 totalDeposit,
        bytes32 descriptionHash
    );
    event JobAccepted(uint256 indexed jobId);
    event PhaseSubmitted(uint256 indexed jobId, uint256 phaseIndex, bytes32 deliveryHash);
    event PhaseApproved(uint256 indexed jobId, uint256 phaseIndex, uint256 amount);
    event PhaseClaimed(uint256 indexed jobId, uint256 phaseIndex, uint256 amount);
    event DisputeOpened(uint256 indexed jobId, uint256 phaseIndex);
    event DisputeResolved(
        uint256 indexed jobId,
        uint256 phaseIndex,
        uint256 freelancerAmount,
        uint256 clientAmount
    );
    event DisputeExpired(uint256 indexed jobId, uint256 phaseIndex);
    event JobCancelled(uint256 indexed jobId, uint256 refundedAmount);
    event Withdrawal(address indexed account, uint256 amount);

    error JobNotFound(uint256 jobId);
    error NotClient();
    error NotFreelancer();
    error NotArbiter();
    error NotParty();
    error InvalidParticipants();
    error InvalidPhases();
    error ZeroReviewPeriod();
    error EmptyHash();
    error IncorrectPayment(uint256 expected);
    error InvalidJobStatus();
    error InvalidPhaseStatus();
    error JobCompleted();
    error DeadlinePassed();
    error DeadlineNotPassed();
    error AmountTooHigh(uint256 maxAmount);
    error NothingToWithdraw();
    error TransferFailed();

    modifier jobExists(uint256 jobId) {
        if (jobs[jobId].client == address(0)) {
            revert JobNotFound(jobId);
        }
        _;
    }

    modifier onlyClient(uint256 jobId) {
        if (msg.sender != jobs[jobId].client) {
            revert NotClient();
        }
        _;
    }

    modifier onlyFreelancer(uint256 jobId) {
        if (msg.sender != jobs[jobId].freelancer) {
            revert NotFreelancer();
        }
        _;
    }

    modifier onlyArbiter(uint256 jobId) {
        if (msg.sender != jobs[jobId].arbiter) {
            revert NotArbiter();
        }
        _;
    }
}
