// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract AeroTrackStorage {
    
    enum PartStatus { Manufactured, InTransit, Installed, Retired }
    
    struct Part {
        uint256 serialNumber;
        string partName;
        address manufacturer;
        address currentOwner;
        PartStatus status;
        bool exists;
        uint256 weight;  // NEW: Added for future upgrade
    }
    
    // --- EVENTS ---
    event PartManufactured(uint256 indexed serialNumber, string partName, address manufacturer);
    event OwnershipTransferred(uint256 indexed serialNumber, address oldOwner, address newOwner);
    
    // --- STATE VARIABLES ---
    address public owner;
    address public logicContract;  // Address of current logic contract
    mapping(uint256 => Part) public parts;
    mapping(address => bool) public certifiedManufacturers;
    
    constructor() {
        owner = msg.sender;
    }
    
    // Only owner can update which logic contract to use
    function setLogicContract(address _logicContract) public {
        require(msg.sender == owner, "Not owner");
        logicContract = _logicContract;
    }
    
    // Only the current logic contract can modify data
    modifier onlyLogic() {
        require(msg.sender == logicContract, "Not authorized logic contract");
        _;
    }
    
    // --- DATA MODIFICATION FUNCTIONS (called by logic contract) ---
    
    function createPart(
        uint256 _serialNumber,
        string memory _partName,
        address _manufacturer
    ) public onlyLogic {
        require(!parts[_serialNumber].exists, "Serial already exists");
        
        parts[_serialNumber] = Part({
            serialNumber: _serialNumber,
            partName: _partName,
            manufacturer: _manufacturer,
            currentOwner: _manufacturer,
            status: PartStatus.Manufactured,
            exists: true,
            weight: 0  // Default weight
        });
        
        emit PartManufactured(_serialNumber, _partName, _manufacturer);
    }
    
    function updateOwner(uint256 _serialNumber, address _newOwner) public onlyLogic {
        address oldOwner = parts[_serialNumber].currentOwner;
        parts[_serialNumber].currentOwner = _newOwner;
        parts[_serialNumber].status = PartStatus.InTransit;
        
        emit OwnershipTransferred(_serialNumber, oldOwner, _newOwner);
    }
    
    function setWeight(uint256 _serialNumber, uint256 _weight) public onlyLogic {
        parts[_serialNumber].weight = _weight;
    }
    
    function certifyManufacturer(address _manufacturer, bool _certified) public onlyLogic {
        certifiedManufacturers[_manufacturer] = _certified;
    }
}