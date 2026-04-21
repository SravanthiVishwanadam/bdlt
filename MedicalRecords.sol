// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title MedicalRecords
 * @dev Blockchain-based access control for medical records stored on IPFS
 * @notice Patients own their records; doctors get access only when granted
 */
contract MedicalRecords {

    // ─────────────────────────────────────────────────────────────
    //  STRUCTS
    // ─────────────────────────────────────────────────────────────

    struct Record {
        string  ipfsHash;       // IPFS CID of the encrypted file
        string  recordType;     // e.g. "Lab Report", "Prescription"
        string  description;    // Short description
        uint256 timestamp;      // Block timestamp at upload
        bool    exists;
    }

    struct AccessLog {
        address accessor;       // Who accessed
        uint256 timestamp;      // When
        string  action;         // "GRANTED" | "REVOKED" | "VIEWED"
    }

    // ─────────────────────────────────────────────────────────────
    //  STATE VARIABLES
    // ─────────────────────────────────────────────────────────────

    address public owner;       // Contract deployer (admin)

    // patient address → list of records
    mapping(address => Record[]) private patientRecords;

    // patient → doctor → bool (access granted?)
    mapping(address => mapping(address => bool)) private accessControl;

    // patient → access log array
    mapping(address => AccessLog[]) private accessLogs;

    // emergency access: patient → bool
    mapping(address => bool) private emergencyAccess;

    // ─────────────────────────────────────────────────────────────
    //  EVENTS
    // ─────────────────────────────────────────────────────────────

    event RecordAdded(address indexed patient, string ipfsHash, uint256 timestamp);
    event AccessGranted(address indexed patient, address indexed doctor, uint256 timestamp);
    event AccessRevoked(address indexed patient, address indexed doctor, uint256 timestamp);
    event RecordViewed(address indexed patient, address indexed viewer, uint256 timestamp);
    event EmergencyAccessEnabled(address indexed patient, uint256 timestamp);
    event EmergencyAccessDisabled(address indexed patient, uint256 timestamp);

    // ─────────────────────────────────────────────────────────────
    //  MODIFIERS
    // ─────────────────────────────────────────────────────────────

    modifier onlyOwner() {
        require(msg.sender == owner, "Only contract owner");
        _;
    }

    modifier hasAccess(address patient) {
        require(
            msg.sender == patient ||
            accessControl[patient][msg.sender] ||
            emergencyAccess[patient] ||
            msg.sender == owner,
            "Access denied"
        );
        _;
    }

    // ─────────────────────────────────────────────────────────────
    //  CONSTRUCTOR
    // ─────────────────────────────────────────────────────────────

    constructor() {
        owner = msg.sender;
    }

    // ─────────────────────────────────────────────────────────────
    //  PATIENT FUNCTIONS
    // ─────────────────────────────────────────────────────────────

    /**
     * @dev Add a new medical record (IPFS hash) for the calling patient
     * @param _ipfsHash The IPFS CID of the uploaded file
     * @param _recordType Type label (e.g. "Lab Report")
     * @param _description Short human-readable description
     */
    function addRecord(
        string memory _ipfsHash,
        string memory _recordType,
        string memory _description
    ) external {
        require(bytes(_ipfsHash).length > 0, "Hash cannot be empty");

        patientRecords[msg.sender].push(Record({
            ipfsHash:    _ipfsHash,
            recordType:  _recordType,
            description: _description,
            timestamp:   block.timestamp,
            exists:      true
        }));

        // Log this action
        accessLogs[msg.sender].push(AccessLog({
            accessor:  msg.sender,
            timestamp: block.timestamp,
            action:    "RECORD_ADDED"
        }));

        emit RecordAdded(msg.sender, _ipfsHash, block.timestamp);
    }

    /**
     * @dev Grant a doctor access to all the caller's records
     * @param _doctor Ethereum address of the doctor
     */
    function grantAccess(address _doctor) external {
        require(_doctor != address(0), "Invalid doctor address");
        require(_doctor != msg.sender, "Cannot grant access to yourself");

        accessControl[msg.sender][_doctor] = true;

        accessLogs[msg.sender].push(AccessLog({
            accessor:  _doctor,
            timestamp: block.timestamp,
            action:    "GRANTED"
        }));

        emit AccessGranted(msg.sender, _doctor, block.timestamp);
    }

    /**
     * @dev Revoke a doctor's access to the caller's records
     * @param _doctor Ethereum address of the doctor
     */
    function revokeAccess(address _doctor) external {
        require(accessControl[msg.sender][_doctor], "Doctor does not have access");

        accessControl[msg.sender][_doctor] = false;

        accessLogs[msg.sender].push(AccessLog({
            accessor:  _doctor,
            timestamp: block.timestamp,
            action:    "REVOKED"
        }));

        emit AccessRevoked(msg.sender, _doctor, block.timestamp);
    }

    /**
     * @dev Toggle emergency access — allows ANY address to view records
     */
    function setEmergencyAccess(bool _enabled) external {
        emergencyAccess[msg.sender] = _enabled;
        if (_enabled) {
            emit EmergencyAccessEnabled(msg.sender, block.timestamp);
        } else {
            emit EmergencyAccessDisabled(msg.sender, block.timestamp);
        }
    }

    // ─────────────────────────────────────────────────────────────
    //  VIEW FUNCTIONS
    // ─────────────────────────────────────────────────────────────

    /**
     * @dev View all records of a patient (requires access)
     * @param _patient Address of the patient
     * @return Array of Record structs
     */
    function viewRecords(address _patient)
        external
        hasAccess(_patient)
        returns (
            string[] memory hashes,
            string[] memory types,
            string[] memory descriptions,
            uint256[] memory timestamps
        )
    {
        Record[] storage records = patientRecords[_patient];
        uint256 len = records.length;

        hashes       = new string[](len);
        types        = new string[](len);
        descriptions = new string[](len);
        timestamps   = new uint256[](len);

        for (uint256 i = 0; i < len; i++) {
            hashes[i]       = records[i].ipfsHash;
            types[i]        = records[i].recordType;
            descriptions[i] = records[i].description;
            timestamps[i]   = records[i].timestamp;
        }

        // Log the view
        if (msg.sender != _patient) {
            accessLogs[_patient].push(AccessLog({
                accessor:  msg.sender,
                timestamp: block.timestamp,
                action:    "VIEWED"
            }));
            emit RecordViewed(_patient, msg.sender, block.timestamp);
        }

        return (hashes, types, descriptions, timestamps);
    }

    /**
     * @dev Check if a doctor has access to a patient's records
     */
    function checkAccess(address _patient, address _doctor) external view returns (bool) {
        return accessControl[_patient][_doctor];
    }

    /**
     * @dev Get the number of records a patient has
     */
    function getRecordCount(address _patient) external view returns (uint256) {
        return patientRecords[_patient].length;
    }

    /**
     * @dev Get the full access log for a patient (only patient or owner)
     */
    function getAccessLogs(address _patient)
        external
        view
        returns (
            address[] memory accessors,
            uint256[] memory timestamps,
            string[]  memory actions
        )
    {
        require(
            msg.sender == _patient || msg.sender == owner,
            "Only patient or owner"
        );

        AccessLog[] storage logs = accessLogs[_patient];
        uint256 len = logs.length;

        accessors  = new address[](len);
        timestamps = new uint256[](len);
        actions    = new string[](len);

        for (uint256 i = 0; i < len; i++) {
            accessors[i]  = logs[i].accessor;
            timestamps[i] = logs[i].timestamp;
            actions[i]    = logs[i].action;
        }
    }

    /**
     * @dev Check if emergency access is enabled for a patient
     */
    function isEmergencyAccessEnabled(address _patient) external view returns (bool) {
        return emergencyAccess[_patient];
    }
}
