// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract AeroTrack {

    enum PartStatus { Manufactured, InTransit, Installed, Retired }

    struct Part {
        uint256 serialNumber;
        string partName;
        address manufacturer;
        address currentOwner;
        PartStatus status;
        bool exists;
    }

    // --- EVENTS ---
    event PartManufactured(uint256 indexed serialNumber, string partName, address manufacturer);
    event OwnershipTransferred(uint256 indexed serialNumber, address oldOwner, address newOwner);
    event MaintenanceLogged(uint256 indexed serialNumber, address mechanic, string report);
    event ManufacturerAdded(address indexed manufacturer, string name);
    event ManufacturerRemoved(address indexed manufacturer);

    // --- STATE VARIABLES ---
    address public regulatoryAuthority;
    mapping(uint256 => Part) public parts;
    mapping(address => bool) public certifiedManufacturers;
    mapping(address => string) public manufacturerNames;

    constructor() {
        regulatoryAuthority = msg.sender;
    }

    // --- MODIFIERS ---

    modifier onlyAuthority() {
        require(msg.sender == regulatoryAuthority, "Error: You are not the Authority.");
        _;
    }

    modifier partExists(uint256 _serialNumber) {
        require(parts[_serialNumber].exists == true, "Error: Part does not exist in registry.");
        _;
    }

    modifier onlyPartOwner(uint256 _serialNumber) {
        require(parts[_serialNumber].currentOwner == msg.sender, "Error: You do not own this part.");
        _;
    }

    modifier onlyCertifiedManufacturer() {
        require(certifiedManufacturers[msg.sender] == true, "Error: Not a certified manufacturer.");
        _;
    }

    // --- CORE FUNCTIONS ---

    function manufacturePart(uint256 _serialNumber, string memory _partName) 
        public 
        onlyCertifiedManufacturer
    {
        require(parts[_serialNumber].exists == false, "Error: Serial Number already registered!");

        parts[_serialNumber] = Part({
            serialNumber: _serialNumber,
            partName: _partName,
            manufacturer: msg.sender,
            currentOwner: msg.sender,
            status: PartStatus.Manufactured,
            exists: true
        });

        emit PartManufactured(_serialNumber, _partName, msg.sender);
    }

    function transferPart(uint256 _serialNumber, address _newOwner)
        public
        partExists(_serialNumber)
        onlyPartOwner(_serialNumber)
    {
        require(_newOwner != address(0), "Error: Cannot transfer to zero address.");

        address oldOwner = parts[_serialNumber].currentOwner;
        parts[_serialNumber].currentOwner = _newOwner;
        parts[_serialNumber].status = PartStatus.InTransit;

        emit OwnershipTransferred(_serialNumber, oldOwner, _newOwner);
    }

    function logMaintenance(uint256 _serialNumber, string memory _report)
        public
        partExists(_serialNumber)
        onlyPartOwner(_serialNumber)
    {
        emit MaintenanceLogged(_serialNumber, msg.sender, _report);
        parts[_serialNumber].status = PartStatus.Installed;
    }

    // --- MANUFACTURER MANAGEMENT FUNCTIONS ---

    function addManufacturer(address _manufacturer, string memory _name) 
        public 
        onlyAuthority 
    {
        certifiedManufacturers[_manufacturer] = true;
        manufacturerNames[_manufacturer] = _name;
        emit ManufacturerAdded(_manufacturer, _name);
    }

    function removeManufacturer(address _manufacturer) 
        public 
        onlyAuthority 
    {
        certifiedManufacturers[_manufacturer] = false;
        emit ManufacturerRemoved(_manufacturer);
    }
}