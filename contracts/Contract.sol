// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract HealthcareSystem {
    
    // State Variables
    address public owner;
    uint256 public patientCount;
    uint256 public doctorCount;
    uint256 public recordCount;
    
    // Structs
    struct Patient {
        uint256 id;
        string name;
        uint256 age;
        string bloodType;
        address patientAddress;
        bool exists;
        uint256[] recordIds;
    }
    
    struct Doctor {
        uint256 id;
        string name;
        string specialty;
        string licenseNumber;
        address doctorAddress;
        bool isVerified;
        bool exists;
    }
    
    struct MedicalRecord {
        uint256 id;
        uint256 patientId;
        uint256 doctorId;
        string diagnosis;
        string treatment;
        string medications;
        uint256 timestamp;
        string ipfsHash; // For storing large files
        bool exists;
    }
    
    struct Insurance {
        uint256 patientId;
        string provider;
        string policyNumber;
        uint256 coverageAmount;
        bool isActive;
    }
    
    // Mappings
    mapping(address => uint256) public addressToPatientId;
    mapping(address => uint256) public addressToDoctorId;
    mapping(uint256 => Patient) public patients;
    mapping(uint256 => Doctor) public doctors;
    mapping(uint256 => MedicalRecord) public medicalRecords;
    mapping(uint256 => Insurance) public insuranceInfo;
    mapping(address => mapping(uint256 => bool)) public accessPermissions;
    
    // Events
    event PatientRegistered(uint256 indexed patientId, address patientAddress);
    event DoctorRegistered(uint256 indexed doctorId, address doctorAddress);
    event MedicalRecordAdded(uint256 indexed recordId, uint256 patientId, uint256 doctorId);
    event AccessGranted(address indexed patient, address indexed accessor);
    event InsuranceClaimed(uint256 indexed patientId, uint256 amount);
    
    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can perform this action");
        _;
    }
    
    modifier onlyPatient(uint256 _patientId) {
        require(patients[_patientId].patientAddress == msg.sender, "Only patient can access");
        _;
    }
    
    modifier onlyDoctor(uint256 _doctorId) {
        require(doctors[_doctorId].doctorAddress == msg.sender, "Only doctor can access");
        _;
    }
    
    modifier patientExists(uint256 _patientId) {
        require(patients[_patientId].exists, "Patient does not exist");
        _;
    }
    
    modifier doctorExists(uint256 _doctorId) {
        require(doctors[_doctorId].exists, "Doctor does not exist");
        _;
    }
    
    constructor() {
        owner = msg.sender;
        patientCount = 0;
        doctorCount = 0;
        recordCount = 0;
    }
    
    // Patient Functions
    function registerPatient(
        string memory _name,
        uint256 _age,
        string memory _bloodType
    ) public {
        require(addressToPatientId[msg.sender] == 0, "Patient already registered");
        
        patientCount++;
        patients[patientCount] = Patient({
            id: patientCount,
            name: _name,
            age: _age,
            bloodType: _bloodType,
            patientAddress: msg.sender,
            exists: true,
            recordIds: new uint256[](0)
        });
        
        addressToPatientId[msg.sender] = patientCount;
        emit PatientRegistered(patientCount, msg.sender);
    }
    
    function updatePatientInfo(
        uint256 _patientId,
        string memory _name,
        uint256 _age,
        string memory _bloodType
    ) public onlyPatient(_patientId) {
        patients[_patientId].name = _name;
        patients[_patientId].age = _age;
        patients[_patientId].bloodType = _bloodType;
    }
    
    // Doctor Functions
    function registerDoctor(
        string memory _name,
        string memory _specialty,
        string memory _licenseNumber
    ) public {
        require(addressToDoctorId[msg.sender] == 0, "Doctor already registered");
        
        doctorCount++;
        doctors[doctorCount] = Doctor({
            id: doctorCount,
            name: _name,
            specialty: _specialty,
            licenseNumber: _licenseNumber,
            doctorAddress: msg.sender,
            isVerified: false,
            exists: true
        });
        
        addressToDoctorId[msg.sender] = doctorCount;
        emit DoctorRegistered(doctorCount, msg.sender);
    }
    
    function verifyDoctor(uint256 _doctorId) public onlyOwner doctorExists(_doctorId) {
        doctors[_doctorId].isVerified = true;
    }
    
    // Medical Record Functions
    function addMedicalRecord(
        uint256 _patientId,
        string memory _diagnosis,
        string memory _treatment,
        string memory _medications,
        string memory _ipfsHash
    ) public patientExists(_patientId) {
        uint256 doctorId = addressToDoctorId[msg.sender];
        require(doctorId > 0 && doctors[doctorId].isVerified, "Only verified doctors can add records");
        
        recordCount++;
        medicalRecords[recordCount] = MedicalRecord({
            id: recordCount,
            patientId: _patientId,
            doctorId: doctorId,
            diagnosis: _diagnosis,
            treatment: _treatment,
            medications: _medications,
            timestamp: block.timestamp,
            ipfsHash: _ipfsHash,
            exists: true
        });
        
        patients[_patientId].recordIds.push(recordCount);
        emit MedicalRecordAdded(recordCount, _patientId, doctorId);
    }
    
    // Insurance Functions
    function addInsurance(
        uint256 _patientId,
        string memory _provider,
        string memory _policyNumber,
        uint256 _coverageAmount
    ) public onlyPatient(_patientId) {
        insuranceInfo[_patientId] = Insurance({
            patientId: _patientId,
            provider: _provider,
            policyNumber: _policyNumber,
            coverageAmount: _coverageAmount,
            isActive: true
        });
    }
    
    function processClaim(uint256 _patientId, uint256 _amount) public onlyOwner {
        require(insuranceInfo[_patientId].isActive, "Insurance not active");
        require(_amount <= insuranceInfo[_patientId].coverageAmount, "Amount exceeds coverage");
        
        emit InsuranceClaimed(_patientId, _amount);
    }
    
    // Access Control Functions
    function grantAccess(address _accessor, uint256 _patientId) public onlyPatient(_patientId) {
        accessPermissions[_accessor][_patientId] = true;
        emit AccessGranted(msg.sender, _accessor);
    }
    
    function revokeAccess(address _accessor, uint256 _patientId) public onlyPatient(_patientId) {
        accessPermissions[_accessor][_patientId] = false;
    }
    
    // Getter Functions
    function getPatient(uint256 _patientId) public view returns (
        uint256 id,
        string memory name,
        uint256 age,
        string memory bloodType,
        address patientAddress
    ) {
        require(
            patients[_patientId].patientAddress == msg.sender || 
            accessPermissions[msg.sender][_patientId] ||
            msg.sender == owner,
            "Access denied"
        );
        
        Patient memory patient = patients[_patientId];
        return (patient.id, patient.name, patient.age, patient.bloodType, patient.patientAddress);
    }
    
    function getDoctor(uint256 _doctorId) public view returns (
        uint256 id,
        string memory name,
        string memory specialty,
        string memory licenseNumber,
        bool isVerified
    ) {
        Doctor memory doctor = doctors[_doctorId];
        return (doctor.id, doctor.name, doctor.specialty, doctor.licenseNumber, doctor.isVerified);
    }
    
    function getMedicalRecord(uint256 _recordId) public view returns (
        uint256 id,
        uint256 patientId,
        uint256 doctorId,
        string memory diagnosis,
        string memory treatment,
        string memory medications,
        uint256 timestamp,
        string memory ipfsHash
    ) {
        MedicalRecord memory record = medicalRecords[_recordId];
        require(
            patients[record.patientId].patientAddress == msg.sender ||
            doctors[record.doctorId].doctorAddress == msg.sender ||
            accessPermissions[msg.sender][record.patientId] ||
            msg.sender == owner,
            "Access denied"
        );
        
        return (
            record.id,
            record.patientId,
            record.doctorId,
            record.diagnosis,
            record.treatment,
            record.medications,
            record.timestamp,
            record.ipfsHash
        );
    }
    
    function getPatientRecords(uint256 _patientId) public view returns (uint256[] memory) {
        require(
            patients[_patientId].patientAddress == msg.sender ||
            accessPermissions[msg.sender][_patientId] ||
            msg.sender == owner,
            "Access denied"
        );
        
        return patients[_patientId].recordIds;
    }
    
    function getInsurance(uint256 _patientId) public view returns (
        string memory provider,
        string memory policyNumber,
        uint256 coverageAmount,
        bool isActive
    ) {
        require(
            patients[_patientId].patientAddress == msg.sender ||
            msg.sender == owner,
            "Access denied"
        );
        
        Insurance memory insurance = insuranceInfo[_patientId];
        return (insurance.provider, insurance.policyNumber, insurance.coverageAmount, insurance.isActive);
    }
    
    function hasAccess(address _accessor, uint256 _patientId) public view returns (bool) {
        return accessPermissions[_accessor][_patientId];
    }
    
    function getMyPatientId() public view returns (uint256) {
        return addressToPatientId[msg.sender];
    }
    
    function getMyDoctorId() public view returns (uint256) {
        return addressToDoctorId[msg.sender];
    }
    
    // Emergency Functions
    function emergencyAccess(uint256 _patientId) public view onlyOwner returns (
        string memory name,
        uint256 age,
        string memory bloodType,
        uint256[] memory recordIds
    ) {
        Patient memory patient = patients[_patientId];
        return (patient.name, patient.age, patient.bloodType, patient.recordIds);
    }
    
    // Utility Functions
    function getTotalCounts() public view returns (uint256, uint256, uint256) {
        return (patientCount, doctorCount, recordCount);
    }
}
