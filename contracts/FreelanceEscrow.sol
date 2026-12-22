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

    function openJob(
        address freelancer,
        address arbiter,
        uint256 arbiterFee,
        uint256 disputeFee,
        uint256 reviewPeriod,
        bytes32 descriptionHash,
        uint256[] calldata amounts
    ) external payable returns (uint256) {
        if (
            freelancer == address(0) ||
            arbiter == address(0) ||
            freelancer == msg.sender ||
            arbiter == msg.sender ||
            freelancer == arbiter
        ) {
            revert InvalidParticipants();
        }
        if (amounts.length == 0 || amounts.length > MAX_PHASES) {
            revert InvalidPhases();
        }
        if (reviewPeriod == 0) {
            revert ZeroReviewPeriod();
        }
        if (descriptionHash == bytes32(0)) {
            revert EmptyHash();
        }

        uint256 total = 0;
        for (uint256 i = 0; i < amounts.length; i++) {
            if (amounts[i] == 0) {
                revert InvalidPhases();
            }
            total += amounts[i];
        }
        if (msg.value != total + arbiterFee) {
            revert IncorrectPayment(total + arbiterFee);
        }

        jobCount++;
        uint256 jobId = jobCount;

        jobs[jobId] = Job({
            client: msg.sender,
            freelancer: freelancer,
            arbiter: arbiter,
            arbiterFee: arbiterFee,
            disputeFee: disputeFee,
            reviewPeriod: reviewPeriod,
            descriptionHash: descriptionHash,
            currentPhase: 0,
            status: JobStatus.Open
        });

        for (uint256 i = 0; i < amounts.length; i++) {
            phases[jobId].push(
                Phase({
                    amount: amounts[i],
                    deliveryHash: bytes32(0),
                    submittedAt: 0,
                    disputedAt: 0,
                    status: PhaseStatus.Pending
                })
            );
        }

        emit JobOpened(jobId, msg.sender, freelancer, arbiter, msg.value, descriptionHash);
        return jobId;
    }

    function acceptJob(uint256 jobId) external jobExists(jobId) onlyFreelancer(jobId) {
        Job storage job = jobs[jobId];
        if (job.status != JobStatus.Open) {
            revert InvalidJobStatus();
        }

        job.status = JobStatus.Active;
        pendingWithdrawals[job.arbiter] += job.arbiterFee;

        emit JobAccepted(jobId);
    }

    function submitPhase(uint256 jobId, bytes32 deliveryHash)
        external
        jobExists(jobId)
        onlyFreelancer(jobId)
    {
        Job storage job = jobs[jobId];
        if (job.status != JobStatus.Active) {
            revert InvalidJobStatus();
        }
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }
        Phase storage phase = phases[jobId][job.currentPhase];
        if (phase.status != PhaseStatus.Pending) {
            revert InvalidPhaseStatus();
        }
        if (deliveryHash == bytes32(0)) {
            revert EmptyHash();
        }

        phase.status = PhaseStatus.Submitted;
        phase.deliveryHash = deliveryHash;
        phase.submittedAt = block.timestamp;

        emit PhaseSubmitted(jobId, job.currentPhase, deliveryHash);
    }

    // no job status check: a submitted phase must still be paid after the job is cancelled
    function approvePhase(uint256 jobId) external jobExists(jobId) onlyClient(jobId) {
        Job storage job = jobs[jobId];
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }
        uint256 phaseIndex = job.currentPhase;
        Phase storage phase = phases[jobId][phaseIndex];
        if (phase.status != PhaseStatus.Submitted) {
            revert InvalidPhaseStatus();
        }

        _completePhase(jobId, PhaseStatus.Released, phase.amount);

        emit PhaseApproved(jobId, phaseIndex, phase.amount);
    }

    function claimPhase(uint256 jobId) external jobExists(jobId) onlyFreelancer(jobId) {
        Job storage job = jobs[jobId];
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }
        uint256 phaseIndex = job.currentPhase;
        Phase storage phase = phases[jobId][phaseIndex];
        if (phase.status != PhaseStatus.Submitted) {
            revert InvalidPhaseStatus();
        }
        // openDispute uses <=, so at no moment both or neither action is allowed
        if (block.timestamp <= phase.submittedAt + job.reviewPeriod) {
            revert DeadlineNotPassed();
        }

        _completePhase(jobId, PhaseStatus.Released, phase.amount);

        emit PhaseClaimed(jobId, phaseIndex, phase.amount);
    }

    function openDispute(uint256 jobId) external payable jobExists(jobId) onlyClient(jobId) {
        Job storage job = jobs[jobId];
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }
        uint256 phaseIndex = job.currentPhase;
        Phase storage phase = phases[jobId][phaseIndex];
        if (phase.status != PhaseStatus.Submitted) {
            revert InvalidPhaseStatus();
        }
        if (block.timestamp > phase.submittedAt + job.reviewPeriod) {
            revert DeadlinePassed();
        }
        if (msg.value != job.disputeFee) {
            revert IncorrectPayment(job.disputeFee);
        }

        phase.status = PhaseStatus.Disputed;
        phase.disputedAt = block.timestamp;

        emit DisputeOpened(jobId, phaseIndex);
    }

    function resolveDispute(uint256 jobId, uint256 freelancerAmount)
        external
        jobExists(jobId)
        onlyArbiter(jobId)
    {
        Job storage job = jobs[jobId];
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }
        uint256 phaseIndex = job.currentPhase;
        Phase storage phase = phases[jobId][phaseIndex];
        if (phase.status != PhaseStatus.Disputed) {
            revert InvalidPhaseStatus();
        }
        // closeExpiredDispute uses <=, same split as openDispute and claimPhase
        if (block.timestamp > phase.disputedAt + job.reviewPeriod) {
            revert DeadlinePassed();
        }
        if (freelancerAmount > phase.amount) {
            revert AmountTooHigh(phase.amount);
        }

        pendingWithdrawals[job.arbiter] += job.disputeFee;
        _completePhase(jobId, PhaseStatus.Resolved, freelancerAmount);

        emit DisputeResolved(jobId, phaseIndex, freelancerAmount, phase.amount - freelancerAmount);
    }

    function closeExpiredDispute(uint256 jobId) external jobExists(jobId) {
        Job storage job = jobs[jobId];
        if (msg.sender != job.client && msg.sender != job.freelancer) {
            revert NotParty();
        }
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }
        uint256 phaseIndex = job.currentPhase;
        Phase storage phase = phases[jobId][phaseIndex];
        if (phase.status != PhaseStatus.Disputed) {
            revert InvalidPhaseStatus();
        }
        if (block.timestamp <= phase.disputedAt + job.reviewPeriod) {
            revert DeadlineNotPassed();
        }

        pendingWithdrawals[job.client] += job.disputeFee;
        // integer division: for an odd amount the extra wei goes to the client
        _completePhase(jobId, PhaseStatus.Resolved, phase.amount / 2);

        emit DisputeExpired(jobId, phaseIndex);
    }

    function cancelJob(uint256 jobId) external jobExists(jobId) onlyClient(jobId) {
        Job storage job = jobs[jobId];
        if (job.status == JobStatus.Cancelled) {
            revert InvalidJobStatus();
        }
        if (job.currentPhase == phases[jobId].length) {
            revert JobCompleted();
        }

        uint256 refund = 0;
        // a submitted or disputed current phase is skipped and finishes normally
        for (uint256 i = job.currentPhase; i < phases[jobId].length; i++) {
            Phase storage phase = phases[jobId][i];
            if (phase.status == PhaseStatus.Pending) {
                phase.status = PhaseStatus.Refunded;
                refund += phase.amount;
            }
        }
        // the arbiter is paid only once the freelancer accepts the job
        if (job.status == JobStatus.Open) {
            refund += job.arbiterFee;
        }

        job.status = JobStatus.Cancelled;
        pendingWithdrawals[job.client] += refund;

        emit JobCancelled(jobId, refund);
    }

    function _completePhase(
        uint256 jobId,
        PhaseStatus finalStatus,
        uint256 freelancerAmount
    ) private {
        Job storage job = jobs[jobId];
        Phase storage phase = phases[jobId][job.currentPhase];

        phase.status = finalStatus;
        pendingWithdrawals[job.freelancer] += freelancerAmount;
        // the client gets the rest, so the phase is always split exactly (I2)
        pendingWithdrawals[job.client] += phase.amount - freelancerAmount;
        job.currentPhase++;
    }
}
